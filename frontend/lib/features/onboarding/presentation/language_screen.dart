import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/network/api_error.dart';
import '../../../core/services/connectivity_service.dart';
import '../../../core/storage/preferences.dart';
import '../../../core/theme/lg_colors.dart';
import '../../../core/theme/lg_text.dart';
import '../../../shared/models/language.dart';
import '../../../shared/widgets/language_picker.dart';
import '../../../shared/widgets/lg/lg.dart';
import '../../auth/application/auth_controller.dart';
import '../../profile/application/settings_controller.dart';

/// «Qual é a tua língua?» (artboard «Lingua»).
///
/// Duas utilizações:
/// - no onboarding (sem conta): guarda a escolha no telemóvel e segue para o login; a língua
///   vai depois no registo / login social;
/// - no Perfil ([fromProfile]): grava logo no servidor (PATCH /users/me) e volta atrás.
class LanguageScreen extends ConsumerStatefulWidget {
  const LanguageScreen({super.key, this.fromProfile = false});

  final bool fromProfile;

  @override
  ConsumerState<LanguageScreen> createState() => _LanguageScreenState();
}

class _LanguageScreenState extends ConsumerState<LanguageScreen> {
  final _search = TextEditingController();
  String? _selected;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _selected = widget.fromProfile
        ? ref.read(authControllerProvider).user?.nativeLanguage
        : (ref.read(onboardingProvider).language ?? deviceLanguageCode());
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _continue() async {
    final code = _selected;
    if (code == null) return;
    if (!widget.fromProfile) {
      await ref.read(onboardingProvider.notifier).chooseLanguage(code);
      if (mounted) context.go('/login');
      return;
    }
    setState(() => _saving = true);
    try {
      await ref.read(settingsControllerProvider).changeNativeLanguage(code);
      if (mounted) context.pop();
    } catch (e) {
      if (mounted) showLgToast(context, ApiError.from(e).message);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.lg;
    final offline = ref.watch(isOfflineProvider);
    final languages = ref.watch(languagesProvider);
    final query = _search.text;

    Widget body = languages.when(
      loading: () => const _LanguageSkeleton(),
      error: (error, _) => offline
          ? LgEstado(
              icone: LgEstadoIcone.offline,
              titulo: 'Precisas de internet',
              texto: 'A lista de línguas é descarregada na primeira vez. Volta a tentar quando tiveres ligação.',
              acao: 'Tentar de novo',
              onAcao: () => ref.invalidate(languagesProvider),
            )
          : LgEstado(
              icone: LgEstadoIcone.erro,
              titulo: 'Não foi possível carregar as línguas',
              texto: 'Algo correu mal do nosso lado. Tenta outra vez daqui a pouco.',
              acao: 'Tentar de novo',
              onAcao: () => ref.invalidate(languagesProvider),
            ),
      data: (list) {
        if (!list.any((l) => l.matches(query))) {
          return LgEstado(
            icone: LgEstadoIcone.pesquisa,
            titulo: 'Não encontrámos «${query.trim()}»',
            texto: 'Experimenta escrever o nome da língua em português ou na própria língua (ex.: «Deutsch»).',
          );
        }
        return LanguageList(
          languages: list,
          selected: _selected,
          query: query,
          onSelected: (code) => setState(() => _selected = code),
        );
      },
    );

    final selectedName = _selected == null ? '—' : Language.of(_selected!).name;

    return Scaffold(
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            LgCabecalho(
              onBack: () => widget.fromProfile ? context.pop() : context.go('/welcome'),
            ),
            if (offline) const LgBannerSemRede('Sem ligação. Liga-te à internet para continuar.'),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Semantics(
                    header: true,
                    child: Text('Qual é a tua língua?', style: LgText.display.copyWith(color: c.texto)),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    widget.fromProfile
                        ? 'É nesta língua que vais falar e receber as traduções.'
                        : 'É nesta língua que vais falar e receber as traduções. Podes mudar mais tarde no perfil.',
                    style: LgText.corpo.copyWith(color: c.textoSecundario),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: LgPesquisa(
                controller: _search,
                hint: 'Pesquisar língua',
                semanticLabel: 'Pesquisar língua',
                onChanged: (_) => setState(() {}),
              ),
            ),
            Expanded(child: body),
            Container(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
              decoration: BoxDecoration(border: Border(top: BorderSide(color: c.linha))),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text.rich(
                    TextSpan(
                      text: 'Selecionada: ',
                      style: LgText.pequeno.copyWith(color: c.textoSecundario),
                      children: [
                        TextSpan(
                          text: selectedName,
                          style: TextStyle(fontWeight: FontWeight.w700, color: c.texto),
                        ),
                      ],
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),
                  LgBotao(
                    label: widget.fromProfile ? 'Guardar' : 'Continuar',
                    loading: _saving,
                    loadingLabel: 'A guardar…',
                    onPressed: _selected == null || (widget.fromProfile && offline) ? null : _continue,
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

class _LanguageSkeleton extends StatelessWidget {
  const _LanguageSkeleton();

  @override
  Widget build(BuildContext context) {
    const widths = [140.0, 90.0, 120.0, 100.0, 80.0, 110.0, 70.0];
    return LgBrilho(
      semanticLabel: 'A carregar línguas',
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 6, 20, 6),
        child: Column(
          children: [
            for (final w in widths)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: SizedBox(
                  height: 48,
                  child: Row(
                    children: [
                      const LgEsqueleto(height: 22, circle: true),
                      const SizedBox(width: 14),
                      LgEsqueleto(width: w, height: 14),
                      const Spacer(),
                      const LgEsqueleto(width: 60, height: 12),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
