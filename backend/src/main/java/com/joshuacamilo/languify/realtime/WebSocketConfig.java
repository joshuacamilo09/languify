package com.joshuacamilo.languify.realtime;

import com.joshuacamilo.languify.common.security.CorsProperties;
import org.springframework.context.annotation.Configuration;
import org.springframework.messaging.simp.config.ChannelRegistration;
import org.springframework.messaging.simp.config.MessageBrokerRegistry;
import org.springframework.scheduling.concurrent.ThreadPoolTaskScheduler;
import org.springframework.web.socket.config.annotation.EnableWebSocketMessageBroker;
import org.springframework.web.socket.config.annotation.StompEndpointRegistry;
import org.springframework.web.socket.config.annotation.WebSocketMessageBrokerConfigurer;

/**
 * Configuração do WebSocket com o protocolo STOMP.
 *
 * <p>STOMP dá-nos "salas" (destinos) por cima do WebSocket:
 *
 * <ul>
 *   <li>A app liga-se a {@code ws://servidor/ws} e envia um frame CONNECT com o JWT.
 *   <li>Para receber uma conversa, subscreve {@code /topic/conversations/{id}}.
 *   <li>Eventos só para si (convites, erros) chegam em {@code /user/queue/events} e {@code
 *       /user/queue/errors}.
 *   <li>Para enviar, manda para {@code /app/conversations/{id}/messages} (ver {@link
 *       RealtimeController}).
 * </ul>
 *
 * <p>O "simple broker" vive em memória em cada instância. Para várias instâncias falarem entre si
 * usamos o Redis pub/sub (ver {@link RealtimePublisher} e {@link RedisRealtimeRelay}).
 */
@Configuration
@EnableWebSocketMessageBroker
public class WebSocketConfig implements WebSocketMessageBrokerConfigurer {

  private final StompAuthChannelInterceptor authInterceptor;
  private final CorsProperties corsProperties;
  private final ThreadPoolTaskScheduler heartbeatScheduler;

  public WebSocketConfig(
      StompAuthChannelInterceptor authInterceptor, CorsProperties corsProperties) {
    this.authInterceptor = authInterceptor;
    this.corsProperties = corsProperties;
    // Scheduler dedicado aos heartbeats STOMP (detetam ligações mortas, ex.: telemóvel sem rede).
    this.heartbeatScheduler = new ThreadPoolTaskScheduler();
    this.heartbeatScheduler.setPoolSize(1);
    this.heartbeatScheduler.setThreadNamePrefix("ws-heartbeat-");
    this.heartbeatScheduler.initialize();
  }

  @Override
  public void registerStompEndpoints(StompEndpointRegistry registry) {
    registry
        .addEndpoint("/ws")
        .setAllowedOriginPatterns(corsProperties.allowedOriginPatterns().toArray(String[]::new));
  }

  @Override
  public void configureMessageBroker(MessageBrokerRegistry registry) {
    registry
        .enableSimpleBroker("/topic", "/queue")
        .setHeartbeatValue(new long[] {10_000, 10_000})
        .setTaskScheduler(heartbeatScheduler);
    registry.setApplicationDestinationPrefixes("/app");
    registry.setUserDestinationPrefix("/user");
  }

  /** Todas as mensagens que chegam dos clientes passam pelo interceptor de autenticação. */
  @Override
  public void configureClientInboundChannel(ChannelRegistration registration) {
    registration.interceptors(authInterceptor);
  }
}
