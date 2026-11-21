package com.joshuacamilo.languify.auth.dto;

import jakarta.validation.constraints.NotBlank;

/** Login com email e password. */
public record LoginRequest(@NotBlank String email, @NotBlank String password) {}
