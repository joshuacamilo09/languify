package com.joshuacamilo.languify.realtime;

import com.joshuacamilo.languify.common.error.ApiException;
import com.joshuacamilo.languify.common.security.AuthenticatedUser;
import com.joshuacamilo.languify.conversation.ConversationService;
import com.joshuacamilo.languify.conversation.MessageService;
import com.joshuacamilo.languify.conversation.dto.SendMessageRequest;
import com.joshuacamilo.languify.conversation.dto.TypingRequest;
import java.security.Principal;
import java.util.UUID;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.messaging.handler.annotation.DestinationVariable;
import org.springframework.messaging.handler.annotation.MessageExceptionHandler;
import org.springframework.messaging.handler.annotation.MessageMapping;
import org.springframework.messaging.handler.annotation.Payload;
import org.springframework.messaging.simp.annotation.SendToUser;
import org.springframework.stereotype.Controller;

/**
 * "Controller" do WebSocket: equivalente aos {@code @RestController}, mas para frames STOMP.
 *
 * <p>Um cliente que envia para {@code /app/conversations/{id}/messages} chega a {@link
 * #sendMessage}. A resposta NÃO volta por aqui: a mensagem guardada é publicada no tópico da
 * conversa e todos os participantes a recebem (incluindo quem enviou, que assim confirma que foi
 * guardada).
 */
@Controller
public class RealtimeController {

  private static final Logger log = LoggerFactory.getLogger(RealtimeController.class);

  private final MessageService messageService;
  private final ConversationService conversationService;
  private final PresenceService presenceService;

  public RealtimeController(
      MessageService messageService,
      ConversationService conversationService,
      PresenceService presenceService) {
    this.messageService = messageService;
    this.conversationService = conversationService;
    this.presenceService = presenceService;
  }

  @MessageMapping("/conversations/{conversationId}/messages")
  public void sendMessage(
      @DestinationVariable UUID conversationId,
      @Payload SendMessageRequest request,
      Principal principal) {
    messageService.sendText(AuthenticatedUser.idOf(principal), conversationId, request);
  }

  @MessageMapping("/conversations/{conversationId}/typing")
  public void typing(
      @DestinationVariable UUID conversationId,
      @Payload TypingRequest request,
      Principal principal) {
    conversationService.typing(AuthenticatedUser.idOf(principal), conversationId, request.typing());
  }

  /** A app envia isto a cada 30 s para continuar "online". */
  @MessageMapping("/presence/ping")
  public void ping(Principal principal) {
    presenceService.refresh(AuthenticatedUser.idOf(principal));
  }

  /**
   * Erros num handler acima voltam só para quem enviou, em {@code /user/queue/errors}, no mesmo
   * espírito do ProblemDetail do REST.
   */
  @MessageExceptionHandler
  @SendToUser(destinations = "/queue/errors", broadcast = false)
  public RealtimeError handleError(Exception exception) {
    if (exception instanceof ApiException api) {
      return new RealtimeError(api.getCode(), api.getMessage());
    }
    log.error("Erro inesperado no WebSocket", exception);
    return new RealtimeError("internal_error", "Ocorreu um erro inesperado");
  }

  /** Erro enviado pelo WebSocket. */
  public record RealtimeError(String code, String message) {}
}
