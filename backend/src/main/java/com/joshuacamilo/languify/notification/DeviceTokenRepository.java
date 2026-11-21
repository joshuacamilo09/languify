package com.joshuacamilo.languify.notification;

import java.util.List;
import java.util.Optional;
import java.util.UUID;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Modifying;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;
import org.springframework.transaction.annotation.Transactional;

/** Acesso à tabela {@code device_tokens}. */
public interface DeviceTokenRepository extends JpaRepository<DeviceToken, UUID> {

  Optional<DeviceToken> findByToken(String token);

  List<DeviceToken> findByUser_Id(UUID userId);

  @Modifying
  @Transactional
  @Query("DELETE FROM DeviceToken d WHERE d.token = :token")
  int deleteByTokenValue(@Param("token") String token);

  @Modifying
  @Transactional
  @Query("DELETE FROM DeviceToken d WHERE d.token = :token AND d.user.id = :userId")
  int deleteByTokenAndUser(@Param("token") String token, @Param("userId") UUID userId);
}
