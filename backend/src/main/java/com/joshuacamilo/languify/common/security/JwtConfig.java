package com.joshuacamilo.languify.common.security;

import com.nimbusds.jose.jwk.source.ImmutableSecret;
import java.util.Base64;
import javax.crypto.SecretKey;
import javax.crypto.spec.SecretKeySpec;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.security.oauth2.jose.jws.MacAlgorithm;
import org.springframework.security.oauth2.jwt.JwtDecoder;
import org.springframework.security.oauth2.jwt.JwtEncoder;
import org.springframework.security.oauth2.jwt.JwtValidators;
import org.springframework.security.oauth2.jwt.NimbusJwtDecoder;
import org.springframework.security.oauth2.jwt.NimbusJwtEncoder;
import org.springframework.security.oauth2.server.resource.authentication.JwtAuthenticationConverter;
import org.springframework.security.oauth2.server.resource.authentication.JwtGrantedAuthoritiesConverter;
import org.springframework.util.StringUtils;

/**
 * Beans de JWT: quem assina (encoder) e quem valida (decoder) os nossos tokens.
 *
 * <p>Usamos a implementação oficial do Spring Security (Nimbus) em vez de uma biblioteca à parte.
 * O mesmo {@link JwtDecoder} valida os tokens nos pedidos REST e no CONNECT do WebSocket.
 *
 * <p>Algoritmo: HS256 (HMAC com chave secreta partilhada). Chega para um único backend. Se um dia
 * houver vários serviços a validar tokens, troca-se por RS256 (par de chaves pública/privada).
 */
@Configuration
public class JwtConfig {

  /** Nome do claim onde guardamos os papéis do utilizador, ex.: ["USER"]. */
  public static final String ROLES_CLAIM = "roles";

  private final SecretKey secretKey;
  private final JwtProperties properties;

  public JwtConfig(JwtProperties properties) {
    this.properties = properties;
    this.secretKey = buildKey(properties.secret());
  }

  /** Falha logo no arranque se o segredo estiver em falta ou fraco (fail fast). */
  private static SecretKey buildKey(String base64Secret) {
    if (!StringUtils.hasText(base64Secret)) {
      throw new IllegalStateException(
          "JWT_SECRET não está definido. Gera um com: openssl rand -base64 48");
    }
    byte[] bytes;
    try {
      bytes = Base64.getDecoder().decode(base64Secret.trim());
    } catch (IllegalArgumentException e) {
      throw new IllegalStateException("JWT_SECRET tem de estar em Base64", e);
    }
    if (bytes.length < 32) {
      throw new IllegalStateException("JWT_SECRET tem de ter pelo menos 32 bytes (256 bits)");
    }
    return new SecretKeySpec(bytes, "HmacSHA256");
  }

  @Bean
  public JwtEncoder jwtEncoder() {
    return new NimbusJwtEncoder(new ImmutableSecret<>(secretKey));
  }

  @Bean
  public JwtDecoder jwtDecoder() {
    NimbusJwtDecoder decoder =
        NimbusJwtDecoder.withSecretKey(secretKey).macAlgorithm(MacAlgorithm.HS256).build();
    // Valida a expiração (exp/nbf) e que o token foi emitido por nós (iss).
    decoder.setJwtValidator(JwtValidators.createDefaultWithIssuer(properties.issuer()));
    return decoder;
  }

  /**
   * Converte um JWT válido num objeto de autenticação do Spring: o "sub" passa a ser o nome do
   * utilizador (o seu UUID) e o claim "roles" passa a authorities com o prefixo ROLE_.
   */
  @Bean
  public JwtAuthenticationConverter jwtAuthenticationConverter() {
    JwtGrantedAuthoritiesConverter authorities = new JwtGrantedAuthoritiesConverter();
    authorities.setAuthoritiesClaimName(ROLES_CLAIM);
    authorities.setAuthorityPrefix("ROLE_");

    JwtAuthenticationConverter converter = new JwtAuthenticationConverter();
    converter.setJwtGrantedAuthoritiesConverter(authorities);
    return converter;
  }
}
