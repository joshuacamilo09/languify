package com.joshuacamilo.languify.translation.provider;

import com.fasterxml.jackson.annotation.JsonIgnoreProperties;
import com.fasterxml.jackson.annotation.JsonInclude;
import com.fasterxml.jackson.annotation.JsonProperty;
import com.joshuacamilo.languify.language.SupportedLanguage;
import com.joshuacamilo.languify.translation.TranslationProperties;
import com.joshuacamilo.languify.translation.TranslationProvider;
import com.joshuacamilo.languify.translation.TranslationRequest;
import com.joshuacamilo.languify.translation.TranslationResult;
import java.util.List;
import org.springframework.http.HttpHeaders;
import org.springframework.http.MediaType;
import org.springframework.stereotype.Component;
import org.springframework.util.StringUtils;
import org.springframework.web.client.RestClient;

/**
 * Tradução com a API do DeepL (https://developers.deepl.com).
 *
 * <p>Pedido: {@code POST /v2/translate} com {@code {"text": ["..."], "target_lang": "EN-US"}} e o
 * header {@code Authorization: DeepL-Auth-Key <chave>}. Contas grátis usam api-free.deepl.com.
 */
@Component
public class DeeplTranslationProvider implements TranslationProvider {

  private final String apiKey;
  private final RestClient client;

  public DeeplTranslationProvider(TranslationProperties properties, RestClient.Builder builder) {
    this.apiKey = properties.deepl().apiKey();
    this.client = builder.baseUrl(properties.deepl().baseUrl()).build();
  }

  @Override
  public String name() {
    return "deepl";
  }

  @Override
  public boolean isAvailable() {
    return StringUtils.hasText(apiKey);
  }

  @Override
  public TranslationResult translate(TranslationRequest request) {
    DeeplRequest body =
        new DeeplRequest(
            List.of(request.text()),
            request.target().deeplTargetCode(),
            request.source() == null ? null : request.source().deeplSourceCode());

    DeeplResponse response =
        client
            .post()
            .uri("/v2/translate")
            .header(HttpHeaders.AUTHORIZATION, "DeepL-Auth-Key " + apiKey)
            .contentType(MediaType.APPLICATION_JSON)
            .body(body)
            .retrieve()
            .body(DeeplResponse.class);

    if (response == null || response.translations() == null || response.translations().isEmpty()) {
      throw new IllegalStateException("Resposta vazia do DeepL");
    }
    DeeplResponse.Translation translation = response.translations().get(0);
    return new TranslationResult(
        translation.text(),
        SupportedLanguage.fromIsoCode(translation.detectedSourceLanguage()).orElse(request.source()));
  }

  /** Corpo do pedido. {@code source_lang} só é enviado quando sabemos a língua de origem. */
  @JsonInclude(JsonInclude.Include.NON_NULL)
  record DeeplRequest(
      List<String> text,
      @JsonProperty("target_lang") String targetLang,
      @JsonProperty("source_lang") String sourceLang) {}

  @JsonIgnoreProperties(ignoreUnknown = true)
  record DeeplResponse(List<Translation> translations) {

    @JsonIgnoreProperties(ignoreUnknown = true)
    record Translation(
        @JsonProperty("detected_source_language") String detectedSourceLanguage, String text) {}
  }
}
