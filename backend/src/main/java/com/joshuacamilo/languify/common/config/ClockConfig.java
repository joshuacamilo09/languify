package com.joshuacamilo.languify.common.config;

import java.time.Clock;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;

/**
 * Expõe um {@link Clock} como bean.
 *
 * <p>Em vez de chamar {@code Instant.now()} espalhado pelo código, os serviços pedem as horas a
 * este relógio. Nos testes podemos trocar por um relógio fixo e controlar o tempo (ex.: testar
 * tokens expirados sem esperar 15 minutos).
 */
@Configuration
public class ClockConfig {

  @Bean
  public Clock clock() {
    return Clock.systemUTC();
  }
}
