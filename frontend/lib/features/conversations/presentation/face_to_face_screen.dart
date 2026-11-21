import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/network/api_error.dart';
import '../../../core/services/audio_recorder_service.dart';
import '../../../core/services/connectivity_service.dart';
import '../../../core/services/system_settings.dart';
import '../../../core/storage/preferences.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/lg_colors.dart';
import '../../../core/theme/lg_text.dart';
import '../../../core/utils/formatters.dart';
import '../../../shared/models/guest_strings.dart';
import '../../../shared/models/language.dart';
import '../../../shared/widgets/language_picker.dart';
import '../../../shared/widgets/lg/lg.dart';
import '../application/chat_controller.dart';
import '../application/voice_session.dart';
import '../data/conversation_models.dart';
import '../data/conversation_repository.dart';

/// Modo cara-a-cara (artboard «C-CaraACara»): um telemóvel pousado entre duas pessoas.
///
/// - O ecrã divide-se em duas metades (LgMetadeCaraACara); a de cima está rodada 180° para
///   a pessoa do outro lado a ler direita.
/// - Cada metade fala a língua de quem a usa (textos em [GuestStrings]), tem o seu
///   microfone e mostra a última coisa que a OUTRA pessoa disse, já traduzida.
/// - A faixa do meio mostra as línguas, sai do modo e troca os lados. Quando algo corre mal
///   (sem rede, sem microfone, tradução falhada) a faixa passa a um aviso claro com ação.
/// - É sempre escuro (encandeia menos em cima da mesa) e cada tradução é lida em voz alta.
class FaceToFaceScreen extends ConsumerStatefulWidget {
  const FaceToFaceScreen({super.key, required this.conversationId});

  final String conversationId;

  @override
  ConsumerState<FaceToFaceScreen> createState() => _FaceToFaceScreenState();
}

class _FaceToFaceScreenState extends ConsumerState<FaceToFaceScreen> {
  final _recorder = AudioRecorderService();
  late final VoiceSession _mine;
  late final VoiceSession _guest;

  /// Trocar os lados: a minha metade passa para cima (útil se o telemóvel estiver ao contrário).
  bool _swapped = false;
  bool _leaving = false;

  ChatController get _controller => ref.read(chatControllerProvider(widget.conversationId).notifier);
  Conversation? get _conversation => ref.read(chatControllerProvider(widget.conversationId)).conversation;

  @override
  void initState() {
    super.initState();
    _mine = VoiceSession(
      recorder: _recorder,
      send: (path, onUploaded) => _controller.sendVoice(
        path,
        speakerParticipantId: _conversation?.myParticipantId,
        onUploaded: onUploaded,
      ),
    );
    _guest = VoiceSession(
      recorder: _recorder,
      send: (path, onUploaded) => _controller.sendVoice(
        path,
        speakerParticipantId: _conversation?.other?.id,
        onUploaded: onUploaded,
      ),
    );
  }

  @override
  void dispose() {
    _mine.dispose();
    _guest.dispose();
    _recorder.dispose();
    super.dispose();
  }

  /// Só uma pessoa fala de cada vez: enquanto uma metade grava, a outra espera.
  Future<void> _toggle(VoiceSession session) async {
    final other = identical(session, _mine) ? _guest : _mine;
    if (other.phase == VoicePhase.recording) return;
    await session.toggle();
  }

  Future<void> _changeLanguage(Participant participant) async {
    final code = await showLanguageSheet(
      context,
      selected: participant.language,
      title: GuestStrings.of(participant.language).changeLanguage,
    );
    if (code == null || code == participant.language || !mounted) return;
    try {
      await _controller.changeLanguage(participant.id, code);
      if (participant.guest) await ref.read(onboardingProvider.notifier).rememberGuestLanguage(code);
    } catch (e) {
      if (mounted) showLgToast(context, ApiError.from(e).message);
    }
  }

