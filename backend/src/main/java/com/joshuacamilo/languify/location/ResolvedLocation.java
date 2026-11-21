package com.joshuacamilo.languify.location;

/**
 * Localização pronta a guardar numa conversa: coordenadas (arredondadas) + cidade/país.
 * Todos os campos são null quando não há localização.
 */
public record ResolvedLocation(Double latitude, Double longitude, String city, String country) {

  public static ResolvedLocation none() {
    return new ResolvedLocation(null, null, null, null);
  }
}
