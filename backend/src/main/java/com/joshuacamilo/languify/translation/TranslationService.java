package com.joshuacamilo.languify.translation;

import io.github.resilience4j.circuitbreaker.CircuitBreaker;
import io.github.resilience4j.circuitbreaker.CircuitBreakerRegistry;
import io.github.resilience4j.retry.Retry;
import io.github.resilience4j.retry.RetryRegistry;
import io.micrometer.core.instrument.MeterRegistry;
import io.micrometer.core.instrument.Timer;
import java.time.Duration;
import java.util.ArrayList;
import java.util.List;
import java.util.Map;
import java.util.Optional;
import java.util.function.Function;
import java.util.function.Supplier;
import java.util.stream.Collectors;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.stereotype.Service;

/**
 * Orquestrador da tradução. É aqui que vive a lógica de resiliência.
 *
 * <p>Para cada pedido:
 *
 * <ol>
 *   <li>Mesma língua de origem e destino? Devolve o texto tal como está.
 *   <li>Está em cache? Devolve a cache.
 *   <li>Tenta os fornecedores pela ordem configurada. Cada chamada passa por um <b>retry</b>
 *       (tenta outra vez em erros temporários) e por um <b>circuit breaker</b> (se um fornecedor
 *       falha muito, deixamos de o chamar durante 30 s e passamos logo ao seguinte, em vez de
 *       esperar timeouts).
 *   <li>Se todos falharem, devolvemos o texto original marcado como {@code fallback}: a conversa
 *       continua, nunca rebenta por causa da tradução.
 * </ol>
 *
 * <p>Métricas (Prometheus): {@code languify.translation.latency} por fornecedor, falhas e cache
 * hits.
 */
@Service
public class TranslationService {

  private static final Logger log = LoggerFactory.getLogger(TranslationService.class);

  private final List<TranslationProvider> orderedProviders;
  private final TranslationCache cache;
  private final CircuitBreakerRegistry circuitBreakers;
  private final RetryRegistry retries;
  private final MeterRegistry meterRegistry;

  public TranslationService(
      List<TranslationProvider> providers,
      TranslationProperties properties,
      TranslationCache cache,
      CircuitBreakerRegistry circuitBreakers,
      RetryRegistry retries,
      MeterRegistry meterRegistry) {
    this.cache = cache;
    this.circuitBreakers = circuitBreakers;
    this.retries = retries;
    this.meterRegistry = meterRegistry;
    this.orderedProviders = order(providers, properties.providers());
    log.info(
        "Fornecedores de tradução (por ordem): {}",
        orderedProviders.stream().map(p -> p.name() + (p.isAvailable() ? "" : " (sem configuração)")).toList());
  }

  /** Ordena os fornecedores segundo a lista da configuração; ignora nomes desconhecidos. */
  private static List<TranslationProvider> order(
      List<TranslationProvider> providers, List<String> configuredOrder) {
    Map<String, TranslationProvider> byName =
        providers.stream().collect(Collectors.toMap(TranslationProvider::name, Function.identity()));
    List<TranslationProvider> ordered = new ArrayList<>();
    for (String name : configuredOrder) {
      TranslationProvider provider = byName.get(name.trim());
      if (provider == null) {
        log.warn("Fornecedor de tradução desconhecido na configuração: {}", name);
      } else {
        ordered.add(provider);
      }
    }
    return List.copyOf(ordered);
  }

  public TranslationOutcome translate(TranslationRequest request) {
    if (request.source() != null && request.source() == request.target()) {
      return new TranslationOutcome(request.text(), request.source(), "same-language", 0, false);
    }

    boolean cacheable = !request.hasContext();
    if (cacheable) {
      Optional<TranslationCache.CachedTranslation> cached = cache.get(request);
      if (cached.isPresent()) {
        meterRegistry.counter("languify.translation.cache.hits").increment();
        return new TranslationOutcome(cached.get().text(), cached.get().detectedSource(), "cache", 0, false);
      }
    }

    for (TranslationProvider provider : orderedProviders) {
      if (!provider.isAvailable() || !provider.supports(request)) {
        continue;
      }
      long start = System.nanoTime();
      try {
        TranslationResult result = callWithResilience(provider, request);
        Duration elapsed = Duration.ofNanos(System.nanoTime() - start);
        Timer.builder("languify.translation.latency")
            .tag("provider", provider.name())
            .register(meterRegistry)
            .record(elapsed);
        if (cacheable) {
          cache.put(request, result, provider.name());
        }
        return new TranslationOutcome(
            result.text(), result.detectedSource(), provider.name(), (int) elapsed.toMillis(), false);
      } catch (Exception e) {
        meterRegistry.counter("languify.translation.failures", "provider", provider.name()).increment();
        log.warn("Fornecedor de tradução '{}' falhou: {}", provider.name(), e.getMessage());
      }
    }

    log.error("Todos os fornecedores de tradução falharam; a devolver o texto original");
    return new TranslationOutcome(request.text(), null, "none", 0, true);
  }

  /** Envolve a chamada num retry e num circuit breaker com o nome do fornecedor. */
  private TranslationResult callWithResilience(
      TranslationProvider provider, TranslationRequest request) {
    String name = "translation-" + provider.name();
    CircuitBreaker circuitBreaker = circuitBreakers.circuitBreaker(name);
    Retry retry = retries.retry(name);
    Supplier<TranslationResult> call = () -> provider.translate(request);
    return circuitBreaker.executeSupplier(Retry.decorateSupplier(retry, call));
  }
}
