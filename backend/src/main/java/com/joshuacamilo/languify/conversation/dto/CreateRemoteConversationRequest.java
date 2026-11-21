package com.joshuacamilo.languify.conversation.dto;

import com.joshuacamilo.languify.location.GeoPoint;
import jakarta.validation.Valid;
import jakarta.validation.constraints.NotNull;
import java.util.UUID;

/**
 * Corpo de POST /api/v1/conversations/remote.
 *
 * @param inviteeId utilizador com quem queremos conversar (vem da pesquisa de utilizadores)
 * @param location posição atual do telemóvel (opcional; só é guardada com consentimento)
 */
public record CreateRemoteConversationRequest(@NotNull UUID inviteeId, @Valid GeoPoint location) {}
