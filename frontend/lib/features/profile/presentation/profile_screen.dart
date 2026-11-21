import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/services/connectivity_service.dart';
import '../../../core/theme/lg_colors.dart';
import '../../../core/theme/lg_text.dart';
import '../../../core/utils/formatters.dart';
import '../../../shared/models/language.dart';
import '../../../shared/widgets/lg/lg.dart';
import '../../auth/application/auth_controller.dart';
import '../../auth/data/auth_models.dart';
import '../application/settings_controller.dart';

/// Separador «Perfil» (artboard «Perfil»): dados da conta, língua, voz da leitura, tema,
/// localização, privacidade e terminar sessão.
///
/// Cada alteração grava logo (sem botão «Guardar»). Se o servidor falhar, o valor volta atrás
/// e aparece o aviso «Não foi possível guardar · Tentar de novo».
class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  Future<void> _save(
    BuildContext context,
    WidgetRef ref,
    UserSettings Function(UserSettings) change,
  ) async {
    try {
      await ref.read(settingsControllerProvider).update(change);
    } catch (_) {
      if (context.mounted) {
        showLgToast(
          context,
          'Não foi possível guardar.',
          action: 'Tentar de novo',
          onAction: () => _save(context, ref, change),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.lg;
    final user = ref.watch(authControllerProvider).user;
    final offline = ref.watch(isOfflineProvider);

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const LgTituloEcra('Perfil'),
            if (offline) const LgBannerSemRede('Sem ligação. As alterações são guardadas quando voltares.'),
            Expanded(
              child: user == null
                  ? const _ProfileSkeleton()
                  : ListView(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                      children: [
                        Padding(
                          padding: const EdgeInsets.fromLTRB(4, 8, 4, 12),
                          child: Row(
                            children: [
                              LgAvatar(name: user.name, size: 56),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(user.name, style: LgText.titulo.copyWith(color: c.texto)),
                                    const SizedBox(height: 2),
                                    Text(
                                      user.email,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: LgText.rotulo.copyWith(fontWeight: FontWeight.w400, color: c.textoSecundario),
                                    ),
                                    if (user.createdAt != null)
                                      Text(memberSince(user.createdAt!), style: LgText.pequeno.copyWith(color: c.textoSecundario)),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        LgLinha(
                          label: 'Língua nativa',
                          value: Language.of(user.nativeLanguage).name,
                          onTap: () => context.push('/language?from=profile'),
                        ),
                        const LgTituloSecao('Leitura em voz alta', padding: EdgeInsets.fromLTRB(4, 14, 4, 8)),
                        LgSegmentado<String>(
                          semanticLabel: 'Voz da leitura',
                          selected: user.settings.voiceType,
                          onChanged: (v) => _save(context, ref, (s) => s.copyWith(voiceType: v)),
                          options: const [LgOpcao('FEMALE', 'Voz feminina'), LgOpcao('MALE', 'Voz masculina')],
                        ),
                        LgInterruptor(
                          label: 'Leitura automática',
                          description: 'Ler cada tradução assim que chega.',
                          value: user.settings.autoPlayTts,
                          onChanged: (v) => _save(context, ref, (s) => s.copyWith(autoPlayTts: v)),
                        ),
                        const LgTituloSecao('Tema', padding: EdgeInsets.fromLTRB(4, 6, 4, 8)),
                        LgSegmentado<String>(
                          semanticLabel: 'Tema',
                          selected: user.settings.themeMode,
                          onChanged: (v) => _save(context, ref, (s) => s.copyWith(themeMode: v)),
                          options: const [
                            LgOpcao('LIGHT', 'Claro'),
                            LgOpcao('DARK', 'Escuro'),
                            LgOpcao('SYSTEM', 'Sistema'),
                          ],
                        ),
                        const LgTituloSecao('Localização', padding: EdgeInsets.fromLTRB(4, 14, 4, 0)),
                        LgInterruptor(
                          label: 'Guardar o local das conversas',
                          description: 'Usado só para o mapa e o histórico.',
                          value: user.settings.locationConsent,
                          onChanged: (v) => _save(context, ref, (s) => s.copyWith(locationConsent: v)),
                        ),
                        LgLinha(
                          label: 'Privacidade e dados',
                          icon: LgIcons.escudo,
                          onTap: () => context.push('/privacy'),
                        ),
                        LgLinha(
                          label: 'Terminar sessão',
                          icon: LgIcons.sair,
                          bold: true,
                          chevron: false,
                          onTap: () => ref.read(authControllerProvider.notifier).logout(),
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

class _ProfileSkeleton extends StatelessWidget {
  const _ProfileSkeleton();

  @override
  Widget build(BuildContext context) => const LgBrilho(
        semanticLabel: 'A carregar o perfil',
        child: Padding(
          padding: EdgeInsets.fromLTRB(20, 12, 20, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  LgEsqueleto(height: 56, circle: true),
                  SizedBox(width: 14),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      LgEsqueleto(width: 140, height: 16),
                      SizedBox(height: 8),
                      LgEsqueleto(width: 180, height: 12),
                    ],
                  ),
                ],
              ),
              SizedBox(height: 16),
              LgEsqueleto(height: 48, radius: 24),
              SizedBox(height: 16),
              LgEsqueleto(height: 48, radius: 12),
              SizedBox(height: 16),
              LgEsqueleto(height: 48, radius: 24),
              SizedBox(height: 16),
              LgEsqueleto(height: 48, radius: 12),
            ],
          ),
        ),
      );
}
