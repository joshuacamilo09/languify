import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_tts/flutter_tts.dart';

final ttsServiceProvider = Provider<TtsService>((ref) {
  final service = TtsService();
  ref.onDispose(service.stop);
  return service;
});

/// Lê texto em voz alta com o motor de voz do próprio telemóvel (grátis, sem rede).
///
/// A "voz" (feminina/masculina) é aproximada com o tom (pitch): escolher uma voz
/// específica depende das vozes instaladas em cada telemóvel.
class TtsService {
  final FlutterTts _tts = FlutterTts();

  /// @param languageCode código BCP-47 da língua do texto (ex.: "en-US")
  /// @param voiceType "FEMALE" ou "MALE"
  Future<void> speak(String text, String languageCode, {String voiceType = 'FEMALE'}) async {
    if (text.trim().isEmpty) return;
    await _tts.stop();
    await _tts.setLanguage(languageCode);
    await _tts.setSpeechRate(0.5);
    await _tts.setPitch(voiceType == 'MALE' ? 0.85 : 1.1);
    await _tts.speak(text);
  }

  Future<void> stop() => _tts.stop();
}
