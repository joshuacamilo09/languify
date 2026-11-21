package com.joshuacamilo.languify.agent;

import com.fasterxml.jackson.core.JsonProcessingException;
import com.fasterxml.jackson.databind.ObjectMapper;
import com.joshuacamilo.languify.agent.dto.ExplanationResponse;
import java.util.List;
import java.util.Objects;

/**
 * Formatos de saída que pedimos ao modelo (structured output) e a forma como os guardamos.
 *
 * <p>O Spring AI gera um JSON Schema a partir destes records e pede ao modelo uma resposta nesse
 * formato; depois converte o JSON diretamente para o record. Guardamos o mesmo JSON na coluna
 * {@code agent_insights.content}, por isso a cache devolve exatamente a mesma estrutura.
 */
public final class AgentOutputs {

  private AgentOutputs() {}

  /** O que o modelo devolve quando explica uma mensagem. */
  public record Explanation(String explanation, List<ExplanationResponse.Term> terms, String culturalNote) {

    /** Normaliza respostas incompletas do modelo (listas nulas, textos em branco, limites). */
    Explanation clean() {
      List<ExplanationResponse.Term> safeTerms =
          terms == null
              ? List.of()
              : terms.stream()
                  .filter(Objects::nonNull)
                  .filter(t -> !isBlank(t.term()) && !isBlank(t.meaning()))
                  .limit(6)
                  .toList();
      return new Explanation(
          isBlank(explanation) ? "" : explanation.strip(),
          safeTerms,
          isBlank(culturalNote) ? null : culturalNote.strip());
    }
  }

  /** O que o modelo devolve quando resume uma conversa. */
  public record Summary(String summary, List<String> pending) {

    Summary clean() {
      List<String> safePending =
          pending == null
              ? List.of()
              : pending.stream().filter(p -> !isBlank(p)).map(String::strip).limit(5).toList();
      return new Summary(isBlank(summary) ? "" : summary.strip(), safePending);
    }
  }

  static String toJson(ObjectMapper mapper, Object value) {
    try {
      return mapper.writeValueAsString(value);
    } catch (JsonProcessingException e) {
      throw new IllegalStateException("Não foi possível serializar a resposta do agente", e);
    }
  }

  /**
   * Lê uma explicação guardada. Explicações antigas (antes do formato estruturado) eram texto
   * simples: nesse caso o texto inteiro passa a ser a {@code explanation}.
   */
  static Explanation readExplanation(ObjectMapper mapper, String content) {
    try {
      return mapper.readValue(content, Explanation.class).clean();
    } catch (JsonProcessingException e) {
      return new Explanation(content, List.of(), null);
    }
  }

  /** Lê um resumo guardado (com o mesmo recurso para resumos antigos em texto simples). */
  static Summary readSummary(ObjectMapper mapper, String content) {
    try {
      return mapper.readValue(content, Summary.class).clean();
    } catch (JsonProcessingException e) {
      return new Summary(content, List.of());
    }
  }

  private static boolean isBlank(String s) {
    return s == null || s.isBlank();
  }
}
