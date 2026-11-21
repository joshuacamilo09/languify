import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';

import '../../../core/network/api_error.dart';
import '../../../core/services/connectivity_service.dart';
import '../../../core/theme/lg_colors.dart';
import '../../../core/theme/lg_text.dart';
import '../../../core/utils/formatters.dart';
import '../../../shared/models/language.dart';
import '../../../shared/widgets/lg/lg.dart';
import '../../agent/data/agent_repository.dart';
import '../data/conversation_models.dart';
import '../data/conversation_repository.dart';

/// Os dados do Detalhe: a conversa e (se existir) o último resumo do agente.
final _detailProvider = FutureProvider.autoDispose.family<(Conversation, ConversationSummary?), String>(
  (ref, id) async {
    final conversation = await ref.read(conversationRepositoryProvider).get(id);
    ConversationSummary? summary;
    try {
      summary = await ref.read(agentRepositoryProvider).latestSummary(id);
    } catch (_) {
      summary = null; // o resumo é um extra: se falhar, o detalhe abre na mesma
    }
    return (conversation, summary);
  },
);

/// Detalhe de uma conversa (artboard «DetalheConversa»), aberto do Histórico e do Mapa.
class ConversationDetailScreen extends ConsumerWidget {
  const ConversationDetailScreen({super.key, required this.conversationId});

  final String conversationId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final offline = ref.watch(isOfflineProvider);
    final detail = ref.watch(_detailProvider(conversationId));

    return Scaffold(
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const LgCabecalho(title: 'Conversa'),
            if (offline) const LgBannerSemRede('Sem ligação. A mostrar a versão guardada.'),
            Expanded(
              child: detail.when(
                skipLoadingOnRefresh: true,
                loading: () => const _DetailSkeleton(),
                error: (error, _) => LgEstado(
                  icone: ApiError.from(error).isNetwork ? LgEstadoIcone.offline : LgEstadoIcone.erro,
                  titulo: 'Não foi possível abrir esta conversa',
                  texto: 'Tenta de novo. Se continuar, volta ao histórico.',
                  acao: 'Tentar de novo',
                  onAcao: () => ref.invalidate(_detailProvider(conversationId)),
                ),
                data: (data) => _DetailBody(conversation: data.$1, summary: data.$2),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DetailBody extends StatelessWidget {
  const _DetailBody({required this.conversation, required this.summary});

  final Conversation conversation;
  final ConversationSummary? summary;

  @override
  Widget build(BuildContext context) {
    final c = context.lg;
    final mine = Language.of(conversation.me?.language ?? 'pt-PT');
    final theirs = Language.of(conversation.other?.language ?? mine.code);
    final location = conversation.location;
    final hasPlace = location?.latitude != null && location?.longitude != null;
    final title = conversation.isFaceToFace ? 'Cara-a-cara' : conversation.title;

    Widget field(String label, Widget value) => MergeSemantics(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: LgText.pequenoForte.copyWith(fontSize: 12, color: c.textoSecundario)),
              const SizedBox(height: 2),
              DefaultTextStyle.merge(
                style: LgText.corpo.copyWith(fontWeight: FontWeight.w700, color: c.texto),
                child: value,
              ),
            ],
          ),
        );

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: LgChipEstado(
            conversation.isFaceToFace ? 'Cara-a-cara' : 'Remota',
            icon: conversation.isFaceToFace ? LgIcons.caraACara : LgIcons.conversa,
          ),
        ),
        const SizedBox(height: 8),
        Semantics(
          header: true,
          child: Text(title, style: LgText.display.copyWith(fontSize: 26, height: 1.2, color: c.texto)),
        ),
        const SizedBox(height: 16),
        // As quatro informações em grelha de 2 colunas.
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: field('Data', Text(formatDate(conversation.createdAt)))),
            const SizedBox(width: 16),
            Expanded(child: field('Mensagens', Text('${conversation.messageCount}'))),
          ],
        ),
        const SizedBox(height: 14),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: field(
                'Línguas',
                Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(text: '${mine.native} ⇄ '),
                      TextSpan(text: theirs.native, locale: theirs.locale),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: field(
                'Local',
                Text(
                  location?.label ?? 'Sem localização',
                  style: TextStyle(color: location?.label == null ? c.textoSecundario : c.texto),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        if (hasPlace)
          _MiniMap(latitude: location!.latitude!, longitude: location.longitude!)
        else
          Container(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
            decoration: BoxDecoration(color: c.superficie, borderRadius: BorderRadius.circular(16)),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: LgIcon(LgIcons.semLocal, size: 20, color: c.texto),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Esta conversa não tem local porque a localização estava desligada.',
                        style: LgText.rotulo.copyWith(fontWeight: FontWeight.w400, height: 1.5, color: c.texto),
                      ),
                      LgLink(
                        label: 'Ativar nas definições',
                        color: c.destaque,
                        onPressed: () => context.go('/profile'),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        if (summary != null && summary!.summary.isNotEmpty) ...[
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
            decoration: BoxDecoration(
              border: Border.all(color: c.linha, width: 1.5),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const LgLegenda('Resumo do agente', icon: LgIcons.agente),
                const SizedBox(height: 6),
                Text(summary!.summary, style: LgText.corpo.copyWith(height: 1.55, color: c.texto)),
              ],
            ),
          ),
        ],
        const SizedBox(height: 24),
        LgBotao(
          label: 'Abrir conversa',
          // Um cara-a-cara terminado abre-se como conversa normal (só para ler).
          onPressed: () => context.push(
            conversation.isFaceToFace && conversation.isActive
                ? '/face-to-face/${conversation.id}'
                : '/chat/${conversation.id}',
          ),
        ),
        if (hasPlace) ...[
          const SizedBox(height: 10),
          LgBotao.secundario(
            label: 'Ver no mapa',
            onPressed: () => context.go('/map?lat=${location!.latitude}&lng=${location.longitude}'),
          ),
        ],
      ],
    );
  }
}

class _MiniMap extends StatelessWidget {
  const _MiniMap({required this.latitude, required this.longitude});

  final double latitude;
  final double longitude;

  @override
  Widget build(BuildContext context) {
    final point = LatLng(latitude, longitude);
    return ExcludeSemantics(
      child: ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: SizedBox(
          height: 128,
          child: FlutterMap(
            options: MapOptions(
              initialCenter: point,
              initialZoom: 12,
              interactionOptions: const InteractionOptions(flags: InteractiveFlag.none),
            ),
            children: [
              const LgTileLayer(),
              MarkerLayer(
                markers: [
                  Marker(
                    point: point,
                    width: 32,
                    height: 32,
                    alignment: Alignment.topCenter,
                    child: const LgPino(),
                  ),
                ],
              ),
              const LgMapAttribution(),
            ],
          ),
        ),
      ),
    );
  }
}

class _DetailSkeleton extends StatelessWidget {
  const _DetailSkeleton();

  @override
  Widget build(BuildContext context) => const LgBrilho(
        child: Padding(
          padding: EdgeInsets.fromLTRB(20, 8, 20, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              LgEsqueleto(width: 90, height: 28, radius: 14),
              SizedBox(height: 14),
              LgEsqueleto(width: 220, height: 28, radius: 6),
              SizedBox(height: 14),
              LgEsqueleto(height: 90, radius: 12),
              SizedBox(height: 14),
              LgEsqueleto(height: 128, radius: 18),
              SizedBox(height: 14),
              LgEsqueleto(height: 110, radius: 18),
            ],
          ),
        ),
      );
}
