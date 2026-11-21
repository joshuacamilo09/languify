package com.joshuacamilo.languify.notification;

import com.joshuacamilo.languify.user.User;
import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.EnumType;
import jakarta.persistence.Enumerated;
import jakarta.persistence.FetchType;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.JoinColumn;
import jakarta.persistence.ManyToOne;
import jakarta.persistence.Table;
import java.time.Instant;
import java.util.UUID;

/**
 * Um dispositivo que pode receber notificações push (tabela {@code device_tokens}).
 *
 * <p>O token é gerado pelo Firebase no telemóvel. A app envia-o ao fazer login, e a cada arranque
 * (pode mudar).
 */
@Entity
@Table(name = "device_tokens")
public class DeviceToken {

  @Id
  @GeneratedValue(strategy = GenerationType.UUID)
  private UUID id;

  @ManyToOne(fetch = FetchType.LAZY, optional = false)
  @JoinColumn(name = "user_id", nullable = false)
  private User user;

  @Column(nullable = false, unique = true, length = 512)
  private String token;

  @Enumerated(EnumType.STRING)
  @Column(nullable = false, length = 10)
  private DevicePlatform platform;

  @Column(name = "created_at", nullable = false)
  private Instant createdAt;

  @Column(name = "last_seen_at", nullable = false)
  private Instant lastSeenAt;

  protected DeviceToken() {}

  public DeviceToken(User user, String token, DevicePlatform platform, Instant now) {
    this.user = user;
    this.token = token;
    this.platform = platform;
    this.createdAt = now;
    this.lastSeenAt = now;
  }

  /** O mesmo token pode passar para outra conta (logout + login de outra pessoa no telemóvel). */
  public void reassign(User newOwner, DevicePlatform newPlatform, Instant now) {
    this.user = newOwner;
    this.platform = newPlatform;
    this.lastSeenAt = now;
  }

  public UUID getId() {
    return id;
  }

  public User getUser() {
    return user;
  }

  public String getToken() {
    return token;
  }

  public DevicePlatform getPlatform() {
    return platform;
  }
}
