import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/services/tts_service.dart';
import '../../auth/application/auth_controller.dart';
import '../../realtime/realtime_client.dart';
import '../data/conversation_models.dart';
import '../data/conversation_repository.dart';

/// Uma mensagem de texto que ainda não chegou ao servidor («A enviar») ou que falhou
/// («Não foi possível enviar · Tentar de novo»).
class PendingMessage {
  const PendingMessage({
    required this.localId,
    required this.text,
    required this.createdAt,
    this.failed = false,
    this.speakerParticipantId,
  });

  final String localId;
  final String text;
  final DateTime createdAt;
  final bool failed;
  final String? speakerParticipantId;

  PendingMessage copyWith({bool? failed}) => PendingMessage(
        localId: localId,
        text: text,
        createdAt: createdAt,
        failed: failed ?? this.failed,
        speakerParticipantId: speakerParticipantId,
      );
}

/// Estado do ecrã de uma conversa.
class ChatState {
  const ChatState({
    this.conversation,
    this.messages = const [],
    this.loading = true,
    this.loadingMore = false,
    this.nextCursor,
    this.otherTyping = false,
    this.sending = false,
    this.error,
    this.pending = const [],
  });

  final Conversation? conversation;

  /// Da mais antiga para a mais recente.
  final List<ChatMessage> messages;
  final bool loading;
  final bool loadingMore;
  final String? nextCursor;
  final bool otherTyping;
  final bool sending;
  final Object? error;

  /// Mensagens minhas ainda sem resposta do servidor (aparecem no fim da lista).
  final List<PendingMessage> pending;

  bool get canLoadMore => nextCursor != null && !loadingMore;

  ChatState copyWith({
    Conversation? conversation,
    List<ChatMessage>? messages,
    bool? loading,
    bool? loadingMore,
    String? nextCursor,
    bool clearCursor = false,
    bool? otherTyping,
    bool? sending,
    Object? error,
    bool clearError = false,
    List<PendingMessage>? pending,
  }) =>
      ChatState(
        conversation: conversation ?? this.conversation,
        messages: messages ?? this.messages,
        loading: loading ?? this.loading,
        loadingMore: loadingMore ?? this.loadingMore,
        nextCursor: clearCursor ? null : (nextCursor ?? this.nextCursor),
        otherTyping: otherTyping ?? this.otherTyping,
        sending: sending ?? this.sending,
        error: clearError ? null : (error ?? this.error),
        pending: pending ?? this.pending,
      );
}

/// Um controller por conversa aberta (`family`), destruído ao sair do ecrã (`autoDispose`).
final chatControllerProvider =
    NotifierProvider.autoDispose.family<ChatController, ChatState, String>(ChatController.new);

/// Lógica de uma conversa: carregar, paginar, enviar texto/voz, tempo real e leitura em voz alta.
///
/// As mensagens enviadas por nós entram na lista pela resposta HTTP E voltam pelo
/// WebSocket; o [_addMessage] ignora duplicados pelo id.
class ChatController extends AutoDisposeFamilyNotifier<ChatState, String> {
  late String _conversationId;
  bool _disposed = false;
  StreamSubscription<RealtimeEvent>? _events;
  Timer? _typingReset;
  DateTime _lastTypingSent = DateTime.fromMillisecondsSinceEpoch(0);

  @override
  ChatState build(String conversationId) {
    _conversationId = conversationId;
    ref.onDispose(() {
      _disposed = true;
      _events?.cancel();
      _typingReset?.cancel();
    });
    Future.microtask(_load);
    return const ChatState();
  }

  ConversationRepository get _repository => ref.read(conversationRepositoryProvider);

  /// Atualiza o estado só se o ecrã ainda estiver aberto (as respostas HTTP
  /// podem chegar depois de o utilizador já ter saído da conversa).
  void _emit(ChatState Function(ChatState current) update) {
    if (!_disposed) state = update(state);
  }

