package com.joshuacamilo.languify.auth;

import java.time.Clock;
import java.time.Duration;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.stereotype.Component;
import org.springframework.transaction.annotation.Transactional;

/** Tarefa agendada: todos os dias às 4h (UTC) apaga refresh tokens expirados há mais de 1 dia. */
@Component
public class RefreshTokenCleanupJob {

  private static final Logger log = LoggerFactory.getLogger(RefreshTokenCleanupJob.class);

  private final RefreshTokenRepository refreshTokens;
  private final Clock clock;

  public RefreshTokenCleanupJob(RefreshTokenRepository refreshTokens, Clock clock) {
    this.refreshTokens = refreshTokens;
    this.clock = clock;
  }

  @Scheduled(cron = "0 0 4 * * *", zone = "UTC")
  @Transactional
  public void deleteExpiredTokens() {
    int deleted = refreshTokens.deleteExpiredBefore(clock.instant().minus(Duration.ofDays(1)));
    if (deleted > 0) {
      log.info("Apagados {} refresh tokens expirados", deleted);
    }
  }
}
