package com.joshuacamilo.languify.common.security;

import com.joshuacamilo.languify.common.error.ApiException;
import java.security.Principal;
import java.util.UUID;

/**
 * Extrai o id do utilizador a partir do principal autenticado.
 *
 * <p>Nos nossos JWT o "sub" é o UUID do utilizador, e o Spring usa o "sub" como nome do principal.
 * Usado no REST ({@link CurrentUserIdArgumentResolver}) e no WebSocket (onde os métodos recebem um
 * {@link Principal}).
 */
public final class AuthenticatedUser {

  private AuthenticatedUser() {}

  public static UUID idOf(Principal principal) {
    if (principal == null || principal.getName() == null) {
      throw ApiException.unauthorized("Autenticação necessária");
    }
    try {
      return UUID.fromString(principal.getName());
    } catch (IllegalArgumentException e) {
      throw ApiException.unauthorized("Token com identificador inválido");
    }
  }
}
