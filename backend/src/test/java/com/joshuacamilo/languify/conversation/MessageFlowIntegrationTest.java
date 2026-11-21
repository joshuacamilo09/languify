package com.joshuacamilo.languify.conversation;

import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.multipart;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import com.joshuacamilo.languify.auth.dto.AuthResponse;
import com.joshuacamilo.languify.conversation.dto.ConversationResponse;
import com.joshuacamilo.languify.conversation.dto.MessageResponse;
import com.joshuacamilo.languify.conversation.dto.ParticipantResponse;
import com.joshuacamilo.languify.support.AbstractIntegrationTest;
import java.nio.charset.StandardCharsets;
import java.util.Map;
import java.util.UUID;
import org.junit.jupiter.api.Test;
import org.springframework.http.HttpHeaders;
import org.springframework.http.MediaType;
import org.springframework.mock.web.MockMultipartFile;
import org.springframework.test.web.servlet.MvcResult;

/**
 * O fluxo principal: enviar → traduzir → guardar → listar → pesquisar.
 *
 * <p>No perfil de teste o tradutor é o "mock" ("[en-US] texto") e o STT também é falso, por isso
 * os resultados são previsíveis.
 */
class MessageFlowIntegrationTest extends AbstractIntegrationTest {

  @Test
  void textMessageIsTranslatedToTheOtherParticipantLanguage() throws Exception {
    AuthResponse ana = register("Ana", "pt-PT");
    AuthResponse ben = register("Ben", "en-US");
    ConversationResponse conversation = createRemote(ana, ben);

    MessageResponse message = sendText(ana, conversation.id(), "Olá, tudo bem?", null);

    assertThat(message.originalLanguage().code()).isEqualTo("pt-PT");
    assertThat(message.targetLanguage().code()).isEqualTo("en-US");
    assertThat(message.translatedText()).isEqualTo("[en-US] Olá, tudo bem?");
    assertThat(message.translationProvider()).isEqualTo("mock");

    // O Ben vê a mensagem na lista (mais recente primeiro).
    mockMvc
        .perform(
            get("/api/v1/conversations/" + conversation.id() + "/messages")
                .header(HttpHeaders.AUTHORIZATION, bearer(ben)))
        .andExpect(status().isOk())
        .andExpect(jsonPath("$.items[0].id").value(message.id().toString()))
        .andExpect(jsonPath("$.nextCursor").doesNotExist());
  }

  @Test
  void conversationListShowsLastMessageAndUnreadCount() throws Exception {
    AuthResponse ana = register("Ana", "pt-PT");
    AuthResponse ben = register("Ben", "en-US");
    ConversationResponse conversation = createRemote(ana, ben);
    sendText(ana, conversation.id(), "Primeira", null);
    sendText(ana, conversation.id(), "Segunda", null);

    mockMvc
        .perform(get("/api/v1/conversations").header(HttpHeaders.AUTHORIZATION, bearer(ben)))
        .andExpect(status().isOk())
        .andExpect(jsonPath("$.content[0].id").value(conversation.id().toString()))
        .andExpect(jsonPath("$.content[0].lastMessage.originalText").value("Segunda"))
        .andExpect(jsonPath("$.content[0].unreadCount").value(2));

    mockMvc
        .perform(
            post("/api/v1/conversations/" + conversation.id() + "/read")
                .header(HttpHeaders.AUTHORIZATION, bearer(ben)))
        .andExpect(status().isNoContent());

    mockMvc
        .perform(get("/api/v1/conversations").header(HttpHeaders.AUTHORIZATION, bearer(ben)))
        .andExpect(jsonPath("$.content[0].unreadCount").value(0));
  }

