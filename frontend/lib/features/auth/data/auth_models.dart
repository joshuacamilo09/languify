/// Modelos de autenticação e perfil, espelho dos DTOs do backend.
///
/// O `fromJson` é escrito à mão (sem geração de código) para ser fácil de ler
/// e de explicar. Se um campo mudar no backend, muda aqui também.
library;

class UserSettings {
  const UserSettings({
    required this.voiceType,
    required this.themeMode,
    required this.autoPlayTts,
    required this.locationConsent,
    required this.contextAwareTranslation,
  });

  /// "FEMALE" ou "MALE".
  final String voiceType;

  /// "SYSTEM", "LIGHT" ou "DARK".
  final String themeMode;
  final bool autoPlayTts;
  final bool locationConsent;
  final bool contextAwareTranslation;

  factory UserSettings.fromJson(Map<String, dynamic> json) => UserSettings(
        voiceType: json['voiceType'] as String? ?? 'FEMALE',
        themeMode: json['themeMode'] as String? ?? 'SYSTEM',
        autoPlayTts: json['autoPlayTts'] as bool? ?? true,
        locationConsent: json['locationConsent'] as bool? ?? false,
        contextAwareTranslation: json['contextAwareTranslation'] as bool? ?? true,
      );

  Map<String, dynamic> toJson() => {
        'voiceType': voiceType,
        'themeMode': themeMode,
        'autoPlayTts': autoPlayTts,
        'locationConsent': locationConsent,
        'contextAwareTranslation': contextAwareTranslation,
      };

  UserSettings copyWith({
    String? voiceType,
    String? themeMode,
    bool? autoPlayTts,
    bool? locationConsent,
    bool? contextAwareTranslation,
  }) =>
      UserSettings(
        voiceType: voiceType ?? this.voiceType,
        themeMode: themeMode ?? this.themeMode,
        autoPlayTts: autoPlayTts ?? this.autoPlayTts,
        locationConsent: locationConsent ?? this.locationConsent,
        contextAwareTranslation: contextAwareTranslation ?? this.contextAwareTranslation,
      );
}

class UserProfile {
  const UserProfile({
    required this.id,
    required this.name,
    required this.email,
    required this.nativeLanguage,
    required this.role,
    required this.linkedProviders,
    required this.settings,
    this.createdAt,
  });

  final String id;
  final String name;
  final String email;
  final String nativeLanguage;
  final String role;
  final List<String> linkedProviders;
  final UserSettings settings;

  /// Data de registo («Membro desde março de 2026»).
  final DateTime? createdAt;

  factory UserProfile.fromJson(Map<String, dynamic> json) => UserProfile(
        id: json['id'] as String,
        name: json['name'] as String,
        email: json['email'] as String,
        nativeLanguage: json['nativeLanguage'] as String,
        role: json['role'] as String? ?? 'USER',
        linkedProviders: (json['linkedProviders'] as List<dynamic>? ?? const [])
            .map((e) => e as String)
            .toList(),
        settings: UserSettings.fromJson(json['settings'] as Map<String, dynamic>? ?? const {}),
        createdAt: json['createdAt'] == null ? null : DateTime.tryParse(json['createdAt'] as String),
      );

  UserProfile copyWith({String? name, String? nativeLanguage, UserSettings? settings}) => UserProfile(
        id: id,
        name: name ?? this.name,
        email: email,
        nativeLanguage: nativeLanguage ?? this.nativeLanguage,
        role: role,
        linkedProviders: linkedProviders,
        settings: settings ?? this.settings,
        createdAt: createdAt,
      );
}

/// Resposta de login/registo/refresh.
class AuthSession {
  const AuthSession({
    required this.accessToken,
    required this.refreshToken,
    required this.user,
  });

  final String accessToken;
  final String refreshToken;
  final UserProfile user;

  factory AuthSession.fromJson(Map<String, dynamic> json) => AuthSession(
        accessToken: json['accessToken'] as String,
        refreshToken: json['refreshToken'] as String,
        user: UserProfile.fromJson(json['user'] as Map<String, dynamic>),
      );
}