  Future<void> _load() async {
    try {
      final conversation = await _repository.get(_conversationId);
      final page = await _repository.messages(_conversationId);
      if (_disposed) return;
      state = state.copyWith(
        conversation: conversation,
        messages: page.items.reversed.toList(),
        nextCursor: page.nextCursor,
        loading: false,
        clearError: true,
      );
      _events?.cancel();
      _events = ref.read(realtimeClientProvider).conversationEvents(_conversationId).listen(_onEvent);
      unawaited(_markRead());
    } catch (e) {
      _emit((s) => s.copyWith(loading: false, error: e));
    }
  }

  Future<void> retry() async {
    state = const ChatState();
    await _load();
  }

  /// Carrega mensagens mais antigas (quando o utilizador sobe até ao topo).
  Future<void> loadMore() async {
    if (!state.canLoadMore) return;
    state = state.copyWith(loadingMore: true);
    try {
      final page = await _repository.messages(_conversationId, before: state.nextCursor);
      _emit(
        (s) => s.copyWith(
          messages: [...page.items.reversed, ...s.messages],
          nextCursor: page.nextCursor,
          clearCursor: page.nextCursor == null,
          loadingMore: false,
        ),
      );
    } catch (e) {
      _emit((s) => s.copyWith(loadingMore: false));
    }
  }

