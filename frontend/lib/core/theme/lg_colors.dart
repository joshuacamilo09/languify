import 'package:flutter/material.dart';

/// Os "tokens" de cor do design system Languify · Legenda.
///
/// Regras do design (resumo):
/// - Neutros + UMA cor de destaque (coral), reservada à voz e ao que é importante
///   (microfone, etiqueta «Tradução», não lidas). Ações normais são pretas.
/// - Quem fala distingue-se por posição + fundo + rótulo, nunca só pela cor.
/// - Contraste AA em todos os pares de texto.
///
/// É um [ThemeExtension]: cada widget lê as cores com `context.lg` e o tema claro/escuro
/// troca tudo de uma vez (incluindo a animação entre temas).
@immutable
class LgColors extends ThemeExtension<LgColors> {
  const LgColors({
    required this.fundo,
    required this.superficie,
    required this.linha,
    required this.texto,
    required this.textoSecundario,
    required this.destaque,
    required this.destaqueSuave,
    required this.sobreDestaque,
    required this.online,
    required this.esqueleto,
    required this.borda,
    required this.desligado,
    required this.primario,
    required this.sobrePrimario,
    required this.painelVoz,
    required this.sobrePainelVoz,
    required this.sobrePainelVozSecundario,
    required this.velatura,
  });

  /// Fundo dos ecrãs.
  final Color fundo;

  /// Cartões, bolhas enviadas, campos de pesquisa.
  final Color superficie;

  /// Divisórias e contornos suaves.
  final Color linha;
  final Color texto;
  final Color textoSecundario;

  /// Coral: voz, «Tradução», não lidas, ações de risco.
  final Color destaque;
  final Color destaqueSuave;

  /// Cor do ícone/texto em cima do coral.
  final Color sobreDestaque;

  /// Só o ponto de "online".
  final Color online;

  /// Blocos do LgEsqueleto (a carregar).
  final Color esqueleto;

  /// Contorno de campos e chips "em espera".
  final Color borda;

  /// Interruptor desligado, anel de rádio por escolher.
  final Color desligado;

  /// Botão principal (preto no claro, quase branco no escuro).
  final Color primario;
  final Color sobrePrimario;

  /// Painel do microfone a gravar (preto no claro).
  final Color painelVoz;
  final Color sobrePainelVoz;
  final Color sobrePainelVozSecundario;

  /// Véu atrás das folhas (bottom sheets).
  final Color velatura;

  static const light = LgColors(
    fundo: Color(0xFFFFFFFF),
    superficie: Color(0xFFF4F3F1),
    linha: Color(0xFFE6E6E6),
    texto: Color(0xFF111111),
    textoSecundario: Color(0xFF555555),
    destaque: Color(0xFFB83A20),
    destaqueSuave: Color(0xFFFBEDE8),
    sobreDestaque: Color(0xFFFFFFFF),
    online: Color(0xFF1F6B45),
    esqueleto: Color(0xFFF0EFED),
    borda: Color(0xFFC9C9C9),
    desligado: Color(0xFF8A8A8A),
    primario: Color(0xFF111111),
    sobrePrimario: Color(0xFFFFFFFF),
    painelVoz: Color(0xFF111111),
    sobrePainelVoz: Color(0xFFFFFFFF),
    sobrePainelVozSecundario: Color(0xFFD6D6D6),
    velatura: Color(0x80000000),
  );

  static const dark = LgColors(
    fundo: Color(0xFF0A0A0A),
    superficie: Color(0xFF1F1F1F),
    linha: Color(0xFF2A2A2A),
    texto: Color(0xFFF5F5F5),
    textoSecundario: Color(0xFFB5B5B5),
    destaque: Color(0xFFFF8A70),
    destaqueSuave: Color(0xFF3A1E17),
    sobreDestaque: Color(0xFF0A0A0A),
    online: Color(0xFF5FC48C),
    esqueleto: Color(0xFF1C1C1C),
    borda: Color(0xFF3A3A3A),
    desligado: Color(0xFF5A5A5A),
    primario: Color(0xFFF5F5F5),
    sobrePrimario: Color(0xFF0A0A0A),
    painelVoz: Color(0xFF1F1F1F),
    sobrePainelVoz: Color(0xFFF5F5F5),
    sobrePainelVozSecundario: Color(0xFFB5B5B5),
    velatura: Color(0xA6000000),
  );