  @Test
  void historyFiltersByTypeAndSearchesByPersonOrLanguage() throws Exception {
    AuthResponse ana = register("Ana", "pt-PT");
    AuthResponse ben = register("Ben", "es-ES");
    ConversationResponse remote = createRemote(ana, ben);
    sendText(ana, remote.id(), "Olá", null);
    sendText(ana, remote.id(), "Tudo bem?", null);

    // O número de mensagens vem em cada conversa (o Histórico mostra "· 2 mensagens").
    mockMvc
        .perform(
            get("/api/v1/conversations")
                .param("type", "REMOTE")
                .header(HttpHeaders.AUTHORIZATION, bearer(ana)))
        .andExpect(status().isOk())
        .andExpect(jsonPath("$.content[0].id").value(remote.id().toString()))
        .andExpect(jsonPath("$.content[0].messageCount").value(2))
        .andExpect(jsonPath("$.totalElements").value(1));

    // Filtro "Cara-a-cara": esta conversa é remota, por isso não aparece.
    mockMvc
        .perform(
            get("/api/v1/conversations")
                .param("type", "FACE_TO_FACE")
                .header(HttpHeaders.AUTHORIZATION, bearer(ana)))
        .andExpect(jsonPath("$.content.length()").value(0));

    // Pesquisa pelo nome da pessoa e pelo nome da língua, em português.
    mockMvc
        .perform(get("/api/v1/conversations").param("q", "ben").header(HttpHeaders.AUTHORIZATION, bearer(ana)))
        .andExpect(jsonPath("$.content[0].id").value(remote.id().toString()));
    mockMvc
        .perform(
            get("/api/v1/conversations").param("q", "espanhol").header(HttpHeaders.AUTHORIZATION, bearer(ana)))
        .andExpect(jsonPath("$.content[0].id").value(remote.id().toString()));
    mockMvc
        .perform(
            get("/api/v1/conversations").param("q", "Tóquio").header(HttpHeaders.AUTHORIZATION, bearer(ana)))
        .andExpect(jsonPath("$.content.length()").value(0));

    // "%" é procurado literalmente, não como padrão que apanha tudo.
    mockMvc
        .perform(get("/api/v1/conversations").param("q", "%").header(HttpHeaders.AUTHORIZATION, bearer(ana)))
        .andExpect(jsonPath("$.content.length()").value(0));
  }

  @Test
  void fullTextSearchOnlyFindsMyOwnMessages() throws Exception {
    AuthResponse ana = register("Ana", "pt-PT");
    AuthResponse ben = register("Ben", "en-US");
    AuthResponse eve = register("Eve", "fr-FR");
    ConversationResponse conversation = createRemote(ana, ben);
    sendText(ana, conversation.id(), "Onde fica a estação de comboios?", null);

    mockMvc
        .perform(
            get("/api/v1/messages/search").param("q", "estação").header(HttpHeaders.AUTHORIZATION, bearer(ana)))
        .andExpect(status().isOk())
        .andExpect(jsonPath("$[0].conversationId").value(conversation.id().toString()))
        .andExpect(jsonPath("$[0].otherParticipantName").value("Ben"));

    mockMvc
        .perform(
            get("/api/v1/messages/search").param("q", "estação").header(HttpHeaders.AUTHORIZATION, bearer(eve)))
        .andExpect(status().isOk())
        .andExpect(jsonPath("$.length()").value(0));
  }

  @Test
  void faceToFaceRequiresSpeakerAndTranslatesBothWays() throws Exception {
    AuthResponse ana = register("Ana", "pt-PT");
    MvcResult created =
        mockMvc
            .perform(
                post("/api/v1/conversations/face-to-face")
                    .header(HttpHeaders.AUTHORIZATION, bearer(ana))
                    .contentType(MediaType.APPLICATION_JSON)
                    .content(json(Map.of("guestName", "Taxista", "guestLanguage", "es-ES"))))
            .andExpect(status().isCreated())
            .andReturn();
    ConversationResponse conversation = read(created, ConversationResponse.class);
    UUID guestId =
        conversation.participants().stream()
            .filter(ParticipantResponse::guest)
            .findFirst()
            .orElseThrow()
            .id();

    // Sem dizer quem fala → 400.
    mockMvc
        .perform(
            post("/api/v1/conversations/" + conversation.id() + "/messages")
                .header(HttpHeaders.AUTHORIZATION, bearer(ana))
                .contentType(MediaType.APPLICATION_JSON)
                .content(json(Map.of("text", "Hola"))))
        .andExpect(status().isBadRequest());

    // O convidado fala espanhol → traduzido para a língua da Ana.
    MessageResponse fromGuest = sendText(ana, conversation.id(), "¿A dónde vamos?", guestId);
    assertThat(fromGuest.originalLanguage().code()).isEqualTo("es-ES");
    assertThat(fromGuest.targetLanguage().code()).isEqualTo("pt-PT");

    // A Ana fala português → traduzido para espanhol.
    MessageResponse fromAna =
        sendText(ana, conversation.id(), "Para o aeroporto", conversation.myParticipantId());
    assertThat(fromAna.targetLanguage().code()).isEqualTo("es-ES");
  }