  /// Ao sair: termina a conversa (fica no Histórico) ou, se ninguém chegou a falar,
  /// apaga-a para não encher o histórico de conversas vazias.
  Future<void> _leave() async {
    if (_leaving) return;
    _leaving = true;
    await _mine.cancel();
    await _guest.cancel();
    final state = ref.read(chatControllerProvider(widget.conversationId));
    final conversation = state.conversation;
    try {
      if (conversation != null && conversation.isActive) {
        if (state.messages.isEmpty) {
          await ref.read(conversationRepositoryProvider).delete(conversation.id);
        } else {
          await _controller.end();
        }
      }
    } catch (_) {
      // Não impede a saída; a conversa fica ativa e pode ser terminada mais tarde.
    }
    if (mounted) context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(chatControllerProvider(widget.conversationId));
    final offline = ref.watch(isOfflineProvider);
    final conversation = state.conversation;

    Widget body;
    if (state.loading) {
      body = const Center(child: LgSpinner(color: LgCaraACara.destaque, size: 28));
    } else if (conversation == null) {
      final network = state.error != null && ApiError.from(state.error!).isNetwork;
      body = Center(
        child: LgEstado(
          icone: network ? LgEstadoIcone.offline : LgEstadoIcone.erro,
          titulo: network ? 'Sem ligação' : 'Não foi possível abrir o cara-a-cara',
          texto: 'Tenta de novo daqui a pouco.',
          acao: 'Tentar de novo',
          onAcao: _controller.retry,
        ),
      );
    } else {
      body = ListenableBuilder(
        listenable: Listenable.merge([_mine, _guest]),
        builder: (context, _) => _layout(conversation, state, offline),
      );
    }

    return Theme(
      data: AppTheme.dark(),
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light,
        child: PopScope(
          canPop: false,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop) _leave();
          },
          child: Scaffold(
            backgroundColor: LgCaraACara.fundo,
            body: SafeArea(child: body),
          ),
        ),
      ),
    );
  }

  Widget _layout(Conversation conversation, ChatState state, bool offline) {
    final me = conversation.me;
    final guest = conversation.other;
    if (me == null || guest == null) return const SizedBox.shrink();

    final micDenied = _mine.permissionDenied || _guest.permissionDenied;
    final failed = _mine.phase == VoicePhase.failed
        ? _mine
        : (_guest.phase == VoicePhase.failed ? _guest : null);

    _Notice? notice;
    if (offline) {
      notice = const _Notice('Sem ligação', 'A tradução precisa de internet. Continua quando voltar.', null);
    } else if (micDenied) {
      notice = const _Notice('Sem acesso ao microfone', 'Permite o microfone para usar o cara-a-cara.', 'Definições');
    } else if (failed != null) {
      notice = const _Notice('Não foi possível traduzir', 'A última frase não foi traduzida.', 'Repetir');
    }

    _HalfData half(Participant who, Participant other, VoiceSession session, VoiceSession otherSession) {
      // A última coisa que a OUTRA pessoa disse (já traduzida para a minha língua).
      final incoming = state.messages.reversed.where((m) => m.senderParticipantId == other.id).firstOrNull;
      return _HalfData(
        participant: who,
        accent: who.guest ? LgCaraACara.outraVoz : LgCaraACara.destaque,
        otherAccent: other.guest ? LgCaraACara.outraVoz : LgCaraACara.destaque,
        incoming: incoming,
        session: session,
        otherSession: otherSession,
        problem: offline
            ? _Problem.offline
            : micDenied
                ? _Problem.mic
                : (session.phase == VoicePhase.failed ? _Problem.error : null),
      );
    }

    final myHalf = half(me, guest, _mine, _guest);
    final guestHalf = half(guest, me, _guest, _mine);
    final top = _swapped ? myHalf : guestHalf;
    final bottom = _swapped ? guestHalf : myHalf;

    return Column(
      children: [
        Expanded(
          child: RotatedBox(
            quarterTurns: 2,
            child: _Half(
              data: top,
              background: LgCaraACara.metadeCima,
              divider: LgCaraACara.linhaCima,
              onMic: () => _toggle(top.session),
              onLanguage: () => _changeLanguage(top.participant),
            ),
          ),
        ),
        SizedBox(
          height: 76,
          child: notice == null
              ? _MiddleBar(
                  me: me,
                  guest: guest,
                  onExit: _leave,
                  onSwap: () => setState(() => _swapped = !_swapped),
                )
              : _NoticeBar(
                  notice: notice,
                  onExit: _leave,
                  onAction: notice.action == null
                      ? null
                      : () {
                          if (micDenied) {
                            openAppSystemSettings();
                          } else {
                            failed?.retry();
                          }
                        },
                ),
        ),
        Expanded(
          child: _Half(
            data: bottom,
            background: LgCaraACara.metadeBaixo,
            divider: LgCaraACara.linha,
            onMic: () => _toggle(bottom.session),
            onLanguage: () => _changeLanguage(bottom.participant),
          ),
        ),
      ],
    );
  }
}

