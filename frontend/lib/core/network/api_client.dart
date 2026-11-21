import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../config/env.dart';
import '../storage/token_storage.dart';

/// Provider do armazenamento de tokens (um só para toda a app).
final tokenStorageProvider = Provider<TokenStorage>((ref) => TokenStorage());

/// Chamado quando a sessão já não pode ser renovada (refresh token inválido).
/// O `AuthController` regista aqui a função que faz logout.
final sessionExpiredHandlerProvider = StateProvider<void Function()?>((ref) => null);

/// Cliente HTTP da app.
///
/// Dois interceptors fazem o trabalho chato por nós:
/// 1. Põe o header `Authorization: Bearer <token>` em todos os pedidos.
/// 2. Se a API responder 401 (token expirado), troca o refresh token por um
///    novo par de tokens e REPETE o pedido original, sem o utilizador notar.
final dioProvider = Provider<Dio>((ref) {
  final storage = ref.watch(tokenStorageProvider);
  final dio = Dio(
    BaseOptions(
      baseUrl: '${Env.apiUrl}/api/v1',
      connectTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 30),
      contentType: Headers.jsonContentType,
    ),
  );
  dio.interceptors.add(
    AuthInterceptor(
      dio: dio,
      storage: storage,
      onSessionExpired: () => ref.read(sessionExpiredHandlerProvider)?.call(),
    ),
  );
  return dio;
});

/// Interceptor de autenticação com renovação automática do token.
///
/// É um [QueuedInterceptor]: se chegarem 5 pedidos com 401 ao mesmo tempo,
/// ficam em fila e só o primeiro renova o token; os outros reutilizam o novo.
class AuthInterceptor extends QueuedInterceptor {
  AuthInterceptor({
    required Dio dio,
    required TokenStorage storage,
    required void Function() onSessionExpired,
  })  : _storage = storage,
        _onSessionExpired = onSessionExpired,
        // Dio separado (sem interceptors) para o refresh e para repetir pedidos,
        // para não entrar em ciclo nem bloquear a fila deste interceptor.
        _plainDio = Dio(dio.options);

  final Dio _plainDio;
  final TokenStorage _storage;
  final void Function() _onSessionExpired;

  static const _retriedFlag = 'languify.retried';

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    final token = _storage.accessToken;
    if (token != null && !options.path.startsWith('/auth/')) {
      options.headers['Authorization'] = 'Bearer $token';
    }
    handler.next(options);
  }

  @override
  Future<void> onError(DioException err, ErrorInterceptorHandler handler) async {
    final request = err.requestOptions;
    final isAuthRoute = request.path.startsWith('/auth/');
    final alreadyRetried = request.extra[_retriedFlag] == true;

    if (err.response?.statusCode != 401 || isAuthRoute || alreadyRetried) {
      return handler.next(err);
    }

    // Outro pedido da fila já renovou o token? Então basta repetir com o novo.
    final sentToken = (request.headers['Authorization'] as String?)?.replaceFirst('Bearer ', '');
    final currentToken = _storage.accessToken;
    final tokenAlreadyRefreshed = currentToken != null && currentToken != sentToken;

    if (!tokenAlreadyRefreshed) {
      final refreshed = await _refresh();
      if (!refreshed) {
        _onSessionExpired();
        return handler.next(err);
      }
    }

    try {
      request.extra[_retriedFlag] = true;
      request.headers['Authorization'] = 'Bearer ${_storage.accessToken}';
      // Repetimos com o Dio "limpo": se repetíssemos com o mesmo Dio, um novo erro
      // ficaria à espera na fila deste interceptor, que está ocupado → bloqueio.
      final response = await _plainDio.fetch<dynamic>(request);
      return handler.resolve(response);
    } on DioException catch (e) {
      return handler.next(e);
    }
  }

  Future<bool> _refresh() async {
    final refreshToken = _storage.refreshToken;
    if (refreshToken == null) return false;
    try {
      final response = await _plainDio.post<Map<String, dynamic>>(
        '/auth/refresh',
        data: {'refreshToken': refreshToken},
      );
      final data = response.data!;
      await _storage.save(
        accessToken: data['accessToken'] as String,
        refreshToken: data['refreshToken'] as String,
      );
      return true;
    } catch (_) {
      await _storage.clear();
      return false;
    }
  }
}
