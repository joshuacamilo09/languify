package com.joshuacamilo.languify.user;

import com.joshuacamilo.languify.common.error.ApiException;
import com.joshuacamilo.languify.common.web.PageResponse;
import com.joshuacamilo.languify.conversation.Conversation;
import com.joshuacamilo.languify.conversation.ConversationRepository;
import com.joshuacamilo.languify.conversation.ConversationType;
import com.joshuacamilo.languify.conversation.MessageRepository;
import com.joshuacamilo.languify.conversation.ParticipantRepository;
import com.joshuacamilo.languify.realtime.PresenceService;
import com.joshuacamilo.languify.user.dto.AdminUserResponse;
import com.joshuacamilo.languify.user.dto.DataExport;
import com.joshuacamilo.languify.user.dto.SettingsDto;
import com.joshuacamilo.languify.user.dto.UpdateProfileRequest;
import com.joshuacamilo.languify.user.dto.UserResponse;
import com.joshuacamilo.languify.user.dto.UserSummary;
import java.time.Clock;
import java.util.List;
import java.util.UUID;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.PageRequest;
import org.springframework.data.domain.Sort;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

/**
 * Perfil, definições, pesquisa, exportação e eliminação de conta.
 *
 * <p>Aqui não há chamadas externas, por isso usamos {@code @Transactional} normal nos métodos.
 */
@Service
public class UserService {

  /** Nome mostrado nas conversas de quem apagou a conta. */
  static final String DELETED_USER_NAME = "Conta eliminada";

  private final UserRepository users;
  private final ConversationRepository conversations;
  private final ParticipantRepository participants;
  private final MessageRepository messages;
  private final PresenceService presenceService;
  private final Clock clock;

  public UserService(
      UserRepository users,
      ConversationRepository conversations,
      ParticipantRepository participants,
      MessageRepository messages,
      PresenceService presenceService,
      Clock clock) {
    this.users = users;
    this.conversations = conversations;
    this.participants = participants;
    this.messages = messages;
    this.presenceService = presenceService;
    this.clock = clock;
  }

  @Transactional(readOnly = true)
  public UserResponse getProfile(UUID userId) {
    return UserResponse.from(requireUser(userId));
  }

  @Transactional
  public UserResponse updateProfile(UUID userId, UpdateProfileRequest request) {
    User user = requireUser(userId);
    if (request.name() != null && !request.name().isBlank()) {
      String name = request.name().strip();
      user.setName(name);
      participants.updateDisplayNameForUser(userId, name);
    }
    if (request.nativeLanguage() != null) {
      user.setNativeLanguage(request.nativeLanguage());
    }
    return UserResponse.from(user);
  }

  @Transactional(readOnly = true)
  public SettingsDto getSettings(UUID userId) {
    return SettingsDto.from(requireUser(userId).getSettings());
  }

  @Transactional
  public SettingsDto updateSettings(UUID userId, SettingsDto request) {
    User user = requireUser(userId);
    UserSettings settings = user.getSettings();
    boolean revokingLocation = settings.isLocationConsent() && !request.locationConsent();

    settings.setVoiceType(request.voiceType());
    settings.setThemeMode(request.themeMode());
    settings.setAutoPlayTts(request.autoPlayTts());
    settings.setLocationConsent(request.locationConsent());
    settings.setContextAwareTranslation(request.contextAwareTranslation());

    // RGPD: retirar o consentimento apaga as localizações já guardadas.
    if (revokingLocation) {
      conversations.clearLocationForCreator(userId);
    }
    return SettingsDto.from(settings);
  }

  /** Pesquisa de pessoas para iniciar uma conversa (máx. 20 resultados). */
  @Transactional(readOnly = true)
  public List<UserSummary> search(UUID userId, String query) {
    String cleaned = query == null ? "" : query.strip().replace("%", "").replace("_", "");
    if (cleaned.length() < 2) {
      throw ApiException.badRequest("Escreve pelo menos 2 caracteres");
    }
    return users.search(cleaned, userId, PageRequest.of(0, 20)).stream()
        .map(
            u ->
                new UserSummary(
                    u.getId(), u.getName(), u.getNativeLanguage(), presenceService.isOnline(u.getId())))
        .toList();
  }

  /** RGPD art. 20: todos os dados do utilizador num único JSON. */
  @Transactional(readOnly = true)
  public DataExport export(UUID userId) {
    User user = requireUser(userId);
    List<DataExport.ConversationExport> exported =
        conversations.findAllForUser(userId).stream().map(this::exportConversation).toList();
    return new DataExport(clock.instant(), UserResponse.from(user), exported);
  }

  private DataExport.ConversationExport exportConversation(Conversation conversation) {
    List<DataExport.ParticipantExport> people =
        conversation.getParticipants().stream()
            .map(p -> new DataExport.ParticipantExport(p.getId(), p.getDisplayName(), p.getLanguage()))
            .toList();
    List<DataExport.MessageExport> msgs =
        messages.findByConversation_IdOrderByCreatedAtAsc(conversation.getId()).stream()
            .map(
                m ->
                    new DataExport.MessageExport(
                        m.getId(),
                        m.getSender().getId(),
                        m.getInputType(),
                        m.getOriginalText(),
                        m.getOriginalLanguage(),
                        m.getTranslatedText(),
                        m.getTargetLanguage(),
                        m.getCreatedAt()))
            .toList();
    return new DataExport.ConversationExport(
        conversation.getId(),
        conversation.getType(),
        conversation.getStatus(),
        conversation.getCreatedAt(),
        conversation.getEndedAt(),
        conversation.getCity(),
        conversation.getCountry(),
        people,
        msgs);
  }

  /**
   * RGPD art. 17 (direito ao apagamento) + regra 5.1.1(v) da App Store (apagar a conta dentro da
   * app).
   *
   * <ul>
   *   <li>Conversas cara-a-cara criadas pelo utilizador: apagadas (eram só dele).
   *   <li>Conversas remotas: a outra pessoa mantém o seu histórico, mas o nosso participante passa
   *       a "Conta eliminada" e deixa de estar ligado à conta (FK ON DELETE SET NULL).
   *   <li>Refresh tokens, dispositivos e resultados do agente: apagados por cascata na BD.
   * </ul>
   */
  @Transactional
  public void deleteAccount(UUID userId) {
    User user = requireUser(userId);
    conversations.deleteCreatedBy(userId, ConversationType.FACE_TO_FACE);
    participants.updateDisplayNameForUser(userId, DELETED_USER_NAME);
    users.delete(user);
  }

  @Transactional(readOnly = true)
  public PageResponse<AdminUserResponse> listForAdmin(int page, int size) {
    Page<User> result =
        users.findAll(
            PageRequest.of(Math.max(page, 0), Math.min(Math.max(size, 1), 100), Sort.by("createdAt").descending()));
    return PageResponse.of(result, result.getContent().stream().map(AdminUserResponse::from).toList());
  }

  private User requireUser(UUID userId) {
    return users
        .findById(userId)
        .orElseThrow(() -> ApiException.notFound("Utilizador não encontrado"));
  }
}
