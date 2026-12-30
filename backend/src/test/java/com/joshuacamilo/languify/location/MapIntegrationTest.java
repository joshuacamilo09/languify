package com.joshuacamilo.languify.location;

import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.put;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import com.joshuacamilo.languify.auth.dto.AuthResponse;
import com.joshuacamilo.languify.support.AbstractIntegrationTest;
import java.util.Map;
import org.junit.jupiter.api.Test;
import org.springframework.http.HttpHeaders;
import org.springframework.http.MediaType;

/** Mapa: agrupamento e pesquisa por raio com PostGIS, sempre limitados às conversas do próprio. */
class MapIntegrationTest extends AbstractIntegrationTest {

  private static final String LISBON_AREA = "?minLat=38&minLng=-10&maxLat=39&maxLng=-9&zoom=5";

  @Test
  void clustersGroupNearbyConversationsOfTheUserOnly() throws Exception {
    AuthResponse ana = register("Ana", "pt-PT");
    AuthResponse eve = register("Eve", "en-US");
    allowLocation(ana);
    createConversationAt(ana, 38.711, -9.139);
    createConversationAt(ana, 38.712, -9.140);

    mockMvc
        .perform(
            get("/api/v1/map/clusters" + LISBON_AREA).header(HttpHeaders.AUTHORIZATION, bearer(ana)))
        .andExpect(status().isOk())
        .andExpect(jsonPath("$.length()").value(1))
        .andExpect(jsonPath("$[0].count").value(2));

    mockMvc
        .perform(
            get("/api/v1/map/clusters" + LISBON_AREA).header(HttpHeaders.AUTHORIZATION, bearer(eve)))
        .andExpect(status().isOk())
        .andExpect(jsonPath("$.length()").value(0));
  }

  @Test
  void nearbyRespectsTheRadius() throws Exception {
    AuthResponse ana = register("Ana", "pt-PT");
    allowLocation(ana);
    createConversationAt(ana, 38.711, -9.139); // Lisboa
    createConversationAt(ana, 41.150, -8.611); // Porto

    mockMvc
        .perform(
            get("/api/v1/map/nearby?lat=38.71&lng=-9.14&radiusKm=10")
                .header(HttpHeaders.AUTHORIZATION, bearer(ana)))
        .andExpect(status().isOk())
        .andExpect(jsonPath("$.length()").value(1));
  }

  private void allowLocation(AuthResponse user) throws Exception {
    mockMvc
        .perform(
            put("/api/v1/users/me/settings")
                .header(HttpHeaders.AUTHORIZATION, bearer(user))
                .contentType(MediaType.APPLICATION_JSON)
                .content(
                    json(
                        Map.of(
                            "voiceType", "FEMALE",
                            "themeMode", "SYSTEM",
                            "autoPlayTts", true,
                            "locationConsent", true,
                            "contextAwareTranslation", true))))
        .andExpect(status().isOk());
  }

  private void createConversationAt(AuthResponse user, double lat, double lng) throws Exception {
    mockMvc
        .perform(
            post("/api/v1/conversations/face-to-face")
                .header(HttpHeaders.AUTHORIZATION, bearer(user))
                .contentType(MediaType.APPLICATION_JSON)
                .content(
                    json(
                        Map.of(
                            "guestName", "Maria",
                            "guestLanguage", "es-ES",
                            "location", Map.of("latitude", lat, "longitude", lng)))))
        .andExpect(status().isCreated());
  }
}
