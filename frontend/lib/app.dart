import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';
import 'features/auth/application/auth_controller.dart';

/// Widget raiz: tema (claro/escuro conforme as definições do utilizador) + router.
class LanguifyApp extends ConsumerWidget {
  const LanguifyApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(routerProvider);
    final themeSetting = ref.watch(
      authControllerProvider.select((s) => s.user?.settings.themeMode ?? 'SYSTEM'),
    );

    return MaterialApp.router(
      title: 'Languify',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: switch (themeSetting) {
        'LIGHT' => ThemeMode.light,
        'DARK' => ThemeMode.dark,
        _ => ThemeMode.system,
      },
      routerConfig: router,
    );
  }
}
