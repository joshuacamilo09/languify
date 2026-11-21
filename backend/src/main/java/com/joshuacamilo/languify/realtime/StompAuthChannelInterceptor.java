package com.joshuacamilo.languify.realtime;

import com.joshuacamilo.languify.conversation.ParticipantRepository;
import java.security.Principal;
import java.util.UUID;
import java.util.regex.Matcher;
import java.util.regex.Pattern;
import org.springframework.messaging.Message;
import org.springframework.messaging.MessageChannel;
import org.springframework.messaging.MessagingException;
import org.springframework.messaging.simp.stomp.StompCommand;
import org.springframework.messaging.simp.stomp.StompHeaderAccessor;
import org.springframework.messaging.support.ChannelInterceptor;
import org.springframework.messaging.support.MessageHeaderAccessor;
import org.springframework.security.authentication.AbstractAuthenticationToken;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.security.oauth2.jwt.JwtDecoder;
import org.springframework.security.oauth2.jwt.JwtException;
import org.springframework.security.oauth2.server.resource.authentication.JwtAuthenticationConverter;
import org.springframework.stereotype.Component;

/**
 * Segurança do WebSocket.
 *
 * <ul>
 *   <li><b>CONNECT</b>: exige o header {@code Authorization: Bearer <jwt>}. Validamos com o mesmo
 *       {@link JwtDecoder} do REST e associamos o utilizador à sessão WebSocket.
 *   <li><b>SUBSCRIBE</b>: só deixamos subscrever {@code /topic/conversations/{id}} a quem
 *       participa nessa conversa, e as filas pessoais {@code /user/queue/**}. Tudo o resto é
 *       recusado.
 *   <li><b>SEND</b>: exige uma sessão autenticada (a autorização fina é feita nos serviços).
 * </ul>
 *
 * <p>Lançar uma exceção aqui faz o Spring enviar um frame ERROR ao cliente e fechar a ligação.
 */
@Component
public class StompAuthChannelInterceptor implements ChannelInterceptor {

  private static final Pattern CONVERSATION_TOPIC =
      Pattern.compile("^/topic/conversations/([0-9a-fA-F-]{36})(/.*)?$");

  private final JwtDecoder jwtDecoder;
  private final JwtAuthenticationConverter jwtAuthenticationConverter;
  private final ParticipantRepository participantRepository;

  public StompAuthChannelInterceptor(
      JwtDecoder jwtDecoder,
      JwtAuthenticationConverter jwtAuthenticationConverter,
      ParticipantRepository participantRepository) {
    this.jwtDecoder = jwtDecoder;
    this.jwtAuthenticationConverter = jwtAuthenticationConverter;
    this.participantRepository = participantRepository;
  }

  @Override
  public Message<?> preSend(Message<?> message, MessageChannel channel) {
    StompHeaderAccessor accessor =
        MessageHeaderAccessor.getAccessor(message, StompHeaderAccessor.class);
    if (accessor == null || accessor.getCommand() == null) {
      return message;
    }

    StompCommand command = accessor.getCommand();
    if (StompCommand.CONNECT.equals(command)) {
      authenticate(accessor);
    } else if (StompCommand.SUBSCRIBE.equals(command)) {
      authorizeSubscription(requireUser(accessor), accessor.getDestination());
    } else if (StompCommand.SEND.equals(command)) {
      requireUser(accessor);
    }
    return message;
  }

  private void authenticate(StompHeaderAccessor accessor) {
    String header = accessor.getFirstNativeHeader("Authorization");
    if (header == null || !header.startsWith("Bearer ")) {
      throw new MessagingException("Token em falta no CONNECT");
    }
    try {
      Jwt jwt = jwtDecoder.decode(header.substring(7));
      AbstractAuthenticationToken authentication = jwtAuthenticationConverter.convert(jwt);
      accessor.setUser(authentication);
    } catch (JwtException e) {
      throw new MessagingException("Token inválido ou expirado");
    }
  }

  private static Principal requireUser(StompHeaderAccessor accessor) {
    Principal user = accessor.getUser();
    if (user == null) {
      throw new MessagingException("Sessão WebSocket não autenticada");
    }
    return user;
  }

  private void authorizeSubscription(Principal user, String destination) {
    if (destination == null) {
      throw new MessagingException("Destino em falta");
    }
    if (destination.startsWith("/user/queue/")) {
      return;
    }
    Matcher matcher = CONVERSATION_TOPIC.matcher(destination);
    if (!matcher.matches()) {
      throw new MessagingException("Destino não permitido: " + destination);
    }
    UUID conversationId = UUID.fromString(matcher.group(1));
    UUID userId = UUID.fromString(user.getName());
    if (!participantRepository.existsByConversation_IdAndUser_Id(conversationId, userId)) {
      throw new MessagingException("Sem acesso a esta conversa");
    }
  }
}