  @Test
  void voiceMessageIsTranscribedAndTranslated() throws Exception {
    AuthResponse ana = register("Ana", "pt-PT");
    AuthResponse ben = register("Ben", "en-US");
    ConversationResponse conversation = createRemote(ana, ben);

    MockMultipartFile wav = new MockMultipartFile("file", "voz.wav", "audio/wav", minimalWav());
    MvcResult result =
        mockMvc
            .perform(
                multipart("/api/v1/conversations/" + conversation.id() + "/messages/audio")
                    .file(wav)
                    .header(HttpHeaders.AUTHORIZATION, bearer(ana)))
            .andExpect(status().isCreated())
            .andReturn();
    MessageResponse message = read(result, MessageResponse.class);

    assertThat(message.inputType()).isEqualTo(InputType.VOICE);
    assertThat(message.originalText()).contains("teste"); // frase do STT falso em português
    assertThat(message.translatedText()).startsWith("[en-US]");
  }

  @Test
  void fakeAudioIsRejected() throws Exception {
    AuthResponse ana = register("Ana", "pt-PT");
    AuthResponse ben = register("Ben", "en-US");
    ConversationResponse conversation = createRemote(ana, ben);

    MockMultipartFile notAudio =
        new MockMultipartFile(
            "file", "audio.m4a", "audio/mp4", "isto não é áudio nenhum!".getBytes(StandardCharsets.UTF_8));
    mockMvc
        .perform(
            multipart("/api/v1/conversations/" + conversation.id() + "/messages/audio")
                .file(notAudio)
                .header(HttpHeaders.AUTHORIZATION, bearer(ana)))
        .andExpect(status().isBadRequest());
  }

  @Test
  void endedConversationRejectsNewMessages() throws Exception {
    AuthResponse ana = register("Ana", "pt-PT");
    AuthResponse ben = register("Ben", "en-US");
    ConversationResponse conversation = createRemote(ana, ben);

    mockMvc
        .perform(
            post("/api/v1/conversations/" + conversation.id() + "/end")
                .header(HttpHeaders.AUTHORIZATION, bearer(ben)))
        .andExpect(status().isOk())
        .andExpect(jsonPath("$.status").value("ENDED"));

    mockMvc
        .perform(
            post("/api/v1/conversations/" + conversation.id() + "/messages")
                .header(HttpHeaders.AUTHORIZATION, bearer(ana))
                .contentType(MediaType.APPLICATION_JSON)
                .content(json(Map.of("text", "Ainda estás aí?"))))
        .andExpect(status().isConflict());
  }

  // ------------------------------------------------------------------ helpers

  private ConversationResponse createRemote(AuthResponse from, AuthResponse to) throws Exception {
    MvcResult result =
        mockMvc
            .perform(
                post("/api/v1/conversations/remote")
                    .header(HttpHeaders.AUTHORIZATION, bearer(from))
                    .contentType(MediaType.APPLICATION_JSON)
                    .content(json(Map.of("inviteeId", to.user().id()))))
            .andExpect(status().isCreated())
            .andReturn();
    return read(result, ConversationResponse.class);
  }

  private MessageResponse sendText(AuthResponse from, UUID conversationId, String text, UUID speaker)
      throws Exception {
    Map<String, Object> body =
        speaker == null ? Map.of("text", text) : Map.of("text", text, "speakerParticipantId", speaker);
    MvcResult result =
        mockMvc
            .perform(
                post("/api/v1/conversations/" + conversationId + "/messages")
                    .header(HttpHeaders.AUTHORIZATION, bearer(from))
                    .contentType(MediaType.APPLICATION_JSON)
                    .content(json(body)))
            .andExpect(status().isCreated())
            .andReturn();
    return read(result, MessageResponse.class);
  }

  /** Cabeçalho WAV mínimo (44 bytes) + 1 s de silêncio. Chega para passar a validação. */
  private static byte[] minimalWav() {
    int dataSize = 16_000 * 2;
    java.nio.ByteBuffer buffer =
        java.nio.ByteBuffer.allocate(44 + dataSize).order(java.nio.ByteOrder.LITTLE_ENDIAN);
    buffer.put("RIFF".getBytes(StandardCharsets.US_ASCII)).putInt(36 + dataSize);
    buffer.put("WAVE".getBytes(StandardCharsets.US_ASCII));
    buffer.put("fmt ".getBytes(StandardCharsets.US_ASCII)).putInt(16).putShort((short) 1).putShort((short) 1);
    buffer.putInt(16_000).putInt(16_000 * 2).putShort((short) 2).putShort((short) 16);
    buffer.put("data".getBytes(StandardCharsets.US_ASCII)).putInt(dataSize);
    return buffer.array();
  }
}
