package com.joshuacamilo.languify.user.dto;

import com.joshuacamilo.languify.conversation.ConversationStatus;
import com.joshuacamilo.languify.conversation.ConversationType;
import com.joshuacamilo.languify.conversation.InputType;
import com.joshuacamilo.languify.language.SupportedLanguage;
import java.time.Instant;
import java.util.List;
import java.util.UUID;

/**
 * Exportação de todos os dados de um utilizador (direito de portabilidade, RGPD art. 20).
 *
 * <p>Devolvido por GET /api/v1/users/me/export como um JSON que a pessoa pode guardar.
 */
public record DataExport(
    Instant exportedAt, UserResponse profile, List<ConversationExport> conversations) {

  public record ConversationExport(
      UUID id,
      ConversationType type,
      ConversationStatus status,
      Instant createdAt,
      Instant endedAt,
      String city,
      String country,
      List<ParticipantExport> participants,
      List<MessageExport> messages) {}

  public record ParticipantExport(UUID id, String displayName, SupportedLanguage language) {}

  public record MessageExport(
      UUID id,
      UUID senderParticipantId,
      InputType inputType,
      String originalText,
      SupportedLanguage originalLanguage,
      String translatedText,
      SupportedLanguage targetLanguage,
      Instant createdAt) {}
}
