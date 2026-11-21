package com.joshuacamilo.languify.realtime;

import java.util.UUID;

/**
 * Formato de TODOS os eventos enviados aos clientes por WebSocket.
 *
 * <pre>
 * { "type": "MESSAGE_CREATED", "conversationId": "...", "data": { ...mensagem... } }
 * </pre>
 *
 * <p>Tipos: MESSAGE_CREATED, TYPING, READ, CONVERSATION_ENDED, CONVERSATION_CREATED. A app faz um
 * "switch" no {@code type} para saber o que fazer com o {@code data}.
 */
public record RealtimeEvent(String type, UUID conversationId, Object data) {

  public static final String MESSAGE_CREATED = "MESSAGE_CREATED";
  public static final String TYPING = "TYPING";
  public static final String READ = "READ";
  public static final String CONVERSATION_ENDED = "CONVERSATION_ENDED";
  public static final String CONVERSATION_CREATED = "CONVERSATION_CREATED";

  public static String conversationTopic(UUID conversationId) {
    return "/topic/conversations/" + conversationId;
  }
}
