package com.joshuacamilo.languify.conversation.event;

import com.joshuacamilo.languify.conversation.dto.MessageResponse;
import java.util.List;
import java.util.UUID;

/**
 * Evento de domínio: "foi criada uma mensagem".
 *
 * <p>O serviço de mensagens só publica o evento; não sabe quem está interessado. Quem reage:
 *
 * <ul>
 *   <li>{@code RealtimeEventListener} → envia a mensagem por WebSocket;
 *   <li>{@code NotificationEventListener} → envia push a quem está offline.
 * </ul>
 *
 * <p>Isto mantém os módulos desacoplados: podes acrescentar reações novas (ex.: analytics) sem
 * mexer no serviço de mensagens.
 *
 * @param recipientUserIds utilizadores (com conta) que devem ser notificados
 */
public record MessageCreatedEvent(
    MessageResponse message, String senderName, List<UUID> recipientUserIds) {}
