package com.joshuacamilo.languify.realtime;

import io.micrometer.core.instrument.Gauge;
import io.micrometer.core.instrument.MeterRegistry;
import java.security.Principal;
import java.util.UUID;
import java.util.concurrent.atomic.AtomicInteger;
import org.springframework.context.event.EventListener;
import org.springframework.messaging.simp.stomp.StompHeaderAccessor;
import org.springframework.stereotype.Component;
import org.springframework.web.socket.messaging.SessionConnectedEvent;
import org.springframework.web.socket.messaging.SessionDisconnectEvent;

/**
 * Reage à abertura/fecho de ligações WebSocket: atualiza a presença e a métrica de ligações
 * ativas ({@code languify.websocket.sessions}, visível no Grafana).
 */
@Component
public class PresenceEventListener {

  private final PresenceService presenceService;
  private final AtomicInteger activeSessions = new AtomicInteger();

  public PresenceEventListener(PresenceService presenceService, MeterRegistry meterRegistry) {
    this.presenceService = presenceService;
    Gauge.builder("languify.websocket.sessions", activeSessions, AtomicInteger::get)
        .description("Ligações WebSocket ativas nesta instância")
        .register(meterRegistry);
  }

  @EventListener
  public void onConnected(SessionConnectedEvent event) {
    Principal user = event.getUser();
    String sessionId = StompHeaderAccessor.wrap(event.getMessage()).getSessionId();
    if (user != null && sessionId != null) {
      activeSessions.incrementAndGet();
      presenceService.connected(UUID.fromString(user.getName()), sessionId);
    }
  }

  @EventListener
  public void onDisconnected(SessionDisconnectEvent event) {
    Principal user = event.getUser();
    if (user != null) {
      activeSessions.updateAndGet(current -> Math.max(0, current - 1));
      presenceService.disconnected(UUID.fromString(user.getName()), event.getSessionId());
    }
  }
}
