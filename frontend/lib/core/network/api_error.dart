import 'package:dio/dio.dart';

/// Erro da API já "traduzido" para algo que se pode mostrar ao utilizador.
///
/// O backend responde sempre com ProblemDetail (RFC 9457):
/// `{ "status": 404, "detail": "Conversa não encontrada", "code": "not_found" }`.
/// Aqui lemos o `detail` (mensagem em português) e o `code` (estável, para lógica).
class ApiError implements Exception {
  ApiError(this.message, {this.code, this.status, this.fieldErrors = const {}});

  final String message;
  final String? code;
  final int? status;

  /// Erros por campo em validações (ex.: {"password": "tem de ter ..."}).
  final Map<String, String> fieldErrors;

  bool get isUnauthorized => status == 401;

  /// Falha de rede (sem ligação ou timeout) — os ecrãs mostram o estado «Sem ligação».
  bool get isNetwork => code == 'offline' || code == 'timeout';

  /// Converte qualquer erro (Dio, timeout, sem rede...) num [ApiError].
  factory ApiError.from(Object error) {
    if (error is ApiError) return error;
    if (error is String) return ApiError(error);
    if (error is DioException) {
      final response = error.response;
      final data = response?.data;
      if (data is Map) {
        final errors = <String, String>{};
        final rawErrors = data['errors'];
        if (rawErrors is Map) {
          rawErrors.forEach((key, value) => errors['$key'] = '$value');
        }
        return ApiError(
          (data['detail'] ?? data['title'] ?? 'Erro inesperado').toString(),
          code: data['code']?.toString(),
          status: response?.statusCode,
          fieldErrors: errors,
        );
      }
      switch (error.type) {
        case DioExceptionType.connectionTimeout:
        case DioExceptionType.receiveTimeout:
        case DioExceptionType.sendTimeout:
          return ApiError('O servidor demorou demasiado a responder.', code: 'timeout');
        case DioExceptionType.connectionError:
          return ApiError(
            'Sem ligação ao servidor. Verifica a internet (ou se o backend está a correr).',
            code: 'offline',
          );
        default:
          return ApiError(
            'Erro de comunicação (${response?.statusCode ?? '?'}).',
            status: response?.statusCode,
          );
      }
    }
    return ApiError('Ocorreu um erro inesperado.');
  }

  @override
  String toString() => message;
}
