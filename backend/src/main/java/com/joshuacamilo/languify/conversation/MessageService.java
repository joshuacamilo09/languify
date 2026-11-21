package com.joshuacamilo.languify.conversation;

import com.joshuacamilo.languify.agent.AgentProperties;
import com.joshuacamilo.languify.common.error.ApiException;
import com.joshuacamilo.languify.common.web.CursorPage;
import com.joshuacamilo.languify.conversation.dto.MessageResponse;
import com.joshuacamilo.languify.conversation.dto.MessageSearchResult;
import com.joshuacamilo.languify.conversation.dto.SendMessageRequest;
import com.joshuacamilo.languify.conversation.event.MessageCreatedEvent;
import com.joshuacamilo.languify.language.SupportedLanguage;
import com.joshuacamilo.languify.speech.AudioInput;
import com.joshuacamilo.languify.speech.AudioValidator;
import com.joshuacamilo.languify.speech.SpeechService;
import com.joshuacamilo.languify.speech.TranscriptionResult;
import com.joshuacamilo.languify.translation.TranslationOutcome;
import com.joshuacamilo.languify.translation.TranslationRequest;
import com.joshuacamilo.languify.translation.TranslationService;
import io.micrometer.core.instrument.MeterRegistry;
import java.time.Clock;
import java.time.Instant;
import java.time.format.DateTimeParseException;
import java.util.ArrayList;
import java.util.Collections;
import java.util.List;
import java.util.Map;
import java.util.Objects;
import java.util.UUID;
import java.util.stream.Collectors;
import org.springframework.context.ApplicationEventPublisher;
import org.springframework.data.domain.PageRequest;
import org.springframework.stereotype.Service;
import org.springframework.transaction.PlatformTransactionManager;
import org.springframework.transaction.support.TransactionTemplate;
import org.springframework.web.multipart.MultipartFile;

/**
 * O coração do Languify: o pipeline de uma mensagem.
 *
 * <pre>
 *  texto ─────────────────────┐
 *                             ├─► preparar (BD, leitura) ─► traduzir (API externa) ─► guardar (BD) ─► evento
 *  áudio ─► validar ─► STT ───┘
 * </pre>
 *
 * <p>As três fases são separadas de propósito: a tradução e o STT podem demorar centenas de
 * milissegundos, e durante esse tempo NÃO temos nenhuma transação aberta.
 *
 * <p>Depois de guardar, publicamos um {@link MessageCreatedEvent}. Os listeners entregam a
 * mensagem por WebSocket e enviam notificações push, só depois do commit (se a transação falhar,
 * ninguém recebe uma mensagem que não existe).
 */
@Service
public class MessageService {

  private static final int MAX_TEXT_LENGTH = 2000;

  private final ConversationService conversationService;
  private final ConversationRepository conversations;
  private final ParticipantRepository participants;
  private final MessageRepository messages;
  private final ConversationQueries queries;
  private final TranslationService translationService;
  private final SpeechService speechService;
  private final AudioValidator audioValidator;
  private final AgentProperties agentProperties;
  private final ApplicationEventPublisher events;
  private final MeterRegistry meterRegistry;
  private final TransactionTemplate readTx;
  private final TransactionTemplate writeTx;
  private final Clock clock;

  public MessageService(
      ConversationService conversationService,
      ConversationRepository conversations,
      ParticipantRepository participants,
      MessageRepository messages,
      ConversationQueries queries,
      TranslationService translationService,
      SpeechService speechService,
      AudioValidator audioValidator,
      AgentProperties agentProperties,
      ApplicationEventPublisher events,
      MeterRegistry meterRegistry,
      PlatformTransactionManager transactionManager,
      Clock clock) {
    this.conversationService = conversationService;
    this.conversations = conversations;
    this.participants = participants;
    this.messages = messages;
    this.queries = queries;
    this.translationService = translationService;
    this.speechService = speechService;
    this.audioValidator = audioValidator;
    this.agentProperties = agentProperties;
    this.events = events;
    this.meterRegistry = meterRegistry;
    this.clock = clock;
    this.writeTx = new TransactionTemplate(transactionManager);
    this.readTx = new TransactionTemplate(transactionManager);
    this.readTx.setReadOnly(true);
  }

