import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:stomp_dart_client/stomp_dart_client.dart';

import '../../core/config/env.dart';
import '../../core/network/api_client.dart';
import '../../core/storage/token_storage.dart';
import '../auth/application/auth_controller.dart';

/// Um evento recebido pelo WebSocket. Formato definido no backend (`RealtimeEvent`):
/// `{ "type": "MESSAGE_CREATED", "conversationId": "...", "data": {...} }`.
class RealtimeEvent {
  const RealtimeEvent(this.type, this.conversationId, this.data);

  final String type;
  final String? conversationId;
  final Map<String, dynamic>? data;

  static const messageCreated = 'MESSAGE_CREATED';
  static const typing = 'TYPING';
  static const read = 'READ';
  static const conversationEnded = 'CONVERSATION_ENDED';
  static const conversationCreated = 'CONVERSATION_CREATED';

  factory RealtimeEvent.fromJson(Map<String, dynamic> json) => RealtimeEvent(
        json['type'] as String,
        json['conversationId'] as String?,
        json['data'] is Map<String, dynamic> ? json['data'] as Map<String, dynamic> : null,
      );
}

/// O cliente de tempo real só existe enquanto há sessão iniciada.
/// Ao fazer logout, o provider é destruído e a ligação fechada (ref.onDispose).
final realtimeClientProvider = Provider<RealtimeClient>((ref) {
  // Só o "status" interessa: editar o perfil não deve fechar a ligação.
  final status = ref.watch(authControllerProvider.select((s) => s.status));
  final dio = ref.watch(dioProvider);
  final client = RealtimeClient(
    ref.watch(tokenStorageProvider),
    // Um pedido HTTP qualquer: se o token estiver expirado, o interceptor renova-o.
    refreshToken: () async {
      try {
        await dio.get<dynamic>('/agent/status');
      } catch (_) {}
    },
  );
  if (status == AuthStatus.authenticated) {
    client.connect();
  }
  ref.onDispose(client.dispose);
  return client;
});

/// Ligação STOMP ao backend com reconexão automática.
///
/// - Os ecrãs pedem um `Stream` de eventos de um destino (ex.: uma conversa).
///   A subscrição STOMP é feita quando alguém ouve, e desfeita quando deixa de ouvir.
/// - Se a ligação cair (túnel, metro, modo avião), voltamos a ligar com backoff
///   e voltamos a subscrever tudo o que estava ativo.
/// - Em cada ligação nova lemos o access token mais recente: se entretanto foi
///   renovado pelo interceptor HTTP, usamos o novo.
class RealtimeClient {
  RealtimeClient(this._tokens, {required Future<void> Function() refreshToken})
      : _refreshToken = refreshToken;

  final TokenStorage _tokens;
  final Future<void> Function() _refreshToken;
  StompClient? _client;
  bool _disposed = false;
  int _attempt = 0;
  Timer? _reconnectTimer;
  Timer? _pingTimer;

  final Map<String, _Subscription> _subscriptions = {};
  final _connectionState = StreamController<bool>.broadcast();

  bool get isConnected => _client?.connected ?? false;

  /// Emite true/false quando a ligação abre/fecha (para mostrar "a ligar...").
  Stream<bool> get connectionChanges => _connectionState.stream;

  Future<void> connect() async {
    if (_disposed) return;
    // O servidor só valida o token no CONNECT: se estiver quase a expirar, renova primeiro.
    if (_isExpiringSoon(_tokens.accessToken)) {
      await _refreshToken();
    }
    final token = _tokens.accessToken;
    if (token == null || _disposed) return;

    // Fecha a ligação anterior. Pomos _client a null ANTES, para que os callbacks
    // da ligação antiga (que vão disparar ao fechar) sejam ignorados.
    final previous = _client;
    _client = null;
    previous?.deactivate();

    late final StompClient client;
    bool isCurrent() => identical(client, _client);

    client = StompClient(
      config: StompConfig(
        url: Env.wsUrl,
        stompConnectHeaders: {'Authorization': 'Bearer $token'},
        // Desligamos a reconexão automática da biblioteca: fazemos a nossa,
        // para poder usar sempre o token mais recente.
        reconnectDelay: Duration.zero,
        heartbeatIncoming: const Duration(seconds: 10),
        heartbeatOutgoing: const Duration(seconds: 10),
        onConnect: (frame) {
          if (isCurrent()) _onConnect(frame);
        },
        onDisconnect: (_) {
          if (isCurrent()) _onConnectionLost();
        },
        onWebSocketDone: () {
          if (isCurrent()) _onConnectionLost();
        },
        onWebSocketError: (dynamic error) {
          debugPrint('WebSocket erro: $error');
          if (isCurrent()) _onConnectionLost();
        },
        onStompError: (frame) {
          debugPrint('STOMP erro: ${frame.body}');
          if (isCurrent()) _onConnectionLost();
        },
      ),
    );
    _client = client;
    client.activate();
  }

