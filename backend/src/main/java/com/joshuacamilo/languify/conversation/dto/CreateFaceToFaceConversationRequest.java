package com.joshuacamilo.languify.conversation.dto;

import com.joshuacamilo.languify.language.SupportedLanguage;
import com.joshuacamilo.languify.location.GeoPoint;
import jakarta.validation.Valid;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;

/**
 * Corpo de POST /api/v1/conversations/face-to-face.
 *
 * @param guestName nome da pessoa do outro lado (ex.: "Taxista", "Maria")
 * @param guestLanguage língua que essa pessoa fala
 * @param location posição atual (opcional)
 */
public record CreateFaceToFaceConversationRequest(
    @NotBlank @Size(max = 80) String guestName,
    @NotNull SupportedLanguage guestLanguage,
    @Valid GeoPoint location) {}
