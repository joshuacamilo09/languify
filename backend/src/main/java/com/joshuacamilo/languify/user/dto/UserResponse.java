package com.joshuacamilo.languify.user.dto;

import com.joshuacamilo.languify.language.SupportedLanguage;
import com.joshuacamilo.languify.user.Role;
import com.joshuacamilo.languify.user.User;
import java.time.Instant;
import java.util.List;
import java.util.UUID;

/**
 * Perfil do próprio utilizador (GET /api/v1/users/me e resposta do login).
 *
 * <p>Repara que não há password nem ids do Google/Apple: só dados seguros de expor.
 */
public record UserResponse(
    UUID id,
    String name,
    String email,
    SupportedLanguage nativeLanguage,
    Role role,
    List<String> linkedProviders,
    Instant createdAt,
    SettingsDto settings) {

  public static UserResponse from(User user) {
    return new UserResponse(
        user.getId(),
        user.getName(),
        user.getEmail(),
        user.getNativeLanguage(),
        user.getRole(),
        user.linkedProviders(),
        user.getCreatedAt(),
        SettingsDto.from(user.getSettings()));
  }
}
