package com.joshuacamilo.languify.auth.social;

import com.joshuacamilo.languify.common.error.ApiException;
import java.util.Collection;
import java.util.List;
import java.util.Set;
import org.springframework.security.oauth2.core.DelegatingOAuth2TokenValidator;
import org.springframework.security.oauth2.core.OAuth2TokenValidator;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.security.oauth2.jwt.JwtClaimNames;
import org.springframework.security.oauth2.jwt.JwtClaimValidator;
import org.springframework.security.oauth2.jwt.JwtDecoder;
import org.springframework.security.oauth2.jwt.JwtException;
import org.springframework.security.oauth2.jwt.JwtTimestampValidator;
import org.springframework.security.oauth2.jwt.NimbusJwtDecoder;
import org.springframework.stereotype.Component;

/**
 * Valida ID tokens do Google e da Apple.
 *
 * <p>Ambos são JWT assinados com RS256. As chaves públicas estão publicadas num URL (JWKS); o
 * {@link NimbusJwtDecoder} descarrega-as, guarda-as em cache e verifica a assinatura. Depois
 * validamos:
 *
 * <ul>
 *   <li>{@code exp}/{@code nbf}: o token não expirou;
 *   <li>{@code iss}: foi mesmo emitido pelo Google/Apple;
 *   <li>{@code aud}: foi emitido para a NOSSA app.
 * </ul>
 *
 * <p>Substitui a biblioteca do Google do projeto antigo (que usava a {@code JacksonFactory},
 * obsoleta) e permite tratar Google e Apple com o mesmo código.
 */
@Component
public class SocialTokenVerifier {

  private static final String GOOGLE_JWKS = "https://www.googleapis.com/oauth2/v3/certs";
  private static final Set<String> GOOGLE_ISSUERS =
      Set.of("https://accounts.google.com", "accounts.google.com");
  private static final String APPLE_JWKS = "https://appleid.apple.com/auth/keys";
  private static final Set<String> APPLE_ISSUERS = Set.of("https://appleid.apple.com");

  private final OidcProperties properties;
  private final JwtDecoder googleDecoder;
  private final JwtDecoder appleDecoder;

  public SocialTokenVerifier(OidcProperties properties) {
    this.properties = properties;
    this.googleDecoder = buildDecoder(GOOGLE_JWKS, GOOGLE_ISSUERS, properties.googleClientIds());
    this.appleDecoder = buildDecoder(APPLE_JWKS, APPLE_ISSUERS, properties.appleClientIds());
  }

  private static JwtDecoder buildDecoder(String jwksUri, Set<String> issuers, List<String> audiences) {
    NimbusJwtDecoder decoder = NimbusJwtDecoder.withJwkSetUri(jwksUri).build();
    OAuth2TokenValidator<Jwt> issuerValidator =
        new JwtClaimValidator<Object>(
            JwtClaimNames.ISS, iss -> iss != null && issuers.contains(iss.toString()));
    OAuth2TokenValidator<Jwt> audienceValidator =
        new JwtClaimValidator<Collection<String>>(
            JwtClaimNames.AUD, aud -> aud != null && aud.stream().anyMatch(audiences::contains));
    decoder.setJwtValidator(
        new DelegatingOAuth2TokenValidator<>(
            new JwtTimestampValidator(), issuerValidator, audienceValidator));
    return decoder;
  }

  public SocialIdentity verify(SocialProvider provider, String idToken) {
    List<String> audiences =
        provider == SocialProvider.GOOGLE
            ? properties.googleClientIds()
            : properties.appleClientIds();
    if (audiences.isEmpty()) {
      throw ApiException.serviceUnavailable(
          "social_login_disabled",
          "O login com " + (provider == SocialProvider.GOOGLE ? "Google" : "Apple")
              + " não está configurado neste servidor");
    }

    Jwt jwt;
    try {
      jwt = (provider == SocialProvider.GOOGLE ? googleDecoder : appleDecoder).decode(idToken);
    } catch (JwtException e) {
      throw ApiException.unauthorized("Token de login inválido ou expirado");
    }

    String email = jwt.getClaimAsString("email");
    if (email == null || email.isBlank()) {
      throw ApiException.badRequest("A conta não partilhou o email; não é possível continuar");
    }
    // O Google envia true/false (booleano); a Apple às vezes envia "true" (texto).
    boolean emailVerified = Boolean.parseBoolean(String.valueOf(jwt.getClaims().get("email_verified")));
    return new SocialIdentity(provider, jwt.getSubject(), email, emailVerified, jwt.getClaimAsString("name"));
  }
}
