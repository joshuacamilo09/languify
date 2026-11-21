package com.joshuacamilo.languify.common.security;

import java.util.List;
import org.springframework.boot.context.properties.ConfigurationProperties;
import org.springframework.boot.context.properties.bind.DefaultValue;

/**
 * Origens que podem chamar a API a partir de um browser (CORS) e abrir o WebSocket.
 *
 * <p>As apps móveis não enviam o header Origin, por isso isto só afeta clientes web (ex.: Swagger
 * noutra porta, um futuro painel em React). Aceita padrões como {@code http://localhost:*}.
 */
@ConfigurationProperties(prefix = "languify.security.cors")
public record CorsProperties(@DefaultValue("http://localhost:*") List<String> allowedOriginPatterns) {}
