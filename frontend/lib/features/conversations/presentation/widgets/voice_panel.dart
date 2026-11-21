import 'dart:ui' show FontFeature;

import 'package:flutter/material.dart';

import '../../../../core/theme/lg_colors.dart';
import '../../../../core/theme/lg_text.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../shared/models/language.dart';
import '../../../../shared/widgets/lg/lg.dart';
import '../../application/voice_session.dart';

/// O painel do microfone na conversa remota (artboard «C-Conversa», estados do microfone).
///
/// Por cima: cartão escuro com o estado («A OUVIR · PORTUGUÊS 0:07»), a onda de som, a barra
/// de progresso ou o resultado. Por baixo: Cancelar · microfone grande · Escrever.
class VoicePanel extends StatelessWidget {
  const VoicePanel({
    super.key,
    required this.session,
    required this.myLanguage,
    required this.theirLanguage,
    required this.onKeyboard,
  });

  final VoiceSession session;
  final String myLanguage;
  final String theirLanguage;

  /// «Escrever em vez de falar»: fecha o painel e foca o campo de texto.
  final VoidCallback onKeyboard;

  @override
  Widget build(BuildContext context) {
    final c = context.lg;
    final mine = Language.of(myLanguage);
    final theirs = Language.of(theirLanguage);
    const coral = LgCaraACara.destaque; // o coral claro lê-se bem em cima do painel escuro
    final phase = session.phase;

    final (Color stateColor, String title, String meta) = switch (phase) {
      VoicePhase.recording => (coral, 'A ouvir · ${mine.inSentence}', formatDuration(session.elapsed)),
      VoicePhase.processing => (c.sobrePainelVozSecundario, 'A processar a fala', ''),
      VoicePhase.translating => (coral, 'A traduzir para ${theirs.inSentence}', ''),
      VoicePhase.done => (
          c.sobrePainelVoz,
          'Enviada',
          session.result == null ? '' : formatTime(session.result!.createdAt),
        ),
      VoicePhase.failed => (coral, 'Não foi possível enviar', ''),
      VoicePhase.idle => (c.sobrePainelVoz, '', ''),
    };

    final Widget content = switch (phase) {
      VoicePhase.recording => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            LgOndaSom(levels: session.levels, color: coral),
            const SizedBox(height: 10),
            Text(
              'Fala à vontade. Toca no botão quando acabares.',
              style: LgText.corpo.copyWith(color: c.sobrePainelVozSecundario),
            ),
          ],
        ),
      VoicePhase.processing => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            LgProgressoIndeterminado(color: c.sobrePainelVoz, track: const Color(0xFF333333)),
            const SizedBox(height: 10),
            Text(
              'A transformar a tua voz em texto…',
              style: LgText.corpo.copyWith(color: c.sobrePainelVozSecundario),
            ),
          ],
        ),
      VoicePhase.translating => const LgBrilho(
          semanticLabel: 'A traduzir',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              FractionallySizedBox(widthFactor: 0.9, child: LgEsqueleto(height: 14, radius: 3, color: Color(0xFF3A3A3A))),
              SizedBox(height: 8),
              FractionallySizedBox(widthFactor: 0.58, child: LgEsqueleto(height: 14, radius: 3, color: Color(0xFF3A3A3A))),
            ],
          ),
        ),
      VoicePhase.done => _Result(session: session, panelText: c.sobrePainelVoz, muted: c.sobrePainelVozSecundario),
      VoicePhase.failed => Row(
          children: [
            Expanded(
              child: Text(
                'Verifica a ligação. A gravação ficou guardada.',
                style: LgText.corpo.copyWith(color: c.sobrePainelVozSecundario),
              ),
            ),
            LgLink(label: 'Tentar de novo', color: c.sobrePainelVoz, onPressed: session.retry),
          ],
        ),
      VoicePhase.idle => const SizedBox.shrink(),
    };

    final (LgEstadoMic micState, String micLabel, String micSemantics) = switch (phase) {
      VoicePhase.recording => (LgEstadoMic.aGravar, 'Toque para parar', 'Parar de gravar'),
      VoicePhase.processing => (LgEstadoMic.aProcessar, 'A processar…', 'A processar a fala'),
      VoicePhase.translating => (LgEstadoMic.aTraduzir, 'A traduzir…', 'A traduzir'),
      VoicePhase.done => (LgEstadoMic.pronto, 'Nova mensagem', 'Tradução pronta. Toque para nova mensagem'),
      VoicePhase.failed => (LgEstadoMic.pronto, 'Gravar de novo', 'Gravar uma nova mensagem'),
      VoicePhase.idle => (LgEstadoMic.repouso, 'Toque para falar', 'Começar a falar'),
    };

    final busy = session.isBusy;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Semantics(
          liveRegion: true,
          child: Container(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
            decoration: BoxDecoration(color: c.painelVoz, borderRadius: BorderRadius.circular(20)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(color: stateColor, shape: BoxShape.circle),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        title.toUpperCase(),
                        overflow: TextOverflow.ellipsis,
                        style: LgText.legenda.copyWith(fontSize: 12, color: stateColor, letterSpacing: 0.72),
                      ),
                    ),
                    Text(
                      meta,
                      style: LgText.rotulo.copyWith(
                        color: const Color(0xFFBDBDBD),
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                content,
              ],
            ),
          ),
        ),
        const SizedBox(height: 10),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              LgBotaoIcone(
                icon: LgIcons.fechar,
                tooltip: 'Cancelar',
                outlined: true,
                onPressed: busy ? null : session.cancel,
              ),
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  LgMicrofone(
                    estado: micState,
                    size: 68,
                    semanticLabel: micSemantics,
                    onPressed: busy ? null : session.toggle,
                  ),
                  const SizedBox(height: 6),
                  Text(micLabel, style: LgText.pequenoForte.copyWith(color: c.texto)),
                ],
              ),
              LgBotaoIcone(
                icon: LgIcons.teclado,
                tooltip: 'Escrever em vez de falar',
                outlined: true,
                onPressed: busy ? null : onKeyboard,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Result extends StatelessWidget {
  const _Result({required this.session, required this.panelText, required this.muted});

  final VoiceSession session;
  final Color panelText;
  final Color muted;

  @override
  Widget build(BuildContext context) {
    final message = session.result;
    if (message == null) return const SizedBox.shrink();
    if (message.untranslated) {
      return Text(message.originalText, style: LgText.mensagem.copyWith(color: panelText));
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          message.translatedText,
          locale: Language.localeOf(message.targetLanguage),
          style: LgText.mensagem.copyWith(color: panelText),
        ),
        const SizedBox(height: 6),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: LgEtiquetaLingua(Language.tagOf(message.originalLanguage), color: muted),
            ),
            const SizedBox(width: 8),
            Expanded(child: Text(message.originalText, style: LgText.original.copyWith(color: muted))),
          ],
        ),
      ],
    );
  }
}
