package com.joshuacamilo.languify.conversation;

import com.joshuacamilo.languify.common.error.ApiException;
import com.joshuacamilo.languify.common.web.PageResponse;
import com.joshuacamilo.languify.conversation.dto.ConversationResponse;
import com.joshuacamilo.languify.conversation.dto.CreateFaceToFaceConversationRequest;
import com.joshuacamilo.languify.conversation.dto.CreateRemoteConversationRequest;
import com.joshuacamilo.languify.conversation.dto.LocationResponse;
import com.joshuacamilo.languify.conversation.dto.MessageResponse;
import com.joshuacamilo.languify.conversation.dto.ParticipantResponse;
import com.joshuacamilo.languify.conversation.event.ConversationCreatedEvent;
import com.joshuacamilo.languify.conversation.event.ConversationEndedEvent;
import com.joshuacamilo.languify.conversation.event.ConversationReadEvent;
import com.joshuacamilo.languify.language.SupportedLanguage;
import com.joshuacamilo.languify.location.GeoPoint;
import com.joshuacamilo.languify.location.LocationService;
import com.joshuacamilo.languify.location.ResolvedLocation;
import com.joshuacamilo.languify.realtime.PresenceService;
import com.joshuacamilo.languify.realtime.RealtimeEvent;
import com.joshuacamilo.languify.realtime.RealtimePublisher;
import com.joshuacamilo.languify.user.User;
import com.joshuacamilo.languify.user.UserRepository;
import java.time.Clock;
import java.time.Instant;
import java.util.List;
import java.util.Map;
import java.util.Objects;
import java.util.UUID;
import java.util.function.Function;
import java.util.stream.Collectors;
import org.springframework.context.ApplicationEventPublisher;
import org.springframework.stereotype.Service;
import org.springframework.transaction.PlatformTransactionManager;
import org.springframework.transaction.support.TransactionTemplate;

/**
 * Regras de negócio das conversas: criar, listar, terminar, apagar, marcar como lida.
 *
 * <p><b>Autorização</b>: tudo passa por {@link #requireMembership}. Se o utilizador não participa
 * na conversa, respondemos 404 (e não 403) para não revelar que a conversa existe.
 *
 * <p><b>Transações explícitas</b>: em vez de {@code @Transactional} no método inteiro, usamos
 * {@link TransactionTemplate} à volta das partes que tocam na BD. Assim chamadas HTTP externas
 * (ex.: geocodificação) correm FORA da transação, sem prender uma ligação à BD enquanto esperamos
 * por outro serviço. Com muitos utilizadores, isto é a diferença entre escalar ou esgotar o pool
 * de ligações.
 */
@Service
public class ConversationService {

  private final ConversationRepository conversations;
  private final ParticipantRepository participants;
  private final MessageRepository messages;
  private final ConversationQueries queries;
  private final UserRepository users;
  private final LocationService locationService;
  private final PresenceService presenceService;
  private final RealtimePublisher realtimePublisher;
  private final ApplicationEventPublisher events;
  private final TransactionTemplate readTx;
  private final TransactionTemplate writeTx;
  private final Clock clock;

  public ConversationService(
      ConversationRepository conversations,
      ParticipantRepository participants,
      MessageRepository messages,
      ConversationQueries queries,
      UserRepository users,
      LocationService locationService,
      PresenceService presenceService,
      RealtimePublisher realtimePublisher,
      ApplicationEventPublisher events,
      PlatformTransactionManager transactionManager,
      Clock clock) {
    this.conversations = conversations;
    this.participants = participants;
    this.messages = messages;
    this.queries = queries;
    this.users = users;
    this.locationService = locationService;
    this.presenceService = presenceService;
    this.realtimePublisher = realtimePublisher;
    this.events = events;
    this.clock = clock;
    this.writeTx = new TransactionTemplate(transactionManager);
    this.readTx = new TransactionTemplate(transactionManager);
    this.readTx.setReadOnly(true);
  }

  /** Resultado da criação: a conversa e se foi criada agora (201) ou já existia (200). */
  public record CreateResult(ConversationResponse conversation, boolean created) {}

