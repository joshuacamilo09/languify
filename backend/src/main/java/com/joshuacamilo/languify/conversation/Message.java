package com.joshuacamilo.languify.conversation;

import com.joshuacamilo.languify.language.SupportedLanguage;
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
import jakarta.persistence.Table;
import java.time.Instant;
import java.util.UUID;

/**
 * Uma mensagem: o que foi dito, a tradução e como foi traduzida (tabela {@code messages}).
 *
 * <p>Guardamos o fornecedor e a latência da tradução em cada mensagem. Isso dá dados reais para as
 * métricas ("o DeepL demora em média X ms") e ajuda a investigar traduções más.
 *
 * <p>A coluna {@code search_vector} (pesquisa full-text) é mantida pelo PostgreSQL e não está
 * mapeada aqui.
 */
@Entity
@Table(name = "messages")
public class Message {

  @Id
  @GeneratedValue(strategy = GenerationType.UUID)
  private UUID id;

  @ManyToOne(fetch = FetchType.LAZY, optional = false)
  @JoinColumn(name = "conversation_id", nullable = false)
  private Conversation conversation;

  @ManyToOne(fetch = FetchType.LAZY, optional = false)
  @JoinColumn(name = "sender_participant_id", nullable = false)
  private Participant sender;

  @Enumerated(EnumType.STRING)
  @Column(name = "input_type", nullable = false, length = 10)
  private InputType inputType;

  @Column(name = "original_text", nullable = false)
  private String originalText;

  @Column(name = "original_language", nullable = false, length = 10)
  private SupportedLanguage originalLanguage;

  @Column(name = "translated_text", nullable = false)
  private String translatedText;

  @Column(name = "target_language", nullable = false, length = 10)
  private SupportedLanguage targetLanguage;

  @Column(name = "translation_provider", nullable = false, length = 30)
  private String translationProvider;

  @Column(name = "translation_latency_ms", nullable = false)
  private int translationLatencyMs;

  @Column(name = "created_at", nullable = false, updatable = false)
  private Instant createdAt;

  protected Message() {}

  public Message(
      Conversation conversation,
      Participant sender,
      InputType inputType,
      String originalText,
      SupportedLanguage originalLanguage,
      String translatedText,
      SupportedLanguage targetLanguage,
      String translationProvider,
      int translationLatencyMs,
      Instant createdAt) {
    this.conversation = conversation;
    this.sender = sender;
    this.inputType = inputType;
    this.originalText = originalText;
    this.originalLanguage = originalLanguage;
    this.translatedText = translatedText;
    this.targetLanguage = targetLanguage;
    this.translationProvider = translationProvider;
    this.translationLatencyMs = translationLatencyMs;
    this.createdAt = createdAt;
  }

  public UUID getId() {
    return id;
  }

  public Conversation getConversation() {
    return conversation;
  }

  public Participant getSender() {
    return sender;
  }

  public InputType getInputType() {
    return inputType;
  }

  public String getOriginalText() {
    return originalText;
  }

  public SupportedLanguage getOriginalLanguage() {
    return originalLanguage;
  }

  public String getTranslatedText() {
    return translatedText;
  }

  public SupportedLanguage getTargetLanguage() {
    return targetLanguage;
  }

  public String getTranslationProvider() {
    return translationProvider;
  }

  public int getTranslationLatencyMs() {
    return translationLatencyMs;
  }

  public Instant getCreatedAt() {
    return createdAt;
  }
}
