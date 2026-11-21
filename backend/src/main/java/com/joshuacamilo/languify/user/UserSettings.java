package com.joshuacamilo.languify.user;

import jakarta.persistence.Column;
import jakarta.persistence.Embeddable;
import jakarta.persistence.EnumType;
import jakarta.persistence.Enumerated;

/**
 * Definições do utilizador.
 *
 * <p>É um {@code @Embeddable}: no Java é um objeto à parte (organização), mas na BD as colunas
 * vivem na própria tabela {@code users} (sem JOIN extra). Faz sentido porque a relação é sempre
 * 1-para-1.
 */
@Embeddable
public class UserSettings {

  @Enumerated(EnumType.STRING)
  @Column(name = "voice_type", nullable = false, length = 20)
  private VoiceType voiceType = VoiceType.FEMALE;

  @Enumerated(EnumType.STRING)
  @Column(name = "theme_mode", nullable = false, length = 20)
  private ThemeMode themeMode = ThemeMode.SYSTEM;

  /** Ler a tradução em voz alta assim que chega. */
  @Column(name = "auto_play_tts", nullable = false)
  private boolean autoPlayTts = true;

  /** Consentimento explícito (RGPD) para guardar a localização das conversas. */
  @Column(name = "location_consent", nullable = false)
  private boolean locationConsent = false;

  /** Usar o agente (LLM) para traduzir tendo em conta as mensagens anteriores. */
  @Column(name = "context_aware_translation", nullable = false)
  private boolean contextAwareTranslation = true;

  public VoiceType getVoiceType() {
    return voiceType;
  }

  public void setVoiceType(VoiceType voiceType) {
    this.voiceType = voiceType;
  }

  public ThemeMode getThemeMode() {
    return themeMode;
  }

  public void setThemeMode(ThemeMode themeMode) {
    this.themeMode = themeMode;
  }

  public boolean isAutoPlayTts() {
    return autoPlayTts;
  }

  public void setAutoPlayTts(boolean autoPlayTts) {
    this.autoPlayTts = autoPlayTts;
  }

  public boolean isLocationConsent() {
    return locationConsent;
  }

  public void setLocationConsent(boolean locationConsent) {
    this.locationConsent = locationConsent;
  }

  public boolean isContextAwareTranslation() {
    return contextAwareTranslation;
  }

  public void setContextAwareTranslation(boolean contextAwareTranslation) {
    this.contextAwareTranslation = contextAwareTranslation;
  }
}
