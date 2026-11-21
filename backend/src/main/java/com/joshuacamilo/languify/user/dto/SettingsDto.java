package com.joshuacamilo.languify.user.dto;

import com.joshuacamilo.languify.user.ThemeMode;
import com.joshuacamilo.languify.user.UserSettings;
import com.joshuacamilo.languify.user.VoiceType;
import jakarta.validation.constraints.NotNull;

/**
 * Definições do utilizador, tanto na leitura (GET) como na escrita (PUT).
 *
 * <p>DTO = Data Transfer Object: a "forma" dos dados que circulam na API, separada da entidade da
 * BD. Assim podemos mudar a BD sem partir a app, e vice-versa.
 */
public record SettingsDto(
    @NotNull VoiceType voiceType,
    @NotNull ThemeMode themeMode,
    boolean autoPlayTts,
    boolean locationConsent,
    boolean contextAwareTranslation) {

  public static SettingsDto from(UserSettings settings) {
    return new SettingsDto(
        settings.getVoiceType(),
        settings.getThemeMode(),
        settings.isAutoPlayTts(),
        settings.isLocationConsent(),
        settings.isContextAwareTranslation());
  }
}
