package com.joshuacamilo.languify.translation;

import com.joshuacamilo.languify.language.SupportedLanguage;

/**
 * O que um fornecedor devolve.
 *
 * @param text texto traduzido
 * @param detectedSource língua detetada pelo fornecedor (pode ser null)
 */
public record TranslationResult(String text, SupportedLanguage detectedSource) {}