  // ---------------------------------------------------------------------------------------------
  // Criar
  // ---------------------------------------------------------------------------------------------

  public CreateResult createRemote(UUID userId, CreateRemoteConversationRequest request) {
    if (userId.equals(request.inviteeId())) {
      throw ApiException.badRequest("Não podes iniciar uma conversa contigo próprio");
    }

    // 1) Leitura rápida: os dois utilizadores existem? Já há uma conversa ativa entre eles?
    RemotePrecheck precheck =
        readTx.execute(
            status -> {
              User creator = requireUser(userId);
              if (!users.existsById(request.inviteeId())) {
                throw ApiException.notFound("Utilizador não encontrado");
              }
              UUID existing =
                  conversations
                      .findBetweenUsers(
                          userId,
                          request.inviteeId(),
                          ConversationType.REMOTE,
                          ConversationStatus.ACTIVE)
                      .stream()
                      .findFirst()
                      .map(Conversation::getId)
                      .orElse(null);
              return new RemotePrecheck(creator.getSettings().isLocationConsent(), existing);
            });

    if (precheck.existingConversationId() != null) {
      return new CreateResult(get(userId, precheck.existingConversationId()), false);
    }

    // 2) Fora da transação: resolver a localização (pode chamar uma API externa).
    ResolvedLocation location = resolveLocation(request.location(), precheck.locationConsent());

    // 3) Escrita.
    UUID conversationId =
        writeTx.execute(
            status -> {
              User creator = requireUser(userId);
              User invitee =
                  users
                      .findById(request.inviteeId())
                      .orElseThrow(() -> ApiException.notFound("Utilizador não encontrado"));
              Instant now = clock.instant();

              Conversation conversation = new Conversation(ConversationType.REMOTE, creator, now);
              applyLocation(conversation, location);
              conversation.addParticipant(
                  new Participant(creator, creator.getName(), creator.getNativeLanguage(), now));
              conversation.addParticipant(
                  new Participant(invitee, invitee.getName(), invitee.getNativeLanguage(), now));
              conversations.save(conversation);

              events.publishEvent(
                  new ConversationCreatedEvent(
                      conversation.getId(), creator.getName(), List.of(invitee.getId())));
              return conversation.getId();
            });

    return new CreateResult(get(userId, conversationId), true);
  }

  public ConversationResponse createFaceToFace(
      UUID userId, CreateFaceToFaceConversationRequest request) {
    boolean consent =
        Boolean.TRUE.equals(
            readTx.execute(status -> requireUser(userId).getSettings().isLocationConsent()));
    ResolvedLocation location = resolveLocation(request.location(), consent);

    UUID conversationId =
        writeTx.execute(
            status -> {
              User owner = requireUser(userId);
              Instant now = clock.instant();
              Conversation conversation =
                  new Conversation(ConversationType.FACE_TO_FACE, owner, now);
              applyLocation(conversation, location);
              conversation.addParticipant(
                  new Participant(owner, owner.getName(), owner.getNativeLanguage(), now));
              // O convidado não tem conta: user = null.
              conversation.addParticipant(
                  new Participant(null, request.guestName().strip(), request.guestLanguage(), now));
              conversations.save(conversation);
              return conversation.getId();
            });

    return get(userId, conversationId);
  }

  // ---------------------------------------------------------------------------------------------
  // Ler
  // ---------------------------------------------------------------------------------------------

  public ConversationResponse get(UUID userId, UUID conversationId) {
    return readTx.execute(
        status -> {
          Participant me = requireMembership(conversationId, userId);
          long count = queries.messageCounts(List.of(conversationId)).getOrDefault(conversationId, 0L);
          return toResponse(me.getConversation(), me.getId(), null, 0, count);
        });
  }

  /** Lista sem filtros (separador Conversas). */
  public PageResponse<ConversationResponse> list(UUID userId, int page, int size) {
    return list(userId, page, size, ConversationFilter.NONE);
  }