enum _Problem { offline, mic, error }

class _Notice {
  const _Notice(this.title, this.text, this.action);

  final String title;
  final String text;
  final String? action;
}

class _HalfData {
  const _HalfData({
    required this.participant,
    required this.accent,
    required this.otherAccent,
    required this.incoming,
    required this.session,
    required this.otherSession,
    required this.problem,
  });

  final Participant participant;

  /// A cor da voz desta pessoa (coral = eu, cinzento-claro = a outra pessoa).
  final Color accent;
  final Color otherAccent;
  final ChatMessage? incoming;
  final VoiceSession session;
  final VoiceSession otherSession;
  final _Problem? problem;
}

/// LgMetadeCaraACara: a metade de uma pessoa.
class _Half extends StatelessWidget {
  const _Half({
    required this.data,
    required this.background,
    required this.divider,
    required this.onMic,
    required this.onLanguage,
  });

  final _HalfData data;
  final Color background;
  final Color divider;
  final VoidCallback onMic;
  final VoidCallback onLanguage;

  @override
  Widget build(BuildContext context) {
    final language = Language.of(data.participant.language);
    final strings = GuestStrings.of(language.code);
    final session = data.session;
    final speaking = session.phase == VoicePhase.recording;
    final busy = session.isBusy;
    final otherSpeaking = data.otherSession.phase == VoicePhase.recording;
    final off = data.problem == _Problem.offline || data.problem == _Problem.mic;

    // Pílula de estado: quem está a falar, ou porque é que o microfone não está disponível.
    const quiet = (Colors.transparent, LgCaraACara.textoSecundario, LgCaraACara.contornoQuieto);
    const waiting = (Colors.transparent, LgCaraACara.espera, LgCaraACara.contorno);
    const alert = (Colors.transparent, LgCaraACara.destaque, LgCaraACara.destaque);
    final String pill;
    final (Color, Color, Color) pillColors;
    if (speaking) {
      pill = strings.speaking;
      pillColors = (data.accent, LgCaraACara.fundo, data.accent);
    } else if (otherSpeaking) {
      pill = strings.otherSpeaking;
      pillColors = waiting;
    } else if (data.problem != null) {
      pill = switch (data.problem!) {
        _Problem.offline => strings.offline,
        _Problem.mic => strings.micUnavailable,
        _Problem.error => strings.translationError,
      };
      pillColors = alert;
    } else if (busy) {
      pill = strings.translating;
      pillColors = waiting;
    } else {
      pill = strings.waiting;
      pillColors = quiet;
    }
    final (pillBg, pillFg, pillBorder) = pillColors;

    final micLabel = off ? strings.micUnavailable : (speaking ? strings.tapToStop : strings.tapToSpeak);

    return Directionality(
      textDirection: language.isRtl ? TextDirection.rtl : TextDirection.ltr,
      child: Semantics(
        container: true,
        label: data.participant.guest ? 'Metade da outra pessoa, em ${language.portuguese.toLowerCase()}' : 'A tua metade, em ${language.portuguese.toLowerCase()}',
        child: Container(
          color: background,
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  _LanguageButton(
                    label: language.native,
                    semanticLabel: '${strings.changeLanguage}: ${language.native}',
                    borderColor: data.accent,
                    onPressed: onLanguage,
                  ),
                  const Spacer(),
                  Flexible(
                    child: Container(
                      height: 28,
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: pillBg,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: pillBorder),
                      ),
                      child: Text(
                        pill,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: LgText.pequenoForte.copyWith(color: pillFg),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Expanded(
                child: ClipRect(
                  child: SingleChildScrollView(
                    reverse: true,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (data.incoming != null) _Incoming(message: data.incoming!, accent: data.otherAccent, strings: strings),
                        if (speaking)
                          _Section(
                            divider: divider,
                            caption: '${strings.listening} · ${formatDuration(session.elapsed)}'.toUpperCase(),
                            color: data.accent,
                            child: LgOndaSom(levels: session.levels, color: data.accent, bars: 30, maxHeight: 26),
                          )
                        else if (busy)
                          _Section(
                            divider: divider,
                            caption: strings.translating.toUpperCase(),
                            color: data.accent,
                            child: Align(
                              alignment: AlignmentDirectional.centerStart,
                              child: LgSpinner(color: data.accent, size: 22),
                            ),
                          )
                        else if (otherSpeaking)
                          _Section(
                            divider: divider,
                            caption: strings.otherSpeaking.toUpperCase(),
                            color: data.otherAccent,
                            child: LgOndaSom(levels: data.otherSession.levels, color: data.otherAccent, bars: 30, maxHeight: 26),
                          )
                        else if (data.problem == _Problem.error)
                          _Section(
                            divider: divider,
                            caption: '⚠ ${strings.translationError}'.toUpperCase(),
                            color: LgCaraACara.destaque,
                            child: const SizedBox.shrink(),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  LgMicrofone(
                    estado: speaking
                        ? LgEstadoMic.aGravar
                        : (busy ? LgEstadoMic.aProcessar : LgEstadoMic.repouso),
                    size: 64,
                    disabled: off,
                    background: speaking ? LgCaraACara.texto : data.accent,
                    foreground: LgCaraACara.fundo,
                    pulseColor: data.accent,
                    semanticLabel: micLabel,
                    onPressed: busy || otherSpeaking ? null : onMic,
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(micLabel, style: LgText.item.copyWith(color: LgCaraACara.texto)),
                        const SizedBox(height: 2),
                        Text(strings.speakPrompt, style: LgText.pequeno.copyWith(color: LgCaraACara.textoSecundario)),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// O que a outra pessoa disse, traduzido para esta metade.
class _Incoming extends StatelessWidget {
  const _Incoming({required this.message, required this.accent, required this.strings});

  final ChatMessage message;
  final Color accent;
  final GuestStrings strings;

  @override
  Widget build(BuildContext context) {
    final from = Language.of(message.originalLanguage);
    final to = Language.of(message.targetLanguage);
    final translated = !message.untranslated;
    return Semantics(
      liveRegion: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${from.tag == to.tag ? from.native : from.tag} → ${to.native} · ${strings.translation}'.toUpperCase(),
            style: LgText.legenda.copyWith(letterSpacing: 0.88, color: accent),
          ),
          const SizedBox(height: 6),
          Text(
            translated ? message.translatedText : message.originalText,
            locale: translated ? to.locale : from.locale,
            style: LgText.titulo.copyWith(fontSize: 20, height: 1.4, color: LgCaraACara.texto),
          ),
          if (translated) ...[
            const SizedBox(height: 6),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: LgEtiquetaLingua(from.tag, color: LgCaraACara.textoSecundario),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    message.originalText,
                    locale: from.locale,
                    style: LgText.original.copyWith(fontSize: 14, color: LgCaraACara.textoSecundario),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.divider, required this.caption, required this.color, required this.child});

  final Color divider;
  final String caption;
  final Color color;
  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.only(top: 14),
        padding: const EdgeInsets.only(top: 12),
        decoration: BoxDecoration(border: Border(top: BorderSide(color: divider))),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(caption, style: LgText.legenda.copyWith(letterSpacing: 0.88, color: color)),
            const SizedBox(height: 8),
            child,
          ],
        ),
      );
}

class _LanguageButton extends StatelessWidget {
  const _LanguageButton({
    required this.label,
    required this.semanticLabel,
    required this.borderColor,
    required this.onPressed,
  });

  final String label;
  final String semanticLabel;
  final Color borderColor;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        label: semanticLabel,
        excludeSemantics: true,
        child: Material(
          color: Colors.transparent,
          shape: StadiumBorder(side: BorderSide(color: borderColor, width: 1.5)),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onPressed,
            child: SizedBox(
              height: 48,
              child: Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(16, 0, 12, 0),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(label, style: LgText.botao.copyWith(color: LgCaraACara.texto)),
                    const SizedBox(width: 8),
                    const LgIcon(LgIcons.baixo, size: 18, color: LgCaraACara.texto),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
}

/// Faixa do meio: sair · «● PT ⇄ ■ 日本語» · trocar lados.
class _MiddleBar extends StatelessWidget {
  const _MiddleBar({required this.me, required this.guest, required this.onExit, required this.onSwap});

  final Participant me;
  final Participant guest;
  final VoidCallback onExit;
  final VoidCallback onSwap;

  @override
  Widget build(BuildContext context) {
    final mine = Language.of(me.language);
    final theirs = Language.of(guest.language);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: const BoxDecoration(
        color: LgCaraACara.fundo,
        border: Border.symmetric(horizontal: BorderSide(color: LgCaraACara.linha)),
      ),
      child: Row(
        children: [
          LgBotaoIcone(
            icon: LgIcons.fechar,
            tooltip: 'Sair do modo cara-a-cara',
            outlined: true,
            color: LgCaraACara.texto,
            borderColor: LgCaraACara.contorno,
            onPressed: onExit,
          ),
          Expanded(
            child: Semantics(
              label: 'Línguas: ${mine.portuguese} e ${theirs.portuguese.toLowerCase()}',
              excludeSemantics: true,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 10,
                    height: 10,
                    decoration: const BoxDecoration(color: LgCaraACara.destaque, shape: BoxShape.circle),
                  ),
                  const SizedBox(width: 6),
                  Text(mine.tag, style: LgText.rotulo.copyWith(color: LgCaraACara.texto)),
                  const SizedBox(width: 10),
                  Text('⇄', style: LgText.rotulo.copyWith(color: LgCaraACara.desligado)),
                  const SizedBox(width: 10),
                  Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(color: LgCaraACara.outraVoz, borderRadius: BorderRadius.circular(2)),
                  ),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      theirs.native,
                      overflow: TextOverflow.ellipsis,
                      style: LgText.rotulo.copyWith(color: LgCaraACara.texto),
                    ),
                  ),
                ],
              ),
            ),
          ),
          LgBotaoIcone(
            icon: LgIcons.trocar,
            tooltip: 'Trocar os lados das línguas',
            outlined: true,
            color: LgCaraACara.texto,
            borderColor: LgCaraACara.contorno,
            onPressed: onSwap,
          ),
        ],
      ),
    );
  }
}

/// Faixa do meio em modo aviso (fundo claro, para se notar logo).
class _NoticeBar extends StatelessWidget {
  const _NoticeBar({required this.notice, required this.onExit, required this.onAction});

  final _Notice notice;
  final VoidCallback onExit;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    const ink = Color(0xFF111111);
    return Semantics(
      liveRegion: true,
      child: Container(
        color: LgCaraACara.texto,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: Row(
          children: [
            LgBotaoIcone(
              icon: LgIcons.fechar,
              tooltip: 'Sair do modo cara-a-cara',
              outlined: true,
              color: ink,
              onPressed: onExit,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(notice.title, style: LgText.rotulo.copyWith(color: ink)),
                  const SizedBox(height: 2),
                  Text(
                    notice.text,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: LgText.pequeno.copyWith(fontSize: 12, height: 1.35, color: const Color(0xFF444444)),
                  ),
                ],
              ),
            ),
            if (notice.action != null && onAction != null) ...[
              const SizedBox(width: 8),
              Material(
                color: ink,
                shape: const StadiumBorder(),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: onAction,
                  child: Container(
                    height: 48,
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    alignment: Alignment.center,
                    child: Text(notice.action!, style: LgText.pequenoForte.copyWith(color: const Color(0xFFFFFFFF))),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
