import 'package:flutter/material.dart';

import '../../../core/theme/lg_colors.dart';
import 'lg_feedback.dart';
import 'lg_icon.dart';

/// Os 5 estados do microfone. Cada um tem ícone + rótulo próprios (nunca só cor).
enum LgEstadoMic {
  /// Coral, ícone de microfone — «Toque para falar».
  repouso,

  /// Preto com anel a pulsar, ícone de parar — «Toque para parar».
  aGravar,

  /// Cinzento, spinner — «A processar…».
  aProcessar,

  /// Coral, spinner — «A traduzir…».
  aTraduzir,

  /// Preto, microfone — «Nova mensagem».
  pronto,
}

/// LgMicrofone: o botão redondo da voz (56 no compositor, 68 no painel, 64 no cara-a-cara).
class LgMicrofone extends StatefulWidget {
  const LgMicrofone({
    super.key,
    required this.estado,
    required this.onPressed,
    required this.semanticLabel,
    this.size = 56,
    this.background,
    this.foreground,
    this.pulseColor,
    this.disabled = false,
  });

  final LgEstadoMic estado;
  final VoidCallback? onPressed;
  final String semanticLabel;
  final double size;

  /// Para o cara-a-cara (cores fixas do modo escuro).
  final Color? background;
  final Color? foreground;
  final Color? pulseColor;

  /// Sem permissão / sem rede: contorno tracejado e ícone riscado.
  final bool disabled;

  @override
  State<LgMicrofone> createState() => _LgMicrofoneState();
}

class _LgMicrofoneState extends State<LgMicrofone> with SingleTickerProviderStateMixin {
  late final AnimationController _pulse =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 1400));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncPulse();
  }

  @override
  void didUpdateWidget(LgMicrofone oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncPulse();
  }

  void _syncPulse() {
    final shouldPulse = widget.estado == LgEstadoMic.aGravar && !context.reduceMotion;
    if (shouldPulse && !_pulse.isAnimating) {
      _pulse.repeat();
    } else if (!shouldPulse && _pulse.isAnimating) {
      _pulse.stop();
      _pulse.value = 0;
    }
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.lg;
    final (Color bg, Color fg) = widget.disabled
        ? (Colors.transparent, c.textoSecundario)
        : switch (widget.estado) {
            LgEstadoMic.repouso => (c.destaque, c.sobreDestaque),
            LgEstadoMic.aGravar => (c.primario, c.sobrePrimario),
            LgEstadoMic.aProcessar => (c.textoSecundario, c.fundo),
            LgEstadoMic.aTraduzir => (c.destaque, c.sobreDestaque),
            LgEstadoMic.pronto => (c.primario, c.sobrePrimario),
          };
    final background = widget.disabled ? bg : (widget.background ?? bg);
    final foreground = widget.disabled ? fg : (widget.foreground ?? fg);
    final pulseColor = widget.pulseColor ?? c.destaque;
    final iconSize = widget.size >= 64 ? 25.0 : 22.0;

    final icon = widget.disabled
        ? LgIcon(LgIcons.microfoneDesligado, size: iconSize, color: foreground)
        : switch (widget.estado) {
            LgEstadoMic.aGravar => LgIcon(LgIcons.parar, size: 22, color: foreground),
            LgEstadoMic.aProcessar || LgEstadoMic.aTraduzir => LgSpinner(color: foreground, size: 24),
            _ => LgIcon(LgIcons.microfone, size: iconSize, color: foreground),
          };

    return Semantics(
      button: true,
      enabled: !widget.disabled && widget.onPressed != null,
      label: widget.semanticLabel,
      excludeSemantics: true,
      child: AnimatedBuilder(
        animation: _pulse,
        builder: (context, child) {
          // O "anel" que cresce e desaparece enquanto grava (box-shadow 0 → 18 px no design).
          final t = _pulse.value;
          return Container(
            width: widget.size,
            height: widget.size,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              boxShadow: widget.estado == LgEstadoMic.aGravar && !widget.disabled
                  ? [
                      BoxShadow(
                        color: pulseColor.withValues(alpha: 0.55 * (1 - t)),
                        spreadRadius: 18 * t,
                      ),
                    ]
                  : null,
            ),
            child: child,
          );
        },
        child: Material(
          color: background,
          shape: CircleBorder(
            side: widget.disabled
                ? BorderSide(color: c.desligado, width: 1.5)
                : BorderSide.none,
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: widget.disabled ? null : widget.onPressed,
            child: Center(child: icon),
          ),
        ),
      ),
    );
  }
}

/// LgOndaSom: barras finas que acompanham o volume da voz.
///
/// [levels] são valores 0–1 (os mais recentes à direita). Sem níveis reais (ou com
/// «reduzir movimento») desenha um padrão fixo, como no design.
class LgOndaSom extends StatelessWidget {
  const LgOndaSom({
    super.key,
    required this.levels,
    this.color,
    this.bars = 34,
    this.maxHeight = 32,
  });

  final List<double> levels;
  final Color? color;
  final int bars;
  final double maxHeight;

  static const _pattern = [
    8, 16, 24, 12, 28, 20, 10, 26, 30, 18, 14, 28, 22, 10, 16, 30, 24,
    12, 20, 28, 14, 8, 22, 30, 18, 10, 26, 16, 12, 24, 18, 8, 14, 10,
  ];

  @override
  Widget build(BuildContext context) {
    final fg = color ?? context.lg.destaque;
    final values = List<double>.generate(bars, (i) {
      if (levels.isEmpty) return _pattern[i % _pattern.length] / 30;
      final index = levels.length - bars + i;
      return index < 0 ? 0.08 : levels[index].clamp(0.08, 1.0);
    });
    return ExcludeSemantics(
      child: SizedBox(
        height: maxHeight,
        child: Row(
          children: [
            for (final v in values) ...[
              AnimatedContainer(
                duration: context.reduceMotion ? Duration.zero : const Duration(milliseconds: 90),
                width: 3,
                height: (maxHeight * v).clamp(3.0, maxHeight),
                decoration: BoxDecoration(color: fg, borderRadius: BorderRadius.circular(2)),
              ),
              const SizedBox(width: 3),
            ],
          ],
        ),
      ),
    );
  }
}

/// Barra de progresso indeterminada fininha (painel de voz, «A processar a fala»).
class LgProgressoIndeterminado extends StatelessWidget {
  const LgProgressoIndeterminado({super.key, this.color, this.track});

  final Color? color;
  final Color? track;

  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: BorderRadius.circular(2),
        child: LinearProgressIndicator(
          minHeight: 4,
          color: color ?? const Color(0xFFFFFFFF),
          backgroundColor: track ?? const Color(0xFF333333),
          value: context.reduceMotion ? 0.4 : null,
        ),
      );
}
