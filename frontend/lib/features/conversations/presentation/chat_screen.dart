import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/network/api_error.dart';
import '../../../core/services/audio_recorder_service.dart';
import '../../../core/services/connectivity_service.dart';
import '../../../core/services/system_settings.dart';
import '../../../core/theme/lg_colors.dart';
import '../../../core/theme/lg_text.dart';
import '../../../core/utils/formatters.dart';
import '../../../shared/models/language.dart';
import '../../../shared/widgets/lg/lg.dart';
import '../../agent/data/agent_repository.dart';
import '../../agent/presentation/agent_sheet.dart';
import '../application/chat_controller.dart';
import '../application/voice_session.dart';
import '../data/conversation_models.dart';
import 'widgets/voice_panel.dart';

/// Conversa remota (artboards «C-Conversa» e «C-ConversaEscuro» — o escuro é o mesmo ecrã
/// com o tema escuro).
///
/// Mensagens com as duas versões (tocar troca o destaque), «Ouvir» e «Explicar» nas
/// recebidas, «Lida / Entregue / A enviar» nas minhas, compositor de texto e o painel do
/// microfone com os 5 estados.
class ChatScreen extends ConsumerStatefulWidget {
  const ChatScreen({super.key, required this.conversationId, this.openAgent = false});

  final String conversationId;

  /// Abre logo o painel do agente (ex.: vindo de um atalho).
  final bool openAgent;

