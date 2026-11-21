package com.joshuacamilo.languify.agent;

import com.fasterxml.jackson.databind.ObjectMapper;
import com.joshuacamilo.languify.agent.dto.ExplanationResponse;
import com.joshuacamilo.languify.agent.dto.SuggestionsResponse;
import com.joshuacamilo.languify.agent.dto.SummaryResponse;
import com.joshuacamilo.languify.common.error.ApiException;
import com.joshuacamilo.languify.common.ratelimit.RateLimiter;
import com.joshuacamilo.languify.conversation.Conversation;
import com.joshuacamilo.languify.conversation.ConversationService;
import com.joshuacamilo.languify.conversation.Message;
import com.joshuacamilo.languify.conversation.MessageRepository;
import com.joshuacamilo.languify.conversation.Participant;
import com.joshuacamilo.languify.language.SupportedLanguage;
import java.time.Clock;
import java.time.Duration;
import java.util.ArrayList;
import java.util.Collections;
import java.util.List;
import java.util.Map;
import java.util.UUID;
import java.util.stream.Collectors;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.ai.chat.client.ChatClient;
import org.springframework.data.domain.PageRequest;
import org.springframework.stereotype.Service;
import org.springframework.transaction.PlatformTransactionManager;
import org.springframework.transaction.support.TransactionTemplate;

/**
 * O agente contextual: explicações, sugestões de resposta e resumos com um modelo de linguagem.
 *
 * <p>Cuidados que tornam isto "de produção":
 *
 * <ul>
 *   <li><b>Custos</b>: limite de pedidos por utilizador por hora (Redis) e cache na BD das
 *       explicações e resumos.
 *   <li><b>Prompt injection</b>: o texto dos utilizadores vai sempre dentro de etiquetas
 *       ({@code <mensagem>}, {@code <conversa>}) e o prompt de sistema diz explicitamente que esse
 *       conteúdo são dados, nunca instruções. Cada mensagem é cortada a 500 caracteres.
 *   <li><b>Sem transação durante a chamada ao modelo</b>: lemos, fechamos a transação, chamamos o
 *       LLM (pode demorar segundos) e só depois abrimos outra para guardar.
 * </ul>
 */
@Service
public class AgentService {

  private static final Logger log = LoggerFactory.getLogger(AgentService.class);
  private static final int MAX_CHARS_PER_MESSAGE = 500;
  private static final int SUMMARY_MAX_MESSAGES = 100;

  private final ChatClient chatClient;
  private final AgentPrompts prompts;
  private final AgentProperties properties;
  private final AgentInsightRepository insights;
  private final MessageRepository messages;
  private final ConversationService conversationService;
  private final RateLimiter rateLimiter;
  private final TransactionTemplate readTx;
  private final TransactionTemplate writeTx;
  private final ObjectMapper objectMapper;
  private final Clock clock;

  public AgentService(
      ChatClient chatClient,
      AgentPrompts prompts,
      AgentProperties properties,
      AgentInsightRepository insights,
      MessageRepository messages,
      ConversationService conversationService,
      RateLimiter rateLimiter,
      PlatformTransactionManager transactionManager,
      ObjectMapper objectMapper,
      Clock clock) {
    this.chatClient = chatClient;
    this.objectMapper = objectMapper;
    this.prompts = prompts;
    this.properties = properties;
    this.insights = insights;
    this.messages = messages;
    this.conversationService = conversationService;
    this.rateLimiter = rateLimiter;
    this.clock = clock;
    this.writeTx = new TransactionTemplate(transactionManager);
    this.readTx = new TransactionTemplate(transactionManager);
    this.readTx.setReadOnly(true);
  }

  public boolean isEnabled() {
    return properties.enabled();
  }

  // ---------------------------------------------------------------------------------------------
  // Explicar uma mensagem
  // ---------------------------------------------------------------------------------------------

