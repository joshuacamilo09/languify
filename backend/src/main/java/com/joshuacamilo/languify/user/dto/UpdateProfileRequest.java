package com.joshuacamilo.languify.user.dto;

import com.joshuacamilo.languify.language.SupportedLanguage;
import jakarta.validation.constraints.Size;

/**
 * Corpo do PATCH /api/v1/users/me.
 *
 * <p>PATCH = atualização parcial: os campos a null ficam como estão. O email não se muda aqui
 * (mudar email exigiria confirmar o novo endereço, fica para uma versão futura).
 */
public record UpdateProfileRequest(
    @Size(min = 2, max = 80) String name, SupportedLanguage nativeLanguage) {}
