import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Há rede? Alimenta os banners «Sem ligação» de cada ecrã.
///
/// Nota: "ter wi-fi" não garante que o servidor responda, por isso os ecrãs continuam a
/// tratar erros de rede nos pedidos. Isto serve para AVISAR cedo, não para decidir tudo.
final onlineProvider = StreamProvider<bool>((ref) async* {
  final connectivity = Connectivity();
  bool isOnline(List<ConnectivityResult> results) =>
      results.any((r) => r != ConnectivityResult.none);

  yield isOnline(await connectivity.checkConnectivity());
  yield* connectivity.onConnectivityChanged.map(isOnline).distinct();
});

/// Atalho síncrono: enquanto ainda não se sabe, assume que há rede (não mostra o banner).
final isOfflineProvider = Provider<bool>(
  (ref) => ref.watch(onlineProvider).maybeWhen(data: (online) => !online, orElse: () => false),
);
