package com.joshuacamilo.languify.user;

/** Papel do utilizador. Vai no JWT (claim "roles") e decide o acesso a /api/v1/admin/**. */
public enum Role {
  USER,
  ADMIN
}
