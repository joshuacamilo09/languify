package com.joshuacamilo.languify.conversation;

import com.joshuacamilo.languify.language.LanguageSearch;
import com.joshuacamilo.languify.language.SupportedLanguage;
import java.util.List;

/**
 * Filtros opcionais da listagem de conversas (histórico e mapa).
 *
 * @param type só conversas deste tipo (null = todas)
 * @param query texto livre: nome de quem participou, cidade, país ou língua (null = sem pesquisa)
 */
public record ConversationFilter(ConversationType type, String query) {

  public static final ConversationFilter NONE = new ConversationFilter(null, null);

  public ConversationFilter {
    if (query != null) {
      query = query.strip();
      if (query.isEmpty()) {
        query = null;
      } else if (query.length() > 80) {
        query = query.substring(0, 80);
      }
    }
  }

  public boolean hasQuery() {
    return query != null;
  }

  /** Línguas que correspondem ao texto pesquisado ("espanhol" → es-ES). */
  public List<SupportedLanguage> matchingLanguages() {
    return LanguageSearch.matching(query);
  }

  /**
   * O texto pronto para um {@code ILIKE '%...%'}: escapa {@code %}, {@code _} e {@code \} para que
   * o utilizador não consiga escrever padrões (pesquisar "100%" procura mesmo "100%").
   */
  public String likePattern() {
    String escaped = query.replace("\\", "\\\\").replace("%", "\\%").replace("_", "\\_");
    return "%" + escaped + "%";
  }
}
