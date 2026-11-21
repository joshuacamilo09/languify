package com.joshuacamilo.languify.notification;

import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.boot.autoconfigure.condition.ConditionalOnProperty;
import org.springframework.stereotype.Component;

/** "Envia" notificações para o log. Ativo quando o FCM está desligado (dev/testes). */
@Component
@ConditionalOnProperty(
    prefix = "languify.notifications.fcm",
    name = "enabled",
    havingValue = "false",
    matchIfMissing = true)
public class LoggingPushSender implements PushSender {

  private static final Logger log = LoggerFactory.getLogger(LoggingPushSender.class);

  @Override
  public boolean send(String token, PushNotification notification) {
    log.info("[push simulado] '{}': {}", notification.title(), notification.body());
    return true;
  }
}
