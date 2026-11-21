package com.joshuacamilo.languify.notification;

import com.joshuacamilo.languify.common.error.ApiException;
import com.joshuacamilo.languify.user.User;
import com.joshuacamilo.languify.user.UserRepository;
import java.time.Clock;
import java.util.UUID;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

/** Registo e remoção de dispositivos para push. */
@Service
public class DeviceService {

  private final DeviceTokenRepository devices;
  private final UserRepository users;
  private final Clock clock;

  public DeviceService(DeviceTokenRepository devices, UserRepository users, Clock clock) {
    this.devices = devices;
    this.users = users;
    this.clock = clock;
  }

  /** Idempotente: registar o mesmo token duas vezes não cria duplicados. */
  @Transactional
  public void register(UUID userId, String token, DevicePlatform platform) {
    User user =
        users.findById(userId).orElseThrow(() -> ApiException.unauthorized("Conta inexistente"));
    devices
        .findByToken(token)
        .ifPresentOrElse(
            existing -> existing.reassign(user, platform, clock.instant()),
            () -> devices.save(new DeviceToken(user, token, platform, clock.instant())));
  }

  @Transactional
  public void unregister(UUID userId, String token) {
    devices.deleteByTokenAndUser(token, userId);
  }
}
