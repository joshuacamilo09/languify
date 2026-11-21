package com.joshuacamilo.languify.common.security;

import java.time.Duration;
import org.springframework.boot.context.properties.ConfigurationProperties;
import org.springframework.boot.context.properties.bind.DefaultValue;

/**
 * Configuração dos tokens JWT (bloco {@code languify.security.jwt} do application.yml).
 *
 * @param secret chave HMAC em Base64 com pelo menos 32 bytes (gera com {@code openssl rand -base64
 *     48}). Vem SEMPRE de uma variável de ambiente, nunca do código.
 * @param issuer quem emite o token (claim "iss"), validado em cada pedido.
 * @param accessTokenTtl validade do access token. Curto (15 min) porque não dá para o revogar.
 * @param refreshTokenTtl validade do refresh token. Longo (30 dias), mas revogável na BD.
 */
@ConfigurationProperties(prefix = "languify.security.jwt")
public record JwtProperties(
    String secret,
    @DefaultValue("languify") String issuer,
    @DefaultValue("15m") Duration accessTokenTtl,
    @DefaultValue("30d") Duration refreshTokenTtl) {}
