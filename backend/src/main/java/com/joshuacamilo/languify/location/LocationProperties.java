package com.joshuacamilo.languify.location;

import org.springframework.boot.context.properties.ConfigurationProperties;
import org.springframework.boot.context.properties.bind.DefaultValue;

/**
 * Configuração da geocodificação inversa (coordenadas → cidade/país).
 *
 * @param reverseGeocodingEnabled se false, guardamos só as coordenadas
 * @param nominatimUrl servidor Nominatim (OpenStreetMap). O público é grátis, mas tem um limite
 *     de 1 pedido/segundo e exige um User-Agent que identifique a app.
 * @param userAgent identificação da app enviada ao Nominatim
 */
@ConfigurationProperties(prefix = "languify.location")
public record LocationProperties(
    @DefaultValue("false") boolean reverseGeocodingEnabled,
    @DefaultValue("https://nominatim.openstreetmap.org") String nominatimUrl,
    @DefaultValue("Languify/1.0") String userAgent) {}
