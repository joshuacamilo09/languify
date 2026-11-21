package com.joshuacamilo.languify.conversation.event;

import java.util.UUID;

/** Evento: uma conversa foi terminada (já não aceita mensagens). */
public record ConversationEndedEvent(UUID conversationId) {}
