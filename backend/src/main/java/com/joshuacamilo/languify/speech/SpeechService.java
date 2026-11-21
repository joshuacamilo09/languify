package com.joshuacamilo.languify.speech;

import com.joshuacamilo.languify.common.error.ApiException;
import com.joshuacamilo.languify.language.SupportedLanguage;
import io.github.resilience4j.circuitbreaker.CallNotPermittedException;
import io.github.resilience4j.circuitbreaker.CircuitBreaker;
import io.github.resilience4j.circuitbreaker.CircuitBreakerRegistry;
import io.micrometer.core.instrument.MeterRegistry;
import io.micrometer.core.instrument.Timer;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.stereotype.Service;

/**
 * Fachada da transcrição: chama o fornecedor ativo com circuit breaker e métricas.
 *
 * <p>Ao contrário da tradução, aqui não há "texto original" para usar como fallback: se o STT
 * falhar, devolvemos 503 e a app mostra "tenta outra vez".
 */
@Service
public class SpeechService {

  private static final Logger log = LoggerFactory.getLogger(SpeechService.class);

  private final SpeechToTextProvider provider;
  private final CircuitBreaker circuitBreaker;
  private final MeterRegistry meterRegistry;

  public SpeechService(
      SpeechToTextProvider provider,
      CircuitBreakerRegistry circuitBreakers,
      MeterRegistry meterRegistry) {
    this.provider = provider;
    this.circuitBreaker = circuitBreakers.circuitBreaker("speech-" + provider.name());
    this.meterRegistry = meterRegistry;
    log.info("Fornecedor de transcrição: {}", provider.name());
  }

  public TranscriptionResult transcribe(AudioInput audio, SupportedLanguage languageHint) {
    Timer.Sample sample = Timer.start(meterRegistry);
    try {
      return circuitBreaker.executeSupplier(() -> provider.transcribe(audio, languageHint));
    } catch (CallNotPermittedException e) {
      throw ApiException.serviceUnavailable(
          "speech_unavailable", "A transcrição está temporariamente indisponível");
    } catch (RuntimeException e) {
      log.warn("Transcrição falhou: {}", e.getMessage());
      throw ApiException.serviceUnavailable(
          "speech_failed", "Não foi possível transcrever o áudio. Tenta novamente.");
    } finally {
      sample.stop(meterRegistry.timer("languify.speech.latency", "provider", provider.name()));
    }
  }
}
