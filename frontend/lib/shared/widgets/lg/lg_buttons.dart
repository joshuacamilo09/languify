import 'package:flutter/material.dart';

import '../../../core/theme/lg_colors.dart';
import '../../../core/theme/lg_text.dart';
import 'lg_feedback.dart';
import 'lg_icon.dart';

/// Variantes do LgBotao.
enum LgBotaoTipo {
  /// Preto cheio (a ação principal do ecrã).
  primario,

  /// Contorno preto (Cancelar, Ver no mapa…).
  secundario,

  /// Só texto sublinhado (Saltar, Esqueci-me da palavra-passe).
  texto,

  /// Contorno coral (Apagar conta).
  perigo,

  /// Coral cheio (confirmação final de uma ação destrutiva).
  perigoCheio,
}

/// LgBotao · primário / secundário / texto.
///
/// Altura 52 (48 nos sítios compactos), cantos totalmente redondos, texto 16/700.
/// Com [loading] mostra o spinner do design e o [loadingLabel] ("A entrar…").
class LgBotao extends StatelessWidget {
  const LgBotao({
    super.key,
    required this.label,
    required this.onPressed,
    this.tipo = LgBotaoTipo.primario,
    this.icon,
    this.loading = false,
    this.loadingLabel,
    this.expand = true,
    this.height = 52,
    this.compact = false,
  });

  const LgBotao.secundario({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.loading = false,
    this.loadingLabel,
    this.expand = true,
    this.height = 52,
    this.compact = false,
  }) : tipo = LgBotaoTipo.secundario;

  const LgBotao.texto({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.expand = false,
    this.compact = false,
  })  : tipo = LgBotaoTipo.texto,
        loading = false,
        loadingLabel = null,
        height = 48;

  final String label;
  final VoidCallback? onPressed;
  final LgBotaoTipo tipo;
  final Widget? icon;
  final bool loading;
  final String? loadingLabel;
  final bool expand;
  final double height;

  /// Versão pequena (40 px, texto 13–14) usada dentro de cartões e alertas.
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final c = context.lg;
    final enabled = onPressed != null && !loading;

    final (Color bg, Color fg, BorderSide? side) = switch (tipo) {
      LgBotaoTipo.primario => (c.primario, c.sobrePrimario, null),
      LgBotaoTipo.secundario => (c.fundo, c.texto, BorderSide(color: c.texto, width: 1.5)),
      LgBotaoTipo.texto => (Colors.transparent, c.texto, null),
      LgBotaoTipo.perigo => (c.fundo, c.destaque, BorderSide(color: c.destaque, width: 1.5)),
      LgBotaoTipo.perigoCheio => (c.destaque, c.sobreDestaque, null),
    };

    final textStyle = (compact ? LgText.pequenoForte : LgText.botao).copyWith(
      color: fg,
      decoration: tipo == LgBotaoTipo.texto ? TextDecoration.underline : null,
      decorationColor: fg,
      decorationThickness: 1.5,
    );

    final content = Row(
      mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (loading) ...[
          LgSpinner(color: fg, size: 20),
          const SizedBox(width: 10),
        ] else if (icon != null) ...[
          IconTheme.merge(data: IconThemeData(color: fg), child: icon!),
          const SizedBox(width: 8),
        ],
        Flexible(
          child: Text(
            loading ? (loadingLabel ?? label) : label,
            style: textStyle,
            textAlign: TextAlign.center,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );

    final h = compact ? 40.0 : height;
    return Semantics(
      button: true,
      enabled: enabled,
      child: Opacity(
        // O design "desliga" botões com 45% de opacidade (ex.: sem rede).
        opacity: onPressed == null && !loading ? 0.45 : 1,
        child: Material(
          color: bg,
          shape: StadiumBorder(side: side ?? BorderSide.none),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: enabled ? onPressed : null,
            child: ConstrainedBox(
              // Mesmo que o desenho seja mais pequeno, a área de toque tem pelo menos 48.
              constraints: BoxConstraints(minHeight: h < 48 ? 48 : h, minWidth: 48),
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: compact ? 14 : 20),
                child: DefaultTextStyle.merge(
                  style: TextStyle(color: fg),
                  child: Center(widthFactor: expand ? null : 1, child: content),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// LgBotaoIcone: círculo de 48 com contorno (ou sem), para Voltar, Fechar, Trocar…
class LgBotaoIcone extends StatelessWidget {
  const LgBotaoIcone({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.outlined = false,
    this.color,
    this.borderColor,
    this.background,
    this.size = 48,
    this.iconSize = 22,
  });

  final LgIcons icon;
  final String tooltip;
  final VoidCallback? onPressed;
  final bool outlined;
  final Color? color;
  final Color? borderColor;
  final Color? background;
  final double size;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    final c = context.lg;
    final fg = color ?? c.texto;
    return Tooltip(
      message: tooltip,
      excludeFromSemantics: true,
      child: Semantics(
        button: true,
        label: tooltip,
        child: Material(
          color: background ?? Colors.transparent,
          shape: CircleBorder(
            side: outlined ? BorderSide(color: borderColor ?? fg, width: 1.5) : BorderSide.none,
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onPressed,
            child: SizedBox(
              width: size,
              height: size,
              child: Center(child: LgIcon(icon, size: iconSize, color: fg)),
            ),
          ),
        ),
      ),
    );
  }
}

/// Botão "pílula" pequeno com ícone + texto (ex.: «Agente» no cabeçalho da conversa,
/// «Conversar» nos resultados de pesquisa). 40 de altura desenhada, 48 de toque.
class LgBotaoPilula extends StatelessWidget {
  const LgBotaoPilula({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.semanticLabel,
    this.height = 40,
    this.filled = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final LgIcons? icon;
  final String? semanticLabel;
  final double height;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    final c = context.lg;
    final fg = filled ? c.sobrePrimario : c.texto;
    return Semantics(
      button: true,
      label: semanticLabel ?? label,
      excludeSemantics: semanticLabel != null,
      child: SizedBox(
        height: 48,
        child: Center(
          child: Material(
            color: filled ? c.primario : c.fundo,
            shape: StadiumBorder(
              side: filled ? BorderSide.none : BorderSide(color: c.texto, width: 1.5),
            ),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: onPressed,
              child: SizedBox(
                height: height,
                child: Padding(
                  padding: EdgeInsets.fromLTRB(icon == null ? 14 : 10, 0, 14, 0),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (icon != null) ...[
                        LgIcon(icon!, size: 20, color: fg),
                        const SizedBox(width: 6),
                      ],
                      Text(label, style: LgText.rotulo.copyWith(color: fg)),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Link de texto sublinhado com ícone opcional (ex.: «Ouvir», «Explicar»). 48 de toque.
class LgLink extends StatelessWidget {
  const LgLink({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.color,
    this.semanticLabel,
    this.style,
  });

  final String label;
  final VoidCallback? onPressed;
  final LgIcons? icon;
  final Color? color;
  final String? semanticLabel;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    final fg = color ?? context.lg.texto;
    return Semantics(
      button: true,
      label: semanticLabel,
      excludeSemantics: semanticLabel != null,
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(12),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (icon != null) ...[
                  LgIcon(icon!, size: 20, color: fg),
                  const SizedBox(width: 6),
                ],
                Text(
                  label,
                  style: (style ?? LgText.rotulo).copyWith(
                    color: fg,
                    decoration: TextDecoration.underline,
                    decorationColor: fg,
                    decorationThickness: 1.5,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