  @override
  LgColors copyWith({
    Color? fundo,
    Color? superficie,
    Color? linha,
    Color? texto,
    Color? textoSecundario,
    Color? destaque,
    Color? destaqueSuave,
    Color? sobreDestaque,
    Color? online,
    Color? esqueleto,
    Color? borda,
    Color? desligado,
    Color? primario,
    Color? sobrePrimario,
    Color? painelVoz,
    Color? sobrePainelVoz,
    Color? sobrePainelVozSecundario,
    Color? velatura,
  }) =>
      LgColors(
        fundo: fundo ?? this.fundo,
        superficie: superficie ?? this.superficie,
        linha: linha ?? this.linha,
        texto: texto ?? this.texto,
        textoSecundario: textoSecundario ?? this.textoSecundario,
        destaque: destaque ?? this.destaque,
        destaqueSuave: destaqueSuave ?? this.destaqueSuave,
        sobreDestaque: sobreDestaque ?? this.sobreDestaque,
        online: online ?? this.online,
        esqueleto: esqueleto ?? this.esqueleto,
        borda: borda ?? this.borda,
        desligado: desligado ?? this.desligado,
        primario: primario ?? this.primario,
        sobrePrimario: sobrePrimario ?? this.sobrePrimario,
        painelVoz: painelVoz ?? this.painelVoz,
        sobrePainelVoz: sobrePainelVoz ?? this.sobrePainelVoz,
        sobrePainelVozSecundario: sobrePainelVozSecundario ?? this.sobrePainelVozSecundario,
        velatura: velatura ?? this.velatura,
      );

  @override
  LgColors lerp(ThemeExtension<LgColors>? other, double t) {
    if (other is! LgColors) return this;
    Color l(Color a, Color b) => Color.lerp(a, b, t)!;
    return LgColors(
      fundo: l(fundo, other.fundo),
      superficie: l(superficie, other.superficie),
      linha: l(linha, other.linha),
      texto: l(texto, other.texto),
      textoSecundario: l(textoSecundario, other.textoSecundario),
      destaque: l(destaque, other.destaque),
      destaqueSuave: l(destaqueSuave, other.destaqueSuave),
      sobreDestaque: l(sobreDestaque, other.sobreDestaque),
      online: l(online, other.online),
      esqueleto: l(esqueleto, other.esqueleto),
      borda: l(borda, other.borda),
      desligado: l(desligado, other.desligado),
      primario: l(primario, other.primario),
      sobrePrimario: l(sobrePrimario, other.sobrePrimario),
      painelVoz: l(painelVoz, other.painelVoz),
      sobrePainelVoz: l(sobrePainelVoz, other.sobrePainelVoz),
      sobrePainelVozSecundario: l(sobrePainelVozSecundario, other.sobrePainelVozSecundario),
      velatura: l(velatura, other.velatura),
    );
  }
}

/// Cores fixas do modo cara-a-cara (é sempre escuro: o telemóvel fica pousado na mesa,
/// entre duas pessoas, e o ecrã escuro encandeia menos).
abstract final class LgCaraACara {
  static const fundo = Color(0xFF0A0A0A);
  static const metadeCima = Color(0xFF1A1A1A);
  static const metadeBaixo = Color(0xFF141414);
  static const linha = Color(0xFF2A2A2A);
  static const linhaCima = Color(0xFF2E2E2E);
  static const texto = Color(0xFFF5F5F5);
  static const textoSecundario = Color(0xFFB5B5B5);
  static const destaque = Color(0xFFFF8A70);
  static const outraVoz = Color(0xFFE5E5E5);
  static const contorno = Color(0xFF5A5A5A);
  static const contornoQuieto = Color(0xFF3A3A3A);
  static const espera = Color(0xFFE0E0E0);
  static const desligado = Color(0xFF8A8A8A);
}

extension LgColorsContext on BuildContext {
  /// Atalho: `context.lg.destaque`.
  LgColors get lg => Theme.of(this).extension<LgColors>() ?? LgColors.light;

  /// O utilizador pediu "reduzir movimento" no sistema? (desliga brilhos e pulsações).
  bool get reduceMotion => MediaQuery.maybeDisableAnimationsOf(this) ?? false;
}
