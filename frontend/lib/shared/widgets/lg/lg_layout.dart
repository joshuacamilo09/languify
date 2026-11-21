import 'package:flutter/material.dart';

import '../../../core/theme/lg_colors.dart';
import '../../../core/theme/lg_text.dart';
import '../../../core/utils/formatters.dart';
import 'lg_buttons.dart';
import 'lg_icon.dart';
import 'lg_labels.dart';

/// Cabeçalho com «voltar» (60 px): seta + título 18/700 + ações opcionais à direita.
class LgCabecalho extends StatelessWidget {
  const LgCabecalho({
    super.key,
    this.title,
    this.onBack,
    this.backLabel = 'Voltar',
    this.actions = const [],
    this.showBack = true,
  });

  final String? title;
  final VoidCallback? onBack;
  final String backLabel;
  final List<Widget> actions;
  final bool showBack;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 60,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(4, 4, 8, 0),
        child: Row(
          children: [
            if (showBack)
              LgBotaoIcone(
                icon: LgIcons.voltar,
                iconSize: 24,
                tooltip: backLabel,
                onPressed: onBack ?? () => Navigator.of(context).maybePop(),
              ),
            if (title != null) ...[
              const SizedBox(width: 4),
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text(
                    title!,
                    style: LgText.titulo.copyWith(color: context.lg.texto),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
            ] else
              const Spacer(),
            ...actions,
          ],
        ),
      ),
    );
  }
}

/// Título grande dos separadores principais («Conversas», «Histórico», «Perfil»).
class LgTituloEcra extends StatelessWidget {
  const LgTituloEcra(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
        child: Semantics(
          header: true,
          child: Text(text, style: LgText.display.copyWith(color: context.lg.texto)),
        ),
      );
}

/// Um separador da LgNav.
class LgNavItem {
  const LgNavItem(this.icon, this.label);

  final LgIcons icon;
  final String label;
}

/// LgNav: barra inferior de 4 separadores (80 px). O ativo tem a "pílula" cinzenta de 56×30
/// atrás do ícone e o rótulo a negrito.
class LgNav extends StatelessWidget {
  const LgNav({super.key, required this.currentIndex, required this.onTap});

  static const items = [
    LgNavItem(LgIcons.conversa, 'Conversas'),
    LgNavItem(LgIcons.local, 'Mapa'),
    LgNavItem(LgIcons.relogio, 'Histórico'),
    LgNavItem(LgIcons.perfil, 'Perfil'),
  ];

