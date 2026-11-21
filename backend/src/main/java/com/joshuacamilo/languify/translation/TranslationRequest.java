package com.joshuacamilo.languify.translation;

import com.joshuacamilo.languify.language.SupportedLanguage;
import java.util.List;

/**
 * Um pedido de tradução.
 *
 * @param text o texto a traduzir
 * @param source língua de origem (null = detetar automaticamente)
 * @param target língua de destino
 * @param context mensagens anteriores da conversa, já formatadas ("Nome: texto"). Só o fornecedor
 *     "llm" as usa, para resolver ambiguidades, tom e pronomes.
 */
public record TranslationRequest(
    String text, SupportedLanguage source, SupportedLanguage target, List<String> context) {

  public TranslationRequest {
    context = context == null ? List.of() : List.copyOf(context);
  }

  public static TranslationRequest simple(
      String text, SupportedLanguage source, SupportedLanguage target) {
    return new TranslationRequest(text, source, target, List.of());
  }

  public boolean hasContext() {
    return !context.isEmpty();
  }
}
