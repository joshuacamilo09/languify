package com.joshuacamilo.languify.auth.dto;

import com.joshuacamilo.languify.language.SupportedLanguage;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Size;

/**
 * Login com Google ou Apple.
 *
 * @param idToken o ID token (JWT) que o SDK do Google/Apple deu à app. É validado aqui no servidor
 *     com as chaves públicas do Google/Apple.
 * @param name a Apple só envia o nome na PRIMEIRA vez que a pessoa autoriza a app, e não o põe no
 *     token, por isso a app reencaminha-o aqui (opcional)
 * @param nativeLanguage língua para uma conta nova (opcional; por defeito en-US)
 */
public record SocialLoginRequest(
    @NotBlank String idToken, @Size(max = 80) String name, SupportedLanguage nativeLanguage) {}