  // ---------------------------------------------------------------------------------------------
  // Enviar
  // ---------------------------------------------------------------------------------------------

  /** Mensagem escrita (chamada pelo REST e pelo WebSocket). */
  public MessageResponse sendText(UUID userId, UUID conversationId, SendMessageRequest request) {
    String text = request.text() == null ? "" : request.text().strip();
    if (text.isEmpty()) {
      throw ApiException.badRequest("A mensagem está vazia");
    }
    if (text.length() > MAX_TEXT_LENGTH) {
      throw ApiException.badRequest("A mensagem tem mais de " + MAX_TEXT_LENGTH + " caracteres");
    }

    SendContext context = prepare(userId, conversationId, request.speakerParticipantId());
    TranslationOutcome translation = translate(text, context);
    return persist(context, InputType.TEXT, text, translation);
  }

  /** Mensagem de voz: valida o áudio, transcreve, traduz e guarda. */
  public MessageResponse sendVoice(
      UUID userId, UUID conversationId, UUID speakerParticipantId, MultipartFile file) {
    AudioInput audio = audioValidator.validate(file);
    SendContext context = prepare(userId, conversationId, speakerParticipantId);

    TranscriptionResult transcription = speechService.transcribe(audio, context.sourceLanguage());
    String text = transcription.text() == null ? "" : transcription.text().strip();
    if (text.isEmpty()) {
      throw ApiException.unprocessable(
          "Não foi possível perceber o áudio. Tenta falar mais perto do microfone.");
    }
    if (text.length() > MAX_TEXT_LENGTH) {
      text = text.substring(0, MAX_TEXT_LENGTH);
    }

    TranslationOutcome translation = translate(text, context);
    return persist(context, InputType.VOICE, text, translation);
  }

  /**
   * Fase 1 (leitura): valida o acesso e junta tudo o que é preciso para traduzir.
   *
   * <p>Modo remoto: quem fala é sempre quem envia. Modo cara-a-cara: o telemóvel é partilhado, por
   * isso a app diz qual dos dois participantes está a falar.
   */
  private SendContext prepare(UUID userId, UUID conversationId, UUID speakerParticipantId) {
    return readTx.execute(
        status -> {
          Participant me = conversationService.requireMembership(conversationId, userId);
          Conversation conversation = me.getConversation();
          if (!conversation.isActive()) {
            throw ApiException.conflict("Esta conversa já terminou");
          }

          Participant speaker = me;
          if (conversation.getType() == ConversationType.FACE_TO_FACE) {
            if (speakerParticipantId == null) {
              throw ApiException.badRequest(
                  "speakerParticipantId é obrigatório no modo cara-a-cara");
            }
            speaker =
                conversation
                    .participantById(speakerParticipantId)
                    .orElseThrow(() -> ApiException.badRequest("Participante inválido"));
          }

          final UUID speakerId = speaker.getId();
          Participant listener =
              conversation
                  .otherParticipant(speakerId)
                  .orElseThrow(() -> ApiException.conflict("A conversa não tem outro participante"));

          List<UUID> recipients =
              conversation.getParticipants().stream()
                  .map(Participant::getUserId)
                  .filter(Objects::nonNull)
                  .filter(id -> !id.equals(userId))
                  .distinct()
                  .toList();

          List<String> contextLines = List.of();
          if (agentProperties.enabled() && me.getUser().getSettings().isContextAwareTranslation()) {
            contextLines = recentContext(conversation);
          }

          return new SendContext(
              conversationId,
              speakerId,
              speaker.getDisplayName(),
              speaker.getLanguage(),
              listener.getLanguage(),
              recipients,
              contextLines);
        });
  }

