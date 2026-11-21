package com.joshuacamilo.languify.conversation.dto;

import com.joshuacamilo.languify.conversation.InputType;
import com.joshuacamilo.languify.conversation.Message;
import com.joshuacamilo.languify.language.SupportedLanguage;
import java.time.Instant;
import java.util.UUID;

/**
 * Uma mensagem tal como sai da API (REST e WebSocket usam exatamente o mesmo formato).
 *
 * <p>A app sabe quem enviou comparando {@code senderParticipantId} com os participantes da
 * conversa, por isso não repetimos o nome em cada mensagem.
 */
public record MessageResponse(
    UUID id,
    UUID conversationId,
    UUID senderParticipantId,
    InputType inputType,
    String originalText,
    SupportedLanguage originalLanguage,
    String translatedText,
    SupportedLanguage targetLanguage,
    String translationProvider,
    int translationLatencyMs,
    Instant createdAt) {

  /**
   * Converte a entidade em DTO. Só lê os ids das relações LAZY (conversation, sender), por isso
   * não dispara queries extra.
   */
  public static MessageResponse from(Message message) {
    return new MessageResponse(
        message.getId(),
        message.getConversation().getId(),
        message.getSender().getId(),
        message.getInputType(),
        message.getOriginalText(),
        message.getOriginalLanguage(),
        message.getTranslatedText(),
        message.getTargetLanguage(),
        message.getTranslationProvider(),
        message.getTranslationLatencyMs(),
        message.getCreatedAt());
  }
}
