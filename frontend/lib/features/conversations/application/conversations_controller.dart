import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/application/auth_controller.dart';
import '../../realtime/realtime_client.dart';
import '../data/conversation_models.dart';
import '../data/conversation_repository.dart';

/// autoDispose: depois do logout o ecrã desaparece e a lista é descartada
/// (não fica a lista da conta anterior em memória).
final conversationsProvider = AsyncNotifierProvider.autoDispose<ConversationsController,
    List<Conversation>>(ConversationsController.new);

/// Lista de conversas do utilizador.
///
/// Recarrega quando:
/// - muda o utilizador (logout/login de outra conta);
/// - chega um evento pessoal pelo WebSocket (ex.: alguém iniciou uma conversa comigo);
/// - o ecrã pede (pull-to-refresh, ou ao voltar de uma conversa).
class ConversationsController extends AutoDisposeAsyncNotifier<List<Conversation>> {
  StreamSubscription<RealtimeEvent>? _userEvents;

  @override
  Future<List<Conversation>> build() async {
    ref.watch(authControllerProvider.select((s) => s.user?.id));
    final realtime = ref.watch(realtimeClientProvider);

    _userEvents?.cancel();
    _userEvents = realtime.userEvents().listen((_) => refresh());
    ref.onDispose(() => _userEvents?.cancel());

    return ref.read(conversationRepositoryProvider).list();
  }

  Future<void> refresh() async {
    state = await AsyncValue.guard(() => ref.read(conversationRepositoryProvider).list());
  }
}
