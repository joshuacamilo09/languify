package com.joshuacamilo.languify.auth.dto;

import com.joshuacamilo.languify.user.dto.UserResponse;

/**
 * Resposta de login/registo/refresh.
 *
 * @param expiresIn segundos até o access token expirar (a app renova pouco antes)
 */
public record AuthResponse(
    String accessToken,
    String refreshToken,
    String tokenType,
    long expiresIn,
    UserResponse user) {}
