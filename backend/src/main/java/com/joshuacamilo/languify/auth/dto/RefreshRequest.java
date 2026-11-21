package com.joshuacamilo.languify.auth.dto;

import jakarta.validation.constraints.NotBlank;

/** Corpo de /auth/refresh e /auth/logout. */
public record RefreshRequest(@NotBlank String refreshToken) {}
