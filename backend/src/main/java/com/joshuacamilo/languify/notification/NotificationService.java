package com.joshuacamilo.languify.notification;

import com.joshuacamilo.languify.realtime.PresenceService;
import java.util.Collection;
import java.util.UUID;
import org.springframework.stereotype.Service;

/**
 * Decide QUEM recebe push e envia para todos os seus dispositivos.
 *
 * <p>Regra: só notificamos quem está offline. Quem tem a app aberta já recebe tudo pelo
 * WebSocket, e uma notificação a mais seria só barulho.
 */
@Service
public class NotificationService {

  private final DeviceTokenRepository devices;
  private final PushSender pushSender;
  private final PresenceService presenceService;

  public NotificationService(
      DeviceTokenRepository devices, PushSender pushSender, PresenceService presenceService) {
    this.devices = devices;
    this.pushSender = pushSender;
    this.presenceService = presenceService;
  }

  public void notifyOfflineUsers(Collection<UUID> userIds, PushNotification notification) {
    for (UUID userId : userIds) {
      if (presenceService.isOnline(userId)) {
        continue;
      }
      for (DeviceToken device : devices.findByUser_Id(userId)) {
        boolean stillValid = pushSender.send(device.getToken(), notification);
        if (!stillValid) {
          devices.deleteByTokenValue(device.getToken());
        }
      }
    }
  }
}
