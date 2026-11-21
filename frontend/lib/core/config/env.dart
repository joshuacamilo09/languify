import 'package:flutter/foundation.dart';

/// Configuração da app, passada no arranque com `--dart-define`.
///
/// Exemplos:
/// ```
/// flutter run                                              # usa os defaults abaixo
/// flutter run --dart-define=API_URL=http://192.168.1.50:8080   # telemóvel real na mesma rede
/// flutter run --dart-define=GOOGLE_SERVER_CLIENT_ID=xxxx.apps.googleusercontent.com
/// ```
class Env {
  Env._();

  static const String _apiUrl = String.fromEnvironment('API_URL');

  /// Client ID "Web" do Google (o backend valida o token contra este ID).
  static const String googleServerClientId =
      String.fromEnvironment('GOOGLE_SERVER_CLIENT_ID');

  /// URL da API. Por defeito:
  /// - emulador Android → 10.0.2.2 (é o "localhost" do teu computador visto de dentro do emulador);
  /// - simulador iOS / desktop → localhost.
  static String get apiUrl {
    if (_apiUrl.isNotEmpty) return _apiUrl;
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:8080';
    }
    return 'http://localhost:8080';
  }

  /// URL do WebSocket: o mesmo servidor, com ws:// (ou wss:// em produção).
  static String get wsUrl {
    final base = apiUrl.replaceFirst(RegExp('^http'), 'ws');
    return '$base/ws';
  }
}
