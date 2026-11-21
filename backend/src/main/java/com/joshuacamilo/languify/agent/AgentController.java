package com.joshuacamilo.languify.agent;

import com.joshuacamilo.languify.agent.dto.AgentStatusResponse;
import com.joshuacamilo.languify.agent.dto.ExplanationResponse;
import com.joshuacamilo.languify.agent.dto.SuggestionsResponse;
import com.joshuacamilo.languify.agent.dto.SummaryResponse;
import com.joshuacamilo.languify.common.security.CurrentUserId;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.tags.Tag;
import java.util.UUID;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

/** Endpoints do agente contextual. Todos exigem autenticação e participação na conversa. */
@RestController
@RequestMapping("/api/v1")
@Tag(name = "Agente contextual")
public class AgentController {

  private final AgentService agentService;

  public AgentController(AgentService agentService) {
    this.agentService = agentService;
  }

  @GetMapping("/agent/status")
  @Operation(summary = "Diz se o agente está ativo neste servidor")
  public AgentStatusResponse status() {
    return new AgentStatusResponse(agentService.isEnabled());
  }

  @PostMapping("/messages/{messageId}/explanation")
  @Operation(summary = "Explica uma mensagem (calão, expressões, notas culturais)")
  public ExplanationResponse explain(@CurrentUserId UUID userId, @PathVariable UUID messageId) {
    return agentService.explain(userId, messageId);
  }

  @GetMapping("/conversations/{conversationId}/suggestions")
  @Operation(summary = "Sugere 3 respostas com base na conversa")
  public SuggestionsResponse suggestions(
      @CurrentUserId UUID userId, @PathVariable UUID conversationId) {
    return agentService.suggestReplies(userId, conversationId);
  }

  @PostMapping("/conversations/{conversationId}/summary")
  @Operation(summary = "Gera (e guarda) um resumo da conversa")
  public SummaryResponse summarize(@CurrentUserId UUID userId, @PathVariable UUID conversationId) {
    return agentService.summarize(userId, conversationId);
  }

  @GetMapping("/conversations/{conversationId}/summary")
  @Operation(summary = "Último resumo guardado da conversa")
  public SummaryResponse latestSummary(
      @CurrentUserId UUID userId, @PathVariable UUID conversationId) {
    return agentService.latestSummary(userId, conversationId);
  }
}