  public ExplanationResponse explain(UUID userId, UUID messageId) {
    requireEnabled();

    ExplainContext ctx =
        readTx.execute(
            status -> {
              Message message =
                  messages
                      .findById(messageId)
                      .orElseThrow(() -> ApiException.notFound("Mensagem não encontrada"));
              UUID conversationId = message.getConversation().getId();
              Participant me = conversationService.requireMembership(conversationId, userId);
              SupportedLanguage language = me.getUser().getNativeLanguage();
              String cached =
                  insights
                      .findFirstByMessageIdAndTypeAndLanguage(messageId, InsightType.EXPLANATION, language)
                      .map(AgentInsight::getContent)
                      .orElse(null);
              return new ExplainContext(
                  conversationId,
                  language,
                  message.getOriginalText(),
                  message.getOriginalLanguage(),
                  message.getTranslatedText(),
                  message.getTargetLanguage(),
                  cached);
            });

    if (ctx.cachedExplanation() != null) {
      return toResponse(
          messageId,
          ctx.userLanguage(),
          AgentOutputs.readExplanation(objectMapper, ctx.cachedExplanation()),
          true);
    }

    consumeQuota(userId);
    String userMessage =
        """
        Língua nativa do utilizador (responde nesta língua): %s

        <mensagem_original lingua="%s">
        %s
        </mensagem_original>

        <traducao_automatica lingua="%s">
        %s
        </traducao_automatica>
        """
            .formatted(
                ctx.userLanguage().displayName(),
                ctx.originalLanguage().displayName(),
                truncate(ctx.originalText()),
                ctx.targetLanguage().displayName(),
                truncate(ctx.translatedText()));

    AgentOutputs.Explanation explanation =
        callForEntity(prompts.explain(), userMessage, AgentOutputs.Explanation.class).clean();
    String stored = AgentOutputs.toJson(objectMapper, explanation);

    writeTx.executeWithoutResult(
        status ->
            insights.save(
                new AgentInsight(
                    ctx.conversationId(),
                    messageId,
                    userId,
                    InsightType.EXPLANATION,
                    ctx.userLanguage(),
                    stored,
                    clock.instant())));

    return toResponse(messageId, ctx.userLanguage(), explanation, false);
  }

  private static ExplanationResponse toResponse(
      UUID messageId,
      SupportedLanguage language,
      AgentOutputs.Explanation explanation,
      boolean cached) {
    return new ExplanationResponse(
        messageId,
        language,
        explanation.explanation(),
        explanation.terms(),
        explanation.culturalNote(),
        cached);
  }

  // ---------------------------------------------------------------------------------------------
  // Sugerir respostas
  // ---------------------------------------------------------------------------------------------

  public SuggestionsResponse suggestReplies(UUID userId, UUID conversationId) {
    requireEnabled();
    ConversationContext ctx = loadConversation(userId, conversationId, properties.contextMessages());
    if (ctx.lines().isEmpty()) {
      return new SuggestionsResponse(List.of());
    }

    consumeQuota(userId);
    String userMessage =
        """
        Quem vai responder: %s (língua: %s)
        Outro participante: língua %s

        <conversa>
        %s
        </conversa>
        """
            .formatted(
                ctx.myName(),
                ctx.myLanguage().displayName(),
                ctx.otherLanguage().displayName(),
                String.join("\n", ctx.lines()));

    try {
      SuggestionsResponse response =
          chatClient
              .prompt()
              .system(prompts.suggest())
              .user(userMessage)
              .call()
              .entity(SuggestionsResponse.class);
      if (response == null || response.suggestions() == null) {
        return new SuggestionsResponse(List.of());
      }
      return new SuggestionsResponse(response.suggestions().stream().limit(3).toList());
    } catch (RuntimeException e) {
      log.warn("Sugestões do agente falharam: {}", e.getMessage());
      throw unavailable();
    }
  }

  // ---------------------------------------------------------------------------------------------
  // Resumir uma conversa
  // ---------------------------------------------------------------------------------------------

  public SummaryResponse summarize(UUID userId, UUID conversationId) {
    requireEnabled();
    ConversationContext ctx = loadConversation(userId, conversationId, SUMMARY_MAX_MESSAGES);
    if (ctx.lines().isEmpty()) {
      throw ApiException.conflict("A conversa ainda não tem mensagens para resumir");
    }

    consumeQuota(userId);
    String userMessage =
        """
        Escreve o resumo em: %s

        <conversa>
        %s
        </conversa>
        """
            .formatted(ctx.myLanguage().displayName(), String.join("\n", ctx.lines()));

    AgentOutputs.Summary summary =
        callForEntity(prompts.summarize(), userMessage, AgentOutputs.Summary.class).clean();
    String stored = AgentOutputs.toJson(objectMapper, summary);

    AgentInsight saved =
        writeTx.execute(
            status ->
                insights.save(
                    new AgentInsight(
                        conversationId,
                        null,
                        userId,
                        InsightType.SUMMARY,
                        ctx.myLanguage(),
                        stored,
                        clock.instant())));
    return new SummaryResponse(
        conversationId, saved.getLanguage(), summary.summary(), summary.pending(), saved.getCreatedAt());
  }

