import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// As SharedPreferences são carregadas no `main()` (antes do primeiro ecrã) e injetadas aqui
/// com um override, para que o router possa ler o estado do onboarding de forma síncrona.
final sharedPreferencesProvider = Provider<SharedPreferences>(
  (ref) => throw UnimplementedError('sharedPreferencesProvider tem de ser injetado no main()'),
);

/// O que se escolheu ANTES de ter conta: se já viu o onboarding e a língua nativa.
class OnboardingState {
  const OnboardingState({required this.seen, this.language});

  final bool seen;

  /// Código da língua escolhida no ecrã «Qual é a tua língua?» (null = ainda não escolheu).
  final String? language;
}

final onboardingProvider =
    NotifierProvider<OnboardingController, OnboardingState>(OnboardingController.new);

class OnboardingController extends Notifier<OnboardingState> {
  static const _seenKey = 'onboarding.seen';
  static const _languageKey = 'onboarding.language';
  static const _guestLanguageKey = 'faceToFace.lastGuestLanguage';

  SharedPreferences get _prefs => ref.read(sharedPreferencesProvider);

  @override
  OnboardingState build() => OnboardingState(
        seen: _prefs.getBool(_seenKey) ?? false,
        language: _prefs.getString(_languageKey),
      );

  Future<void> markSeen() async {
    await _prefs.setBool(_seenKey, true);
    state = OnboardingState(seen: true, language: state.language);
  }

  Future<void> chooseLanguage(String code) async {
    await _prefs.setString(_languageKey, code);
    await _prefs.setBool(_seenKey, true);
    state = OnboardingState(seen: true, language: code);
  }

  /// A última língua usada pela outra pessoa no cara-a-cara (para a próxima vez).
  String? get lastGuestLanguage => _prefs.getString(_guestLanguageKey);

  Future<void> rememberGuestLanguage(String code) => _prefs.setString(_guestLanguageKey, code);
}
