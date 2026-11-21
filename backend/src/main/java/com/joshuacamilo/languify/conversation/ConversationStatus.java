package com.joshuacamilo.languify.conversation;

/** Estado de uma conversa. Numa conversa ENDED já não se podem enviar mensagens. */
public enum ConversationStatus {
  ACTIVE,
  ENDED
}
