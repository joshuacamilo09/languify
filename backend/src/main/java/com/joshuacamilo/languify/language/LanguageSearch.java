package com.joshuacamilo.languify.language;

import java.text.Normalizer;
import java.util.Arrays;
import java.util.EnumMap;
import java.util.List;
import java.util.Locale;
import java.util.Map;

/**
 * Traduz o que o utilizador escreve numa pesquisa ("espanhol", "Español", "es", "japo"...) nas
 * línguas suportadas que correspondem.
 *
 * <p>Usado pelo histórico e pelo mapa, onde a pesquisa é "pessoa, cidade ou língua". A BD guarda
 * só o código ("es-ES"), por isso é aqui que ligamos os nomes ao código. A comparação ignora
 * maiúsculas e acentos ("japones" encontra "japonês").
 */
public final class LanguageSearch {

  /** Nomes em português e em inglês de cada língua (o nome nativo já está no enum). */
  private static final Map<SupportedLanguage, List<String>> NAMES = new EnumMap<>(SupportedLanguage.class);

  static {
    NAMES.put(SupportedLanguage.PT_PT, List.of("português", "portuguese", "portugal"));
    NAMES.put(SupportedLanguage.PT_BR, List.of("português", "portuguese", "brasileiro", "brasil"));
    NAMES.put(SupportedLanguage.EN_US, List.of("inglês", "english", "americano"));
    NAMES.put(SupportedLanguage.EN_GB, List.of("inglês", "english", "britânico"));
    NAMES.put(SupportedLanguage.ES_ES, List.of("espanhol", "castelhano", "spanish"));
    NAMES.put(SupportedLanguage.FR_FR, List.of("francês", "french"));
    NAMES.put(SupportedLanguage.DE_DE, List.of("alemão", "german"));
    NAMES.put(SupportedLanguage.IT_IT, List.of("italiano", "italian"));
    NAMES.put(SupportedLanguage.NL_NL, List.of("neerlandês", "holandês", "dutch"));
    NAMES.put(SupportedLanguage.JA_JP, List.of("japonês", "japanese"));
    NAMES.put(SupportedLanguage.ZH_CN, List.of("chinês", "mandarim", "chinese"));
    NAMES.put(SupportedLanguage.AR, List.of("árabe", "arabic"));
    NAMES.put(SupportedLanguage.RU_RU, List.of("russo", "russian"));
  }

  private LanguageSearch() {}

  /**
   * Línguas cujo código, código ISO ou nome começa pelo texto pesquisado. Textos com menos de 2
   * letras não correspondem a nada (evita que "e" apanhe metade das línguas).
   */
  public static List<SupportedLanguage> matching(String query) {
    if (query == null) {
      return List.of();
    }
    String q = normalize(query);
    if (q.length() < 2) {
      return List.of();
    }
    return Arrays.stream(SupportedLanguage.values())
        .filter(
            lang ->
                normalize(lang.code()).startsWith(q)
                    || normalize(lang.displayName()).startsWith(q)
                    || NAMES.getOrDefault(lang, List.of()).stream().anyMatch(n -> normalize(n).startsWith(q)))
        .toList();
  }

  /** Minúsculas e sem acentos: "Português" → "portugues". */
  static String normalize(String text) {
    String decomposed = Normalizer.normalize(text.trim(), Normalizer.Form.NFD);
    return decomposed.replaceAll("\\p{M}", "").toLowerCase(Locale.ROOT);
  }
}
