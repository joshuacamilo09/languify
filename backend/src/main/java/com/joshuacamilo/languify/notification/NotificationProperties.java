package com.joshuacamilo.languify.notification;

import org.springframework.boot.context.properties.ConfigurationProperties;
import org.springframework.boot.context.properties.bind.DefaultValue;

/**
 * Configuração das notificações push.
 *
 * @param fcm Firebase Cloud Messaging. Desligado por defeito: as notificações são só escritas no
 *     log (útil em dev). Para ligar: cria um projeto Firebase, descarrega a chave da conta de
 *     serviço (JSON) e define FCM_ENABLED=true e FCM_CREDENTIALS_FILE=/caminho/para/a/chave.json.
 */
@ConfigurationProperties(prefix = "languify.notifications")
public record NotificationProperties(@DefaultValue Fcm fcm) {

  public record Fcm(@DefaultValue("false") boolean enabled, String credentialsFile) {}
}
