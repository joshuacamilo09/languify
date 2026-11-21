package com.joshuacamilo.languify.conversation.dto;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Size;
import java.util.UUID;

/**
 * Enviar uma mensagem de texto (REST ou WebSocket).
 *
 * @param text o que foi escrito (máx. 2000 caracteres)
 * @param speakerParticipantId obrigatório no modo cara-a-cara: diz QUEM está a falar (o dono do
 *     telemóvel ou o convidado). Nas conversas remotas é ignorado: quem fala é sempre quem envia.
 */
public record SendMessageRequest(
    @NotBlank @Size(max = 2000) String text, UUID speakerParticipantId) {}
