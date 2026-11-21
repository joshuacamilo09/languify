import 'dart:async';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';

/// Um gravador por ecrã (autoDispose): liberta o microfone quando se sai da conversa.
final audioRecorderProvider = Provider.autoDispose<AudioRecorderService>((ref) {
  final service = AudioRecorderService();
  ref.onDispose(service.dispose);
  return service;
});

/// Grava voz em AAC/m4a a 16 kHz mono — o formato que o Whisper aceita e que fica pequeno
/// (~16 KB por segundo), por isso o upload é rápido mesmo em 4G.
class AudioRecorderService {
  final AudioRecorder _recorder = AudioRecorder();

  Future<bool> hasPermission() => _recorder.hasPermission();

  Future<void> start() async {
    final dir = await getTemporaryDirectory();
    final path = '${dir.path}/languify_${DateTime.now().millisecondsSinceEpoch}.m4a';
    await _recorder.start(
      const RecordConfig(encoder: AudioEncoder.aacLc, sampleRate: 16000, numChannels: 1),
      path: path,
    );
  }

  /// Volume da voz, 0–1, a cada 100 ms (alimenta a LgOndaSom).
  ///
  /// O `record` dá o nível em dBFS (−160 = silêncio, 0 = máximo). A fala normal fica entre
  /// −45 e −10, por isso mapeamos −50..0 para 0..1.
  Stream<double> levels() => _recorder
      .onAmplitudeChanged(const Duration(milliseconds: 100))
      .map((amplitude) => ((amplitude.current + 50) / 50).clamp(0.0, 1.0));

  Future<String?> stop() => _recorder.stop();

  Future<void> cancel() async {
    final path = await _recorder.stop();
    if (path != null) await deleteFile(path);
  }

  static Future<void> deleteFile(String path) async {
    final file = File(path);
    if (await file.exists()) await file.delete();
  }

  Future<void> dispose() => _recorder.dispose();
}
