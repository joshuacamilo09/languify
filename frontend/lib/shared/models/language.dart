import 'dart:ui';

/// Uma língua suportada (espelho do enum `SupportedLanguage` do backend).
///
/// O backend só guarda o código ("es-ES"); os nomes para mostrar vivem aqui:
/// - [native]: o nome na própria língua («Español», «日本語») — é o que a pessoa reconhece;
/// - [portuguese]: o nome em português («Espanhol»), para a lista de escolha e para frases
///   como «fala español» / «Língua nativa: Español»;
/// - [tag]: a etiqueta curta das mensagens («ES»).
class Language {
  const Language(this.code, this.native, this.portuguese, {this.region});

  final String code;
  final String native;
  final String portuguese;

  /// Variante regional, quando há duas da mesma língua (Portugal / Brasil).
  final String? region;

  /// Nome completo para as listas: «Português · Portugal».
  String get name => region == null ? native : '$native ($region)';

  /// «PT», «ES», «JA»… (o design usa a língua, não o país).
  String get tag => code.split('-').first.toUpperCase();

  bool get isRtl => code == 'ar';

  /// O nome para frases como «fala español»: em português, espanhol, francês e italiano os
  /// nomes de línguas escrevem-se com minúscula; nas outras fica como está («English»).
  String get inSentence {
    const lowercase = {'pt', 'es', 'fr', 'it'};
    return lowercase.contains(code.split('-').first) ? native.toLowerCase() : native;
  }

  Locale get locale {
    final parts = code.split('-');
    return parts.length > 1 ? Locale(parts[0], parts[1]) : Locale(parts[0]);
  }

  factory Language.fromJson(Map<String, dynamic> json) {
    final code = json['code'] as String;
    return all.where((l) => l.code == code).firstOrNull ??
        Language(code, json['name'] as String? ?? code, json['name'] as String? ?? code);
  }

  static const List<Language> all = [
    Language('pt-PT', 'Português', 'Português', region: 'Portugal'),
    Language('pt-BR', 'Português', 'Português', region: 'Brasil'),
    Language('en-US', 'English', 'Inglês', region: 'EUA'),
    Language('en-GB', 'English', 'Inglês', region: 'Reino Unido'),
    Language('es-ES', 'Español', 'Espanhol'),
    Language('fr-FR', 'Français', 'Francês'),
    Language('de-DE', 'Deutsch', 'Alemão'),
    Language('it-IT', 'Italiano', 'Italiano'),
    Language('nl-NL', 'Nederlands', 'Neerlandês'),
    Language('ja-JP', '日本語', 'Japonês'),
    Language('zh-CN', '中文', 'Chinês'),
    Language('ar', 'العربية', 'Árabe'),
    Language('ru-RU', 'Русский', 'Russo'),
  ];

  /// Compatibilidade com o código antigo.
  static List<Language> get fallback => all;

  static Language of(String code) =>
      all.where((l) => l.code == code).firstOrNull ?? Language(code, code, code);

  static String nameOf(String code) => of(code).name;
  static String nativeOf(String code) => of(code).native;
  static String tagOf(String code) => of(code).tag;
  static Locale localeOf(String code) => of(code).locale;

  /// «PT ⇄ ES».
  static String pair(String a, String b) => '${tagOf(a)} ⇄ ${tagOf(b)}';

  /// «Português e espanhol» (para o leitor de ecrã).
  static String pairSpoken(String a, String b) =>
      '${of(a).portuguese} e ${of(b).portuguese.toLowerCase()}';

  /// Pesquisa por nome nativo, nome em português, região ou código, sem acentos.
  bool matches(String query) {
    final q = _fold(query.trim());
    if (q.isEmpty) return true;
    return [native, portuguese, region ?? '', code].any((s) => _fold(s).contains(q));
  }

  static String _fold(String s) {
    const from = 'áàâãäéèêëíìîïóòôõöúùûüçñ';
    const to = 'aaaaaeeeeiiiiooooouuuucn';
    final lower = s.toLowerCase();
    final buffer = StringBuffer();
    for (final ch in lower.split('')) {
      final i = from.indexOf(ch);
      buffer.write(i >= 0 ? to[i] : ch);
    }
    return buffer.toString();
  }
}
