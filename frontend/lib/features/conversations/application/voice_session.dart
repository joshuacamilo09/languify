import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../core/services/audio_recorder_service.dart';
import '../data/conversation_models.dart';

/// As fases de uma mensagem de voz — são os 5 estados do LgMicrofone (+ falhou).
enum VoicePhase {
  /// À espera («Toque para falar»).
  idle,

  /// A gravar, com o tempo e a onda de som.
  recording,

  /// A enviar o áudio / o servidor a transcrever («A processar…»).
  processing,

  /// O áudio já chegou ao servidor, que está a transcrever e a traduzir («A traduzir…»).
  translating,

  /// Enviada: mostra a tradução que a outra pessoa recebeu.
  done,

  /// O envio falhou (o ficheiro fica guardado para «Tentar de novo»).
  failed,
}

/// Uma "sessão" do microfone: gravar → enviar → mostrar o resultado.
///
/// É um [ChangeNotifier] simples (e não um provider) porque vive só enquanto o ecrã está
/// aberto e o cara-a-cara precisa de duas (uma por metade). O ecrã cria-a no `initState` e
/// destrói-a no `dispose`.
///
/// Sobre «A processar» → «A traduzir»: o backend faz transcrição + tradução num só pedido,
/// por isso não sabemos o momento exato em que uma acaba e a outra começa. Usamos o fim do
/// upload como fronteira: até lá o áudio está a ser enviado/recebido; depois o servidor já
/// o tem e está a trabalhar nele.
class VoiceSession extends ChangeNotifier {
  VoiceSession({
    required AudioRecorderService recorder,
    required Future<ChatMessage> Function(String path, void Function() onUploaded) send,
    this.maxDuration = const Duration(seconds: 60),
  })  : _recorder = recorder,
        _send = send;

  final AudioRecorderService _recorder;
  final Future<ChatMessage> Function(String path, void Function() onUploaded) _send;

  /// Gravações maiores param sozinhas (o backend recusa áudio muito longo).
  final Duration maxDuration;

  VoicePhase _phase = VoicePhase.idle;
  Duration _elapsed = Duration.zero;
  final List<double> _levels = [];
  ChatMessage? _result;
  Object? _error;
  bool _permissionDenied = false;
  String? _pendingPath;

  Timer? _ticker;
  StreamSubscription<double>? _levelsSub;
  DateTime? _startedAt;
  bool _disposed = false;

  VoicePhase get phase => _phase;
  Duration get elapsed => _elapsed;
  List<double> get levels => List.unmodifiable(_levels);
  ChatMessage? get result => _result;
  Object? get error => _error;
  bool get permissionDenied => _permissionDenied;
  bool get isBusy => _phase == VoicePhase.processing || _phase == VoicePhase.translating;
  bool get isActive => _phase != VoicePhase.idle;

  /// Toque no microfone: começa, para ou recomeça, conforme a fase.
  Future<void> toggle() async {
    switch (_phase) {
      case VoicePhase.idle:
      case VoicePhase.done:
      case VoicePhase.failed:
        await start();
      case VoicePhase.recording:
        await stop();
      case VoicePhase.processing:
      case VoicePhase.translating:
        break; // ocupado: ignora toques repetidos
    }
  }

  Future<bool> start() async {
    if (!await _recorder.hasPermission()) {
      _permissionDenied = true;
      _set(VoicePhase.idle);
      return false;
    }
    _permissionDenied = false;
    await _discardPending();
    await _recorder.start();
    _levels.clear();
    _result = null;
    _error = null;
    _startedAt = DateTime.now();
    _elapsed = Duration.zero;
    _ticker?.cancel();
    _ticker = Timer.periodic(const Duration(milliseconds: 250), (_) {
      _elapsed = DateTime.now().difference(_startedAt!);
      if (_elapsed >= maxDuration) {
        unawaited(stop());
      } else {
        _notify();
      }
    });
    await _levelsSub?.cancel();
    _levelsSub = _recorder.levels().listen((level) {
      _levels.add(level);
      if (_levels.length > 60) _levels.removeAt(0);
      _notify();
    });
    _set(VoicePhase.recording);
    return true;
  }

  Future<void> stop() async {
    if (_phase != VoicePhase.recording) return;
    _stopTicking();
    final path = await _recorder.stop();
    // Toques acidentais (menos de meio segundo) não chegam a ser enviados.
    if (path == null || _elapsed < const Duration(milliseconds: 500)) {
      if (path != null) await AudioRecorderService.deleteFile(path);
      _set(VoicePhase.idle);
      return;
    }
    _pendingPath = path;
    await _upload();
  }

  /// Volta a enviar a última gravação (depois de uma falha).
  Future<void> retry() async {
    if (_pendingPath == null || isBusy) return;
    await _upload();
  }

  Future<void> cancel() async {
    _stopTicking();
    if (_phase == VoicePhase.recording) await _recorder.cancel();
    await _discardPending();
    _result = null;
    _error = null;
    _set(VoicePhase.idle);
  }

  /// Fecha o painel depois de uma mensagem enviada.
  void reset() {
    if (isBusy || _phase == VoicePhase.recording) return;
    _result = null;
    _error = null;
    _set(VoicePhase.idle);
  }

  Future<void> _upload() async {
    final path = _pendingPath!;
    _error = null;
    _set(VoicePhase.processing);
    try {
      final message = await _send(path, () {
        if (_phase == VoicePhase.processing) _set(VoicePhase.translating);
      });
      _result = message;
      _pendingPath = null;
      await AudioRecorderService.deleteFile(path);
      _set(VoicePhase.done);
    } catch (e) {
      _error = e;
      _set(VoicePhase.failed);
    }
  }

  Future<void> _discardPending() async {
    final path = _pendingPath;
    _pendingPath = null;
    if (path != null) await AudioRecorderService.deleteFile(path);
  }

  void _stopTicking() {
    _ticker?.cancel();
    _ticker = null;
    _levelsSub?.cancel();
    _levelsSub = null;
  }

  void _set(VoicePhase phase) {
    _phase = phase;
    _notify();
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _stopTicking();
    if (_phase == VoicePhase.recording) unawaited(_recorder.cancel());
    unawaited(_discardPending());
    super.dispose();
  }
}
