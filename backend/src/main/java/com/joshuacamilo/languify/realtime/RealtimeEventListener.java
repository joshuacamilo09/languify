package com.joshuacamilo.languify.realtime;

import com.joshuacamilo.languify.conversation.event.ConversationCreatedEvent;
import com.joshuacamilo.languify.conversation.event.ConversationEndedEvent;
import com.joshuacamilo.languify.conversation.event.ConversationReadEvent;
import com.joshuacamilo.languify.conversation.event.MessageCreatedEvent;
import java.time.Instant;
import java.util.UUID;
import org.springframework.stereotype.Component;
import org.springframework.transaction.event.TransactionPhase;
import org.springframework.transaction.event.TransactionalEventListener;

/**
 * Transforma eventos de domínio em eventos de tempo real.
 *
 * <p>{@code @TransactionalEventListener(AFTER_COMMIT)}: só corre DEPOIS de a transação ser
 * confirmada. Se o INSERT da mensagem falhasse, os clientes nunca receberiam uma mensagem
 * "fantasma".
 */
@Component
public class RealtimeEventListener {

  private final RealtimePublisher publisher;

  public RealtimeEventListener(RealtimePublisher publisher) {
    this.publisher = publisher;
  }

  @TransactionalEventListener(phase = TransactionPhase.AFTER_COMMIT, fallbackExecution = true)
  public void onMessageCreated(MessageCreatedEvent event) {
    publisher.publishToConversation(
        new RealtimeEvent(
            RealtimeEvent.MESSAGE_CREATED, event.message().conversationId(), event.message()));
  }

  @TransactionalEventListener(phase = TransactionPhase.AFTER_COMMIT, fallbackExecution = true)
  public void onConversationCreated(ConversationCreatedEvent event) {
    for (UUID invitee : event.inviteeUserIds()) {
      publisher.publishToUser(
          invitee,
          new RealtimeEvent(
              RealtimeEvent.CONVERSATION_CREATED,
              event.conversationId(),
              new ConversationInvite(event.creatorName())));
    }
  }

  @TransactionalEventListener(phase = TransactionPhase.AFTER_COMMIT, fallbackExecution = true)
  public void onConversationEnded(ConversationEndedEvent event) {
    publisher.publishToConversation(
        new RealtimeEvent(RealtimeEvent.CONVERSATION_ENDED, event.conversationId(), null));
  }

  @TransactionalEventListener(phase = TransactionPhase.AFTER_COMMIT, fallbackExecution = true)
  public void onConversationRead(ConversationReadEvent event) {
    publisher.publishToConversation(
        new RealtimeEvent(
            RealtimeEvent.READ,
            event.conversationId(),
            new ReadReceipt(event.participantId(), event.readAt())));
  }

  /** {@code data} de CONVERSATION_CREATED. */
  public record ConversationInvite(String fromName) {}

  /** {@code data} de READ. */
  public record ReadReceipt(UUID participantId, Instant readAt) {}
}
