package com.joshuacamilo.languify.agent;

import com.joshuacamilo.languify.language.SupportedLanguage;
import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.EnumType;
import jakarta.persistence.Enumerated;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.Table;
import java.time.Instant;
import java.util.UUID;

/**
 * Um resultado do agente guardado (tabela {@code agent_insights}).
 *
 * <p>Guardamos as explicações e os resumos para não pagar duas vezes pela mesma resposta: se dois
 * pedidos pedem a explicação da mesma mensagem na mesma língua, o segundo vem da BD.
 *
 * <p>Aqui usamos ids (UUID) em vez de relações {@code @ManyToOne}: só precisamos de filtrar por
 * eles, nunca de navegar para a conversa ou para a mensagem.
 */
@Entity
@Table(name = "agent_insights")
public class AgentInsight {

  @Id
  @GeneratedValue(strategy = GenerationType.UUID)
  private UUID id;

  @Column(name = "conversation_id", nullable = false)
  private UUID conversationId;

  @Column(name = "message_id")
  private UUID messageId;

  @Column(name = "requested_by")
  private UUID requestedBy;

  @Enumerated(EnumType.STRING)
  @Column(nullable = false, length = 20)
  private InsightType type;

  @Column(nullable = false, length = 10)
  private SupportedLanguage language;

  @Column(nullable = false)
  private String content;

  @Column(name = "created_at", nullable = false)
  private Instant createdAt;

  protected AgentInsight() {}

  public AgentInsight(
      UUID conversationId,
      UUID messageId,
      UUID requestedBy,
      InsightType type,
      SupportedLanguage language,
      String content,
      Instant createdAt) {
    this.conversationId = conversationId;
    this.messageId = messageId;
    this.requestedBy = requestedBy;
    this.type = type;
    this.language = language;
    this.content = content;
    this.createdAt = createdAt;
  }

  public UUID getId() {
    return id;
  }

  public UUID getConversationId() {
    return conversationId;
  }

  public UUID getMessageId() {
    return messageId;
  }

  public InsightType getType() {
    return type;
  }

  public SupportedLanguage getLanguage() {
    return language;
  }

  public String getContent() {
    return content;
  }

  public Instant getCreatedAt() {
    return createdAt;
  }
}
