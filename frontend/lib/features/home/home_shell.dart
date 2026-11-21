import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../shared/widgets/lg/lg.dart';

/// A "moldura" dos 4 separadores principais, com a LgNav em baixo.
///
/// O `StatefulShellRoute.indexedStack` guarda o estado de cada separador (posição da lista,
/// zoom do mapa…) quando se muda de um para outro.
class HomeShell extends StatelessWidget {
  const HomeShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: navigationShell,
      bottomNavigationBar: LgNav(
        currentIndex: navigationShell.currentIndex,
        // Tocar no separador onde já se está volta ao início desse separador.
        onTap: (index) =>
            navigationShell.goBranch(index, initialLocation: index == navigationShell.currentIndex),
      ),
    );
  }
}
