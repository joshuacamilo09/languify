package com.joshuacamilo.languify.conversation.event;

import java.util.List;
import java.util.UUID;

/** Evento: foi criada uma conversa remota e há pessoas convidadas para ela. */
public record ConversationCreatedEvent(
    UUID conversationId, String creatorName, List<UUID> inviteeUserIds) {}
