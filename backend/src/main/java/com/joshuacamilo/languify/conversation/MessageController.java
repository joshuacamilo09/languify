package com.joshuacamilo.languify.conversation;

import com.joshuacamilo.languify.common.security.CurrentUserId;
import com.joshuacamilo.languify.common.web.CursorPage;
import com.joshuacamilo.languify.conversation.dto.MessageResponse;
import com.joshuacamilo.languify.conversation.dto.MessageSearchResult;
import com.joshuacamilo.languify.conversation.dto.SendMessageRequest;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.tags.Tag;
import jakarta.validation.Valid;
import java.util.List;
import java.util.UUID;
import org.springframework.http.HttpStatus;
import org.springframework.http.MediaType;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RequestPart;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;
import org.springframework.web.multipart.MultipartFile;

/**
 * Endpoints REST das mensagens.
 *
 * <p>Enviar texto também se pode fazer pelo WebSocket (mais rápido). O REST existe para clientes
 * sem WebSocket e para os testes. O áudio vai sempre por REST (multipart), porque o STOMP não é
 * bom para ficheiros binários.
 */
@RestController
@RequestMapping("/api/v1")
@Tag(name = "Mensagens")
public class MessageController {

  private final MessageService messageService;

  public MessageController(MessageService messageService) {
    this.messageService = messageService;
  }

  @GetMapping("/conversations/{conversationId}/messages")
  @Operation(summary = "Mensagens de uma conversa (mais recentes primeiro, paginação por cursor)")
  public CursorPage<MessageResponse> list(
      @CurrentUserId UUID userId,
      @PathVariable UUID conversationId,
      @RequestParam(required = false) String before,
      @RequestParam(defaultValue = "30") int limit) {
    return messageService.list(userId, conversationId, before, limit);
  }

  @PostMapping("/conversations/{conversationId}/messages")
  @ResponseStatus(HttpStatus.CREATED)
  @Operation(summary = "Envia uma mensagem de texto")
  public MessageResponse send(
      @CurrentUserId UUID userId,
      @PathVariable UUID conversationId,
      @Valid @RequestBody SendMessageRequest request) {
    return messageService.sendText(userId, conversationId, request);
  }

  @PostMapping(
      value = "/conversations/{conversationId}/messages/audio",
      consumes = MediaType.MULTIPART_FORM_DATA_VALUE)
  @ResponseStatus(HttpStatus.CREATED)
  @Operation(summary = "Envia uma mensagem de voz (transcrita e traduzida no servidor)")
  public MessageResponse sendAudio(
      @CurrentUserId UUID userId,
      @PathVariable UUID conversationId,
      @RequestPart("file") MultipartFile file,
      @RequestParam(required = false) UUID speakerParticipantId) {
    return messageService.sendVoice(userId, conversationId, speakerParticipantId, file);
  }

  @GetMapping("/messages/search")
  @Operation(summary = "Pesquisa no histórico de mensagens (full-text)")
  public List<MessageSearchResult> search(
      @CurrentUserId UUID userId,
      @RequestParam("q") String query,
      @RequestParam(defaultValue = "20") int limit) {
    return messageService.search(userId, query, limit);
  }
}