  /// Lê o "exp" do JWT (sem validar a assinatura: isso é trabalho do servidor).
  static bool _isExpiringSoon(String? jwt) {
    if (jwt == null) return true;
    try {
      final payload = jwt.split('.')[1];
      final json = jsonDecode(utf8.decode(base64Url.decode(base64Url.normalize(payload))))
          as Map<String, dynamic>;
      final expiresAt = DateTime.fromMillisecondsSinceEpoch((json['exp'] as int) * 1000);
      return expiresAt.difference(DateTime.now()) < const Duration(seconds: 30);
    } catch (_) {
      return true;
    }
  }

  void _onConnect(StompFrame frame) {
    _attempt = 0;
    if (!_connectionState.isClosed) _connectionState.add(true);
    // (Re)subscreve tudo o que os ecrãs estão a ouvir.
    for (final subscription in _subscriptions.values) {
      subscription.attach(this);
    }
    // Ping a cada 30 s para o servidor nos manter como "online".
    _pingTimer?.cancel();
    _pingTimer = Timer.periodic(const Duration(seconds: 30), (_) => _send('/app/presence/ping', {}));
    _send('/app/presence/ping', {});
  }

  void _onConnectionLost() {
    _pingTimer?.cancel();
    if (!_connectionState.isClosed) _connectionState.add(false);
    for (final subscription in _subscriptions.values) {
      subscription.detach();
    }
    if (_disposed || _reconnectTimer?.isActive == true) return;
    // Backoff exponencial: 1 s, 2 s, 4 s, ... até 30 s.
    final delay = Duration(seconds: (1 << _attempt.clamp(0, 5)).clamp(1, 30));
    _attempt++;
    _reconnectTimer = Timer(delay, connect);
  }

  /// Eventos de uma conversa (`/topic/conversations/{id}`).
  Stream<RealtimeEvent> conversationEvents(String conversationId) =>
      _stream('/topic/conversations/$conversationId');

  /// Eventos pessoais (ex.: alguém iniciou uma conversa comigo).
  Stream<RealtimeEvent> userEvents() => _stream('/user/queue/events');

  void sendTyping(String conversationId, bool typing) =>
      _send('/app/conversations/$conversationId/typing', {'typing': typing});

  Stream<RealtimeEvent> _stream(String destination) {
    final existing = _subscriptions[destination];
    if (existing != null) return existing.controller.stream;

    late final _Subscription subscription;
    final controller = StreamController<RealtimeEvent>.broadcast(
      onListen: () {
        if (isConnected) subscription.attach(this);
      },
      onCancel: () {
        subscription.detach();
        _subscriptions.remove(destination);
      },
    );
    subscription = _Subscription(destination, controller);
    _subscriptions[destination] = subscription;
    return controller.stream;
  }

  void _send(String destination, Map<String, dynamic> body) {
    if (!isConnected) return;
    _client!.send(
      destination: destination,
      body: jsonEncode(body),
      headers: {'content-type': 'application/json'},
    );
  }

  void dispose() {
    _disposed = true;
    _reconnectTimer?.cancel();
    _pingTimer?.cancel();
    for (final subscription in _subscriptions.values) {
      subscription.detach();
      subscription.controller.close();
    }
    _subscriptions.clear();
    final client = _client;
    _client = null;
    client?.deactivate();
    _connectionState.close();
  }
}

/// Liga um destino STOMP a um StreamController.
class _Subscription {
  _Subscription(this.destination, this.controller);

  final String destination;
  final StreamController<RealtimeEvent> controller;
  /// Função devolvida pelo `subscribe` do STOMP; chamá-la cancela a subscrição.
  void Function()? _unsubscribe;

  void attach(RealtimeClient client) {
    if (_unsubscribe != null || client._client == null) return;
    _unsubscribe = client._client!.subscribe(
      destination: destination,
      callback: (frame) {
        final body = frame.body;
        if (body == null || controller.isClosed) return;
        try {
          controller.add(RealtimeEvent.fromJson(jsonDecode(body) as Map<String, dynamic>));
        } catch (e) {
          debugPrint('Evento inválido em $destination: $e');
        }
      },
    );
  }

  void detach() {
    try {
      _unsubscribe?.call();
    } catch (_) {
      // A ligação já pode estar fechada.
    }
    _unsubscribe = null;
  }
}