  @override
  ConsumerState<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends ConsumerState<ChatScreen> {
  final _text = TextEditingController();
  final _focus = FocusNode();
  final _scroll = ScrollController();
  final _recorder = AudioRecorderService();
  late final VoiceSession _voice;
  bool _agentOpened = false;

  ChatController get _controller => ref.read(chatControllerProvider(widget.conversationId).notifier);

  @override
  void initState() {
    super.initState();
    _voice = VoiceSession(
      recorder: _recorder,
      send: (path, onUploaded) => _controller.sendVoice(path, onUploaded: onUploaded),
    );
    _scroll.addListener(_onScroll);
    _text.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _voice.dispose();
    _recorder.dispose();
    _text.dispose();
    _focus.dispose();
    _scroll.dispose();
    super.dispose();
  }

  /// A lista está invertida (a mais recente em baixo): chegar ao "fim" = chegar ao topo.
  void _onScroll() {
    if (_scroll.position.pixels >= _scroll.position.maxScrollExtent - 200) {
      _controller.loadMore();
    }
  }

  Future<void> _sendText() async {
    final text = _text.text;
    if (text.trim().isEmpty) return;
    _text.clear();
    await _controller.sendText(text);
  }

  void _openAgent(ChatState state, {AgentTab tab = AgentTab.explicar, ChatMessage? message}) {
    final conversation = state.conversation;
    if (conversation == null) return;
    showAgentSheet(
      context,
      conversation: conversation,
      messages: state.messages,
      initialTab: tab,
      message: message,
      onSend: (text) => _controller.sendText(text),
    );
  }

  Future<void> _moreOptions(Conversation conversation) async {
    final action = await showLgFolha<String>(
      context,
      builder: (sheetContext) {
        final c = sheetContext.lg;
        Widget option(String value, LgIcons icon, String label, {bool danger = false}) => ListTile(
              minTileHeight: 56,
              leading: LgIcon(icon, color: danger ? c.destaque : c.texto),
              title: Text(label, style: LgText.corpo.copyWith(color: danger ? c.destaque : c.texto)),
              onTap: () => Navigator.of(sheetContext).pop(value),
            );
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Padding(padding: EdgeInsets.symmetric(vertical: 8), child: LgPega()),
              option('details', LgIcons.conversa, 'Detalhes da conversa'),
              if (conversation.isActive) option('end', LgIcons.sair, 'Terminar conversa', danger: true),
              const SizedBox(height: 8),
            ],
          ),
        );
      },
    );
    if (!mounted) return;
    switch (action) {
      case 'details':
        context.push('/conversation/${conversation.id}');
      case 'end':
        try {
          await _controller.end();
        } catch (e) {
          if (mounted) showLgToast(context, ApiError.from(e).message);
        }
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(chatControllerProvider(widget.conversationId));
    final offline = ref.watch(isOfflineProvider);
    final agentEnabled = ref.watch(agentEnabledProvider).valueOrNull ?? false;
    final conversation = state.conversation;

    if (widget.openAgent && !_agentOpened && conversation != null && agentEnabled) {
      _agentOpened = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _openAgent(state);
      });
    }

    final mine = conversation?.me?.language ?? 'pt-PT';
    final theirs = conversation?.other?.language ?? mine;

    Widget body;
    if (state.loading) {
      body = const _ChatSkeleton();
    } else if (state.error != null && conversation == null) {
      final network = ApiError.from(state.error!).isNetwork;
      body = Center(
        child: LgEstado(
          icone: network ? LgEstadoIcone.offline : LgEstadoIcone.erro,
          titulo: network ? 'Sem ligação' : 'Não foi possível abrir a conversa',
          texto: network
              ? 'A conversa abre assim que voltares a estar online.'
              : 'Tenta de novo. Se continuar, volta às conversas.',
          acao: 'Tentar de novo',
          onAcao: _controller.retry,
        ),
      );
    } else if (state.messages.isEmpty && state.pending.isEmpty) {
      body = _EmptyConversation(
        otherName: firstName(conversation?.other?.displayName ?? ''),
        mine: mine,
        theirs: theirs,
      );
    } else {
      body = _MessageList(
        state: state,
        scroll: _scroll,
        agentEnabled: agentEnabled && !offline,
        onSpeak: (m) => _controller.speak(m, original: m.untranslated),
        onExplain: (m) => _openAgent(state, message: m),
        onRetry: _controller.retryPending,
        onDiscard: _controller.discardPending,
      );
    }

    return Scaffold(
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _ChatHeader(
              conversation: conversation,
              typing: state.otherTyping,
              showAgent: agentEnabled && conversation != null,
              onAgent: () => _openAgent(state),
              onMore: conversation == null ? null : () => _moreOptions(conversation),
            ),
            if (offline) const LgBannerSemRede('Sem ligação. As mensagens seguem quando voltares.', fullWidth: true),
            Expanded(child: body),
            if (conversation != null && !conversation.isActive)
              _EndedFooter(onDetails: () => context.push('/conversation/${conversation.id}'))
            else if (conversation != null)
              ListenableBuilder(
                listenable: _voice,
                builder: (context, _) => Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (_voice.permissionDenied && !_voice.isActive) ...[
                        LgAlerta(
                          icon: LgIcons.microfoneDesligado,
                          title: 'Sem acesso ao microfone',
                          text: 'Podes escrever. Para falar, permite o microfone nas definições do telemóvel.',
                          action: 'Abrir definições',
                          onAction: openAppSystemSettings,
                        ),
                        const SizedBox(height: 10),
                      ],
                      if (_voice.isActive)
                        VoicePanel(
                          session: _voice,
                          myLanguage: mine,
                          theirLanguage: theirs,
                          onKeyboard: () {
                            _voice.cancel();
                            _focus.requestFocus();
                          },
                        )
                      else
                        _Composer(
                          controller: _text,
                          focusNode: _focus,
                          language: mine,
                          micDenied: _voice.permissionDenied,
                          onChanged: (value) => _controller.typing(value.isNotEmpty),
                          onSend: _sendText,
                          onMic: () {
                            _focus.unfocus();
                            _voice.start();
                          },
                        ),
                    ],
                  ),
                ),
              ),
            if (conversation == null) const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }
}

class _ChatHeader extends StatelessWidget {
  const _ChatHeader({
    required this.conversation,
    required this.typing,
    required this.showAgent,
    required this.onAgent,
    required this.onMore,
  });

  final Conversation? conversation;
  final bool typing;
  final bool showAgent;
  final VoidCallback onAgent;
  final VoidCallback? onMore;

