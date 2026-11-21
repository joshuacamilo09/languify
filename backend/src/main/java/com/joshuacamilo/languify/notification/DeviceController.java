package com.joshuacamilo.languify.notification;

import com.joshuacamilo.languify.common.security.CurrentUserId;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.tags.Tag;
import jakarta.validation.Valid;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;
import java.util.UUID;
import org.springframework.http.HttpStatus;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;

/** A app regista aqui o token FCM do dispositivo (no login) e remove-o (no logout). */
@RestController
@RequestMapping("/api/v1/devices")
@Tag(name = "Dispositivos (push)")
public class DeviceController {

  private final DeviceService deviceService;

  public DeviceController(DeviceService deviceService) {
    this.deviceService = deviceService;
  }

  @PostMapping
  @ResponseStatus(HttpStatus.NO_CONTENT)
  @Operation(summary = "Regista o dispositivo para receber notificações")
  public void register(
      @CurrentUserId UUID userId, @Valid @RequestBody RegisterDeviceRequest request) {
    deviceService.register(userId, request.token(), request.platform());
  }

  @DeleteMapping
  @ResponseStatus(HttpStatus.NO_CONTENT)
  @Operation(summary = "Remove o dispositivo (ao fazer logout)")
  public void unregister(@CurrentUserId UUID userId, @RequestParam String token) {
    deviceService.unregister(userId, token);
  }

  public record RegisterDeviceRequest(
      @NotBlank @Size(max = 512) String token, @NotNull DevicePlatform platform) {}
}
