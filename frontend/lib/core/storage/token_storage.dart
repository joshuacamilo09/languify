import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Guarda os tokens de sessão de forma segura.
///
/// `flutter_secure_storage` usa o Keychain no iOS e o Keystore no Android:
/// os tokens ficam encriptados pelo sistema operativo, nunca em SharedPreferences.
/// Também mantemos uma cópia em memória para não ler o disco a cada pedido HTTP.
class TokenStorage {
  TokenStorage([FlutterSecureStorage? storage])
      : _storage = storage ?? const FlutterSecureStorage();

  static const _accessKey = 'languify.accessToken';
  static const _refreshKey = 'languify.refreshToken';

  final FlutterSecureStorage _storage;
  String? _accessToken;
  String? _refreshToken;

  String? get accessToken => _accessToken;
  String? get refreshToken => _refreshToken;

  /// Lê os tokens do disco (chamado uma vez, no arranque da app).
  Future<void> load() async {
    _accessToken = await _storage.read(key: _accessKey);
    _refreshToken = await _storage.read(key: _refreshKey);
  }

  Future<void> save({required String accessToken, required String refreshToken}) async {
    _accessToken = accessToken;
    _refreshToken = refreshToken;
    await _storage.write(key: _accessKey, value: accessToken);
    await _storage.write(key: _refreshKey, value: refreshToken);
  }

  Future<void> clear() async {
    _accessToken = null;
    _refreshToken = null;
    await _storage.delete(key: _accessKey);
    await _storage.delete(key: _refreshKey);
  }
}
