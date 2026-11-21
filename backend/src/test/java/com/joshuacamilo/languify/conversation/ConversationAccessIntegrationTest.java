package com.joshuacamilo.languify.conversation;

import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.delete;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import com.joshuacamilo.languify.auth.dto.AuthResponse;
import com.joshuacamilo.languify.conversation.dto.ConversationResponse;
import com.joshuacamilo.languify.support.AbstractIntegrationTest;
import java.util.Map;
import org.junit.jupiter.api.Test;
import org.springframework.http.HttpHeaders;
import org.springframework.http.MediaType;
import org.springframework.test.web.servlet.MvcResult;

/**
 * Autorização das conversas: quem não participa não vê, não lê e não escreve.
 *
 * <p>Estes testes provam que os buracos do projeto antigo (IDs no URL sem verificação de dono)
 * estão fechados.
 */
class ConversationAccessIntegrationTest extends AbstractIntegrationTest {

  @Test
  void creatingTwiceReturnsTheSameActiveConversation() throws Exception {
    AuthResponse ana = register("Ana", "pt-PT");
    AuthResponse ben = register("Ben", "en-US");

    ConversationResponse first = createRemote(ana, ben, 201);
    ConversationResponse second = createRemote(ana, ben, 200);

    assertThat(second.id()).isEqualTo(first.id());
    assertThat(first.participants()).hasSize(2);
    assertThat(first.myParticipantId()).isNotNull();
  }

  @Test
  void outsidersGet404Everywhere() throws Exception {
    AuthResponse ana = register("Ana", "pt-PT");
    AuthResponse ben = register("Ben", "en-US");
    AuthResponse eve = register("Eve", "fr-FR");
    ConversationResponse conversation = createRemote(ana, ben, 201);
    String base = "/api/v1/conversations/" + conversation.id();

    mockMvc.perform(get(base).header(HttpHeaders.AUTHORIZATION, bearer(eve)))
        .andExpect(status().isNotFound());
    mockMvc.perform(get(base + "/messages").header(HttpHeaders.AUTHORIZATION, bearer(eve)))
        .andExpect(status().isNotFound());
    mockMvc
        .perform(
            post(base + "/messages")
                .header(HttpHeaders.AUTHORIZATION, bearer(eve))
                .contentType(MediaType.APPLICATION_JSON)
                .content(json(Map.of("text", "intrusa"))))
        .andExpect(status().isNotFound());
    mockMvc.perform(delete(base).header(HttpHeaders.AUTHORIZATION, bearer(eve)))
        .andExpect(status().isNotFound());
  }

  @Test
  void onlyTheCreatorCanDelete() throws Exception {
    AuthResponse ana = register("Ana", "pt-PT");
    AuthResponse ben = register("Ben", "en-US");
    ConversationResponse conversation = createRemote(ana, ben, 201);
    String base = "/api/v1/conversations/" + conversation.id();

    mockMvc.perform(delete(base).header(HttpHeaders.AUTHORIZATION, bearer(ben)))
        .andExpect(status().isForbidden());
    mockMvc.perform(delete(base).header(HttpHeaders.AUTHORIZATION, bearer(ana)))
        .andExpect(status().isNoContent());
    mockMvc.perform(get(base).header(HttpHeaders.AUTHORIZATION, bearer(ana)))
        .andExpect(status().isNotFound());
  }

  @Test
  void cannotStartConversationWithYourself() throws Exception {
    AuthResponse ana = register("Ana", "pt-PT");
    mockMvc
        .perform(
            post("/api/v1/conversations/remote")
                .header(HttpHeaders.AUTHORIZATION, bearer(ana))
                .contentType(MediaType.APPLICATION_JSON)
                .content(json(Map.of("inviteeId", ana.user().id()))))
        .andExpect(status().isBadRequest());
  }

  @Test
  void adminRoutesAreForbiddenForUsers() throws Exception {
    AuthResponse ana = register("Ana", "pt-PT");
    mockMvc.perform(get("/api/v1/admin/users").header(HttpHeaders.AUTHORIZATION, bearer(ana)))
        .andExpect(status().isForbidden());
  }

  private ConversationResponse createRemote(AuthResponse from, AuthResponse to, int expectedStatus)
      throws Exception {
    MvcResult result =
        mockMvc
            .perform(
                post("/api/v1/conversations/remote")
                    .header(HttpHeaders.AUTHORIZATION, bearer(from))
                    .contentType(MediaType.APPLICATION_JSON)
                    .content(json(Map.of("inviteeId", to.user().id()))))
            .andExpect(status().is(expectedStatus))
            .andReturn();
    return read(result, ConversationResponse.class);
  }
}
