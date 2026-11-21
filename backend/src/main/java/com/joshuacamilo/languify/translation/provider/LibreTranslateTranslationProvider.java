package com.joshuacamilo.languify.translation.provider;

import com.fasterxml.jackson.annotation.JsonIgnoreProperties;
import com.fasterxml.jackson.annotation.JsonInclude;
import com.fasterxml.jackson.annotation.JsonProperty;
import com.joshuacamilo.languify.language.SupportedLanguage;
import com.joshuacamilo.languify.translation.TranslationProperties;
import com.joshuacamilo.languify.translation.TranslationProvider;
import com.joshuacamilo.languify.translation.TranslationRequest;
import com.joshuacamilo.languify.translation.TranslationResult;
import org.springframework.http.MediaType;
import org.springframework.stereotype.Component;
import org.springframework.util.StringUtils;
import org.springframework.web.client.RestClient;

/**
 * Tradução com o LibreTranslate (open source, https://libretranslate.com).
 *
 * <p>Pode correr localmente e de graça: {@code docker compose --profile translation up} (ver
 * docker-compose.yml). Pedido: {@code POST /translate} com {@code {"q", "source", "target"}}.
 */
@Component
public class LibreTranslateTranslationProvider implements TranslationProvider {

  private final String baseUrl;
  private final String apiKey;
  private final RestClient client;

  public LibreTranslateTranslationProvider(
      TranslationProperties properties, RestClient.Builder builder) {
    this.baseUrl = properties.libretranslate().baseUrl();
    this.apiKey = properties.libretranslate().apiKey();
    this.client = StringUtils.hasText(baseUrl) ? builder.baseUrl(baseUrl).build() : null;
  }

  @Override
  public String name() {
    return "libretranslate";
  }

  @Override
  public boolean isAvailable() {
    return client != null;
  }

  @Override
  public TranslationResult translate(TranslationRequest request) {
    LibreRequest body =
        new LibreRequest(
            request.text(),
            request.source() == null ? "auto" : request.source().isoCode(),
            request.target().isoCode(),
            "text",
            StringUtils.hasText(apiKey) ? apiKey : null);

    LibreResponse response =
        client
            .post()
            .uri("/translate")
            .contentType(MediaType.APPLICATION_JSON)
            .body(body)
            .retrieve()
            .body(LibreResponse.class);

    if (response == null || response.translatedText() == null) {
      throw new IllegalStateException("Resposta vazia do LibreTranslate");
    }
    SupportedLanguage detected =
        response.detectedLanguage() == null
            ? request.source()
            : SupportedLanguage.fromIsoCode(response.detectedLanguage().language())
                .orElse(request.source());
    return new TranslationResult(response.translatedText(), detected);
  }

  @JsonInclude(JsonInclude.Include.NON_NULL)
  record LibreRequest(
      String q,
      String source,
      String target,
      String format,
      @JsonProperty("api_key") String apiKey) {}

  @JsonIgnoreProperties(ignoreUnknown = true)
  record LibreResponse(String translatedText, DetectedLanguage detectedLanguage) {

    @JsonIgnoreProperties(ignoreUnknown = true)
    record DetectedLanguage(String language) {}
  }
}
