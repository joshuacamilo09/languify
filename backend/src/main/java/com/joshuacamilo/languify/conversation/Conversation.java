package com.joshuacamilo.languify.conversation;

import com.joshuacamilo.languify.user.User;
import jakarta.persistence.CascadeType;
import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.EnumType;
import jakarta.persistence.Enumerated;
import jakarta.persistence.FetchType;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.JoinColumn;
import jakarta.persistence.ManyToOne;
import jakarta.persistence.OneToMany;
import jakarta.persistence.OrderBy;
import jakarta.persistence.Table;
import java.time.Instant;
import java.util.ArrayList;
import java.util.List;
import java.util.Optional;
import java.util.UUID;

/**
 * Uma conversa entre dois participantes (tabela {@code conversations}).
 *
 * <p>No projeto antigo a conversa tinha {@code user1}/{@code user2}. Agora tem uma lista de {@link
 * Participant}: cada participante tem a sua língua e pode nem ter conta (modo cara-a-cara). Isto
 * também abre a porta a conversas de grupo no futuro sem mudar o modelo.
 *
 * <p>A localização guarda latitude/longitude. A coluna geográfica {@code location} (PostGIS) é
 * calculada pelo PostgreSQL, por isso não aparece aqui.
 */
@Entity
@Table(name = "conversations")
public class Conversation {

  @Id
  @GeneratedValue(strategy = GenerationType.UUID)
  private UUID id;

  @Enumerated(EnumType.STRING)
  @Column(nullable = false, length = 20)
  private ConversationType type;

  @Enumerated(EnumType.STRING)
  @Column(nullable = false, length = 20)
  private ConversationStatus status = ConversationStatus.ACTIVE;

  /** LAZY: só carrega o utilizador da BD se alguém o pedir. */
  @ManyToOne(fetch = FetchType.LAZY)
  @JoinColumn(name = "created_by")
  private User createdBy;

  private Double latitude;
  private Double longitude;

  @Column(length = 120)
  private String city;

  @Column(length = 120)
  private String country;

  @Column(name = "created_at", nullable = false, updatable = false)
  private Instant createdAt;

  @Column(name = "ended_at")
  private Instant endedAt;

  /** Atualizado a cada mensagem; serve para ordenar a lista de conversas por atividade. */
  @Column(name = "last_message_at")
  private Instant lastMessageAt;

  /**
   * cascade = ALL: guardar/apagar a conversa guarda/apaga os participantes. orphanRemoval: tirar
   * um participante da lista apaga-o da BD.
   */
  @OneToMany(mappedBy = "conversation", cascade = CascadeType.ALL, orphanRemoval = true)
  @OrderBy("joinedAt ASC")
  private List<Participant> participants = new ArrayList<>();

  protected Conversation() {}

  public Conversation(ConversationType type, User createdBy, Instant createdAt) {
    this.type = type;
    this.createdBy = createdBy;
    this.createdAt = createdAt;
  }

  /** Mantém os dois lados da relação sincronizados (boa prática em JPA). */
  public void addParticipant(Participant participant) {
    participant.setConversation(this);
    participants.add(participant);
  }

  public boolean isActive() {
    return status == ConversationStatus.ACTIVE;
  }

  public void end(Instant when) {
    this.status = ConversationStatus.ENDED;
    this.endedAt = when;
  }

  public void setLocation(Double latitude, Double longitude, String city, String country) {
    this.latitude = latitude;
    this.longitude = longitude;
    this.city = city;
    this.country = country;
  }

  /** O participante que pertence a um utilizador (vazio se o utilizador não está na conversa). */
  public Optional<Participant> participantOfUser(UUID userId) {
    return participants.stream().filter(p -> userId.equals(p.getUserId())).findFirst();
  }

  public Optional<Participant> participantById(UUID participantId) {
    return participants.stream().filter(p -> participantId.equals(p.getId())).findFirst();
  }

  /** Numa conversa a dois: "o outro" em relação a um participante. */
  public Optional<Participant> otherParticipant(UUID participantId) {
    return participants.stream().filter(p -> !participantId.equals(p.getId())).findFirst();
  }

  public boolean isCreatedBy(UUID userId) {
    return createdBy != null && userId.equals(createdBy.getId());
  }

  // ---------------- getters ----------------

  public UUID getId() {
    return id;
  }

  public ConversationType getType() {
    return type;
  }

  public ConversationStatus getStatus() {
    return status;
  }

  public User getCreatedBy() {
    return createdBy;
  }

  public Double getLatitude() {
    return latitude;
  }

  public Double getLongitude() {
    return longitude;
  }

  public String getCity() {
    return city;
  }

  public String getCountry() {
    return country;
  }

  public Instant getCreatedAt() {
    return createdAt;
  }

  public Instant getEndedAt() {
    return endedAt;
  }

  public Instant getLastMessageAt() {
    return lastMessageAt;
  }

  public List<Participant> getParticipants() {
    return participants;
  }
}