  /** As últimas N mensagens, da mais antiga para a mais recente, no formato "Nome: texto". */
  private List<String> recentContext(Conversation conversation) {
    Map<UUID, String> names =
        conversation.getParticipants().stream()
            .collect(Collectors.toMap(Participant::getId, Participant::getDisplayName));
    List<Message> recent =
        new ArrayList<>(
            messages.findBefore(
                conversation.getId(),
                clock.instant().plusSeconds(1),
                PageRequest.of(0, agentProperties.contextMessages())));
    Collections.reverse(recent);
    return recent.stream()
        .map(m -> names.getOrDefault(m.getSender().getId(), "?") + ": " + m.getOriginalText())
        .toList();
  }

  /** Fase 2 (sem transação): tradução. */
  private TranslationOutcome translate(String text, SendContext context) {
    return translationService.translate(
        new TranslationRequest(
            text, context.sourceLanguage(), context.targetLanguage(), context.contextLines()));
  }

  /** Fase 3 (escrita): guarda a mensagem e publica o evento. */
  private MessageResponse persist(
      SendContext context, InputType inputType, String text, TranslationOutcome translation) {
    MessageResponse response =
        writeTx.execute(
            status -> {
              Instant now = clock.instant();
              Message message =
                  messages.save(
                      new Message(
                          conversations.getReferenceById(context.conversationId()),
                          participants.getReferenceById(context.speakerParticipantId()),
                          inputType,
                          text,
                          context.sourceLanguage(),
                          translation.translatedText(),
                          context.targetLanguage(),
                          translation.provider(),
                          translation.latencyMs(),
                          now));
              conversations.touchLastMessage(context.conversationId(), now);

              MessageResponse dto = MessageResponse.from(message);
              events.publishEvent(
                  new MessageCreatedEvent(dto, context.speakerName(), context.recipientUserIds()));
              return dto;
            });

    meterRegistry
        .counter("languify.messages.sent", "input", inputType.name(), "provider", translation.provider())
        .increment();
    return response;
  }

  // ---------------------------------------------------------------------------------------------
  // Ler
  // ---------------------------------------------------------------------------------------------

  /**
   * Mensagens de uma conversa, da mais recente para a mais antiga.
   *
   * @param before cursor (instante ISO-8601 devolvido em {@code nextCursor}); null = mais recentes
   */
  public CursorPage<MessageResponse> list(UUID userId, UUID conversationId, String before, int limit) {
    int size = Math.min(Math.max(limit, 1), 100);
    Instant cursor = parseCursor(before);
    List<MessageResponse> items =
        readTx.execute(
            status -> {
              conversationService.requireMembership(conversationId, userId);
              return messages.findBefore(conversationId, cursor, PageRequest.of(0, size)).stream()
                  .map(MessageResponse::from)
                  .toList();
            });
    String nextCursor =
        items.size() == size ? items.get(items.size() - 1).createdAt().toString() : null;
    return new CursorPage<>(items, nextCursor);
  }

  public List<MessageSearchResult> search(UUID userId, String query, int limit) {
    if (query == null || query.isBlank()) {
      throw ApiException.badRequest("Indica o que queres pesquisar");
    }
    if (query.length() > 200) {
      throw ApiException.badRequest("A pesquisa é demasiado longa");
    }
    return queries.searchMessages(userId, query.strip(), Math.min(Math.max(limit, 1), 50));
  }

  private Instant parseCursor(String before) {
    if (before == null || before.isBlank()) {
      return clock.instant().plusSeconds(1);
    }
    try {
      return Instant.parse(before);
    } catch (DateTimeParseException e) {
      throw ApiException.badRequest("Cursor inválido");
    }
  }

  /** Tudo o que a fase de tradução e a de escrita precisam, recolhido na fase de leitura. */
  private record SendContext(
      UUID conversationId,
      UUID speakerParticipantId,
      String speakerName,
      SupportedLanguage sourceLanguage,
      SupportedLanguage targetLanguage,
      List<UUID> recipientUserIds,
      List<String> contextLines) {}
}
