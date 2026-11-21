/// Os textos da metade do ecrã da OUTRA pessoa no cara-a-cara.
///
/// Essa pessoa pode não perceber português, por isso a metade dela fala a língua dela
/// («タップして話す», «Toque para falar»…). São poucas frases, por isso ficam aqui em código
/// em vez de num sistema de tradução completo (ARB/intl).
class GuestStrings {
  const GuestStrings({
    required this.tapToSpeak,
    required this.tapToStop,
    required this.speakPrompt,
    required this.waiting,
    required this.speaking,
    required this.otherSpeaking,
    required this.listening,
    required this.translation,
    required this.translating,
    required this.micUnavailable,
    required this.offline,
    required this.translationError,
    required this.changeLanguage,
  });

  final String tapToSpeak;
  final String tapToStop;

  /// «Fala em português» / «日本語で話してください».
  final String speakPrompt;
  final String waiting;
  final String speaking;
  final String otherSpeaking;
  final String listening;
  final String translation;
  final String translating;
  final String micUnavailable;
  final String offline;
  final String translationError;
  final String changeLanguage;

  static GuestStrings of(String languageCode) =>
      _all[languageCode.split('-').first] ?? _all['en']!;

  static const Map<String, GuestStrings> _all = {
    'pt': GuestStrings(
      tapToSpeak: 'Toque para falar',
      tapToStop: 'Toque para parar',
      speakPrompt: 'Fala em português',
      waiting: 'Em espera',
      speaking: '● A falar',
      otherSpeaking: 'Outra pessoa a falar',
      listening: 'A ouvir',
      translation: 'Tradução',
      translating: 'A traduzir…',
      micUnavailable: 'Microfone indisponível',
      offline: 'Sem ligação',
      translationError: 'Erro na tradução',
      changeLanguage: 'Mudar língua',
    ),
    'en': GuestStrings(
      tapToSpeak: 'Tap to speak',
      tapToStop: 'Tap to stop',
      speakPrompt: 'Speak in English',
      waiting: 'Waiting',
      speaking: '● Speaking',
      otherSpeaking: 'The other person is speaking',
      listening: 'Listening',
      translation: 'Translation',
      translating: 'Translating…',
      micUnavailable: 'Microphone unavailable',
      offline: 'Offline',
      translationError: 'Translation error',
      changeLanguage: 'Change language',
    ),
    'es': GuestStrings(
      tapToSpeak: 'Toca para hablar',
      tapToStop: 'Toca para parar',
      speakPrompt: 'Habla en español',
      waiting: 'En espera',
      speaking: '● Hablando',
      otherSpeaking: 'Habla la otra persona',
      listening: 'Escuchando',
      translation: 'Traducción',
      translating: 'Traduciendo…',
      micUnavailable: 'Micrófono no disponible',
      offline: 'Sin conexión',
      translationError: 'Error de traducción',
      changeLanguage: 'Cambiar idioma',
    ),
    'fr': GuestStrings(
      tapToSpeak: 'Touchez pour parler',
      tapToStop: 'Touchez pour arrêter',
      speakPrompt: 'Parlez en français',
      waiting: 'En attente',
      speaking: '● Vous parlez',
      otherSpeaking: "L'autre personne parle",
      listening: 'Écoute',
      translation: 'Traduction',
      translating: 'Traduction…',
      micUnavailable: 'Micro indisponible',
      offline: 'Hors ligne',
      translationError: 'Erreur de traduction',
      changeLanguage: 'Changer de langue',
    ),
    'de': GuestStrings(
      tapToSpeak: 'Zum Sprechen tippen',
      tapToStop: 'Zum Beenden tippen',
      speakPrompt: 'Sprechen Sie Deutsch',
      waiting: 'Bereit',
      speaking: '● Sie sprechen',
      otherSpeaking: 'Die andere Person spricht',
      listening: 'Hört zu',
      translation: 'Übersetzung',
      translating: 'Wird übersetzt…',
      micUnavailable: 'Mikrofon nicht verfügbar',
      offline: 'Offline',
      translationError: 'Übersetzungsfehler',
      changeLanguage: 'Sprache ändern',
    ),
    'it': GuestStrings(
      tapToSpeak: 'Tocca per parlare',
      tapToStop: 'Tocca per fermare',
      speakPrompt: 'Parla in italiano',
      waiting: 'In attesa',
      speaking: '● Stai parlando',
      otherSpeaking: "Parla l'altra persona",
      listening: 'In ascolto',
      translation: 'Traduzione',
      translating: 'Traduzione…',
      micUnavailable: 'Microfono non disponibile',
      offline: 'Offline',
      translationError: 'Errore di traduzione',
      changeLanguage: 'Cambia lingua',
    ),
    'nl': GuestStrings(
      tapToSpeak: 'Tik om te praten',
      tapToStop: 'Tik om te stoppen',
      speakPrompt: 'Spreek Nederlands',
      waiting: 'Wachten',
      speaking: '● Je praat',
      otherSpeaking: 'De ander praat',
      listening: 'Luistert',
      translation: 'Vertaling',
      translating: 'Vertalen…',
      micUnavailable: 'Microfoon niet beschikbaar',
      offline: 'Offline',
      translationError: 'Vertaalfout',
      changeLanguage: 'Taal wijzigen',
    ),
    'ja': GuestStrings(
      tapToSpeak: 'タップして話す',
      tapToStop: 'タップして停止',
      speakPrompt: '日本語で話してください',
      waiting: '待機中',
      speaking: '● 話しています',
      otherSpeaking: '相手が話しています',
      listening: '聞き取り中',
      translation: '翻訳',
      translating: '翻訳中…',
      micUnavailable: 'マイクは使えません',
      offline: 'オフライン',
      translationError: '翻訳エラー',
      changeLanguage: '言語を変更',
    ),
    'zh': GuestStrings(
      tapToSpeak: '点击说话',
      tapToStop: '点击停止',
      speakPrompt: '请说中文',
      waiting: '等待中',
      speaking: '● 正在说话',
      otherSpeaking: '对方正在说话',
      listening: '正在聆听',
      translation: '翻译',
      translating: '正在翻译…',
      micUnavailable: '麦克风不可用',
      offline: '无网络连接',
      translationError: '翻译出错',
      changeLanguage: '更改语言',
    ),
    'ar': GuestStrings(
      tapToSpeak: 'اضغط للتحدث',
      tapToStop: 'اضغط للإيقاف',
      speakPrompt: 'تحدّث بالعربية',
      waiting: 'في الانتظار',
      speaking: '● تتحدث الآن',
      otherSpeaking: 'الشخص الآخر يتحدث',
      listening: 'جارٍ الاستماع',
      translation: 'الترجمة',
      translating: 'جارٍ الترجمة…',
      micUnavailable: 'الميكروفون غير متاح',
      offline: 'لا يوجد اتصال',
      translationError: 'خطأ في الترجمة',
      changeLanguage: 'تغيير اللغة',
    ),
    'ru': GuestStrings(
      tapToSpeak: 'Нажмите, чтобы говорить',
      tapToStop: 'Нажмите, чтобы остановить',
      speakPrompt: 'Говорите по-русски',
      waiting: 'Ожидание',
      speaking: '● Вы говорите',
      otherSpeaking: 'Говорит собеседник',
      listening: 'Слушаю',
      translation: 'Перевод',
      translating: 'Перевожу…',
      micUnavailable: 'Микрофон недоступен',
      offline: 'Нет соединения',
      translationError: 'Ошибка перевода',
      changeLanguage: 'Сменить язык',
    ),
  };
}
