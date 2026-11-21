package com.joshuacamilo.languify.user;

import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.delete;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.patch;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.put;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import com.joshuacamilo.languify.auth.dto.AuthResponse;
import com.joshuacamilo.languify.conversation.dto.ConversationResponse;
import com.joshuacamilo.languify.support.AbstractIntegrationTest;
import java.util.Map;
import org.junit.jupiter.api.Test;
import org.springframework.http.HttpHeaders;
import org.springframework.http.MediaType;
import org.springframework.test.web.servlet.MvcResult;

/** Perfil, definições, pesquisa, exportação RGPD e eliminação de conta. */
class UserAccountIntegrationTest extends AbstractIntegrationTest {

  @Test
  void updateProfileAndSettings() throws Exception {
    AuthResponse ana = register("Ana", "pt-PT");

    mockMvc
        .perform(
            patch("/api/v1/users/me")
                .header(HttpHeaders.AUTHORIZATION, bearer(ana))
                .contentType(MediaType.APPLICATION_JSON)
                .content(json(Map.of("name", "Ana Silva", "nativeLanguage", "pt-BR"))))
        .andExpect(status().isOk())
        .andExpect(jsonPath("$.name").value("Ana Silva"))
        .andExpect(jsonPath("$.nativeLanguage").value("pt-BR"));

    mockMvc
        .perform(
            put("/api/v1/users/me/settings")
                .header(HttpHeaders.AUTHORIZATION, bearer(ana))
                .contentType(MediaType.APPLICATION_JSON)
                .content(
                    json(
                        Map.of(
                            "voiceType", "MALE",
                            "themeMode", "DARK",
                            "autoPlayTts", false,
                            "locationConsent", true,
                            "contextAwareTranslation", false))))
        .andExpect(status().isOk())
        .andExpect(jsonPath("$.voiceType").value("MALE"))
        .andExpect(jsonPath("$.locationConsent").value(true));
  }

  @Test
  void unsupportedLanguageIsRejected() throws Exception {
    AuthResponse ana = register("Ana", "pt-PT");
    mockMvc
        .perform(
            patch("/api/v1/users/me")
                .header(HttpHeaders.AUTHORIZATION, bearer(ana))
                .contentType(MediaType.APPLICATION_JSON)
                .content(json(Map.of("nativeLanguage", "klingon"))))
        .andExpect(status().isBadRequest());
  }

  @Test
  void searchFindsPeopleByName() throws Exception {
    AuthResponse ana = register("Ana", "pt-PT");
    register("Zacarias Unico", "it-IT");

    mockMvc
        .perform(
            get("/api/v1/users/search").param("q", "zacarias").header(HttpHeaders.AUTHORIZATION, bearer(ana)))
        .andExpect(status().isOk())
        .andExpect(jsonPath("$[0].name").value("Zacarias Unico"))
        .andExpect(jsonPath("$[0].email").doesNotExist());
  }

  @Test
  void exportContainsConversationsAndDeleteRemovesAccount() throws Exception {
    AuthResponse ana = register("Ana", "pt-PT");
    AuthResponse ben = register("Ben", "en-US");
    MvcResult created =
        mockMvc
            .perform(
                post("/api/v1/conversations/remote")
                    .header(HttpHeaders.AUTHORIZATION, bearer(ana))
                    .contentType(MediaType.APPLICATION_JSON)
                    .content(json(Map.of("inviteeId", ben.user().id()))))
            .andExpect(status().isCreated())
            .andReturn();
    ConversationResponse conversation = read(created, ConversationResponse.class);

    mockMvc
        .perform(get("/api/v1/users/me/export").header(HttpHeaders.AUTHORIZATION, bearer(ana)))
        .andExpect(status().isOk())
        .andExpect(jsonPath("$.profile.name").value("Ana"))
        .andExpect(jsonPath("$.conversations[0].id").value(conversation.id().toString()));

    mockMvc
        .perform(delete("/api/v1/users/me").header(HttpHeaders.AUTHORIZATION, bearer(ana)))
        .andExpect(status().isNoContent());

    // Já não consegue fazer login...
    mockMvc
        .perform(
            post("/api/v1/auth/login")
                .contentType(MediaType.APPLICATION_JSON)
                .content(json(Map.of("email", ana.user().email(), "password", "password123"))))
        .andExpect(status().isUnauthorized());

    // ...e o Ben continua com o histórico, mas a Ana aparece como "Conta eliminada".
    mockMvc
        .perform(
            get("/api/v1/conversations/" + conversation.id()).header(HttpHeaders.AUTHORIZATION, bearer(ben)))
        .andExpect(status().isOk())
        .andExpect(jsonPath("$.participants[?(@.displayName == 'Conta eliminada')]").exists());
  }
}
