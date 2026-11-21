package com.joshuacamilo.languify.realtime;

import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import com.fasterxml.jackson.databind.JsonNode;
import com.joshuacamilo.languify.auth.dto.AuthResponse;
import com.joshuacamilo.languify.conversation.dto.ConversationResponse;
import com.joshuacamilo.languify.support.AbstractIntegrationTest;
import java.lang.reflect.Type;
import java.util.Map;
import java.util.concurrent.BlockingQueue;
import java.util.concurrent.LinkedBlockingQueue;
import java.util.concurrent.TimeUnit;
import org.junit.jupiter.api.AfterEach;
import org.junit.jupiter.api.Test;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.boot.test.web.server.LocalServerPort;
import org.springframework.http.HttpHeaders;
import org.springframework.http.MediaType;
import org.springframework.messaging.converter.MappingJackson2MessageConverter;
import org.springframework.messaging.simp.stomp.StompFrameHandler;
import org.springframework.messaging.simp.stomp.StompHeaders;
import org.springframework.messaging.simp.stomp.StompSession;
import org.springframework.messaging.simp.stomp.StompSessionHandlerAdapter;
import org.springframework.test.web.servlet.MvcResult;
import org.springframework.web.socket.WebSocketHttpHeaders;
import org.springframework.web.socket.client.standard.StandardWebSocketClient;
import org.springframework.web.socket.messaging.WebSocketStompClient;

/**
 * Teste ponta-a-ponta do tempo real, com um servidor HTTP real numa porta aleatória:
 *
 * <p>Ben subscreve a conversa → Ana envia por STOMP → MessageService guarda → evento → Redis
 * pub/sub → relay → broker → Ben recebe MESSAGE_CREATED.
 */
@SpringBootTest(webEnvironment = SpringBootTest.WebEnvironment.RANDOM_PORT)
class WebSocketIntegrationTest extends AbstractIntegrationTest {

  @LocalServerPort private int port;

  private WebSocketStompClient stompClient;

  @AfterEach
  void tearDown() {
    if (stompClient != null) {
      stompClient.stop();
    }
  }

  @Test
  void messageSentOverStompReachesTheOtherParticipant() throws Exception {
    AuthResponse ana = register("Ana", "pt-PT");
    AuthResponse ben = register("Ben", "en-US");
    ConversationResponse conversation = createRemote(ana, ben);

    stompClient = new WebSocketStompClient(new StandardWebSocketClient());
    MappingJackson2MessageConverter converter = new MappingJackson2MessageConverter();
    converter.setObjectMapper(objectMapper);
    stompClient.setMessageConverter(converter);

    StompSession benSession = connect(ben);
    StompSession anaSession = connect(ana);

    BlockingQueue<JsonNode> received = new LinkedBlockingQueue<>();
    benSession.subscribe(
        "/topic/conversations/" + conversation.id(),
        new StompFrameHandler() {
          @Override
          public Type getPayloadType(StompHeaders headers) {
            return JsonNode.class;
          }

          @Override
          public void handleFrame(StompHeaders headers, Object payload) {
            received.add((JsonNode) payload);
          }
        });
    // A subscrição é processada de forma assíncrona no servidor.
    Thread.sleep(500);

    anaSession.send(
        "/app/conversations/" + conversation.id() + "/messages", Map.of("text", "Olá Ben!"));

    JsonNode event = received.poll(10, TimeUnit.SECONDS);
    assertThat(event).as("o Ben devia ter recebido a mensagem").isNotNull();
    assertThat(event.get("type").asText()).isEqualTo(RealtimeEvent.MESSAGE_CREATED);
    assertThat(event.get("data").get("originalText").asText()).isEqualTo("Olá Ben!");
    assertThat(event.get("data").get("translatedText").asText()).isEqualTo("[en-US] Olá Ben!");
  }

  private StompSession connect(AuthResponse auth) throws Exception {
    StompHeaders connectHeaders = new StompHeaders();
    connectHeaders.add(HttpHeaders.AUTHORIZATION, bearer(auth));
    return stompClient
        .connectAsync(
            "ws://localhost:" + port + "/ws",
            new WebSocketHttpHeaders(),
            connectHeaders,
            new StompSessionHandlerAdapter() {})
        .get(5, TimeUnit.SECONDS);
  }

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
}
