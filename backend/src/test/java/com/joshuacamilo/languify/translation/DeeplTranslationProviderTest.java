package com.joshuacamilo.languify.translation;

import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.test.web.client.match.MockRestRequestMatchers.header;
import static org.springframework.test.web.client.match.MockRestRequestMatchers.jsonPath;
import static org.springframework.test.web.client.match.MockRestRequestMatchers.method;
import static org.springframework.test.web.client.match.MockRestRequestMatchers.requestTo;
import static org.springframework.test.web.client.response.MockRestResponseCreators.withSuccess;

import com.joshuacamilo.languify.language.SupportedLanguage;
import com.joshuacamilo.languify.translation.provider.DeeplTranslationProvider;
import java.time.Duration;
import java.util.List;
import org.junit.jupiter.api.Test;
import org.springframework.http.HttpMethod;
import org.springframework.http.MediaType;
import org.springframework.test.web.client.MockRestServiceServer;
import org.springframework.web.client.RestClient;

/**
 * Testa o contrato HTTP com o DeepL sem chamar a API real: o {@link MockRestServiceServer}
 * interceta o pedido, verifica o formato e devolve uma resposta preparada.
 */
class DeeplTranslationProviderTest {

  @Test
  void sendsTheRightRequestAndParsesTheResponse() {
    RestClient.Builder builder = RestClient.builder();
    MockRestServiceServer server = MockRestServiceServer.bindTo(builder).build();
    DeeplTranslationProvider provider =
        new DeeplTranslationProvider(
            new TranslationProperties(
                List.of("deepl"),
                Duration.ofDays(1),
                new TranslationProperties.Deepl("chave-teste", "https://api-free.deepl.com"),
                new TranslationProperties.LibreTranslate(null, null)),
            builder);

    server
        .expect(requestTo("https://api-free.deepl.com/v2/translate"))
        .andExpect(method(HttpMethod.POST))
        .andExpect(header("Authorization", "DeepL-Auth-Key chave-teste"))
        .andExpect(jsonPath("$.text[0]").value("Bom dia"))
        .andExpect(jsonPath("$.target_lang").value("EN-US"))
        .andExpect(jsonPath("$.source_lang").value("PT"))
        .andRespond(
            withSuccess(
                "{\"translations\":[{\"detected_source_language\":\"PT\",\"text\":\"Good morning\"}]}",
                MediaType.APPLICATION_JSON));

    TranslationResult result =
        provider.translate(
            TranslationRequest.simple("Bom dia", SupportedLanguage.PT_PT, SupportedLanguage.EN_US));

    assertThat(result.text()).isEqualTo("Good morning");
    assertThat(result.detectedSource()).isEqualTo(SupportedLanguage.PT_PT);
    server.verify();
  }

  @Test
  void isUnavailableWithoutApiKey() {
    DeeplTranslationProvider provider =
        new DeeplTranslationProvider(
            new TranslationProperties(
                List.of("deepl"),
                Duration.ofDays(1),
                new TranslationProperties.Deepl("", "https://api-free.deepl.com"),
                new TranslationProperties.LibreTranslate(null, null)),
            RestClient.builder());
    assertThat(provider.isAvailable()).isFalse();
  }
}