  @override
  Widget build(BuildContext context) {
    final c = context.lg;
    final other = conversation?.other;
    final online = other?.online ?? false;
    final language = other == null ? null : Language.of(other.language);

    final String status;
    if (conversation != null && !conversation!.isActive) {
      status = 'Conversa terminada';
    } else if (typing) {
      status = 'A escrever…';
    } else if (language != null) {
      status = '${online ? 'Online' : 'Offline'} · fala ${language.inSentence}';
    } else {
      status = '';
    }

    return Container(
      padding: const EdgeInsets.fromLTRB(4, 8, 8, 10),
      decoration: BoxDecoration(border: Border(bottom: BorderSide(color: c.linha))),
      child: Row(
        children: [
          LgBotaoIcone(
            icon: LgIcons.voltar,
            iconSize: 24,
            tooltip: 'Voltar às conversas',
            onPressed: () => Navigator.of(context).maybePop(),
          ),
          const SizedBox(width: 4),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  other?.displayName ?? '',
                  overflow: TextOverflow.ellipsis,
                  style: LgText.titulo.copyWith(color: c.texto),
                ),
                if (status.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Semantics(
                    liveRegion: typing,
                    child: Row(
                      children: [
                        if (online && !typing) ...[
                          Container(
                            width: 8,
                            height: 8,
                            decoration: BoxDecoration(color: c.online, shape: BoxShape.circle),
                          ),
                          const SizedBox(width: 6),
                        ],
                        Flexible(
                          child: Text(
                            status,
                            overflow: TextOverflow.ellipsis,
                            style: LgText.pequeno.copyWith(
                              color: typing ? c.destaque : c.textoSecundario,
                              fontWeight: typing ? FontWeight.w700 : FontWeight.w400,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (showAgent)
            LgBotaoPilula(
              label: 'Agente',
              icon: LgIcons.agente,
              semanticLabel: 'Abrir agente: explicar, sugerir respostas, resumir',
              onPressed: onAgent,
            ),
          LgBotaoIcone(icon: LgIcons.maisOpcoes, tooltip: 'Mais opções', onPressed: onMore),
        ],
      ),
    );
  }
}

/// Item da lista: uma mensagem do servidor ou uma das minhas ainda pendentes.
sealed class _Item {}

class _SentItem extends _Item {
  _SentItem(this.message);
  final ChatMessage message;
}

class _PendingItem extends _Item {
  _PendingItem(this.pending);
  final PendingMessage pending;
}

class _MessageList extends StatelessWidget {
  const _MessageList({
    required this.state,
    required this.scroll,
    required this.agentEnabled,
    required this.onSpeak,
    required this.onExplain,
    required this.onRetry,
    required this.onDiscard,
  });

  final ChatState state;
  final ScrollController scroll;
  final bool agentEnabled;
  final void Function(ChatMessage message) onSpeak;
  final void Function(ChatMessage message) onExplain;
  final void Function(String localId) onRetry;
  final void Function(String localId) onDiscard;

  @override
  Widget build(BuildContext context) {
    final conversation = state.conversation!;
    final items = <_Item>[
      ...state.messages.map(_SentItem.new),
      ...state.pending.map(_PendingItem.new),
    ].reversed.toList();
    final mine = conversation.me?.language ?? 'pt-PT';
    final theirs = conversation.other?.language ?? mine;

    return ListView.separated(
      controller: scroll,
      reverse: true,
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
      itemCount: items.length + (state.loadingMore ? 1 : 0),
      separatorBuilder: (_, __) => const SizedBox(height: 16),
      itemBuilder: (context, index) {
        if (index >= items.length) {
          return const Center(child: Padding(padding: EdgeInsets.all(8), child: LgSpinner()));
        }
        final item = items[index];
        return switch (item) {
          _SentItem(:final message) => _messageWidget(context, conversation, message),
          _PendingItem(:final pending) => LgMensagem(
              key: ValueKey(pending.localId),
              mine: true,
              senderName: 'Tu',
              originalText: pending.text,
              originalLanguage: mine,
              translatedText: '',
              translatedLanguage: theirs,
              untranslated: true,
              failed: pending.failed,
              footer: pending.failed
                  ? _FailedFooter(
                      onRetry: () => onRetry(pending.localId),
                      onDiscard: () => onDiscard(pending.localId),
                    )
                  : _StatusRow(time: formatTime(pending.createdAt), status: _Status.sending),
            ),
        };
      },
    );
  }

  Widget _messageWidget(BuildContext context, Conversation conversation, ChatMessage message) {
    final c = context.lg;
    final isMine = message.senderParticipantId == conversation.myParticipantId;
    final sender = conversation.participants
            .where((p) => p.id == message.senderParticipantId)
            .firstOrNull
            ?.displayName ??
        '';

    Widget footer;
    if (isMine) {
      footer = Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          _StatusRow(
            time: formatTime(message.createdAt),
            status: conversation.isReadByOther(message) ? _Status.read : _Status.delivered,
          ),
          if (message.untranslated) const _UntranslatedNote(),
        ],
      );
    } else {
      // As ações começam 8 px "para fora" para o texto ficar alinhado com a mensagem
      // (a área de toque de 48 px tem folga à esquerda), como no design (margin-left: -8px).
      footer = Transform.translate(
        offset: const Offset(-8, 0),
        child: Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            LgLink(
              label: 'Ouvir',
              icon: LgIcons.ouvir,
              semanticLabel: 'Ouvir mensagem em voz alta',
              onPressed: () => onSpeak(message),
            ),
            if (agentEnabled)
              LgLink(
                label: 'Explicar',
                icon: LgIcons.agente,
                color: c.destaque,
                semanticLabel: 'Pedir ao agente para explicar esta mensagem',
                onPressed: () => onExplain(message),
              ),
            if (message.untranslated) const _UntranslatedNote(),
          ],
        ),
      );
    }

    return LgMensagem(
      key: ValueKey(message.id),
      mine: isMine,
      senderName: firstName(sender),
      time: formatTime(message.createdAt),
      originalText: message.originalText,
      originalLanguage: message.originalLanguage,
      translatedText: message.translatedText,
      translatedLanguage: message.targetLanguage,
      untranslated: message.untranslated,
      footer: footer,
    );
  }
}

enum _Status { read, delivered, sending }

/// «18:03 · ✓✓ Lida» por baixo das minhas mensagens.
class _StatusRow extends StatelessWidget {
  const _StatusRow({required this.time, required this.status});

  final String time;
  final _Status status;

  @override
  Widget build(BuildContext context) {
    final c = context.lg;
    final (LgIcons icon, Color color, String label) = switch (status) {
      _Status.read => (LgIcons.lida, c.destaque, 'Lida'),
      _Status.delivered => (LgIcons.entregue, c.textoSecundario, 'Entregue'),
      _Status.sending => (LgIcons.relogio, c.textoSecundario, 'A enviar'),
    };
    return Semantics(
      label: '$time, $label',
      excludeSemantics: true,
      child: SizedBox(
        height: 30,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(time, style: LgText.pequeno.copyWith(color: c.textoSecundario)),
              const SizedBox(width: 6),
              Text('·', style: LgText.pequeno.copyWith(color: c.textoSecundario)),
              const SizedBox(width: 6),
              LgIcon(icon, size: status == _Status.sending ? 16 : 18, color: color),
              const SizedBox(width: 6),
              Text(label, style: LgText.pequeno.copyWith(color: c.textoSecundario)),
            ],
          ),
        ),
      ),
    );
  }
}

