package com.joshuacamilo.languify.auth.social;

import java.util.List;
import org.springframework.boot.context.properties.ConfigurationProperties;

/**
 * IDs de cliente OAuth aceites (bloco {@code languify.security.oidc}).
 *
 * <p>O ID token tem um claim "aud" (audience) que diz para que app foi emitido. Só aceitamos
 * tokens emitidos para as NOSSAS apps. Sem isto, um token do Google emitido para outra app
 * qualquer servia para entrar no Languify.
 *
 * @param googleClientIds IDs de cliente do Google (normalmente o "Web client ID", usado como
 *     serverClientId no Flutter, e o iOS client ID)
 * @param appleClientIds o bundle id da app iOS (ex.: com.joshuacamilo.languify)
 */
@ConfigurationProperties(prefix = "languify.security.oidc")
public record OidcProperties(List<String> googleClientIds, List<String> appleClientIds) {

  public OidcProperties {
    googleClientIds = clean(googleClientIds);
    appleClientIds = clean(appleClientIds);
  }

  private static List<String> clean(List<String> values) {
    return values == null
        ? List.of()
        : values.stream().filter(v -> v != null && !v.isBlank()).map(String::trim).toList();
  }
}
