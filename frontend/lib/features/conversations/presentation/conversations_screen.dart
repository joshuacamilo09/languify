import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/network/api_error.dart';
import '../../../core/services/connectivity_service.dart';
import '../../../core/services/location_service.dart';
import '../../../core/storage/preferences.dart';
import '../../../core/theme/lg_colors.dart';
import '../../../core/theme/lg_text.dart';
import '../../../core/utils/formatters.dart';
import '../../../shared/models/language.dart';
import '../../../shared/widgets/lg/lg.dart';
import '../../auth/application/auth_controller.dart';
import '../application/conversations_controller.dart';
import '../data/conversation_models.dart';
import '../data/conversation_repository.dart';

/// Separador «Conversas» (artboard «Conversas»): atalho para o cara-a-cara, as conversas
/// remotas recentes e o botão flutuante «Nova conversa».
class ConversationsScreen extends ConsumerStatefulWidget {
  const ConversationsScreen({super.key});

  @override
  ConsumerState<ConversationsScreen> createState() => _ConversationsScreenState();
}

class _ConversationsScreenState extends ConsumerState<ConversationsScreen> {
  bool _startingFaceToFace = false;

  /// Abre uma conversa e, ao voltar, atualiza a lista (não lidas, última mensagem).
  Future<void> _open(String location) async {
    await context.push(location);
    if (mounted) ref.read(conversationsProvider.notifier).refresh();
  }

  /// Cria uma conversa cara-a-cara e abre-a. A língua da outra pessoa começa na última usada
  /// (ou inglês) e troca-se no próprio ecrã, no botão de língua da metade de cima.
  Future<void> _startFaceToFace() async {
    if (_startingFaceToFace) return;
    setState(() => _startingFaceToFace = true);
    try {
      final user = ref.read(authControllerProvider).user;
      final onboarding = ref.read(onboardingProvider.notifier);
      final mine = user?.nativeLanguage ?? 'pt-PT';
      final guest = onboarding.lastGuestLanguage ??
          (mine.startsWith('en') ? 'es-ES' : 'en-US');
      final location = (user?.settings.locationConsent ?? false)
          ? await ref.read(locationServiceProvider).currentLocation()
          : null;
      final conversation = await ref
          .read(conversationRepositoryProvider)
          .createFaceToFace('Convidado', guest, location: location);
      if (mounted) await _open('/face-to-face/${conversation.id}');
    } catch (e) {
      if (mounted) showLgToast(context, ApiError.from(e).message);
    } finally {
      if (mounted) setState(() => _startingFaceToFace = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.lg;
    final offline = ref.watch(isOfflineProvider);
    final conversations = ref.watch(conversationsProvider);

    Widget content = conversations.when(
      skipLoadingOnRefresh: true,
      loading: () => const LgEsqueletoLista(
        semanticLabel: 'A carregar conversas',
        widths: [(140, 220), (110, 190), (160, 230), (120, 170), (150, 210), (100, 180)],
      ),
      error: (error, _) => ApiError.from(error).isNetwork || offline
          ? LgEstado(
              icone: LgEstadoIcone.offline,
              titulo: 'Sem ligação',
              texto: 'Assim que voltares a estar online, as tuas conversas aparecem aqui.',
              acao: 'Tentar de novo',
              onAcao: () => ref.invalidate(conversationsProvider),
            )
          : LgEstado(
              icone: LgEstadoIcone.erro,
              titulo: 'Não foi possível carregar as conversas',
              texto: 'Algo correu mal do nosso lado. As tuas conversas estão guardadas.',
              acao: 'Tentar de novo',
              onAcao: () => ref.invalidate(conversationsProvider),
            ),
      data: (items) {
        if (items.isEmpty) {
          return const LgEstado(
            icone: LgEstadoIcone.vazio,
            titulo: 'Ainda não tens conversas',
            texto:
                'Procura alguém pelo nome ou email para começar. Ou usa o cara-a-cara com quem está ao teu lado.',
          );
        }
        return RefreshIndicator(
          color: c.texto,
          onRefresh: () => ref.read(conversationsProvider.notifier).refresh(),
          child: ListView(
            padding: const EdgeInsets.only(bottom: 96),
            children: [
              const LgTituloSecao('Recentes'),
              for (final conversation in items)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: _ConversationTile(
                    conversation: conversation,
                    onTap: () => _open('/chat/${conversation.id}'),
                  ),
                ),
            ],
          ),
        );
      },
    );

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Stack(
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const LgTituloEcra('Conversas'),
                if (offline) const LgBannerSemRede('Sem ligação. A mostrar as últimas conversas guardadas.'),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                  child: _FaceToFaceCard(loading: _startingFaceToFace, onTap: offline ? null : _startFaceToFace),
                ),
                Expanded(child: content),
              ],
            ),
            Positioned(
              right: 16,
              bottom: 16,
              child: _NewConversationButton(onPressed: () => _open('/new-conversation')),
            ),
          ],
        ),
      ),
    );
  }
}

