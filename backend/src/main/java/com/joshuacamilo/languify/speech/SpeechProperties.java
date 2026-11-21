package com.joshuacamilo.languify.speech;

import org.springframework.boot.context.properties.ConfigurationProperties;
import org.springframework.boot.context.properties.bind.DefaultValue;

/**
 * Configuração da transcrição de voz (bloco {@code languify.speech}).
 *
 * @param provider "whisper" ou "mock"
 * @param maxFileSizeBytes tamanho máximo do ficheiro de áudio (10 MB ≈ vários minutos em AAC)
 */
@ConfigurationProperties(prefix = "languify.speech")
public record SpeechProperties(
    @DefaultValue("mock") String provider,
    @DefaultValue("10485760") long maxFileSizeBytes,
    @DefaultValue Whisper whisper) {

  /**
   * Qualquer API compatível com o endpoint /audio/transcriptions da OpenAI: a própria OpenAI,
   * Groq (muito rápido) ou um servidor Whisper local (ex.: faster-whisper-server).
   */
  public record Whisper(
      @DefaultValue("https://api.openai.com/v1") String baseUrl,
      String apiKey,
      @DefaultValue("whisper-1") String model) {}
}
