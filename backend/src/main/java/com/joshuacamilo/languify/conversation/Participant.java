package com.joshuacamilo.languify.conversation;

import com.joshuacamilo.languify.language.SupportedLanguage;
import com.joshuacamilo.languify.user.User;
import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.FetchType;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.JoinColumn;
import jakarta.persistence.ManyToOne;
import jakarta.persistence.Table;
import java.time.Instant;
import java.util.UUID;

/**
 * Um participante numa conversa (tabela {@code participants}).
 *
 * <p>Cada participante fala uma língua. As mensagens são traduzidas da língua de quem fala para a
 * língua do outro participante.
 *
 * <p>{@code user} é null para o convidado do modo cara-a-cara (a pessoa do outro lado da mesa não
 * precisa de conta).
 */
@Entity
@Table(name = "participants")
public class Participant {

  @Id
  @GeneratedValue(strategy = GenerationType.UUID)
  private UUID id;

  @ManyToOne(fetch = FetchType.LAZY, optional = false)
  @JoinColumn(name = "conversation_id", nullable = false)
  private Conversation conversation;

  @ManyToOne(fetch = FetchType.LAZY)
  @JoinColumn(name = "user_id")
  private User user;

  /** Nome mostrado na conversa (cópia do nome do utilizador, ou o nome do convidado). */
  @Column(name = "display_name", nullable = false, length = 80)
  private String displayName;

  @Column(nullable = false, length = 10)
  private SupportedLanguage language;

  @Column(name = "joined_at", nullable = false)
  private Instant joinedAt;

  /** Até onde este participante já leu (para as confirmações de leitura e contagem de não lidas). */
  @Column(name = "last_read_at")
  private Instant lastReadAt;

  protected Participant() {}

  public Participant(User user, String displayName, SupportedLanguage language, Instant joinedAt) {
    this.user = user;
    this.displayName = displayName;
    this.language = language;
    this.joinedAt = joinedAt;
  }

  /**
   * Id do utilizador sem carregar o utilizador da BD: com relações LAZY, o Hibernate já sabe o id
   * (está na coluna user_id), por isso {@code user.getId()} não faz query.
   */
  public UUID getUserId() {
    return user == null ? null : user.getId();
  }

  public boolean isGuest() {
    return user == null;
  }

  public void markRead(Instant when) {
    this.lastReadAt = when;
  }

  /** Muda a língua (só no cara-a-cara: a pessoa do outro lado afinal fala outra língua). */
  public void changeLanguage(SupportedLanguage language) {
    this.language = language;
  }

  void setConversation(Conversation conversation) {
    this.conversation = conversation;
  }

  // ---------------- getters ----------------

  public UUID getId() {
    return id;
  }

  public Conversation getConversation() {
    return conversation;
  }

  public User getUser() {
    return user;
  }

  public String getDisplayName() {
    return displayName;
  }

  public SupportedLanguage getLanguage() {
    return language;
  }

  public Instant getJoinedAt() {
    return joinedAt;
  }

  public Instant getLastReadAt() {
    return lastReadAt;
  }
}
