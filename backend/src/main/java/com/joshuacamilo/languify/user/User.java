package com.joshuacamilo.languify.user;

import com.joshuacamilo.languify.language.SupportedLanguage;
import jakarta.persistence.Column;
import jakarta.persistence.Embedded;
import jakarta.persistence.Entity;
import jakarta.persistence.EnumType;
import jakarta.persistence.Enumerated;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.PrePersist;
import jakarta.persistence.PreUpdate;
import jakarta.persistence.Table;
import java.time.Instant;
import java.util.ArrayList;
import java.util.List;
import java.util.Locale;
import java.util.UUID;

/**
 * Entidade JPA de um utilizador (tabela {@code users}).
 *
 * <p>Decisões em relação ao projeto antigo:
 *
 * <ul>
 *   <li>Ids são UUID em vez de números sequenciais: não dá para adivinhar ids de outros
 *       utilizadores e não revela quantos utilizadores existem.
 *   <li>A entidade NÃO implementa {@code UserDetails} nem é devolvida em JSON. A API só devolve
 *       DTOs (ver {@code UserResponse}), por isso o hash da password nunca sai do servidor.
 *   <li>{@code passwordHash} pode ser null: quem entra só com Google/Apple não tem password.
 *   <li>Sem Lombok: getters/setters explícitos. Mais linhas, zero magia, fácil de explicar.
 * </ul>
 */
@Entity
@Table(name = "users")
public class User {

  @Id
  @GeneratedValue(strategy = GenerationType.UUID)
  private UUID id;

  @Column(nullable = false, length = 80)
  private String name;

  /** Guardado sempre em minúsculas. */
  @Column(nullable = false, length = 254)
  private String email;

  @Column(name = "password_hash", length = 100)
  private String passwordHash;

  /** "sub" do Google: identificador estável do utilizador no Google. */
  @Column(name = "google_subject")
  private String googleSubject;

  /** "sub" da Apple. */
  @Column(name = "apple_subject")
  private String appleSubject;

  @Column(name = "native_language", nullable = false, length = 10)
  private SupportedLanguage nativeLanguage;

  @Enumerated(EnumType.STRING)
  @Column(nullable = false, length = 20)
  private Role role = Role.USER;

  @Embedded private UserSettings settings = new UserSettings();

  @Column(name = "created_at", nullable = false, updatable = false)
  private Instant createdAt;

  @Column(name = "updated_at", nullable = false)
  private Instant updatedAt;

  /** Construtor vazio exigido pelo JPA (protected para não ser usado no nosso código). */
  protected User() {}

  public User(String name, String email, SupportedLanguage nativeLanguage) {
    this.name = name;
    setEmail(email);
    this.nativeLanguage = nativeLanguage;
  }

  /** Corre automaticamente antes do primeiro INSERT. */
  @PrePersist
  void onCreate() {
    Instant now = Instant.now();
    this.createdAt = now;
    this.updatedAt = now;
  }

  /** Corre automaticamente antes de cada UPDATE. */
  @PreUpdate
  void onUpdate() {
    this.updatedAt = Instant.now();
  }

  public boolean hasPassword() {
    return passwordHash != null;
  }

  /** Métodos de login ligados a esta conta, ex.: ["password", "google"]. */
  public List<String> linkedProviders() {
    List<String> providers = new ArrayList<>();
    if (passwordHash != null) {
      providers.add("password");
    }
    if (googleSubject != null) {
      providers.add("google");
    }
    if (appleSubject != null) {
      providers.add("apple");
    }
    return providers;
  }

  // ---------------- getters / setters ----------------

  public UUID getId() {
    return id;
  }

  public String getName() {
    return name;
  }

  public void setName(String name) {
    this.name = name;
  }

  public String getEmail() {
    return email;
  }

  public void setEmail(String email) {
    this.email = email == null ? null : email.trim().toLowerCase(Locale.ROOT);
  }

  public String getPasswordHash() {
    return passwordHash;
  }

  public void setPasswordHash(String passwordHash) {
    this.passwordHash = passwordHash;
  }

  public String getGoogleSubject() {
    return googleSubject;
  }

  public void setGoogleSubject(String googleSubject) {
    this.googleSubject = googleSubject;
  }

  public String getAppleSubject() {
    return appleSubject;
  }

  public void setAppleSubject(String appleSubject) {
    this.appleSubject = appleSubject;
  }

  public SupportedLanguage getNativeLanguage() {
    return nativeLanguage;
  }

  public void setNativeLanguage(SupportedLanguage nativeLanguage) {
    this.nativeLanguage = nativeLanguage;
  }

  public Role getRole() {
    return role;
  }

  public void setRole(Role role) {
    this.role = role;
  }

  public UserSettings getSettings() {
    return settings;
  }

  public Instant getCreatedAt() {
    return createdAt;
  }

  public Instant getUpdatedAt() {
    return updatedAt;
  }
}
