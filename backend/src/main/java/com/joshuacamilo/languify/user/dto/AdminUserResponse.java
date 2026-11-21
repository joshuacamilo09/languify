package com.joshuacamilo.languify.user.dto;

import com.joshuacamilo.languify.language.SupportedLanguage;
import com.joshuacamilo.languify.user.Role;
import com.joshuacamilo.languify.user.User;
import java.time.Instant;
import java.util.List;
import java.util.UUID;

/** Visão de um utilizador para o painel de administração. */
public record AdminUserResponse(
    UUID id,
    String name,
    String email,
    SupportedLanguage nativeLanguage,
    Role role,
    List<String> linkedProviders,
    Instant createdAt) {

  public static AdminUserResponse from(User user) {
    return new AdminUserResponse(
        user.getId(),
        user.getName(),
        user.getEmail(),
        user.getNativeLanguage(),
        user.getRole(),
        user.linkedProviders(),
        user.getCreatedAt());
  }
}
