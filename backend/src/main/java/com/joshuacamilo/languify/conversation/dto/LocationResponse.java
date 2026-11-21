package com.joshuacamilo.languify.conversation.dto;

import com.joshuacamilo.languify.conversation.Conversation;

/**
 * Onde a conversa aconteceu. É null quando o utilizador não deu consentimento de localização.
 */
public record LocationResponse(Double latitude, Double longitude, String city, String country) {

  public static LocationResponse from(Conversation conversation) {
    if (conversation.getLatitude() == null || conversation.getLongitude() == null) {
      return null;
    }
    return new LocationResponse(
        conversation.getLatitude(),
        conversation.getLongitude(),
        conversation.getCity(),
        conversation.getCountry());
  }
}
