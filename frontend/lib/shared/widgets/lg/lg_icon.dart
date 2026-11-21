import 'package:flutter/widgets.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// Os ícones do design, copiados tal e qual dos artboards (traço de 2 px, grelha 24×24,
/// pontas redondas). Desenhá-los com SVG garante que a app fica igual ao design, sem
/// depender de um pacote de ícones com desenhos ligeiramente diferentes.
///
/// Cada ícone é só o "miolo" do SVG; o [LgIcon] junta o cabeçalho com a cor e a espessura.
enum LgIcons {
  voltar('<path d="M15 18l-6-6 6-6"/>'),
  avancar('<path d="M9 6l6 6-6 6"/>'),
  fechar('<path d="M6 6l12 12M18 6L6 18"/>'),
  setaEnviar('<path d="M5 12h14M13 6l6 6-6 6"/>'),
  baixo('<path d="M6 9l6 6 6-6"/>'),
  mais('<path d="M12 5v14M5 12h14"/>', stroke: 2.2),
  maisOpcoes(
    '<circle cx="12" cy="5" r="1.8"/><circle cx="12" cy="12" r="1.8"/><circle cx="12" cy="19" r="1.8"/>',
    filled: true,
  ),
  agente('<path d="M9 18h6M10 21h4M12 3a6 6 0 0 0-3.6 10.8c.7.5 1.1 1.3 1.1 2.2h5c0-.9.4-1.7 1.1-2.2A6 6 0 0 0 12 3z"/>'),
  copiar('<rect x="9" y="9" width="11" height="11" rx="2"/><path d="M5 15V5a2 2 0 0 1 2-2h10"/>'),
  aCarregar('<path d="M12 3a9 9 0 1 0 9 9"/>', stroke: 2.4),
  parar('<rect x="6" y="6" width="12" height="12" rx="2.5"/>', filled: true),
  microfone('<rect x="9" y="3" width="6" height="11" rx="3"/><path d="M5 11a7 7 0 0 0 14 0M12 18v3"/>'),
  microfoneDesligado(
    '<path d="M3 3l18 18"/><path d="M9 9v2a3 3 0 0 0 5.1 2.1M15 9.3V6a3 3 0 0 0-5.7-1.3M19 11a7 7 0 0 1-1.2 3.9M5 11a7 7 0 0 0 10.6 6M12 18v3"/>',
  ),
  trocar('<path d="M8 4v16l-3-3M16 20V4l3 3"/>'),
  semRede(
    '<path d="M2 2l20 20"/><path d="M8.5 16.4a5 5 0 0 1 7 0M5 12.9a10 10 0 0 1 5.2-2.8M19 12.9a10 10 0 0 0-2.4-1.7M12 20h.01"/>',
  ),
  semRedeGrande(
    '<path d="M2 2l20 20"/><path d="M8.5 16.4a5 5 0 0 1 7 0M5 12.9a10 10 0 0 1 5.2-2.8M19 12.9a10 10 0 0 0-2.4-1.7M2 8.8a15 15 0 0 1 4.2-2.6M22 8.8A15 15 0 0 0 11 5.1M12 20h.01"/>',
  ),
  ouvir('<path d="M11 5L6 9H3v6h3l5 4z"/><path d="M15.5 8.5a5 5 0 0 1 0 7M18.5 5.5a9 9 0 0 1 0 13"/>'),
  lida('<path d="M2 12l5 5L17 7M12 16l1 1L23 7"/>', stroke: 2.2),
  entregue('<path d="M5 12l5 5L20 7"/>', stroke: 2.2),
  relogio('<circle cx="12" cy="12" r="9"/><path d="M12 7v5l3 2"/>'),
  aviso('<path d="M12 3l10 18H2z"/><path d="M12 10v4M12 17.5h.01"/>'),
  teclado('<rect x="2" y="6" width="20" height="12" rx="2"/><path d="M6 10h.01M10 10h.01M14 10h.01M18 10h.01M7 14h10"/>'),
  caraACara('<rect x="6" y="2" width="12" height="20" rx="2"/><path d="M6 12h12"/>'),
  conversa('<path d="M21 12a8 8 0 0 1-11.6 7.1L4 20l1-4.6A8 8 0 1 1 21 12z"/>'),
  pesquisa('<circle cx="11" cy="11" r="7"/><path d="M20 20l-3.5-3.5"/>'),
  local('<path d="M12 21s7-6.2 7-12a7 7 0 0 0-14 0c0 5.8 7 12 7 12z"/><circle cx="12" cy="9" r="2.5"/>'),
  semLocal(
    '<path d="M3 3l18 18"/><path d="M9.6 4.4A7 7 0 0 1 19 9c0 1.8-.7 3.6-1.6 5.2M14.8 18.3C13.4 19.9 12 21 12 21s-7-6.2-7-12c0-.5 0-1 .1-1.4"/>',
  ),
  perfil('<circle cx="12" cy="8" r="4"/><path d="M4 21a8 8 0 0 1 16 0"/>'),
  email('<rect x="3" y="5" width="18" height="14" rx="2"/><path d="M3 7l9 6 9-6"/>'),
  ver('<path d="M2 12s3.5-7 10-7 10 7 10 7-3.5 7-10 7S2 12 2 12z"/><circle cx="12" cy="12" r="3"/>'),
  esconder(
    '<path d="M3 3l18 18"/><path d="M10.6 5.1A10 10 0 0 1 12 5c6.5 0 10 7 10 7a17 17 0 0 1-2.6 3.4M6.6 6.6C3.7 8.4 2 12 2 12s3.5 7 10 7a9.8 9.8 0 0 0 4.4-1M9.9 9.9a3 3 0 0 0 4.2 4.2"/>',
  ),
  centrar('<circle cx="12" cy="12" r="3"/><path d="M12 2v3M12 19v3M2 12h3M19 12h3"/><circle cx="12" cy="12" r="7"/>'),
  escudo('<path d="M12 3l8 3v6c0 5-3.5 8-8 9-4.5-1-8-4-8-9V6z"/>'),
  sair('<path d="M15 4h4v16h-4M10 8l-4 4 4 4M6 12h10"/>'),
  descarregar('<path d="M12 4v11M7 10l5 5 5-5M5 20h14"/>'),
  apagar('<path d="M4 7h16M10 11v6M14 11v6M6 7l1 13h10l1-13M9 7V4h6v3"/>');