  /**
   * Lista paginada com filtros opcionais (tipo e pesquisa por pessoa, cidade ou língua), da mais
   * recente para a mais antiga. É o que alimenta o Conversas e o Histórico.
   */
  public PageResponse<ConversationResponse> list(
      UUID userId, int page, int size, ConversationFilter filter) {
    int safeSize = Math.min(Math.max(size, 1), 50);
    int safePage = Math.max(page, 0);
    return readTx.execute(
        status -> {
          ConversationQueries.IdPage idPage =
              queries.findConversationIds(userId, filter, safePage * safeSize, safeSize);
          List<ConversationResponse> content = toListResponses(userId, idPage.ids());
          int totalPages = (int) ((idPage.total() + safeSize - 1) / safeSize);
          return new PageResponse<>(content, safePage, safeSize, idPage.total(), totalPages);
        });
  }

  /** Conversas dentro de um retângulo do mapa (o cartão que aparece ao tocar num círculo). */
  public List<ConversationResponse> listInBounds(
      UUID userId,
      ConversationFilter filter,
      double minLat,
      double minLng,
      double maxLat,
      double maxLng,
      int limit) {
    int safeLimit = Math.min(Math.max(limit, 1), 50);
    return readTx.execute(
        status ->
            toListResponses(
                userId,
                queries.findConversationIdsInBounds(
                    userId, filter, minLat, minLng, maxLat, maxLng, safeLimit)));
  }

  /**
   * Carrega as conversas pelos ids (mantendo a ordem que o SQL decidiu) e junta, em 3 queries no
   * total, a última mensagem, as não lidas e o número de mensagens de cada uma. Evita o clássico
   * N+1 (uma query por conversa).
   */
  private List<ConversationResponse> toListResponses(UUID userId, List<UUID> ids) {
    if (ids.isEmpty()) {
      return List.of();
    }
    Map<UUID, Conversation> byId =
        conversations.findAllById(ids).stream()
            .collect(Collectors.toMap(Conversation::getId, Function.identity()));
    Map<UUID, MessageResponse> lastMessages =
        messages.findLatestForConversations(ids).stream()
            .map(MessageResponse::from)
            .collect(Collectors.toMap(MessageResponse::conversationId, Function.identity()));
    Map<UUID, Long> unread = queries.unreadCounts(userId, ids);
    Map<UUID, Long> counts = queries.messageCounts(ids);

    return ids.stream()
        .map(byId::get)
        .filter(Objects::nonNull)
        .map(
            conversation ->
                toResponse(
                    conversation,
                    conversation.participantOfUser(userId).map(Participant::getId).orElse(null),
                    lastMessages.get(conversation.getId()),
                    unread.getOrDefault(conversation.getId(), 0L),
                    counts.getOrDefault(conversation.getId(), 0L)))
        .toList();
  }

  // ---------------------------------------------------------------------------------------------
  // Alterar
  // ---------------------------------------------------------------------------------------------

  public ConversationResponse end(UUID userId, UUID conversationId) {
    return writeTx.execute(
        status -> {
          Participant me = requireMembership(conversationId, userId);
          Conversation conversation = me.getConversation();
          if (conversation.isActive()) {
            conversation.end(clock.instant());
            events.publishEvent(new ConversationEndedEvent(conversationId));
          }
          long count = queries.messageCounts(List.of(conversationId)).getOrDefault(conversationId, 0L);
          return toResponse(conversation, me.getId(), null, 0, count);
        });
  }

  /**
   * Muda a língua de um dos lados de uma conversa cara-a-cara (o botão de língua em cada metade
   * do ecrã). As mensagens seguintes passam a ser traduzidas para a nova língua; as antigas ficam
   * como estavam.
   *
   * <p>Numa conversa remota não faz sentido: cada pessoa fala a língua nativa do seu perfil.
   */
  public ConversationResponse changeParticipantLanguage(
      UUID userId, UUID conversationId, UUID participantId, SupportedLanguage language) {
    return writeTx.execute(
        status -> {
          Participant me = requireMembership(conversationId, userId);
          Conversation conversation = me.getConversation();
          if (conversation.getType() != ConversationType.FACE_TO_FACE) {
            throw ApiException.conflict("Só se pode mudar a língua numa conversa cara-a-cara");
          }
          if (!conversation.isActive()) {
            throw ApiException.conflict("A conversa já terminou");
          }
          Participant target =
              conversation
                  .participantById(participantId)
                  .orElseThrow(() -> ApiException.notFound("Participante não encontrado"));
          target.changeLanguage(language);
          long count = queries.messageCounts(List.of(conversationId)).getOrDefault(conversationId, 0L);
          return toResponse(conversation, me.getId(), null, 0, count);
        });
  }

