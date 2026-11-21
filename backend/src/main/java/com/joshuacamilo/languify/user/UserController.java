package com.joshuacamilo.languify.user;

import com.joshuacamilo.languify.common.security.CurrentUserId;
import com.joshuacamilo.languify.user.dto.DataExport;
import com.joshuacamilo.languify.user.dto.SettingsDto;
import com.joshuacamilo.languify.user.dto.UpdateProfileRequest;
import com.joshuacamilo.languify.user.dto.UserResponse;
import com.joshuacamilo.languify.user.dto.UserSummary;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.tags.Tag;
import jakarta.validation.Valid;
import java.util.List;
import java.util.UUID;
import org.springframework.http.HttpHeaders;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PatchMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;

/**
 * Endpoints do próprio utilizador. Tudo em {@code /me}: o id vem do token, nunca do URL.
 */
@RestController
@RequestMapping("/api/v1/users")
@Tag(name = "Utilizadores")
public class UserController {

  private final UserService userService;

  public UserController(UserService userService) {
    this.userService = userService;
  }

  @GetMapping("/me")
  @Operation(summary = "O meu perfil")
  public UserResponse me(@CurrentUserId UUID userId) {
    return userService.getProfile(userId);
  }

  @PatchMapping("/me")
  @Operation(summary = "Atualiza nome e/ou língua nativa")
  public UserResponse updateMe(
      @CurrentUserId UUID userId, @Valid @RequestBody UpdateProfileRequest request) {
    return userService.updateProfile(userId, request);
  }

  @GetMapping("/me/settings")
  @Operation(summary = "As minhas definições")
  public SettingsDto settings(@CurrentUserId UUID userId) {
    return userService.getSettings(userId);
  }

  @PutMapping("/me/settings")
  @Operation(summary = "Atualiza as definições")
  public SettingsDto updateSettings(
      @CurrentUserId UUID userId, @Valid @RequestBody SettingsDto request) {
    return userService.updateSettings(userId, request);
  }

  @GetMapping("/search")
  @Operation(summary = "Procura pessoas por nome ou email exato")
  public List<UserSummary> search(@CurrentUserId UUID userId, @RequestParam("q") String query) {
    return userService.search(userId, query);
  }

  @GetMapping("/me/export")
  @Operation(summary = "Exporta todos os meus dados (RGPD)")
  public ResponseEntity<DataExport> export(@CurrentUserId UUID userId) {
    return ResponseEntity.ok()
        .header(HttpHeaders.CONTENT_DISPOSITION, "attachment; filename=\"languify-export.json\"")
        .body(userService.export(userId));
  }

  @DeleteMapping("/me")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  @Operation(summary = "Apaga a minha conta e os meus dados")
  public void deleteMe(@CurrentUserId UUID userId) {
    userService.deleteAccount(userId);
  }
}
