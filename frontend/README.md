# Languify: app (Flutter)

App móvel (iOS + Android) do Languify, ligada ao backend em `../backend`.

**Flutter ≥ 3.27 · Dart 3 · Riverpod · go_router · Dio · STOMP/WebSocket · record · flutter_tts · flutter_map**

A interface segue o design **«Languify · Legenda»** (Claude Design): neutros + uma só cor de destaque (coral) reservada à voz e ao que é importante, Atkinson Hyperlegible, toque mínimo de 48 px, contraste AA, tema claro e escuro, e todos os estados de cada ecrã (vazio, a carregar, erro, sem rede, permissão recusada).

---

## Ecrãs

| Ecrã | Artboard | O que faz |
|---|---|---|
| Onboarding | Main | 3 passos: voz, cara-a-cara, agente. «Saltar» vai para a língua. |
| Qual é a tua língua? | Lingua | Lista com pesquisa (nome nativo e em português). Também abre do Perfil. |
| Login | Login | Opções (email, Google, Apple) e formulário; entrar ↔ criar conta sem mudar de ecrã. |
| Conversas | Conversas | Cartão Cara-a-cara, conversas remotas recentes (não lidas, online), «Nova conversa». |
| Nova conversa | NovaConversa | Pesquisa por nome ou email, «Conversar». |
| Conversa | C-Conversa / C-ConversaEscuro | Original + tradução (tocar troca o destaque), Ouvir, Explicar, Lida/Entregue/A enviar, compositor e painel do microfone com 5 estados e onda de som. |
| Cara-a-cara | C-CaraACara | Duas metades (a de cima rodada e na língua da outra pessoa), língua de cada lado, trocar lados, avisos na faixa do meio. |
| Painel do agente | Agente | Explicar (termos + diferença cultural), Sugestões (tocar envia), Resumo (chips, pendente, copiar). |
| Mapa | Mapa | Círculos por cidade, filtros, pesquisa, cartão da zona, aviso de localização desligada. |
| Histórico | Historico | Agrupado por data, filtros Todas/Remotas/Cara-a-cara, pesquisa por pessoa, cidade ou língua. |
| Detalhe | DetalheConversa | Data, mensagens, línguas, local, mini-mapa, resumo do agente. |
| Perfil | Perfil | Língua, voz, leitura automática, tema, localização, privacidade, terminar sessão. |
| Privacidade e dados | Privacidade | O que guardamos, exportar (com progresso e «Descarregar»), apagar conta (escrever APAGAR). |

### O design system no código

| Design | Código |
|---|---|
| Cores (claro/escuro) | `core/theme/lg_colors.dart` → `context.lg.destaque`, `context.lg.superficie`… |
| Tipografia | `core/theme/lg_text.dart` → `LgText.mensagem`, `LgText.legenda`… |
| LgBotao, LgBotaoIcone | `shared/widgets/lg/lg_buttons.dart` |
| LgEtiquetaLingua, LgChipEstado | `shared/widgets/lg/lg_labels.dart` |
| LgCampoTexto, LgPesquisa, LgInterruptor, LgSegmentado | `shared/widgets/lg/lg_inputs.dart` |
| LgMicrofone (5 estados), LgOndaSom | `shared/widgets/lg/lg_mic.dart` |
| LgMensagem | `shared/widgets/lg/lg_message.dart` |
| LgItemConversa, LgNav, LgAvatar | `shared/widgets/lg/lg_layout.dart` |
| LgBannerSemRede, LgEsqueleto, LgEstado | `shared/widgets/lg/lg_feedback.dart` |
| Ícones | `shared/widgets/lg/lg_icon.dart` (os SVG do design, copiados tal e qual) |
| LgFolhaAgente | `features/agent/presentation/agent_sheet.dart` |
| LgMetadeCaraACara | `features/conversations/presentation/face_to_face_screen.dart` |

Os ecrãs importam só `shared/widgets/lg/lg.dart`.

---

## Como correr

