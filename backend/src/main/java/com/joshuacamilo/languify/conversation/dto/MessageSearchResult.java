package com.joshuacamilo.languify.conversation.dto;

import com.joshuacamilo.languify.language.SupportedLanguage;
import java.time.Instant;
import java.util.UUID;

/**
 * Um resultado da pesquisa no histórico.
 *
 * @param otherParticipantName com quem foi a conversa (para mostrar no resultado)
 * @param rank relevância calculada pelo PostgreSQL (maior = mais relevante)
 */
public record MessageSearchResult(
    UUID messageId,
    UUID conversationId,
    String otherParticipantName,
    String originalText,
    SupportedLanguage originalLanguage,
    String translatedText,
    SupportedLanguage targetLanguage,
    Instant createdAt,
    double rank) {}
