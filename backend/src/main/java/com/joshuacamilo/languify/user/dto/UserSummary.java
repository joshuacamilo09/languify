package com.joshuacamilo.languify.user.dto;

import com.joshuacamilo.languify.language.SupportedLanguage;
import java.util.UUID;

/**
 * Versão "pública" de um utilizador, usada nos resultados de pesquisa.
 *
 * <p>Não inclui o email: outra pessoa só precisa do nome, da língua e de saber se está online.
 */
public record UserSummary(UUID id, String name, SupportedLanguage nativeLanguage, boolean online) {}