### 1. Pré-requisitos
- Flutter estável: https://docs.flutter.dev/get-started/install (no fim, `flutter doctor` tem de estar todo verde para Android e/ou iOS).
- Android Studio (emulador Android) e/ou Xcode (simulador iOS, só em macOS).
- O **backend a correr** (`cd ../backend && docker compose up -d`).

### 2. Gerar as pastas nativas (só a primeira vez)
Este repositório tem o código Dart (`lib/`, `test/`, `pubspec.yaml`). As pastas `android/` e `ios/` são geradas pelo Flutter:
```bash
cd frontend
flutter create --org com.joshuacamilo --project-name languify_app --platforms android,ios .
flutter pub get
```
> O `flutter create .` numa pasta que já tem código só cria o que falta. Se ele substituir o `lib/main.dart` ou o `test/widget_test.dart`, volta a pôr o `main.dart` deste repositório e apaga o `widget_test.dart`.

Depois faz a **configuração nativa** (secção abaixo). Sem ela, o microfone e o GPS não funcionam.

### 3. Correr
```bash
flutter run                      # emulador Android → usa http://10.0.2.2:8080
flutter run -d ios               # simulador iOS → usa http://localhost:8080

# Telemóvel real na mesma rede Wi-Fi que o computador:
flutter run --dart-define=API_URL=http://192.168.1.50:8080
```
Para testar uma conversa a dois: abre um emulador Android e um simulador iOS ao mesmo tempo (ou usa o Swagger do backend como segunda pessoa).

### 4. Testes e análise
```bash
flutter analyze
flutter test
```

---

## Configuração nativa (obrigatória)

### Android
**`android/app/src/main/AndroidManifest.xml`**: dentro de `<manifest>`, antes de `<application>`:
```xml
<uses-permission android:name="android.permission.INTERNET"/>
<uses-permission android:name="android.permission.RECORD_AUDIO"/>
<uses-permission android:name="android.permission.ACCESS_COARSE_LOCATION"/>
<uses-permission android:name="android.permission.ACCESS_FINE_LOCATION"/>

<!-- Necessário para o TTS funcionar no Android 11+ -->
<queries>
    <intent>
        <action android:name="android.intent.action.TTS_SERVICE"/>
    </intent>
</queries>
```

**`android/app/src/debug/AndroidManifest.xml`**: permite `http://` em desenvolvimento (em produção usa-se `https://`):
```xml
<manifest xmlns:android="http://schemas.android.com/apk/res/android">
    <uses-permission android:name="android.permission.INTERNET"/>
    <application android:usesCleartextTraffic="true"/>
</manifest>
```

**`android/app/build.gradle.kts`** (ou `build.gradle`): no bloco `defaultConfig`:
```kotlin
minSdk = 24
```

### iOS
**`ios/Runner/Info.plist`**: dentro do `<dict>` principal:
```xml
<key>NSMicrophoneUsageDescription</key>
<string>O Languify usa o microfone para gravar o que dizes e traduzi-lo para a outra pessoa.</string>
<key>NSLocationWhenInUseUsageDescription</key>
<string>Se ativares, o Languify guarda a cidade onde cada conversa aconteceu, para a mostrar no teu mapa.</string>
<key>NSAppTransportSecurity</key>
<dict>
    <!-- Permite http://localhost em desenvolvimento -->
    <key>NSAllowsLocalNetworking</key>
    <true/>
</dict>
```

**`ios/Podfile`**: primeira linha:
```ruby
platform :ios, '13.0'
```

---

## Fontes

A Atkinson Hyperlegible e as Noto Sans (japonês, chinês, árabe) vêm do pacote `google_fonts`, que as descarrega no 1.º uso e as guarda em cache. Para a app funcionar sem rede logo no 1.º arranque (recomendado antes de publicar):
1. Descarrega os `.ttf` de fonts.google.com e mete-os em `assets/google_fonts/`.
2. No `pubspec.yaml`, em `flutter:`, acrescenta `assets: [assets/google_fonts/]`.
3. No `main()`, antes do `runApp`: `GoogleFonts.config.allowRuntimeFetching = false;`

