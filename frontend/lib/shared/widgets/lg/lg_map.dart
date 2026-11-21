import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../core/theme/lg_colors.dart';

/// Camada de mapa com o estilo do design: neutro e cinzento, para os círculos (pretos e
/// coral) se destacarem. Usa os mapas "Positron" (claro) e "Dark Matter" (escuro) da CARTO,
/// feitos a partir do OpenStreetMap.
///
/// Atenção à utilização em produção: os mapas grátis da CARTO e do OpenStreetMap são para
/// volumes pequenos. Para publicar nas lojas com muitos utilizadores, troca o [urlTemplate]
/// por um fornecedor com plano (MapTiler, Stadia, CARTO pago…) ou tiles próprios — o resto
/// do código não muda. Ver frontend/README.md › Mapas.
class LgTileLayer extends StatelessWidget {
  const LgTileLayer({super.key});

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return TileLayer(
      urlTemplate: dark
          ? 'https://{s}.basemaps.cartocdn.com/dark_all/{z}/{x}/{y}{r}.png'
          : 'https://{s}.basemaps.cartocdn.com/light_all/{z}/{x}/{y}{r}.png',
      subdomains: const ['a', 'b', 'c', 'd'],
      retinaMode: RetinaMode.isHighDensity(context),
      userAgentPackageName: 'com.joshuacamilo.languify',
    );
  }
}

/// A atribuição obrigatória (© OpenStreetMap, © CARTO), discreta no canto.
class LgMapAttribution extends StatelessWidget {
  const LgMapAttribution({super.key, this.alignment = AttributionAlignment.bottomRight});

  final AttributionAlignment alignment;

  @override
  Widget build(BuildContext context) => RichAttributionWidget(
        alignment: alignment,
        showFlutterMapAttribution: false,
        attributions: const [
          TextSourceAttribution('OpenStreetMap contributors'),
          TextSourceAttribution('CARTO'),
        ],
      );
}

/// O pino coral com o ponto branco (Detalhe da conversa).
class LgPino extends StatelessWidget {
  const LgPino({super.key, this.size = 32});

  final double size;

  @override
  Widget build(BuildContext context) {
    final coral = context.lg.destaque;
    final hex = '#${(coral.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0')}';
    return SvgPicture.string(
      '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24">'
      '<path d="M12 22s7-6.2 7-12a7 7 0 0 0-14 0c0 5.8 7 12 7 12z" fill="$hex" stroke="#FFFFFF" stroke-width="1.5" stroke-linejoin="round"/>'
      '<circle cx="12" cy="10" r="2.5" fill="#FFFFFF"/></svg>',
      width: size,
      height: size,
      excludeFromSemantics: true,
    );
  }
}
