package com.joshuacamilo.languify.agent.dto;

import java.util.List;

/**
 * Sugestões de resposta.
 *
 * <p>Este record também é o "formato de saída" que pedimos ao modelo: o Spring AI gera um JSON
 * Schema a partir dele e converte a resposta do modelo diretamente neste objeto (structured
 * output).
 */
public record SuggestionsResponse(List<Suggestion> suggestions) {

  /**
   * @param text a sugestão na língua de quem a vai dizer
   * @param translation a mesma sugestão na língua do outro participante
   */
  public record Suggestion(String text, String translation) {}
}
