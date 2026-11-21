import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/theme/lg_colors.dart';
import '../../../core/theme/lg_text.dart';
import 'lg_buttons.dart';
import 'lg_icon.dart';

/// O spinner do design: um arco de 3/4 que roda (parado com «reduzir movimento»).
class LgSpinner extends StatefulWidget {
  const LgSpinner({super.key, this.color, this.size = 20});

  final Color? color;
  final double size;

  @override
  State<LgSpinner> createState() => _LgSpinnerState();
}

class _LgSpinnerState extends State<LgSpinner> with SingleTickerProviderStateMixin {
  late final AnimationController _controller =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 900));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (context.reduceMotion) {
      _controller.stop();
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'A carregar',
      child: RotationTransition(
        turns: _controller,
        child: LgIcon(LgIcons.aCarregar, size: widget.size, color: widget.color ?? context.lg.destaque),
      ),
    );
  }
}

/// LgBannerSemRede: faixa preta com o ícone de "sem wi-fi" e uma frase própria de cada ecrã.
class LgBannerSemRede extends StatelessWidget {
  const LgBannerSemRede(this.message, {super.key, this.fullWidth = false});

  final String message;

  /// Na conversa a faixa ocupa a largura toda, sem cantos.
  final bool fullWidth;

  @override
  Widget build(BuildContext context) {
    final c = context.lg;
    return Semantics(
      liveRegion: true,
      child: Container(
        margin: fullWidth ? EdgeInsets.zero : const EdgeInsets.fromLTRB(16, 0, 16, 8),
        padding: EdgeInsets.symmetric(horizontal: fullWidth ? 16 : 14, vertical: 10),
        decoration: BoxDecoration(
          color: c.primario,
          borderRadius: fullWidth ? null : BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            LgIcon(LgIcons.semRede, size: 18, color: c.sobrePrimario),
            const SizedBox(width: 10),
            Expanded(
              child: Text(message, style: LgText.pequenoForte.copyWith(color: c.sobrePrimario)),
            ),
          ],
        ),
      ),
    );
  }
}

/// Faz "respirar" os blocos de esqueleto (opacidade 1 → 0,5 → 1 em 1,4 s).
class LgBrilho extends StatefulWidget {
  const LgBrilho({super.key, required this.child, this.semanticLabel = 'A carregar'});

  final Widget child;
  final String semanticLabel;

  @override
  State<LgBrilho> createState() => _LgBrilhoState();
}

class _LgBrilhoState extends State<LgBrilho> with SingleTickerProviderStateMixin {
  late final AnimationController _controller =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 1400));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (context.reduceMotion) {
      _controller.value = 0;
      _controller.stop();
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: widget.semanticLabel,
      child: ExcludeSemantics(
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, child) => Opacity(
            opacity: 0.75 + 0.25 * math.cos(_controller.value * 2 * math.pi),
            child: child,
          ),
          child: widget.child,
        ),
      ),
    );
  }
}

/// LgEsqueleto: um bloco cinzento com o formato do conteúdo que ainda vai chegar.
class LgEsqueleto extends StatelessWidget {
  const LgEsqueleto({super.key, this.width, required this.height, this.radius = 4, this.circle = false, this.color});

  final double? width;
  final double height;
  final double radius;
  final bool circle;
  final Color? color;

  @override
  Widget build(BuildContext context) => Container(
        width: circle ? height : width,
        height: height,
        decoration: BoxDecoration(
          color: color ?? context.lg.esqueleto,
          borderRadius: circle ? null : BorderRadius.circular(radius),
          shape: circle ? BoxShape.circle : BoxShape.rectangle,
        ),
      );
}

/// Esqueleto de uma lista: avatar + duas linhas (Conversas, Nova conversa, Histórico).
class LgEsqueletoLista extends StatelessWidget {
  const LgEsqueletoLista({
    super.key,
    required this.widths,
    this.avatar = 48,
    this.squareAvatar = false,
    this.gap = 22,
    this.semanticLabel = 'A carregar',
    this.header = false,
  });

  /// Larguras (primeira linha, segunda linha) de cada item.
  final List<(num, num)> widths;
  final double avatar;
  final bool squareAvatar;
  final double gap;
  final String semanticLabel;
  final bool header;

