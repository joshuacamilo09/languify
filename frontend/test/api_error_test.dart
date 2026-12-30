import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:languify_app/core/network/api_error.dart';

void main() {
  final request = RequestOptions(path: '/teste');

  test('lê a mensagem, o código e os erros por campo do ProblemDetail', () {
    final error = ApiError.from(
      DioException(
        requestOptions: request,
        response: Response<Map<String, dynamic>>(
          requestOptions: request,
          statusCode: 400,
          data: {
            'detail': 'Dados inválidos',
            'code': 'validation_failed',
            'errors': {'password': 'demasiado curta'},
          },
        ),
      ),
    );

    expect(error.message, 'Dados inválidos');
    expect(error.code, 'validation_failed');
    expect(error.status, 400);
    expect(error.fieldErrors, {'password': 'demasiado curta'});
    expect(error.isNetwork, isFalse);
  });

  test('falhas de ligação e timeouts contam como erros de rede', () {
    for (final type in [DioExceptionType.connectionError, DioExceptionType.receiveTimeout]) {
      final error = ApiError.from(DioException(requestOptions: request, type: type));
      expect(error.isNetwork, isTrue, reason: '$type');
    }
  });
}
