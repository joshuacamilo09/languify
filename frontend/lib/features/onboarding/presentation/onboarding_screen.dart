import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/storage/preferences.dart';
import '../../../core/theme/lg_colors.dart';
import '../../../core/theme/lg_text.dart';
import '../../../shared/widgets/lg/lg.dart';

/// Onboarding em 3 passos (artboard «Main»): voz, cara-a-cara e agente.
///
/// Cada passo tem uma ilustração feita com os próprios componentes da app (mensagens,
/// microfone, metades do cara-a-cara), por isso fica sempre coerente com o resto.
class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  static const _copy = [
    (
      'Fala na tua língua. Eles ouvem na deles.',
      'Carrega no microfone e fala. A tradução chega por escrito e em voz alta, ao mesmo tempo que o original.',
    ),
    (
      'Cara-a-cara, num só telemóvel.',
      'Pousa o telemóvel entre os dois. Cada pessoa tem a sua metade, a sua língua e o seu microfone.',
    ),
    (
      'Um agente que percebe o contexto.',
      'Explica calão e diferenças culturais, sugere respostas e resume a conversa no fim.',
    ),
  ];

  int _step = 0;

  Future<void> _finish() async {
    await ref.read(onboardingProvider.notifier).markSeen();
    if (mounted) context.go('/language');
  }

  @override
  Widget build(BuildContext context) {
    final c = context.lg;
    final (title, body) = _copy[_step];
    final duration = context.reduceMotion ? Duration.zero : const Duration(milliseconds: 220);

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            SizedBox(
              height: 56,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 8, 0),
                child: Row(
                  children: [
                    const LgMarca(),
                    const Spacer(),
                    LgBotao.texto(label: 'Saltar', onPressed: _finish),
                  ],
                ),
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
                child: Center(
                  child: AnimatedSwitcher(
                    duration: duration,
                    child: ExcludeSemantics(
                      key: ValueKey(_step),
                      child: switch (_step) {
                        0 => const _VoiceIllustration(),
                        1 => const _FaceToFaceIllustration(),
                        _ => const _AgentIllustration(),
                      },
                    ),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Semantics(
                    label: 'Passo ${_step + 1} de 3',
                    child: Row(
                      children: [
                        for (var i = 0; i < 3; i++) ...[
                          if (i > 0) const SizedBox(width: 6),
                          AnimatedContainer(
                            duration: duration,
                            width: i == _step ? 28 : 12,
                            height: 4,
                            decoration: BoxDecoration(
                              color: i == _step ? c.texto : c.linha,
                              borderRadius: BorderRadius.circular(2),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  Semantics(
                    header: true,
                    liveRegion: true,
                    child: Text(title, style: LgText.display.copyWith(color: c.texto)),
                  ),
                  const SizedBox(height: 16),
                  ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 66),
                    child: Text(body, style: LgText.corpo.copyWith(color: c.textoSecundario)),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      if (_step > 0) ...[
                        LgBotaoIcone(
                          icon: LgIcons.voltar,
                          tooltip: 'Passo anterior',
                          outlined: true,
                          size: 52,
                          onPressed: () => setState(() => _step--),
                        ),
                        const SizedBox(width: 10),
                      ],
                      Expanded(
                        child: _step < 2
                            ? LgBotao(label: 'Continuar', onPressed: () => setState(() => _step++))
                            : LgBotao(label: 'Escolher a minha língua', onPressed: _finish),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _VoiceIllustration extends StatelessWidget {
  const _VoiceIllustration();

  @override
  Widget build(BuildContext context) {
    final c = context.lg;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const LgMensagem(
          mine: true,
          senderName: 'Tu',
          originalText: 'Olá! Onde fica a estação?',
          originalLanguage: 'pt-PT',
          translatedText: '¡Hola! ¿Dónde está la estación?',
          translatedLanguage: 'es-ES',
        ),
        const SizedBox(height: 14),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 290),
          child: const LgMensagem(
            mine: false,
            senderName: 'Lucía',
            originalText: 'Está ahí mismo, a dos manzanas.',
            originalLanguage: 'es-ES',
            translatedText: 'É já ali, a dois quarteirões.',
            translatedLanguage: 'pt-PT',
          ),
        ),
        const SizedBox(height: 24),
        Container(
          width: 68,
          height: 68,
          decoration: BoxDecoration(
            color: c.destaque,
            shape: BoxShape.circle,
            boxShadow: [BoxShadow(color: c.destaqueSuave, spreadRadius: 10)],
          ),
          alignment: Alignment.center,
          child: LgIcon(LgIcons.microfone, size: 28, color: c.sobreDestaque),
        ),
      ],
    );
  }
}

class _FaceToFaceIllustration extends StatelessWidget {
  const _FaceToFaceIllustration();

  @override
  Widget build(BuildContext context) {
    Widget half({
      required Color background,
      required String caption,
      required Color captionColor,
      required String text,
      required Color micColor,
    }) =>
        Expanded(
          child: Container(
            width: double.infinity,
            color: background,
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.end,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(caption, style: LgText.legenda.copyWith(fontSize: 10, color: captionColor)),
                const SizedBox(height: 6),
                Text(text, style: LgText.rotulo.copyWith(fontSize: 15, height: 1.4, color: LgCaraACara.texto)),
                const SizedBox(height: 14),
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(color: micColor, shape: BoxShape.circle),
                ),
              ],
            ),
          ),
        );

    return Container(
      width: 210,
      height: 360,
      decoration: BoxDecoration(
        color: LgCaraACara.fundo,
        borderRadius: BorderRadius.circular(32),
        border: Border.all(color: context.lg.texto, width: 2),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          RotatedBox(
            quarterTurns: 2,
            child: SizedBox(
              height: 170,
              child: Column(
                children: [
                  half(
                    background: LgCaraACara.metadeCima,
                    caption: 'PT → 日本語',
                    captionColor: LgCaraACara.destaque,
                    text: '駅はどこですか？',
                    micColor: LgCaraACara.outraVoz,
                  ),
                ],
              ),
            ),
          ),
          Container(
            height: 16,
            decoration: const BoxDecoration(
              border: Border.symmetric(horizontal: BorderSide(color: LgCaraACara.linha)),
            ),
          ),
          half(
            background: LgCaraACara.metadeBaixo,
            caption: '日本語 → PT',
            captionColor: LgCaraACara.outraVoz,
            text: 'É em frente, à direita.',
            micColor: LgCaraACara.destaque,
          ),
        ],
      ),
    );
  }
}

class _AgentIllustration extends StatelessWidget {
  const _AgentIllustration();

  @override
  Widget build(BuildContext context) {
    final c = context.lg;
    Widget chip(String text) => Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            border: Border.all(color: c.linha, width: 1.5),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Text(text, style: LgText.pequenoForte.copyWith(color: c.texto)),
        );
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const LgMensagem(
          mine: false,
          senderName: 'Lucía',
          originalText: '¿Te vienes a tomar unas cañas? El centro está petado.',
          originalLanguage: 'es-ES',
          translatedText: 'Vens beber umas cañas? O centro está a abarrotar.',
          translatedLanguage: 'pt-PT',
        ),
        const SizedBox(height: 12),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
          decoration: BoxDecoration(
            color: c.fundo,
            border: Border.all(color: c.texto, width: 1.5),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  LgIcon(LgIcons.agente, size: 18, color: c.destaque),
                  const SizedBox(width: 6),
                  Text('Agente', style: LgText.pequenoForte.copyWith(color: c.texto)),
                ],
              ),
              const SizedBox(height: 8),
              Text.rich(
                TextSpan(
                  style: LgText.corpo.copyWith(color: c.texto, height: 1.45),
                  children: const [
                    TextSpan(text: '«Cañas»', style: TextStyle(fontWeight: FontWeight.w700)),
                    TextSpan(text: ' são copos pequenos de cerveja de pressão. '),
                    TextSpan(text: '«Petado»', style: TextStyle(fontWeight: FontWeight.w700)),
                    TextSpan(text: ' é calão para «cheio de gente».'),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              Wrap(spacing: 6, runSpacing: 6, children: [chip('Bora! Onde é?'), chip('Hoje não posso')]),
            ],
          ),
        ),
      ],
    );
  }
}
