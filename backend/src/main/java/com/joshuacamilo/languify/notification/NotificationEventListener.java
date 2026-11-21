package com.joshuacamilo.languify.notification;

import com.joshuacamilo.languify.conversation.event.ConversationCreatedEvent;
import com.joshuacamilo.languify.conversation.event.MessageCreatedEvent;
import java.util.Map;
import org.springframework.scheduling.annotation.Async;
import org.springframework.stereotype.Component;
import org.springframework.transaction.event.TransactionPhase;
import org.springframework.transaction.event.TransactionalEventListener;

/**
 * Reage a eventos de domínio com notificações push.
 *
 * <p>{@code @Async}: corre numa thread à parte (virtual thread). O utilizador que enviou a
 * mensagem não fica à espera de falarmos com o Firebase.
 */
@Component
public class NotificationEventListener {

  private static final int PREVIEW_LENGTH = 100;

  private final NotificationService notificationService;

  public NotificationEventListener(NotificationService notificationService) {
    this.notificationService = notificationService;
  }

  @Async
  @TransactionalEventListener(phase = TransactionPhase.AFTER_COMMIT, fallbackExecution = true)
  public void onMessageCreated(MessageCreatedEvent event) {
    if (event.recipientUserIds().isEmpty()) {
      return;
    }
    String text = event.message().translatedText();
    String preview = text.length() > PREVIEW_LENGTH ? text.substring(0, PREVIEW_LENGTH) + "…" : text;
    notificationService.notifyOfflineUsers(
        event.recipientUserIds(),
        new PushNotification(
            event.senderName(),
            preview,
            Map.of(
                "type", "MESSAGE_CREATED",
                "conversationId", event.message().conversationId().toString())));
  }

  @Async
  @TransactionalEventListener(phase = TransactionPhase.AFTER_COMMIT, fallbackExecution = true)
  public void onConversationCreated(ConversationCreatedEvent event) {
    notificationService.notifyOfflineUsers(
        event.inviteeUserIds(),
        new PushNotification(
            "Nova conversa",
            event.creatorName() + " quer conversar contigo no Languify",
            Map.of(
                "type", "CONVERSATION_CREATED",
                "conversationId", event.conversationId().toString())));
  }
}