  /// Envia texto de forma "otimista": a mensagem aparece logo com «A enviar» e, se falhar,
  /// fica com «Não foi possível enviar · Tentar de novo» em vez de desaparecer.
  Future<void> sendText(String text, {String? speakerParticipantId}) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return;
    final pending = PendingMessage(
      localId: 'local-${DateTime.now().microsecondsSinceEpoch}',
      text: trimmed,
      createdAt: DateTime.now(),
      speakerParticipantId: speakerParticipantId,
    );
    state = state.copyWith(pending: [...state.pending, pending]);
    typing(false);
    await _deliver(pending);
  }

  /// «Tentar de novo» numa mensagem que falhou.
  Future<void> retryPending(String localId) async {
    final pending = state.pending.where((p) => p.localId == localId).firstOrNull;
    if (pending == null) return;
    _replacePending(localId, pending.copyWith(failed: false));
    await _deliver(pending.copyWith(failed: false));
  }

  void discardPending(String localId) =>
      _emit((s) => s.copyWith(pending: s.pending.where((p) => p.localId != localId).toList()));

  Future<void> _deliver(PendingMessage pending) async {
    try {
      final message = await _repository.sendText(
        _conversationId,
        pending.text,
        speakerParticipantId: pending.speakerParticipantId,
      );
      _emit((s) => s.copyWith(pending: s.pending.where((p) => p.localId != pending.localId).toList()));
      _addMessage(message);
    } catch (_) {
      _replacePending(pending.localId, pending.copyWith(failed: true));
    }
  }

  void _replacePending(String localId, PendingMessage replacement) => _emit(
        (s) => s.copyWith(
          pending: [for (final p in s.pending) p.localId == localId ? replacement : p],
        ),
      );

  /// Envia uma gravação (ver [VoiceSession]). Devolve a mensagem para o painel de voz
  /// mostrar a tradução.
  Future<ChatMessage> sendVoice(
    String filePath, {
    String? speakerParticipantId,
    void Function()? onUploaded,
  }) async {
    _emit((s) => s.copyWith(sending: true));
    try {
      final message = await _repository.sendVoice(
        _conversationId,
        filePath,
        speakerParticipantId: speakerParticipantId,
        onUploaded: onUploaded,
      );
      _addMessage(message);
      return message;
    } finally {
      _emit((s) => s.copyWith(sending: false));
    }
  }

  /// Cara-a-cara: muda a língua de um dos lados. As mensagens seguintes já usam a nova.
  Future<void> changeLanguage(String participantId, String language) async {
    final updated = await _repository.changeLanguage(_conversationId, participantId, language);
    _emit((s) => s.copyWith(conversation: updated));
  }

  /// Envia "a escrever..." no máximo a cada 3 s (não inundamos o WebSocket).
  void typing(bool isTyping) {
    final realtime = ref.read(realtimeClientProvider);
    final now = DateTime.now();
    if (isTyping && now.difference(_lastTypingSent) < const Duration(seconds: 3)) return;
    _lastTypingSent = isTyping ? now : DateTime.fromMillisecondsSinceEpoch(0);
    realtime.sendTyping(_conversationId, isTyping);
  }

  Future<Conversation> end() async {
    final conversation = await _repository.end(_conversationId);
    _emit((s) => s.copyWith(conversation: conversation));
    return conversation;
  }

  /// Lê uma mensagem em voz alta na língua de destino (a tradução).
  Future<void> speak(ChatMessage message, {bool original = false}) {
    final settings = ref.read(authControllerProvider).user?.settings;
    return ref.read(ttsServiceProvider).speak(
          original ? message.originalText : message.translatedText,
          original ? message.originalLanguage : message.targetLanguage,
          voiceType: settings?.voiceType ?? 'FEMALE',
        );
  }

  // ------------------------------------------------------------------ tempo real

  void _onEvent(RealtimeEvent event) {
    final data = event.data;
    switch (event.type) {
      case RealtimeEvent.messageCreated:
        if (data != null) {
          _addMessage(ChatMessage.fromJson(data));
          unawaited(_markRead());
        }
      case RealtimeEvent.typing:
        final myId = state.conversation?.myParticipantId;
        if (data != null && data['participantId'] != myId) {
          final isTyping = data['typing'] == true;
          state = state.copyWith(otherTyping: isTyping);
          _typingReset?.cancel();
          if (isTyping) {
            _typingReset = Timer(const Duration(seconds: 5), () {
              _emit((s) => s.copyWith(otherTyping: false));
            });
          }
        }
      case RealtimeEvent.read:
        final conversation = state.conversation;
        if (data != null && conversation != null) {
          final readAt = DateTime.tryParse('${data['readAt']}');
          state = state.copyWith(
            conversation: conversation.copyWith(
              participants: [
                for (final p in conversation.participants)
                  p.id == data['participantId'] ? p.copyWith(lastReadAt: readAt) : p,
              ],
            ),
          );
        }
      case RealtimeEvent.conversationEnded:
        final conversation = state.conversation;
        if (conversation != null) {
          state = state.copyWith(conversation: conversation.copyWith(status: 'ENDED'));
        }
    }
  }

  /// Junta uma mensagem à lista (sem duplicados) e decide se a lê em voz alta.
  void _addMessage(ChatMessage message) {
    if (_disposed || state.messages.any((m) => m.id == message.id)) return;
    final messages = [...state.messages, message]
      ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
    state = state.copyWith(
      messages: messages,
      otherTyping: message.senderParticipantId == state.conversation?.myParticipantId
          ? state.otherTyping
          : false,
    );
    _maybeSpeak(message);
  }

  /// Cara-a-cara: lê SEMPRE a tradução (é o objetivo do modo).
  /// Remoto: lê as mensagens do outro, se a opção "ler automaticamente" estiver ligada.
  void _maybeSpeak(ChatMessage message) {
    final conversation = state.conversation;
    if (conversation == null) return;
    final autoPlay = ref.read(authControllerProvider).user?.settings.autoPlayTts ?? true;
    final fromOther = message.senderParticipantId != conversation.myParticipantId;
    if (conversation.isFaceToFace || (fromOther && autoPlay)) {
      unawaited(speak(message));
    }
  }

  Future<void> _markRead() async {
    try {
      await _repository.markRead(_conversationId);
    } catch (_) {
      // Não é crítico: tenta outra vez na próxima mensagem.
    }
  }
}
