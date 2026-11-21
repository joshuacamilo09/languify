package com.joshuacamilo.languify.translation;

import java.time.Duration;
import java.util.List;
import org.springframework.boot.context.properties.ConfigurationProperties;
import org.springframework.boot.context.properties.bind.DefaultValue;

/**
 * Configuração da tradução (bloco {@code languify.translation}).
 *
 * @param providers ordem de preferência dos fornecedores
 * @param cacheTtl quanto tempo guardar traduções em cache (o mesmo texto não volta a ser pago)
 */
@ConfigurationProperties(prefix = "languify.translation")
public record TranslationProperties(
    @DefaultValue({"deepl", "libretranslate", "mock"}) List<String> providers,
    @DefaultValue("7d") Duration cacheTtl,
    @DefaultValue Deepl deepl,
    @DefaultValue LibreTranslate libretranslate) {

  /** DeepL: chave grátis em deepl.com/pro-api (500 000 caracteres/mês). */
  public record Deepl(String apiKey, @DefaultValue("https://api-free.deepl.com") String baseUrl) {}

  /** LibreTranslate: open source, pode correr localmente em Docker. */
  public record LibreTranslate(String baseUrl, String apiKey) {}
}
