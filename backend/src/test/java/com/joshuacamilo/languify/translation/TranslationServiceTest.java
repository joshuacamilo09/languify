package com.joshuacamilo.languify.translation;

import static org.assertj.core.api.Assertions.assertThat;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.mock;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;

import com.joshuacamilo.languify.language.SupportedLanguage;
import io.github.resilience4j.circuitbreaker.CircuitBreakerRegistry;
import io.github.resilience4j.retry.RetryConfig;
import io.github.resilience4j.retry.RetryRegistry;
import io.micrometer.core.instrument.simple.SimpleMeterRegistry;
import java.time.Duration;
import java.util.List;
import java.util.Optional;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;

/**
 * Testes unitários (sem Spring, sem BD) da lógica de fallback do {@link TranslationService}.
 * Correm em milissegundos.
 */
class TranslationServiceTest {

  private TranslationCache cache;

  @BeforeEach
  void setUp() {
    cache = mock(TranslationCache.class);
    when(cache.get(any())).thenReturn(Optional.empty());
  }

  @Test
  void fallsBackToTheNextProviderWhenOneFails() {
    TranslationService service =
        service(List.of("deepl", "libre"), new FailingProvider("deepl"), new FixedProvider("libre", "Hello"));

    TranslationOutcome outcome = service.translate(request("Olá"));

    assertThat(outcome.translatedText()).isEqualTo("Hello");
    assertThat(outcome.provider()).isEqualTo("libre");
    assertThat(outcome.fallback()).isFalse();
  }

  @Test
  void returnsOriginalTextWhenEverythingFails() {
    TranslationService service = service(List.of("deepl"), new FailingProvider("deepl"));

    TranslationOutcome outcome = service.translate(request("Olá"));

    assertThat(outcome.translatedText()).isEqualTo("Olá");
    assertThat(outcome.provider()).isEqualTo("none");
    assertThat(outcome.fallback()).isTrue();
  }

  @Test
  void sameLanguageSkipsProviders() {
    FixedProvider provider = new FixedProvider("deepl", "não devia ser chamado");
    TranslationService service = service(List.of("deepl"), provider);

    TranslationOutcome outcome =
        service.translate(
            TranslationRequest.simple("Olá", SupportedLanguage.PT_PT, SupportedLanguage.PT_PT));

    assertThat(outcome.provider()).isEqualTo("same-language");
    assertThat(provider.calls).isZero();
  }

  @Test
  void cacheHitSkipsProviders() {
    when(cache.get(any()))
        .thenReturn(Optional.of(new TranslationCache.CachedTranslation("Hi", SupportedLanguage.PT_PT, "deepl")));
    FixedProvider provider = new FixedProvider("deepl", "não devia ser chamado");
    TranslationService service = service(List.of("deepl"), provider);

    TranslationOutcome outcome = service.translate(request("Olá"));

    assertThat(outcome.provider()).isEqualTo("cache");
    assertThat(outcome.translatedText()).isEqualTo("Hi");
    assertThat(provider.calls).isZero();
  }

  @Test
  void requestsWithContextAreNotCached() {
    TranslationService service = service(List.of("deepl"), new FixedProvider("deepl", "Hello"));

    service.translate(
        new TranslationRequest(
            "Olá", SupportedLanguage.PT_PT, SupportedLanguage.EN_US, List.of("Ben: Hi there")));

    verify(cache, never()).get(any());
    verify(cache, never()).put(any(), any(), any());
  }

  // ---------------------------------------------------------------- helpers

  private TranslationService service(List<String> order, TranslationProvider... providers) {
    TranslationProperties properties =
        new TranslationProperties(
            order,
            Duration.ofDays(1),
            new TranslationProperties.Deepl(null, "http://localhost"),
            new TranslationProperties.LibreTranslate(null, null));
    return new TranslationService(
        List.of(providers),
        properties,
        cache,
        CircuitBreakerRegistry.ofDefaults(),
        RetryRegistry.of(RetryConfig.custom().maxAttempts(1).build()),
        new SimpleMeterRegistry());
  }

  private static TranslationRequest request(String text) {
    return TranslationRequest.simple(text, SupportedLanguage.PT_PT, SupportedLanguage.EN_US);
  }

  /** Fornecedor de teste que responde sempre o mesmo texto. */
  private static final class FixedProvider implements TranslationProvider {
    private final String name;
    private final String answer;
    int calls;

    FixedProvider(String name, String answer) {
      this.name = name;
      this.answer = answer;
    }

    @Override
    public String name() {
      return name;
    }

    @Override
    public boolean isAvailable() {
      return true;
    }

    @Override
    public TranslationResult translate(TranslationRequest request) {
      calls++;
      return new TranslationResult(answer, request.source());
    }
  }

  /** Fornecedor de teste que falha sempre (simula uma API em baixo). */
  private record FailingProvider(String name) implements TranslationProvider {
    @Override
    public boolean isAvailable() {
      return true;
    }

    @Override
    public TranslationResult translate(TranslationRequest request) {
      throw new IllegalStateException("API em baixo");
    }
  }
}
