import 'package:flutter/material.dart';

import '../../../shared/widgets/lg/lg.dart';

/// Ecrã de arranque, enquanto se tenta recuperar a sessão guardada (normalmente < 1 s).
class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            LgMarca(size: 22),
            SizedBox(height: 24),
            LgSpinner(size: 22),
          ],
        ),
      ),
    );
  }
}