  final int currentIndex;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.lg;
    return Semantics(
      container: true,
      label: 'Navegação principal',
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: c.fundo,
          border: Border(top: BorderSide(color: c.linha)),
        ),
        child: SafeArea(
          top: false,
          child: SizedBox(
            height: 74,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(8, 6, 8, 8),
              child: Row(
                children: [
                  for (var i = 0; i < items.length; i++)
                    Expanded(
                      child: Semantics(
                        selected: i == currentIndex,
                        button: true,
                        label: items[i].label,
                        excludeSemantics: true,
                        child: InkResponse(
                          onTap: () => onTap(i),
                          radius: 40,
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              AnimatedContainer(
                                duration: context.reduceMotion
                                    ? Duration.zero
                                    : const Duration(milliseconds: 180),
                                width: 56,
                                height: 30,
                                decoration: BoxDecoration(
                                  color: i == currentIndex ? c.superficie : Colors.transparent,
                                  borderRadius: BorderRadius.circular(15),
                                ),
                                alignment: Alignment.center,
                                child: LgIcon(
                                  items[i].icon,
                                  color: i == currentIndex ? c.texto : c.textoSecundario,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                items[i].label,
                                style: LgText.pequeno.copyWith(
                                  fontSize: 12,
                                  color: i == currentIndex ? c.texto : c.textoSecundario,
                                  fontWeight: i == currentIndex ? FontWeight.w700 : FontWeight.w400,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Avatar com as iniciais e (opcional) o ponto verde de "online".
class LgAvatar extends StatelessWidget {
  const LgAvatar({super.key, required this.name, this.size = 48, this.online = false});

  final String name;
  final double size;
  final bool online;

  @override
  Widget build(BuildContext context) {
    final c = context.lg;
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            width: size,
            height: size,
            alignment: Alignment.center,
            decoration: BoxDecoration(color: c.superficie, shape: BoxShape.circle),
            child: Text(
              initials(name),
              style: LgText.item.copyWith(fontSize: size >= 56 ? 18 : (size >= 48 ? 15 : 14), color: c.texto),
            ),
          ),
          if (online)
            Positioned(
              right: 0,
              bottom: 0,
              child: Container(
                width: 12,
                height: 12,
                decoration: BoxDecoration(
                  color: c.online,
                  shape: BoxShape.circle,
                  border: Border.all(color: c.fundo, width: 2),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Quadrado de 40 com o ícone do tipo de conversa (balão = remota, telemóvel = cara-a-cara).
class LgIconeTipo extends StatelessWidget {
  const LgIconeTipo({super.key, required this.faceToFace});

  final bool faceToFace;

  @override
  Widget build(BuildContext context) {
    final c = context.lg;
    return Container(
      width: 40,
      height: 40,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: c.superficie, borderRadius: BorderRadius.circular(12)),
      child: LgIcon(faceToFace ? LgIcons.caraACara : LgIcons.conversa, size: 20, color: c.texto),
    );
  }
}

/// LgItemConversa: avatar, nome, hora, etiqueta «PT ⇄ ES», última mensagem e não lidas.
class LgItemConversa extends StatelessWidget {
  const LgItemConversa({
    super.key,
    required this.name,
    required this.pair,
    required this.pairSemantics,
    required this.lastMessage,
    required this.time,
    required this.onTap,
    this.unread = 0,
    this.online = false,
  });

  final String name;
  final String pair;
  final String pairSemantics;
  final String lastMessage;
  final String time;
  final VoidCallback onTap;
  final int unread;
  final bool online;

  @override
  Widget build(BuildContext context) {
    final c = context.lg;
    final hasUnread = unread > 0;
    final label = [
      name,
      online ? 'online' : 'offline',
      if (hasUnread) '$unread não lidas',
      '$pairSemantics. Última mensagem: $lastMessage, $time',
    ].join(', ');
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 72),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              child: Row(
                children: [
                  LgAvatar(name: name, online: online),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.baseline,
                          textBaseline: TextBaseline.alphabetic,
                          children: [
                            Expanded(
                              child: Text(
                                name,
                                style: LgText.item.copyWith(color: c.texto),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              time,
                              style: LgText.pequeno.copyWith(
                                color: hasUnread ? c.destaque : c.textoSecundario,
                                fontWeight: hasUnread ? FontWeight.w700 : FontWeight.w400,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            LgEtiquetaLingua(pair),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                lastMessage,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: LgText.rotulo.copyWith(
                                  color: hasUnread ? c.texto : c.textoSecundario,
                                  fontWeight: hasUnread ? FontWeight.w700 : FontWeight.w400,
                                ),
                              ),
                            ),
                            if (hasUnread) ...[const SizedBox(width: 8), LgContador(unread)],
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Item do Histórico e do cartão do Mapa: ícone do tipo, título, quando e um resumo
/// («PT ⇄ ES · Madrid, Espanha · 14 mensagens»).
class LgItemHistorico extends StatelessWidget {
  const LgItemHistorico({
    super.key,
    required this.faceToFace,
    required this.title,
    required this.subtitle,
    required this.when,
    required this.semanticLabel,
    required this.onTap,
    this.dense = false,
  });

  final bool faceToFace;
  final String title;
  final String subtitle;
  final String when;
  final String semanticLabel;
  final VoidCallback onTap;

  /// No cartão do mapa as linhas têm 60 em vez de 64.
  final bool dense;

  @override
  Widget build(BuildContext context) {
    final c = context.lg;
    return Semantics(
      button: true,
      label: semanticLabel,
      excludeSemantics: true,
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(14),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: dense ? 60 : 64),
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: dense ? 4 : 12, vertical: 6),
              child: Row(
                children: [
                  LgIconeTipo(faceToFace: faceToFace),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.baseline,
                          textBaseline: TextBaseline.alphabetic,
                          children: [
                            Expanded(
                              child: Text(
                                title,
                                overflow: TextOverflow.ellipsis,
                                style: LgText.corpo.copyWith(fontWeight: FontWeight.w700, color: c.texto),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(when, style: LgText.pequeno.copyWith(color: c.textoSecundario)),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          subtitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: LgText.pequeno.copyWith(color: c.textoSecundario),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Linha de navegação do Perfil («Língua nativa · Português ›», «Privacidade e dados ›»).
class LgLinha extends StatelessWidget {
  const LgLinha({
    super.key,
    required this.label,
    required this.onTap,
    this.value,
    this.icon,
    this.chevron = true,
    this.bold = false,
    this.topBorder = true,
  });

  final String label;
  final VoidCallback onTap;
  final String? value;
  final LgIcons? icon;
  final bool chevron;
  final bool bold;
  final bool topBorder;

  @override
  Widget build(BuildContext context) {
    final c = context.lg;
    return Semantics(
      button: true,
      label: value == null ? label : '$label: $value',
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 52),
          padding: const EdgeInsets.symmetric(horizontal: 4),
          decoration: BoxDecoration(
            border: topBorder ? Border(top: BorderSide(color: c.linha)) : null,
          ),
          child: Row(
            children: [
              if (icon != null) ...[LgIcon(icon!, size: 20, color: c.texto), const SizedBox(width: 12)],
              Expanded(
                child: Text(
                  label,
                  style: LgText.corpo.copyWith(
                    color: c.texto,
                    fontWeight: bold ? FontWeight.w700 : FontWeight.w400,
                  ),
                ),
              ),
              if (value != null) ...[
                Text(value!, style: LgText.corpo.copyWith(color: c.texto, fontWeight: FontWeight.w700)),
                const SizedBox(width: 8),
              ],
              if (chevron) LgIcon(LgIcons.avancar, size: 18, color: c.textoSecundario),
            ],
          ),
        ),
      ),
    );
  }
}

/// "Pega" de 36×4 no topo das folhas.
class LgPega extends StatelessWidget {
  const LgPega({super.key});

  @override
  Widget build(BuildContext context) => Center(
        child: Container(
          width: 36,
          height: 4,
          decoration: BoxDecoration(color: context.lg.borda, borderRadius: BorderRadius.circular(2)),
        ),
      );
}

/// Abre uma folha (bottom sheet) com os cantos de 20, a pega e o véu escuro do design.
Future<T?> showLgFolha<T>(
  BuildContext context, {
  required WidgetBuilder builder,
  bool fullHeight = false,
}) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: context.lg.fundo,
    barrierColor: context.lg.velatura,
    constraints: fullHeight ? null : const BoxConstraints(maxWidth: 640),
    builder: (sheetContext) => Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(sheetContext).bottom),
      child: builder(sheetContext),
    ),
  );
}