  public void markRead(UUID userId, UUID conversationId) {
    writeTx.executeWithoutResult(
        status -> {
          Participant me = requireMembership(conversationId, userId);
          Instant now = clock.instant();
          me.markRead(now);
          events.publishEvent(new ConversationReadEvent(conversationId, me.getId(), now));
        });
  }

  /** Só quem criou a conversa a pode apagar (apaga também as mensagens, por cascata). */
  public void delete(UUID userId, UUID conversationId) {
    writeTx.executeWithoutResult(
        status -> {
          Participant me = requireMembership(conversationId, userId);
          Conversation conversation = me.getConversation();
          if (!conversation.isCreatedBy(userId)) {
            throw ApiException.forbidden("Só quem criou a conversa a pode apagar");
          }
          conversations.delete(conversation);
        });
  }

  /** Indicador "a escrever..." (não fica guardado, vai direto para o WebSocket). */
  public void typing(UUID userId, UUID conversationId, boolean typing) {
    UUID participantId =
        readTx.execute(status -> requireMembership(conversationId, userId).getId());
    realtimePublisher.publishToConversation(
        new RealtimeEvent(
            RealtimeEvent.TYPING, conversationId, new TypingPayload(participantId, typing)));
  }

  /** O que vai no {@code data} de um evento TYPING. */
  public record TypingPayload(UUID participantId, boolean typing) {}

  // ---------------------------------------------------------------------------------------------
  // Utilitários partilhados com outros serviços
  // ---------------------------------------------------------------------------------------------

  /**
   * Devolve o participante do utilizador nesta conversa, ou 404. Tem de ser chamado DENTRO de uma
   * transação (a conversa é carregada de forma lazy a partir do participante).
   */
  public Participant requireMembership(UUID conversationId, UUID userId) {
    return participants
        .findByConversation_IdAndUser_Id(conversationId, userId)
        .orElseThrow(() -> ApiException.notFound("Conversa não encontrada"));
  }

  private User requireUser(UUID userId) {
    return users
        .findById(userId)
        .orElseThrow(() -> ApiException.unauthorized("A tua conta já não existe"));
  }

  private ResolvedLocation resolveLocation(GeoPoint point, boolean consent) {
    return locationService.resolve(point, consent);
  }

  private static void applyLocation(Conversation conversation, ResolvedLocation location) {
    conversation.setLocation(
        location.latitude(), location.longitude(), location.city(), location.country());
  }

  private ConversationResponse toResponse(
      Conversation conversation,
      UUID myParticipantId,
      MessageResponse lastMessage,
      long unread,
      long messageCount) {
    List<UUID> userIds =
        conversation.getParticipants().stream()
            .map(Participant::getUserId)
            .filter(Objects::nonNull)
            .toList();
    Map<UUID, Boolean> online = presenceService.onlineStatus(userIds);

    List<ParticipantResponse> participantResponses =
        conversation.getParticipants().stream()
            .map(
                p ->
                    ParticipantResponse.from(
                        p, p.getUserId() != null && online.getOrDefault(p.getUserId(), false)))
            .toList();

    return new ConversationResponse(
        conversation.getId(),
        conversation.getType(),
        conversation.getStatus(),
        conversation.getCreatedAt(),
        conversation.getEndedAt(),
        conversation.getLastMessageAt(),
        LocationResponse.from(conversation),
        participantResponses,
        myParticipantId,
        lastMessage,
        unread,
        messageCount);
  }

  private record RemotePrecheck(boolean locationConsent, UUID existingConversationId) {}
}
