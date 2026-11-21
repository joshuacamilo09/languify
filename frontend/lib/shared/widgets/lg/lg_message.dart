import 'package:flutter/material.dart';

import '../../../core/theme/lg_colors.dart';
import '../../../core/theme/lg_text.dart';
import '../../models/language.dart';
import 'lg_labels.dart';

/// LgMensagem: uma mensagem com as duas versões (original e tradução).
///
/// - Recebida: sem fundo, à largura toda, com «Nome · hora» e a TRADUÇÃO em destaque.
/// - Enviada: bolha cinzenta à direita (máx. 300), com «Tu» e o ORIGINAL em destaque.
/// - Tocar na mensagem troca o destaque entre as duas versões (fica memorizado por mensagem
///   enquanto o ecrã está aberto, através da [key]).
///
/// O [footer] fica por baixo: ações («Ouvir», «Explicar») nas recebidas, estado
/// («18:03 · Lida») nas enviadas.
class LgMensagem extends StatefulWidget {
  const LgMensagem({
    super.key,
    required this.mine,
    required this.senderName,
    required this.originalText,
    required this.originalLanguage,
    required this.translatedText,
    required this.translatedLanguage,
    this.time,
    this.footer,
    this.failed = false,
    this.untranslated = false,
  });

  final bool mine;
  final String senderName;
  final String? time;
  final String originalText;
  final String originalLanguage;
  final String translatedText;
  final String translatedLanguage;
  final Widget? footer;

  /// Envio falhado: bolha com contorno coral e sem fundo.
  final bool failed;

  /// Sem tradução (o tradutor falhou): mostra só o original.
  final bool untranslated;

  @override
  State<LgMensagem> createState() => _LgMensagemState();
}

class _LgMensagemState extends State<LgMensagem> {
  bool _flipped = false;

  @override
  Widget build(BuildContext context) {
    final c = context.lg;
    final hasBoth = !widget.untranslated && !widget.failed;
    // Nas minhas, o original fica em destaque; nas dos outros, a tradução.
    final showOriginal = !hasBoth || (widget.mine ? !_flipped : _flipped);

    final primaryText = showOriginal ? widget.originalText : widget.translatedText;
    final primaryLang = showOriginal ? widget.originalLanguage : widget.translatedLanguage;
    final secondaryText = showOriginal ? widget.translatedText : widget.originalText;
    final secondaryLang = showOriginal ? widget.translatedLanguage : widget.originalLanguage;
    final kind = showOriginal ? 'Original' : 'Tradução';

    final body = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Text(
              widget.mine ? 'Tu' : widget.senderName,
              style: LgText.pequenoForte.copyWith(color: c.texto),
            ),
            if (!widget.mine && widget.time != null) ...[
              const SizedBox(width: 8),
              Text(widget.time!, style: LgText.pequeno.copyWith(color: c.textoSecundario)),
            ],
            const Spacer(),
            const SizedBox(width: 8),
            LgLegenda('$kind · ${Language.tagOf(primaryLang)}'),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          primaryText,
          locale: Language.localeOf(primaryLang),
          style: LgText.mensagem.copyWith(color: c.texto),
        ),
        if (hasBoth) ...[
          const SizedBox(height: 6),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: LgEtiquetaLingua(Language.tagOf(secondaryLang)),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  secondaryText,
                  locale: Language.localeOf(secondaryLang),
                  style: LgText.original.copyWith(color: c.textoSecundario),
                ),
              ),
            ],
          ),
        ],
      ],
    );

    final who = widget.mine ? 'A tua mensagem' : 'Mensagem de ${widget.senderName}';
    final semantics = hasBoth ? '$who. $kind em destaque. Toque para trocar.' : who;

    final bubble = Semantics(
      button: hasBoth,
      hint: hasBoth ? 'Troca entre original e tradução' : null,
      label: semantics,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: hasBoth ? () => setState(() => _flipped = !_flipped) : null,
        child: widget.mine
            ? Container(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
                decoration: BoxDecoration(
                  color: widget.failed ? Colors.transparent : c.superficie,
                  borderRadius: BorderRadius.circular(18),
                  border: widget.failed ? Border.all(color: c.destaque, width: 1.5) : null,
                ),
                child: body,
              )
            : body,
      ),
    );

    return Align(
      alignment: widget.mine ? Alignment.centerRight : Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: widget.mine ? 300 : double.infinity),
        child: Column(
          crossAxisAlignment: widget.mine ? CrossAxisAlignment.end : CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            bubble,
            if (widget.footer != null) ...[const SizedBox(height: 2), widget.footer!],
          ],
        ),
      ),
    );
  }
}
