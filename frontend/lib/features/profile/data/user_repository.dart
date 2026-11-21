import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/api_error.dart';
import '../../auth/data/auth_models.dart';

final userRepositoryProvider = Provider<UserRepository>(
  (ref) => UserRepository(ref.watch(dioProvider)),
);

/// Perfil, definições, exportação e eliminação de conta.
class UserRepository {
  UserRepository(this._dio);

  final Dio _dio;

  Future<UserProfile> updateProfile({String? name, String? nativeLanguage}) => _guard(() async {
        final response = await _dio.patch<Map<String, dynamic>>(
          '/users/me',
          data: {
            if (name != null) 'name': name,
            if (nativeLanguage != null) 'nativeLanguage': nativeLanguage,
          },
        );
        return UserProfile.fromJson(response.data!);
      });

  Future<UserSettings> updateSettings(UserSettings settings) => _guard(() async {
        final response =
            await _dio.put<Map<String, dynamic>>('/users/me/settings', data: settings.toJson());
        return UserSettings.fromJson(response.data!);
      });

  /// Descarrega a exportação (RGPD) e guarda-a num ficheiro JSON legível na pasta temporária.
  ///
  /// [onProgress] recebe 0–1 enquanto descarrega (ou null quando o servidor não diz o tamanho
  /// total — a barra fica indeterminada). Devolve o caminho do ficheiro.
  Future<String> exportData({void Function(double? progress)? onProgress}) => _guard(() async {
        final response = await _dio.get<dynamic>(
          '/users/me/export',
          options: Options(receiveTimeout: const Duration(minutes: 2)),
          onReceiveProgress: (received, total) =>
              onProgress?.call(total > 0 ? (received / total).clamp(0.0, 1.0) : null),
        );
        final pretty = const JsonEncoder.withIndent('  ').convert(response.data);
        final dir = await getTemporaryDirectory();
        final stamp = DateTime.now().toIso8601String().substring(0, 10);
        final file = File('${dir.path}/languify-dados-$stamp.json');
        await file.writeAsString(pretty, flush: true);
        return file.path;
      });

  Future<void> deleteAccount() => _guard(() => _dio.delete<void>('/users/me'));

  Future<T> _guard<T>(Future<T> Function() call) async {
    try {
      return await call();
    } catch (e) {
      throw ApiError.from(e);
    }
  }
}
