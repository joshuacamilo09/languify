import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Escala tipográfica do design (Atkinson Hyperlegible).
///
/// | nome      | tamanho/altura | peso                     | uso                                |
/// |-----------|----------------|--------------------------|------------------------------------|
/// | display   | 28/34          | 700                      | títulos de ecrã                    |
/// | mensagem  | 19/26          | 700                      | texto em destaque de uma mensagem  |
/// | original  | 15/21          | itálico                  | a outra versão da mensagem         |
/// | titulo    | 18/24          | 700                      | nome no cabeçalho, títulos         |
/// | corpo     | 15/22          | 400                      | texto corrido                      |
/// | rotulo    | 14/18          | 700                      | botões, rótulos                    |
/// | legenda   | 11/14          | 700, maiúsculas, .06em   | «TRADUÇÃO · PT»                    |
///
/// Japonês, chinês e árabe caem para Noto Sans ([fallback]). Todo o texto escala com o
/// tamanho de letra do sistema — os ecrãs têm folga para PT/ES (~25% mais compridos que EN).
abstract final class LgText {
  static String get family => GoogleFonts.atkinsonHyperlegible().fontFamily!;

  static List<String> get fallback => [
        GoogleFonts.notoSansJp().fontFamily!,
        GoogleFonts.notoSansSc().fontFamily!,
        GoogleFonts.notoSansArabic().fontFamily!,
      ];

  static TextStyle _base(double size, double lineHeight, FontWeight weight) => TextStyle(
        fontFamily: family,
        fontFamilyFallback: fallback,
        fontSize: size,
        height: lineHeight / size,
        fontWeight: weight,
      );

  static TextStyle get display => _base(28, 34, FontWeight.w700);
  static TextStyle get mensagem => _base(19, 26, FontWeight.w700);
  static TextStyle get original => _base(15, 21, FontWeight.w400).copyWith(fontStyle: FontStyle.italic);
  static TextStyle get titulo => _base(18, 24, FontWeight.w700);
  static TextStyle get corpo => _base(15, 22, FontWeight.w400);
  static TextStyle get rotulo => _base(14, 18, FontWeight.w700);
  static TextStyle get legenda => _base(11, 14, FontWeight.w700).copyWith(letterSpacing: 0.66);

  /// Tamanhos "de apoio" que aparecem muito no design.
  static TextStyle get pequeno => _base(13, 18, FontWeight.w400);
  static TextStyle get pequenoForte => _base(13, 18, FontWeight.w700);
  static TextStyle get botao => _base(16, 20, FontWeight.w700);
  static TextStyle get item => _base(16, 22, FontWeight.w700);
}
