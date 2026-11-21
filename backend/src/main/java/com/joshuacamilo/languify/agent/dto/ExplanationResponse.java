package com.joshuacamilo.languify.agent.dto;

import com.joshuacamilo.languify.language.SupportedLanguage;
import java.util.List;
import java.util.UUID;

/**
 * Explicação de uma mensagem, já estruturada para o painel do agente.
 *
 * <p>A app mostra os {@code terms} como uma lista «expressão → significado» e a {@code culturalNote}
 * num cartão «Diferença cultural».
 *
 * @param language língua em que a explicação está escrita (a língua nativa de quem pediu)
 * @param explanation uma ou duas frases gerais (ex.: "É um convite informal para sair.")
 * @param terms expressões, calão ou referências da mensagem e o que significam (pode vir vazia)
 * @param culturalNote nota cultural relevante, ou null se não houver
 * @param cached true se veio da BD (não custou uma chamada nova ao modelo)
 */
public record ExplanationResponse(
    UUID messageId,
    SupportedLanguage language,
    String explanation,
    List<Term> terms,
    String culturalNote,
    boolean cached) {

  /**
   * @param term a expressão tal como aparece na mensagem original (ex.: "unas cañas")
   * @param meaning o que quer dizer, na língua de quem pediu
   */
  public record Term(String term, String meaning) {}
}
