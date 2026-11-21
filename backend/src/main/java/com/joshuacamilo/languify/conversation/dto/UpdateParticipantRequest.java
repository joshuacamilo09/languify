package com.joshuacamilo.languify.conversation.dto;

import com.joshuacamilo.languify.language.SupportedLanguage;
import jakarta.validation.constraints.NotNull;

/**
 * Corpo de PATCH /api/v1/conversations/{id}/participants/{participantId}.
 *
 * @param language a nova língua desse lado da conversa
 */
public record UpdateParticipantRequest(@NotNull SupportedLanguage language) {}
