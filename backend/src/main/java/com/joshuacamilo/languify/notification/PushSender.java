package com.joshuacamilo.languify.notification;

/** Envia uma notificação para UM dispositivo. Implementações: FCM ou log (dev). */
public interface PushSender {

  /** @return false se o token já não é válido (app desinstalada) e deve ser apagado */
  boolean send(String token, PushNotification notification);
}
