package com.joshuacamilo.languify.conversation.event;

import java.time.Instant;
import java.util.UUID;

/** Evento: um participante leu a conversa até {@code readAt} (confirmação de leitura). */
public record ConversationReadEvent(UUID conversationId, UUID participantId, Instant readAt) {}
