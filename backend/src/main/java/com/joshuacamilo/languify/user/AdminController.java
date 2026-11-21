package com.joshuacamilo.languify.user;

import com.joshuacamilo.languify.common.web.PageResponse;
import com.joshuacamilo.languify.user.dto.AdminUserResponse;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.tags.Tag;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

/**
 * Administração. Protegido duas vezes (defesa em profundidade): a regra de URL no {@code
 * SecurityConfig} e o {@code @PreAuthorize} aqui.
 */
@RestController
@RequestMapping("/api/v1/admin")
@Tag(name = "Administração")
@PreAuthorize("hasRole('ADMIN')")
public class AdminController {

  private final UserService userService;

  public AdminController(UserService userService) {
    this.userService = userService;
  }

  @GetMapping("/users")
  @Operation(summary = "Lista utilizadores (paginado)")
  public PageResponse<AdminUserResponse> users(
      @RequestParam(defaultValue = "0") int page, @RequestParam(defaultValue = "20") int size) {
    return userService.listForAdmin(page, size);
  }
}
