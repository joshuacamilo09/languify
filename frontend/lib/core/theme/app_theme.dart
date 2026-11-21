import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'lg_colors.dart';
import 'lg_text.dart';

/// Tema Material 3 construído a partir dos tokens do design (nada de cor "semente").
///
/// A maior parte dos ecrãs usa os widgets Lg* (que leem [LgColors] diretamente), mas o
/// [ThemeData] também fica coerente para o que vem do Material: diálogos, snackbars,
/// seleção de texto, cursor, scroll, etc.
abstract final class AppTheme {
  static ThemeData light() => _build(LgColors.light, Brightness.light);
  static ThemeData dark() => _build(LgColors.dark, Brightness.dark);

  static ThemeData _build(LgColors c, Brightness brightness) {
    final scheme = ColorScheme(
      brightness: brightness,
      primary: c.primario,
      onPrimary: c.sobrePrimario,
      secondary: c.destaque,
      onSecondary: c.sobreDestaque,
      error: c.destaque,
      onError: c.sobreDestaque,
      surface: c.fundo,
      onSurface: c.texto,
      surfaceContainerHighest: c.superficie,
      onSurfaceVariant: c.textoSecundario,
      outline: c.borda,
      outlineVariant: c.linha,
    );
    final text = TextTheme(
      displaySmall: LgText.display,
      headlineSmall: LgText.display,
      titleLarge: LgText.titulo,
      titleMedium: LgText.item,
      bodyLarge: LgText.corpo.copyWith(fontSize: 16),
      bodyMedium: LgText.corpo,
      bodySmall: LgText.pequeno,
      labelLarge: LgText.rotulo,
      labelMedium: LgText.pequenoForte,
      labelSmall: LgText.legenda,
    ).apply(bodyColor: c.texto, displayColor: c.texto);

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: c.fundo,
      canvasColor: c.fundo,
      fontFamily: LgText.family,
      fontFamilyFallback: LgText.fallback,
      textTheme: text,
      extensions: [c],
      splashFactory: InkSparkle.splashFactory,
      dividerColor: c.linha,
      dividerTheme: DividerThemeData(color: c.linha, thickness: 1, space: 1),
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: c.texto,
        selectionColor: c.destaque.withValues(alpha: 0.25),
        selectionHandleColor: c.destaque,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: c.fundo,
        foregroundColor: c.texto,
        elevation: 0,
        scrolledUnderElevation: 0,
        systemOverlayStyle:
            brightness == Brightness.light ? SystemUiOverlayStyle.dark : SystemUiOverlayStyle.light,
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: c.primario,
        contentTextStyle: LgText.rotulo.copyWith(color: c.sobrePrimario),
        actionTextColor: c.sobrePrimario,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: c.fundo,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        titleTextStyle: LgText.titulo.copyWith(color: c.texto),
        contentTextStyle: LgText.corpo.copyWith(color: c.textoSecundario),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: c.fundo,
        modalBackgroundColor: c.fundo,
        modalBarrierColor: c.velatura,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        showDragHandle: false,
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: c.texto,
        linearTrackColor: c.esqueleto,
      ),
      // Os botões Material raramente aparecem (usamos LgBotao), mas ficam com o mesmo aspeto.
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: c.primario,
          foregroundColor: c.sobrePrimario,
          minimumSize: const Size(64, 52),
          shape: const StadiumBorder(),
          textStyle: LgText.botao,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: c.texto,
          minimumSize: const Size(48, 48),
          textStyle: LgText.rotulo,
        ),
      ),
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: PredictiveBackPageTransitionsBuilder(),
          TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
        },
      ),
    );
  }
}
