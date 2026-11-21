package com.joshuacamilo.languify.conversation.dto;

import com.joshuacamilo.languify.conversation.Participant;
import com.joshuacamilo.languify.language.SupportedLanguage;
import java.time.Instant;
import java.util.UUID;

/**
 * Um participante tal como a app o vê.
 *
 * @param userId null para o convidado do modo cara-a-cara
 * @param online se o utilizador tem a app aberta neste momento (presença em Redis)
 */
public record ParticipantResponse(
    UUID id,
    UUID userId,
    String displayName,
    SupportedLanguage language,
    boolean guest,
    boolean online,
    Instant lastReadAt) {

  public static ParticipantResponse from(Participant participant, boolean online) {
    return new ParticipantResponse(
        participant.getId(),
        participant.getUserId(),
        participant.getDisplayName(),
        participant.getLanguage(),
        participant.isGuest(),
        online,
        participant.getLastReadAt());
  }
}
