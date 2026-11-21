package com.joshuacamilo.languify.agent.dto;

import com.joshuacamilo.languify.language.SupportedLanguage;
import java.time.Instant;
import java.util.List;
import java.util.UUID;

/**
 * Resumo de uma conversa, na língua nativa de quem o pediu.
 *
 * @param summary o resumo em texto corrido
 * @param pending o que ficou por fazer ou combinar ("Receber a localização do bar."); pode vir vazia
 */
public record SummaryResponse(
    UUID conversationId,
    SupportedLanguage language,
    String summary,
    List<String> pending,
    Instant createdAt) {}
