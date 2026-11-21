package com.joshuacamilo.languify.speech;

import com.fasterxml.jackson.annotation.JsonIgnoreProperties;
import com.joshuacamilo.languify.language.SupportedLanguage;
import org.springframework.boot.autoconfigure.condition.ConditionalOnProperty;
import org.springframework.core.io.ByteArrayResource;
import org.springframework.http.HttpHeaders;
import org.springframework.http.MediaType;
import org.springframework.stereotype.Component;
import org.springframework.util.LinkedMultiValueMap;
import org.springframework.util.MultiValueMap;
import org.springframework.util.StringUtils;
import org.springframework.web.client.RestClient;

/**
 * Transcrição com Whisper através de uma API compatível com a OpenAI.
 *
 * <p>Pedido multipart: {@code POST {base}/audio/transcriptions} com os campos {@code file}, {@code
 * model}, {@code language} e {@code response_format=json}. Resposta: {@code {"text": "..."}}.
 */
@Component
@ConditionalOnProperty(prefix = "languify.speech", name = "provider", havingValue = "whisper")
public class WhisperSpeechToTextProvider implements SpeechToTextProvider {

  private final SpeechProperties.Whisper config;
  private final RestClient client;

  public WhisperSpeechToTextProvider(SpeechProperties properties, RestClient.Builder builder) {
    this.config = properties.whisper();
    if (!StringUtils.hasText(config.apiKey())) {
      throw new IllegalStateException("STT_PROVIDER=whisper mas STT_API_KEY não está definido");
    }
    this.client = builder.baseUrl(config.baseUrl()).build();
  }

  @Override
  public String name() {
    return "whisper";
  }

  @Override
  public TranscriptionResult transcribe(AudioInput audio, SupportedLanguage languageHint) {
    MultiValueMap<String, Object> form = new LinkedMultiValueMap<>();
    form.add("file", new NamedByteArrayResource(audio.bytes(), audio.filename()));
    form.add("model", config.model());
    form.add("response_format", "json");
    if (languageHint != null) {
      form.add("language", languageHint.isoCode());
    }

    WhisperResponse response =
        client
            .post()
            .uri("/audio/transcriptions")
            .header(HttpHeaders.AUTHORIZATION, "Bearer " + config.apiKey())
            .contentType(MediaType.MULTIPART_FORM_DATA)
            .body(form)
            .retrieve()
            .body(WhisperResponse.class);

    return new TranscriptionResult(response == null ? "" : response.text());
  }

  @JsonIgnoreProperties(ignoreUnknown = true)
  record WhisperResponse(String text) {}

  /** O multipart precisa de um nome de ficheiro para o servidor reconhecer o formato. */
  private static final class NamedByteArrayResource extends ByteArrayResource {

    private final String filename;

    NamedByteArrayResource(byte[] bytes, String filename) {
      super(bytes);
      this.filename = filename;
    }

    @Override
    public String getFilename() {
      return filename;
    }
  }
}