class _FailedFooter extends StatelessWidget {
  const _FailedFooter({required this.onRetry, required this.onDiscard});

  final VoidCallback onRetry;
  final VoidCallback onDiscard;

  @override
  Widget build(BuildContext context) {
    final c = context.lg;
    return Semantics(
      liveRegion: true,
      child: Wrap(
        alignment: WrapAlignment.end,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          LgIcon(LgIcons.aviso, size: 16, color: c.destaque),
          const SizedBox(width: 4),
          Text('Não foi possível enviar.', style: LgText.pequenoForte.copyWith(color: c.destaque)),
          LgLink(label: 'Tentar de novo', onPressed: onRetry, style: LgText.pequenoForte),
          LgLink(label: 'Apagar', onPressed: onDiscard, style: LgText.pequenoForte, color: c.textoSecundario),
        ],
      ),
    );
  }
}

/// O tradutor falhou e a mensagem foi guardada só com o original.
class _UntranslatedNote extends StatelessWidget {
  const _UntranslatedNote();

  @override
  Widget build(BuildContext context) {
    final c = context.lg;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          LgIcon(LgIcons.aviso, size: 16, color: c.destaque),
          const SizedBox(width: 4),
          Text('Não foi possível traduzir.', style: LgText.pequenoForte.copyWith(color: c.destaque)),
        ],
      ),
    );
  }
}

