package com.joshuacamilo.languify.common.ratelimit;

import org.springframework.boot.context.properties.ConfigurationProperties;
import org.springframework.boot.context.properties.bind.DefaultValue;

/**
 * Limites de pedidos por minuto (bloco {@code languify.rate-limit}).
 *
 * @param enabled liga/desliga o limitador global
 * @param authRequestsPerMinute limite por IP nas rotas /api/v1/auth/** (protege contra força bruta
 *     de passwords)
 * @param apiRequestsPerMinute limite por utilizador (ou IP, se anónimo) no resto da API
 */
@ConfigurationProperties(prefix = "languify.rate-limit")
public record RateLimitProperties(
    @DefaultValue("true") boolean enabled,
    @DefaultValue("20") int authRequestsPerMinute,
    @DefaultValue("300") int apiRequestsPerMinute) {}
