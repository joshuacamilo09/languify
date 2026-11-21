package com.joshuacamilo.languify.conversation;

import com.joshuacamilo.languify.common.security.CurrentUserId;
import com.joshuacamilo.languify.common.web.PageResponse;
import com.joshuacamilo.languify.conversation.dto.ConversationResponse;
import com.joshuacamilo.languify.conversation.dto.CreateFaceToFaceConversationRequest;
import com.joshuacamilo.languify.conversation.dto.CreateRemoteConversationRequest;
import com.joshuacamilo.languify.conversation.dto.UpdateParticipantRequest;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.tags.Tag;
import jakarta.validation.Valid;
import java.util.UUID;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PatchMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;

/**
 * Endpoints REST das conversas.
 *
 * <p>Os controllers são "finos": recebem o pedido, validam o formato ({@code @Valid}) e delegam no
 * serviço. Regras de negócio e autorização vivem nos serviços. Nomes REST: recursos no plural e
 * verbos HTTP, em vez de {@code /createChat} e {@code /deleteChat} como no projeto antigo.
 */
@RestController
@RequestMapping("/api/v1/conversations")
@Tag(name = "Conversas")
public class ConversationController {

  private final ConversationService conversationService;

  public ConversationController(ConversationService conversationService) {
    this.conversationService = conversationService;
  }

  @GetMapping
  @Operation(
      summary = "Lista as minhas conversas (mais recentes primeiro)",
      description =
          "Filtros opcionais: type=REMOTE|FACE_TO_FACE e q (nome de quem participou, cidade, país"
              + " ou língua — 'espanhol', 'Español' e 'es' encontram o mesmo). É o que o Histórico usa.")
  public PageResponse<ConversationResponse> list(
      @CurrentUserId UUID userId,
      @RequestParam(defaultValue = "0") int page,
      @RequestParam(defaultValue = "20") int size,
      @RequestParam(required = false) ConversationType type,
      @RequestParam(required = false) String q) {
    return conversationService.list(userId, page, size, new ConversationFilter(type, q));
  }

  @PostMapping("/remote")
  @Operation(
      summary = "Inicia uma conversa remota com outro utilizador",
      description = "Se já existir uma conversa ativa entre os dois, devolve-a (200) em vez de criar outra (201).")
  public ResponseEntity<ConversationResponse> createRemote(
      @CurrentUserId UUID userId, @Valid @RequestBody CreateRemoteConversationRequest request) {
    ConversationService.CreateResult result = conversationService.createRemote(userId, request);
    return ResponseEntity.status(result.created() ? HttpStatus.CREATED : HttpStatus.OK)
        .body(result.conversation());
  }

  @PostMapping("/face-to-face")
  @ResponseStatus(HttpStatus.CREATED)
  @Operation(summary = "Inicia uma conversa cara-a-cara (um telemóvel, duas pessoas)")
  public ConversationResponse createFaceToFace(
      @CurrentUserId UUID userId, @Valid @RequestBody CreateFaceToFaceConversationRequest request) {
    return conversationService.createFaceToFace(userId, request);
  }

  @GetMapping("/{conversationId}")
  @Operation(summary = "Detalhe de uma conversa")
  public ConversationResponse get(@CurrentUserId UUID userId, @PathVariable UUID conversationId) {
    return conversationService.get(userId, conversationId);
  }

  @PostMapping("/{conversationId}/end")
  @Operation(summary = "Termina a conversa (deixa de aceitar mensagens)")
  public ConversationResponse end(@CurrentUserId UUID userId, @PathVariable UUID conversationId) {
    return conversationService.end(userId, conversationId);
  }

  @PatchMapping("/{conversationId}/participants/{participantId}")
  @Operation(summary = "Muda a língua de um dos lados (só no cara-a-cara)")
  public ConversationResponse updateParticipant(
      @CurrentUserId UUID userId,
      @PathVariable UUID conversationId,
      @PathVariable UUID participantId,
      @Valid @RequestBody UpdateParticipantRequest request) {
    return conversationService.changeParticipantLanguage(
        userId, conversationId, participantId, request.language());
  }

  @PostMapping("/{conversationId}/read")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  @Operation(summary = "Marca a conversa como lida")
  public void markRead(@CurrentUserId UUID userId, @PathVariable UUID conversationId) {
    conversationService.markRead(userId, conversationId);
  }

  @DeleteMapping("/{conversationId}")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  @Operation(summary = "Apaga a conversa (só quem a criou)")
  public void delete(@CurrentUserId UUID userId, @PathVariable UUID conversationId) {
    conversationService.delete(userId, conversationId);
  }
}