  const LgIcons(this.body, {this.stroke = 2, this.filled = false});

  final String body;
  final double stroke;

  /// Ícones de preenchimento (sem traço): «parar», «mais opções».
  final bool filled;
}

/// Um ícone do design. Por omissão herda a cor do texto à volta (como o `currentColor` do
/// SVG original), por isso dentro de um botão fica automaticamente da cor certa.
class LgIcon extends StatelessWidget {
  const LgIcon(this.icon, {super.key, this.size = 22, this.color, this.semanticLabel});

  final LgIcons icon;
  final double size;
  final Color? color;

  /// Ícones decorativos (a maioria, porque têm texto ao lado) ficam sem rótulo.
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final resolved = color ?? DefaultTextStyle.of(context).style.color ?? const Color(0xFF111111);
    return SvgPicture.string(
      _svgFor(icon),
      width: size,
      height: size,
      // O SVG é desenhado a preto e pintado com a cor final (todos os ícones são de uma só cor).
      colorFilter: ColorFilter.mode(resolved, BlendMode.srcIn),
      semanticsLabel: semanticLabel,
      excludeFromSemantics: semanticLabel == null,
    );
  }

  /// O SVG completo de cada ícone é montado uma vez e guardado.
  static final Map<LgIcons, String> _cache = {};

  static String _svgFor(LgIcons icon) => _cache.putIfAbsent(icon, () {
        final paint = icon.filled
            ? 'fill="#000"'
            : 'fill="none" stroke="#000" stroke-width="${icon.stroke}" '
                'stroke-linecap="round" stroke-linejoin="round"';
        return '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" $paint>${icon.body}</svg>';
      });
}
