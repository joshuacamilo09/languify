package com.joshuacamilo.languify.location;

import org.springframework.stereotype.Service;

/**
 * Prepara a localização de uma conversa a partir das coordenadas do telemóvel.
 *
 * <p>Privacidade: arredondamos as coordenadas a 3 casas decimais (~100 m). Chega para o mapa e
 * evita guardar a posição exata de alguém. Ver também o consentimento em {@code UserSettings}.
 */
@Service
public class LocationService {

  private final ReverseGeocoder reverseGeocoder;

  public LocationService(ReverseGeocoder reverseGeocoder) {
    this.reverseGeocoder = reverseGeocoder;
  }

  /**
   * Resolve a localização. Chamar FORA de transações: pode fazer um pedido HTTP externo.
   *
   * @param point coordenadas enviadas pela app (pode ser null)
   * @param consent se o utilizador autorizou guardar localização
   */
  public ResolvedLocation resolve(GeoPoint point, boolean consent) {
    if (!consent || point == null || point.latitude() == null || point.longitude() == null) {
      return ResolvedLocation.none();
    }
    double latitude = round(point.latitude());
    double longitude = round(point.longitude());
    return reverseGeocoder
        .reverse(latitude, longitude)
        .map(place -> new ResolvedLocation(latitude, longitude, place.city(), place.country()))
        .orElseGet(() -> new ResolvedLocation(latitude, longitude, null, null));
  }

  private static double round(double value) {
    return Math.round(value * 1000.0) / 1000.0;
  }
}
