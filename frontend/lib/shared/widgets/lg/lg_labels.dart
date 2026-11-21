import 'package:flutter/material.dart';

import '../../../core/theme/lg_colors.dart';
import '../../../core/theme/lg_text.dart';
import 'lg_icon.dart';

/// LgEtiquetaLingua: código da língua numa caixa de cantos 4 («ES», «PT ⇄ ES»).
class LgEtiquetaLingua extends StatelessWidget {
  const LgEtiquetaLingua(this.label, {super.key, this.color, this.semanticLabel});

  final String label;
  final Color? color;

  /// Ex.: «Português e espanhol» para o leitor de ecrã (em vez de "P T seta E S").
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final fg = color ?? context.lg.textoSecundario;
    return Semantics(
      label: semanticLabel,
      excludeSemantics: semanticLabel != null,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 5),
        decoration: BoxDecoration(
          border: Border.all(color: fg, width: 1.5),
          borderRadius: BorderRadius.circular(4),
        ),
        child: Text(label, style: LgText.legenda.copyWith(color: fg, letterSpacing: 0)),
      ),
    );
  }
}

/// Legenda em maiúsculas, coral por omissão («TRADUÇÃO · PT», «RESUMO DO AGENTE»).
class LgLegenda extends StatelessWidget {
  const LgLegenda(this.text, {super.key, this.color, this.icon});

  final String text;
  final Color? color;
  final LgIcons? icon;

  @override
  Widget build(BuildContext context) {
    final fg = color ?? context.lg.destaque;
    final label = Text(text.toUpperCase(), style: LgText.legenda.copyWith(color: fg));
    if (icon == null) return label;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [LgIcon(icon!, size: 14, color: fg), const SizedBox(width: 6), label],
    );
  }
}

/// LgChipEstado: pílula de 28 px. Cheia (coral) para «● A falar», com contorno para
/// «Em espera», «Remota», «14 mensagens»…
class LgChipEstado extends StatelessWidget {
  const LgChipEstado(
    this.label, {
    super.key,
    this.filled = false,
    this.icon,
    this.background,
    this.foreground,
    this.borderColor,
  });

  final String label;
  final bool filled;
  final LgIcons? icon;
  final Color? background;
  final Color? foreground;
  final Color? borderColor;

  @override
  Widget build(BuildContext context) {
    final c = context.lg;
    final bg = background ?? (filled ? c.destaque : Colors.transparent);
    final fg = foreground ?? (filled ? c.sobreDestaque : c.texto);
    return Container(
      height: 28,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(14),
        border: filled && borderColor == null ? null : Border.all(color: borderColor ?? c.borda),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[LgIcon(icon!, size: 14, color: fg), const SizedBox(width: 6)],
          Text(label, style: LgText.pequenoForte.copyWith(color: fg)),
        ],
      ),
    );
  }
}

/// Contador de não lidas (círculo coral com o número).
class LgContador extends StatelessWidget {
  const LgContador(this.count, {super.key});

  final int count;

  @override
  Widget build(BuildContext context) {
    final c = context.lg;
    return Container(
      constraints: const BoxConstraints(minWidth: 22),
      height: 22,
      padding: const EdgeInsets.symmetric(horizontal: 6),
      alignment: Alignment.center,
      decoration: BoxDecoration(color: c.destaque, borderRadius: BorderRadius.circular(11)),
      child: Text(
        count > 99 ? '99+' : '$count',
        style: LgText.pequenoForte.copyWith(fontSize: 12, color: c.sobreDestaque),
      ),
    );
  }
}

/// A marca: ponto coral + «Languify».
class LgMarca extends StatelessWidget {
  const LgMarca({super.key, this.size = 18});

  final double size;

  @override
  Widget build(BuildContext context) {
    final c = context.lg;
    final dot = size >= 22 ? 12.0 : 10.0;
    return Semantics(
      label: 'Languify',
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: dot,
            height: dot,
            decoration: BoxDecoration(color: c.destaque, shape: BoxShape.circle),
          ),
          SizedBox(width: size >= 22 ? 8 : 6),
          Text('Languify', style: LgText.titulo.copyWith(fontSize: size, color: c.texto)),
        ],
      ),
    );
  }
}

/// Título de secção pequeno e cinzento («Recentes», «Hoje», «Tema»).
class LgTituloSecao extends StatelessWidget {
  const LgTituloSecao(this.text, {super.key, this.padding = const EdgeInsets.fromLTRB(20, 8, 20, 4)});

  final String text;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) => Padding(
        padding: padding,
        child: Semantics(
          header: true,
          child: Text(text, style: LgText.pequenoForte.copyWith(color: context.lg.textoSecundario)),
        ),
      );
}
