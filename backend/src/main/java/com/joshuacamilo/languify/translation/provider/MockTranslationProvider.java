package com.joshuacamilo.languify.translation.provider;

import com.joshuacamilo.languify.translation.TranslationProvider;
import com.joshuacamilo.languify.translation.TranslationRequest;
import com.joshuacamilo.languify.translation.TranslationResult;
import org.springframework.stereotype.Component;

/**
 * Tradutor falso para desenvolvimento e testes: devolve {@code "[en-US] texto original"}.
 *
 * <p>Permite correr a app inteira sem chaves de API nenhumas. Em produção sai da lista de
 * fornecedores (ver application-prod.yml).
 */
@Component
public class MockTranslationProvider implements TranslationProvider {

  @Override
  public String name() {
    return "mock";
  }

  @Override
  public boolean isAvailable() {
    return true;
  }

  @Override
  public TranslationResult translate(TranslationRequest request) {
    return new TranslationResult(
        "[" + request.target().code() + "] " + request.text(), request.source());
  }
}