class _ConversationTile extends StatelessWidget {
  const _ConversationTile({required this.conversation, required this.onTap});

  final Conversation conversation;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final mine = conversation.me?.language ?? '';
    final theirs = conversation.other?.language ?? mine;
    final last = conversation.lastMessage;
    String preview;
    if (last == null) {
      preview = 'Diz olá 👋';
    } else if (last.senderParticipantId == conversation.myParticipantId) {
      preview = 'Tu: ${last.originalText}';
    } else {
      preview = last.untranslated ? last.originalText : last.translatedText;
    }
    return LgItemConversa(
      name: conversation.title,
      pair: Language.pair(mine, theirs),
      pairSemantics: Language.pairSpoken(mine, theirs),
      lastMessage: preview,
      time: formatTimestamp(conversation.lastActivity),
      unread: conversation.unreadCount,
      online: conversation.other?.online ?? false,
      onTap: onTap,
    );
  }
}

/// O cartão cinzento «Cara-a-cara · Fala com quem está ao teu lado, num só telemóvel.»
class _FaceToFaceCard extends StatelessWidget {
  const _FaceToFaceCard({required this.loading, required this.onTap});

  final bool loading;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.lg;
    return Semantics(
      button: true,
      label: 'Cara-a-cara. Fala com quem está ao teu lado, num só telemóvel.',
      excludeSemantics: true,
      child: Material(
        color: c.superficie,
        borderRadius: BorderRadius.circular(20),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: loading ? null : onTap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 14, 12, 14),
            child: Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(color: c.destaque, shape: BoxShape.circle),
                  alignment: Alignment.center,
                  child: loading
                      ? LgSpinner(color: c.sobreDestaque)
                      : LgIcon(LgIcons.caraACara, color: c.sobreDestaque),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Cara-a-cara', style: LgText.item.copyWith(color: c.texto)),
                      const SizedBox(height: 2),
                      Text(
                        'Fala com quem está ao teu lado, num só telemóvel.',
                        style: LgText.pequeno.copyWith(color: c.textoSecundario, height: 1.4),
                      ),
                    ],
                  ),
                ),
                LgIcon(LgIcons.avancar, size: 20, color: c.texto),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _NewConversationButton extends StatelessWidget {
  const _NewConversationButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final c = context.lg;
    return Material(
      color: c.primario,
      shape: const StadiumBorder(),
      elevation: 6,
      shadowColor: const Color(0x2E000000),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onPressed,
        child: SizedBox(
          height: 52,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 20, 0),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                LgIcon(LgIcons.mais, size: 20, color: c.sobrePrimario),
                const SizedBox(width: 8),
                Text('Nova conversa', style: LgText.corpo.copyWith(fontWeight: FontWeight.w700, color: c.sobrePrimario)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
