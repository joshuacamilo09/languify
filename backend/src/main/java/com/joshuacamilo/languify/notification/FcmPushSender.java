package com.joshuacamilo.languify.notification;

import com.google.auth.oauth2.GoogleCredentials;
import com.google.firebase.FirebaseApp;
import com.google.firebase.FirebaseOptions;
import com.google.firebase.messaging.FirebaseMessaging;
import com.google.firebase.messaging.FirebaseMessagingException;
import com.google.firebase.messaging.Message;
import com.google.firebase.messaging.MessagingErrorCode;
import com.google.firebase.messaging.Notification;
import java.io.FileInputStream;
import java.io.IOException;
import java.io.InputStream;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.boot.autoconfigure.condition.ConditionalOnProperty;
import org.springframework.stereotype.Component;

/**
 * Envia notificações com o Firebase Cloud Messaging (Android e iOS — no iOS o FCM entrega via
 * APNs, a Apple).
 */
@Component
@ConditionalOnProperty(prefix = "languify.notifications.fcm", name = "enabled", havingValue = "true")
public class FcmPushSender implements PushSender {

  private static final Logger log = LoggerFactory.getLogger(FcmPushSender.class);

  private final FirebaseMessaging messaging;

  public FcmPushSender(NotificationProperties properties) throws IOException {
    String path = properties.fcm().credentialsFile();
    if (path == null || path.isBlank()) {
      throw new IllegalStateException("FCM_ENABLED=true mas FCM_CREDENTIALS_FILE não está definido");
    }
    try (InputStream credentials = new FileInputStream(path)) {
      FirebaseOptions options =
          FirebaseOptions.builder().setCredentials(GoogleCredentials.fromStream(credentials)).build();
      FirebaseApp app = FirebaseApp.initializeApp(options, "languify");
      this.messaging = FirebaseMessaging.getInstance(app);
    }
  }

  @Override
  public boolean send(String token, PushNotification notification) {
    Message message =
        Message.builder()
            .setToken(token)
            .setNotification(
                Notification.builder()
                    .setTitle(notification.title())
                    .setBody(notification.body())
                    .build())
            .putAllData(notification.data())
            .build();
    try {
      messaging.send(message);
      return true;
    } catch (FirebaseMessagingException e) {
      MessagingErrorCode code = e.getMessagingErrorCode();
      if (code == MessagingErrorCode.UNREGISTERED || code == MessagingErrorCode.INVALID_ARGUMENT) {
        return false;
      }
      log.warn("Falha a enviar push: {}", e.getMessage());
      return true;
    }
  }
}
