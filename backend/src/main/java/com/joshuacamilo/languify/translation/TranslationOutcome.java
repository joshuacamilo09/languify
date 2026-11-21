package com.joshuacamilo.languify.translation;

import com.joshuacamilo.languify.language.SupportedLanguage;

/**
 * Resultado final do {@link TranslationService}, já com metadados.
 *
 * @param provider quem traduziu: "deepl", "libretranslate", "llm", "mock", "cache", "same-language"
 *     ou "none" (todos os fornecedores falharam)
 * @param latencyMs quanto demorou
 * @param fallback true se não foi possível traduzir e devolvemos o texto original
 */
public record TranslationOutcome(
    String translatedText,
    SupportedLanguage detectedSource,
    String provider,
    int latencyMs,
    boolean fallback) {}
