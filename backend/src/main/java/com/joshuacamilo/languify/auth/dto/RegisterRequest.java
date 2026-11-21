package com.joshuacamilo.languify.auth.dto;

import com.joshuacamilo.languify.language.SupportedLanguage;
import jakarta.validation.constraints.Email;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Pattern;
import jakarta.validation.constraints.Size;

/**
 * Registo com email e password.
 *
 * <p>Regra de password: 8–72 caracteres, com pelo menos uma letra e um número. 72 é o máximo que
 * o BCrypt usa; o que passar disso seria ignorado sem aviso.
 */
public record RegisterRequest(
    @NotBlank @Size(min = 2, max = 80) String name,
    @NotBlank @Email @Size(max = 254) String email,
    @NotBlank
        @Size(min = 8, max = 72)
        @Pattern(
            regexp = "^(?=.*[A-Za-z])(?=.*\\d).+$",
            message = "tem de ter pelo menos uma letra e um número")
        String password,
    @NotNull SupportedLanguage nativeLanguage) {}