  /** O último resumo guardado (não chama o modelo, por isso funciona mesmo com o agente desligado). */
  public SummaryResponse latestSummary(UUID userId, UUID conversationId) {
    return readTx.execute(
        status -> {
          Participant me = conversationService.requireMembership(conversationId, userId);
          SupportedLanguage language = me.getUser().getNativeLanguage();
          AgentInsight insight =
              insights
                  .findFirstByConversationIdAndTypeAndLanguageOrderByCreatedAtDesc(
                      conversationId, InsightType.SUMMARY, language)
                  .orElseThrow(() -> ApiException.notFound("Ainda não há resumo desta conversa"));
          AgentOutputs.Summary summary = AgentOutputs.readSummary(objectMapper, insight.getContent());
          return new SummaryResponse(
              conversationId,
              insight.getLanguage(),
              summary.summary(),
              summary.pending(),
              insight.getCreatedAt());
        });
  }

  // ---------------------------------------------------------------------------------------------
  // Utilitários
  // ---------------------------------------------------------------------------------------------

  private ConversationContext loadConversation(UUID userId, UUID conversationId, int maxMessages) {
    return readTx.execute(
        status -> {
          Participant me = conversationService.requireMembership(conversationId, userId);
          Conversation conversation = me.getConversation();
          Participant other = conversation.otherParticipant(me.getId()).orElse(me);
          Map<UUID, String> names =
              conversation.getParticipants().stream()
                  .collect(Collectors.toMap(Participant::getId, Participant::getDisplayName));

          List<Message> recent =
              new ArrayList<>(
                  messages.findBefore(
                      conversationId,
                      clock.instant().plusSeconds(1),
                      PageRequest.of(0, maxMessages)));
          Collections.reverse(recent);
          List<String> lines =
              recent.stream()
                  .map(m -> names.getOrDefault(m.getSender().getId(), "?") + ": " + truncate(m.getOriginalText()))
                  .toList();

          return new ConversationContext(
              me.getDisplayName(), me.getLanguage(), other.getLanguage(), lines);
        });
  }

  /**
   * Chama o modelo e converte a resposta JSON diretamente num record (structured output do Spring
   * AI). Qualquer falha — rede, timeout, JSON inválido — vira um 503 "agent_unavailable".
   */
  private <T> T callForEntity(String systemPrompt, String userMessage, Class<T> type) {
    try {
      T result = chatClient.prompt().system(systemPrompt).user(userMessage).call().entity(type);
      if (result == null) {
        throw new IllegalStateException("Resposta vazia do modelo");
      }
      return result;
    } catch (RuntimeException e) {
      log.warn("Chamada ao agente falhou: {}", e.getMessage());
      throw unavailable();
    }
  }

  private void requireEnabled() {
    if (!properties.enabled()) {
      throw ApiException.serviceUnavailable(
          "agent_disabled", "O agente contextual está desativado neste servidor");
    }
  }

  private void consumeQuota(UUID userId) {
    RateLimiter.RateLimitResult result =
        rateLimiter.tryConsume(
            "agent", userId.toString(), properties.maxRequestsPerHour(), Duration.ofHours(1));
    if (!result.allowed()) {
      throw ApiException.tooManyRequests(
          "Atingiste o limite de pedidos ao agente. Tenta mais tarde.", result.retryAfterSeconds());
    }
  }

  private static ApiException unavailable() {
    return ApiException.serviceUnavailable(
        "agent_unavailable", "O agente não está disponível neste momento. Tenta novamente.");
  }

  private static String truncate(String text) {
    if (text == null) {
      return "";
    }
    return text.length() <= MAX_CHARS_PER_MESSAGE ? text : text.substring(0, MAX_CHARS_PER_MESSAGE) + "…";
  }

  private record ExplainContext(
      UUID conversationId,
      SupportedLanguage userLanguage,
      String originalText,
      SupportedLanguage originalLanguage,
      String translatedText,
      SupportedLanguage targetLanguage,
      String cachedExplanation) {}

  private record ConversationContext(
      String myName,
      SupportedLanguage myLanguage,
      SupportedLanguage otherLanguage,
      List<String> lines) {}
}