  @override
  Widget build(BuildContext context) {
    return LgBrilho(
      semanticLabel: semanticLabel,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (header) ...[const LgEsqueleto(width: 50, height: 12), SizedBox(height: gap - 4)],
            for (var i = 0; i < widths.length; i++) ...[
              if (i > 0) SizedBox(height: gap),
              Row(
                children: [
                  LgEsqueleto(
                    width: avatar,
                    height: avatar,
                    circle: !squareAvatar,
                    radius: squareAvatar ? 12 : 4,
                  ),
                  const SizedBox(width: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      LgEsqueleto(width: widths[i].$1.toDouble(), height: 14),
                      const SizedBox(height: 8),
                      LgEsqueleto(width: widths[i].$2.toDouble(), height: 12),
                    ],
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Ícone grande do LgEstado.
enum LgEstadoIcone { vazio, erro, offline, mic, local, pesquisa }

/// LgEstado: estados vazios, de erro, sem rede e sem permissão.
///
/// Círculo cinzento de 64 com o ícone, título 18/700, texto 15 cinzento e (opcional) um
/// botão secundário («Tentar de novo»).
class LgEstado extends StatelessWidget {
  const LgEstado({
    super.key,
    required this.icone,
    required this.titulo,
    required this.texto,
    this.acao,
    this.onAcao,
  });

  final LgEstadoIcone icone;
  final String titulo;
  final String texto;
  final String? acao;
  final VoidCallback? onAcao;

  @override
  Widget build(BuildContext context) {
    final c = context.lg;
    final icon = switch (icone) {
      LgEstadoIcone.vazio => LgIcons.conversa,
      LgEstadoIcone.erro => LgIcons.aviso,
      LgEstadoIcone.offline => LgIcons.semRedeGrande,
      LgEstadoIcone.mic => LgIcons.microfoneDesligado,
      LgEstadoIcone.local => LgIcons.semLocal,
      LgEstadoIcone.pesquisa => LgIcons.pesquisa,
    };
    return Semantics(
      liveRegion: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(color: c.superficie, shape: BoxShape.circle),
              alignment: Alignment.center,
              child: LgIcon(icon, size: 26, color: c.texto),
            ),
            const SizedBox(height: 12),
            Text(
              titulo,
              textAlign: TextAlign.center,
              style: LgText.titulo.copyWith(color: c.texto, height: 1.3),
            ),
            const SizedBox(height: 12),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 300),
              child: Text(
                texto,
                textAlign: TextAlign.center,
                style: LgText.corpo.copyWith(color: c.textoSecundario),
              ),
            ),
            if (acao != null && onAcao != null) ...[
              const SizedBox(height: 16),
              LgBotao.secundario(label: acao!, onPressed: onAcao, expand: false, height: 48),
            ],
          ],
        ),
      ),
    );
  }
}

/// Alerta dentro do ecrã: cartão com contorno (preto ou coral), ícone, título, texto e uma
/// ação opcional (ex.: «Sem acesso ao microfone · Abrir definições»).
class LgAlerta extends StatelessWidget {
  const LgAlerta({
    super.key,
    required this.icon,
    required this.title,
    this.text,
    this.action,
    this.onAction,
    this.danger = false,
    this.filled = false,
    this.actionBelow = true,
  });

  final LgIcons icon;
  final String title;
  final String? text;
  final String? action;
  final VoidCallback? onAction;

  /// Contorno coral (erros) em vez de preto.
  final bool danger;

  /// Cartão cheio (branco com sombra) — usado por cima do mapa.
  final bool filled;

  /// Ação por baixo do texto (true) ou à direita (false).
  final bool actionBelow;

  @override
  Widget build(BuildContext context) {
    final c = context.lg;
    final button = action == null
        ? null
        : LgBotao(label: action!, onPressed: onAction, compact: true, expand: false);
    return Semantics(
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
        decoration: BoxDecoration(
          color: filled ? c.fundo : null,
          borderRadius: BorderRadius.circular(16),
          border: filled ? null : Border.all(color: danger ? c.destaque : c.texto, width: 1.5),
          boxShadow: filled
              ? const [BoxShadow(color: Color(0x1F000000), blurRadius: 10, offset: Offset(0, 2))]
              : null,
        ),
        child: Row(
          crossAxisAlignment: actionBelow ? CrossAxisAlignment.start : CrossAxisAlignment.center,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 1),
              child: LgIcon(icon, size: 20, color: danger ? c.destaque : c.texto),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(title, style: LgText.rotulo.copyWith(color: c.texto)),
                  if (text != null) ...[
                    const SizedBox(height: 2),
                    Text(text!, style: LgText.pequeno.copyWith(color: c.textoSecundario, height: 1.45)),
                  ],
                  if (button != null && actionBelow) ...[const SizedBox(height: 4), button],
                ],
              ),
            ),
            if (button != null && !actionBelow) ...[const SizedBox(width: 8), button],
          ],
        ),
      ),
    );
  }
}

/// Mostra uma mensagem curta no fundo do ecrã (o "toast" preto do design), com ação opcional.
void showLgToast(BuildContext context, String message, {String? action, VoidCallback? onAction}) {
  final messenger = ScaffoldMessenger.maybeOf(context);
  if (messenger == null) return;
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Row(
          children: [
            LgIcon(LgIcons.aviso, size: 18, color: context.lg.sobrePrimario),
            const SizedBox(width: 10),
            Expanded(child: Text(message)),
          ],
        ),
        action: action == null ? null : SnackBarAction(label: action, onPressed: onAction ?? () {}),
      ),
    );
}