O código não muda: o `google_fonts` usa primeiro os ficheiros locais.

## Mapas

O mapa usa os estilos *Positron* (claro) e *Dark Matter* (escuro) da CARTO, sobre dados do OpenStreetMap, com a atribuição no canto. Os planos grátis servem para desenvolvimento e volumes pequenos; antes de publicar com muitos utilizadores, troca o `urlTemplate` em `shared/widgets/lg/lg_map.dart` por um fornecedor com plano (MapTiler, Stadia Maps, CARTO pago) ou por tiles próprios.

## Logótipos Google e Apple

O design deixa um círculo tracejado onde vão os logótipos oficiais. As regras de marca obrigam a usar os ficheiros oficiais sem alterações, por isso não foram desenhados à mão: descarrega-os dos kits de marca da Google e da Apple, mete-os em `assets/brand/` e troca o `_BrandPlaceholder` em `features/auth/presentation/login_screen.dart` por um `Image.asset`.

---

## Login social (opcional)

**Google**
1. Google Cloud Console → APIs & Services → Credentials → cria um *OAuth client ID* **Web** (este é o `serverClientId`) e um **iOS** (bundle id `com.joshuacamilo.languifyApp`) e um **Android** (package + SHA-1 de `./gradlew signingReport`).
2. Backend: `GOOGLE_CLIENT_IDS=<web-id>,<ios-id>`.
3. App: `flutter run --dart-define=GOOGLE_SERVER_CLIENT_ID=<web-id>`.
4. iOS: no `Info.plist`, adiciona `GIDClientID` (= iOS client id) e o URL scheme com o *reversed client id* (instruções no README do pacote `google_sign_in`).

**Apple** (só iOS, precisa de conta Apple Developer)
1. Xcode → Runner → Signing & Capabilities → **+ Sign in with Apple**.
2. Backend: `APPLE_CLIENT_IDS=<bundle id da app>`.

---

## Estrutura

```
lib/
├── main.dart, app.dart          # arranque (preferências locais), tema claro/escuro, router
├── core/
│   ├── config/env.dart          # URL da API (--dart-define)
│   ├── network/                 # Dio + refresh automático do token, erros ProblemDetail
│   ├── storage/                 # tokens (Keychain/Keystore) e preferências (onboarding)
│   ├── router/app_router.dart   # rotas + redirecionamento por sessão e onboarding
│   ├── services/                # TTS, gravação com nível de voz, GPS, rede, definições do sistema
│   ├── theme/                   # tokens do design: cores, tipografia, ThemeData
│   └── utils/                   # datas em PT («Ontem», «28 out», «Membro desde…»)
├── shared/
│   ├── models/                  # línguas (nomes nativos e em PT) e textos da metade do convidado
│   └── widgets/                 # widgets Lg* do design system + lista/folha de línguas
└── features/                    # uma pasta por funcionalidade
    ├── onboarding/  # 3 passos + escolha da língua
    ├── auth/        (data · application · presentation)
    ├── conversations/           # lista, nova, conversa, cara-a-cara, detalhe, sessão de voz
    ├── realtime/    # cliente STOMP com reconexão
    ├── agent/       # painel do agente
    ├── map/
    ├── history/
    ├── profile/     # perfil, definições, privacidade
    └── home/        # moldura com a LgNav
```

Cada funcionalidade tem 3 camadas:
- **data**: modelos (`fromJson` à mão, sem geração de código) + repositório (chamadas HTTP);
- **application**: controllers Riverpod e a `VoiceSession` (estado e lógica);
- **presentation**: ecrãs e widgets.

---

## Próximos passos
- **Logótipos oficiais** Google/Apple e **fontes embutidas** (secções acima).
- **Recuperar palavra-passe**: o link «Esqueci-me da palavra-passe» ainda só mostra um aviso; falta o fluxo de reset por email no backend.
- **Notificações push**: `flutterfire configure` + `firebase_messaging`; enviar o token para `POST /api/v1/devices` (o backend já está pronto).
- **Interface em várias línguas** com `flutter_localizations` (o texto da app está em português).