class _Composer extends StatelessWidget {
  const _Composer({
    required this.controller,
    required this.focusNode,
    required this.language,
    required this.micDenied,
    required this.onChanged,
    required this.onSend,
    required this.onMic,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final String language;
  final bool micDenied;
  final ValueChanged<String> onChanged;
  final VoidCallback onSend;
  final VoidCallback onMic;

  @override
  Widget build(BuildContext context) {
    final c = context.lg;
    final name = Language.of(language).inSentence;
    final hasText = controller.text.trim().isNotEmpty;
    return Container(
      padding: const EdgeInsets.only(top: 12),
      decoration: BoxDecoration(border: Border(top: BorderSide(color: c.linha))),
      child: Row(
        children: [
          Expanded(
            child: Container(
              height: 52,
              padding: const EdgeInsets.symmetric(horizontal: 20),
              alignment: Alignment.centerLeft,
              decoration: BoxDecoration(color: c.superficie, borderRadius: BorderRadius.circular(26)),
              child: Semantics(
                label: 'Mensagem em $name',
                textField: true,
                child: TextField(
                  controller: controller,
                  focusNode: focusNode,
                  onChanged: onChanged,
                  onSubmitted: (_) => onSend(),
                  textInputAction: TextInputAction.send,
                  textCapitalization: TextCapitalization.sentences,
                  minLines: 1,
                  maxLines: 4,
                  style: LgText.corpo.copyWith(fontSize: 16, color: c.texto),
                  decoration: InputDecoration(
                    isCollapsed: true,
                    border: InputBorder.none,
                    hintText: 'Escreve ou fala em $name',
                    hintStyle: LgText.corpo.copyWith(fontSize: 16, color: c.textoSecundario),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          if (hasText)
            Semantics(
              button: true,
              label: 'Enviar mensagem',
              excludeSemantics: true,
              child: Material(
                color: c.primario,
                shape: const CircleBorder(),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: onSend,
                  child: SizedBox(
                    width: 56,
                    height: 56,
                    child: Center(child: LgIcon(LgIcons.setaEnviar, color: c.sobrePrimario)),
                  ),
                ),
              ),
            )
          else
            LgMicrofone(
              estado: LgEstadoMic.repouso,
              disabled: micDenied,
              semanticLabel: micDenied ? 'Microfone sem permissão' : 'Começar a falar em $name',
              onPressed: onMic,
            ),
        ],
      ),
    );
  }
}

class _EmptyConversation extends StatelessWidget {
  const _EmptyConversation({required this.otherName, required this.mine, required this.theirs});

  final String otherName;
  final String mine;
  final String theirs;

  @override
  Widget build(BuildContext context) {
    final c = context.lg;
    final myName = Language.of(mine).inSentence;
    final theirName = Language.of(theirs).inSentence;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            LgLegenda(Language.pair(mine, theirs)),
            const SizedBox(height: 10),
            Text(
              otherName.isEmpty ? 'Diz olá.' : 'Diz olá à $otherName.',
              textAlign: TextAlign.center,
              style: LgText.mensagem.copyWith(color: c.texto),
            ),
            const SizedBox(height: 10),
            Text(
              'Fala ou escreve em $myName. Recebe em $theirName — por escrito e em voz alta.',
              textAlign: TextAlign.center,
              style: LgText.corpo.copyWith(color: c.textoSecundario),
            ),
          ],
        ),
      ),
    );
  }
}

class _ChatSkeleton extends StatelessWidget {
  const _ChatSkeleton();

  @override
  Widget build(BuildContext context) {
    final c = context.lg;
    Widget theirs(double a, double b, double cc) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            LgEsqueleto(width: a, height: 12),
            const SizedBox(height: 8),
            LgEsqueleto(width: b, height: 18),
            const SizedBox(height: 8),
            LgEsqueleto(width: cc, height: 14),
          ],
        );
    return LgBrilho(
      semanticLabel: 'A carregar mensagens',
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.end,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            theirs(90, 280, 200),
            const SizedBox(height: 22),
            Align(alignment: Alignment.centerRight, child: LgEsqueleto(width: 240, height: 96, radius: 18, color: c.superficie)),
            const SizedBox(height: 22),
            theirs(70, 230, 170),
            const SizedBox(height: 22),
            Align(alignment: Alignment.centerRight, child: LgEsqueleto(width: 180, height: 80, radius: 18, color: c.superficie)),
          ],
        ),
      ),
    );
  }
}

class _EndedFooter extends StatelessWidget {
  const _EndedFooter({required this.onDetails});

  final VoidCallback onDetails;

  @override
  Widget build(BuildContext context) {
    final c = context.lg;
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 12, 12, 16),
      decoration: BoxDecoration(border: Border(top: BorderSide(color: c.linha))),
      child: Row(
        children: [
          Expanded(
            child: Text(
              'Esta conversa terminou. Podes rever tudo, mas já não dá para enviar mensagens.',
              style: LgText.pequeno.copyWith(color: c.textoSecundario, height: 1.45),
            ),
          ),
          LgLink(label: 'Detalhes', onPressed: onDetails),
        ],
      ),
    );
  }
}
