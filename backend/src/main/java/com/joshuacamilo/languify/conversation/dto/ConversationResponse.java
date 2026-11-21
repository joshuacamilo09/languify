package com.joshuacamilo.languify.conversation.dto;

import com.joshuacamilo.languify.conversation.ConversationStatus;
import com.joshuacamilo.languify.conversation.ConversationType;
import java.time.Instant;
import java.util.List;
import java.util.UUID;

/**
 * Uma conversa tal como a app a vê.
 *
 * @param myParticipantId o participante que representa quem fez o pedido (para a app saber que
 *     bolhas são "minhas")
 * @param lastMessage última mensagem (só na listagem; null no detalhe)
 * @param unreadCount mensagens por ler (só na listagem)
 * @param messageCount número total de mensagens da conversa
 */
public record ConversationResponse(
    UUID id,
    ConversationType type,
    ConversationStatus status,
    Instant createdAt,
    Instant endedAt,
    Instant lastMessageAt,
    LocationResponse location,
    List<ParticipantResponse> participants,
    UUID myParticipantId,
    MessageResponse lastMessage,
    long unreadCount,
    long messageCount) {}
