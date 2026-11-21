import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/application/auth_controller.dart';
import '../../auth/data/auth_models.dart';
import '../data/user_repository.dart';

final settingsControllerProvider = Provider<SettingsController>(SettingsController.new);

/// Alterar definições e perfil de forma "otimista": a interface muda logo e, se o servidor
/// falhar, volta ao valor anterior e o erro sobe para o ecrã mostrar «Não foi possível
/// guardar · Tentar de novo».
class SettingsController {
  SettingsController(this._ref);

  final Ref _ref;

  UserRepository get _repository => _ref.read(userRepositoryProvider);
  AuthController get _auth => _ref.read(authControllerProvider.notifier);

  Future<void> update(UserSettings Function(UserSettings current) change) async {
    final user = _ref.read(authControllerProvider).user;
    if (user == null) return;
    final next = change(user.settings);
    _auth.updateUser(user.copyWith(settings: next));
    try {
      final saved = await _repository.updateSettings(next);
      final latest = _ref.read(authControllerProvider).user ?? user;
      _auth.updateUser(latest.copyWith(settings: saved));
    } catch (_) {
      _auth.updateUser(user);
      rethrow;
    }
  }

  Future<void> changeNativeLanguage(String code) async {
    final updated = await _repository.updateProfile(nativeLanguage: code);
    _auth.updateUser(updated);
  }
}
