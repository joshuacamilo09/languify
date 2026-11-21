import 'dart:ui' as ui;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';

import '../../../core/config/env.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_error.dart';
import '../../../shared/models/language.dart';
import '../data/auth_models.dart';
import '../data/auth_repository.dart';

enum AuthStatus {
  /// A app acabou de abrir e ainda estamos a ver se há sessão guardada.
  unknown,
  unauthenticated,
  authenticated,
}

/// Estado da sessão: quem está autenticado (se alguém).
class AuthState {
  const AuthState._(this.status, this.user);

  const AuthState.unknown() : this._(AuthStatus.unknown, null);
  const AuthState.unauthenticated() : this._(AuthStatus.unauthenticated, null);
  const AuthState.authenticated(UserProfile user) : this._(AuthStatus.authenticated, user);

  final AuthStatus status;
  final UserProfile? user;
}

final authControllerProvider = NotifierProvider<AuthController, AuthState>(AuthController.new);

/// Controla a sessão: arrancar, login (email, Google, Apple), registo e logout.
///
/// O router observa este estado: quando passa a `unauthenticated`, a app vai
/// sozinha para o ecrã de login (ver `app_router.dart`).
class AuthController extends Notifier<AuthState> {
  @override
  AuthState build() {
    // Depois do primeiro frame: regista o "o que fazer se a sessão expirar" e
    // tenta recuperar a sessão guardada no telemóvel.
    Future.microtask(() {
      ref.read(sessionExpiredHandlerProvider.notifier).state = _onSessionExpired;
      _restoreSession();
    });
    return const AuthState.unknown();
  }

  AuthRepository get _repository => ref.read(authRepositoryProvider);

  Future<void> _restoreSession() async {
    final storage = ref.read(tokenStorageProvider);
    await storage.load();
    if (storage.refreshToken == null) {
      state = const AuthState.unauthenticated();
      return;
    }
    try {
      // Se o access token expirou, o interceptor renova-o automaticamente aqui.
      final user = await _repository.me();
      state = AuthState.authenticated(user);
    } catch (_) {
      state = const AuthState.unauthenticated();
    }
  }

  Future<void> login(String email, String password) =>
      _complete(_repository.login(email.trim(), password));

  Future<void> register({
    required String name,
    required String email,
    required String password,
    required String nativeLanguage,
  }) =>
      _complete(
        _repository.register(
          name: name.trim(),
          email: email.trim(),
          password: password,
          nativeLanguage: nativeLanguage,
        ),
      );

  /// Login com Google: o SDK devolve um ID token, e o NOSSO backend valida-o.
  /// [nativeLanguage] só é usada se for uma conta nova (a escolhida no onboarding).
  Future<void> loginWithGoogle({String? nativeLanguage}) async {
    final google = GoogleSignIn(
      scopes: const ['email'],
      serverClientId: Env.googleServerClientId.isEmpty ? null : Env.googleServerClientId,
    );
    final account = await google.signIn();
    if (account == null) return; // o utilizador cancelou
    final authentication = await account.authentication;
    final idToken = authentication.idToken;
    if (idToken == null) {
      throw ApiError('O Google não devolveu um ID token. Confirma o GOOGLE_SERVER_CLIENT_ID.');
    }
    await _complete(
      _repository.loginWithGoogle(idToken, nativeLanguage: nativeLanguage ?? deviceLanguageCode()),
    );
  }

  /// Sign in with Apple (obrigatório na App Store quando há login com Google).
  Future<void> loginWithApple({String? nativeLanguage}) async {
    try {
      final credential = await SignInWithApple.getAppleIDCredential(
        scopes: const [AppleIDAuthorizationScopes.email, AppleIDAuthorizationScopes.fullName],
      );
      final token = credential.identityToken;
      if (token == null) throw ApiError('A Apple não devolveu um token.');
      // A Apple só envia o nome na PRIMEIRA autorização, por isso reencaminhamo-lo.
      final name = [credential.givenName, credential.familyName]
          .whereType<String>()
          .join(' ')
          .trim();
      await _complete(
        _repository.loginWithApple(
          token,
          name: name.isEmpty ? null : name,
          nativeLanguage: nativeLanguage ?? deviceLanguageCode(),
        ),
      );
    } on SignInWithAppleAuthorizationException catch (e) {
      if (e.code == AuthorizationErrorCode.canceled) return;
      rethrow;
    }
  }

  Future<void> logout() async {
    final storage = ref.read(tokenStorageProvider);
    final refreshToken = storage.refreshToken;
    if (refreshToken != null) await _repository.logout(refreshToken);
    await storage.clear();
    state = const AuthState.unauthenticated();
  }

  /// Atualiza o utilizador em memória (depois de editar perfil/definições).
  void updateUser(UserProfile user) => state = AuthState.authenticated(user);

  Future<void> _complete(Future<AuthSession> request) async {
    final session = await request;
    await ref
        .read(tokenStorageProvider)
        .save(accessToken: session.accessToken, refreshToken: session.refreshToken);
    state = AuthState.authenticated(session.user);
  }

  void _onSessionExpired() {
    if (state.status == AuthStatus.authenticated) {
      state = const AuthState.unauthenticated();
    }
  }
}

/// Língua do telemóvel convertida para uma língua suportada (ex.: pt_PT → "pt-PT").
String deviceLanguageCode() {
  final locale = ui.PlatformDispatcher.instance.locale;
  final full = '${locale.languageCode}-${locale.countryCode ?? ''}';
  for (final language in Language.fallback) {
    if (language.code.toLowerCase() == full.toLowerCase()) return language.code;
  }
  for (final language in Language.fallback) {
    if (language.code.split('-').first == locale.languageCode) return language.code;
  }
  return 'en-US';
}
