import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/network/api_error.dart';
import '../../../core/services/connectivity_service.dart';
import '../../../core/theme/lg_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../shared/models/language.dart';
import '../../../shared/widgets/lg/lg.dart';
import '../../conversations/data/conversation_models.dart';
import '../../conversations/data/conversation_repository.dart';

/// Filtro do Histórico e do Mapa.
enum ConversationKind {
  todas(null),
  remotas('REMOTE'),
  caraACara('FACE_TO_FACE');

  const ConversationKind(this.apiValue);

  /// O valor do parâmetro `type` na API (null = sem filtro).
  final String? apiValue;

  static const options = [
    LgOpcao(ConversationKind.todas, 'Todas'),
    LgOpcao(ConversationKind.remotas, 'Remotas'),
    LgOpcao(ConversationKind.caraACara, 'Cara-a-cara'),
  ];
}

/// Separador «Histórico» (artboard «Historico»): todas as conversas, remotas e cara-a-cara,
/// agrupadas por data, com pesquisa por pessoa, cidade ou língua.
class HistoryScreen extends ConsumerStatefulWidget {
  const HistoryScreen({super.key, this.initialQuery});

  /// Vindo do Mapa («Ver as 5 no histórico»): já abre pesquisado pela cidade.
  final String? initialQuery;

  @override
  ConsumerState<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends ConsumerState<HistoryScreen> {
  late final _search = TextEditingController(text: widget.initialQuery ?? '');
  final _scroll = ScrollController();
  Timer? _debounce;

  ConversationKind _kind = ConversationKind.todas;
  final List<Conversation> _items = [];
  int _page = 0;
  bool _hasMore = true;
  bool _loading = true;
  bool _loadingMore = false;
  Object? _error;
  int _requestId = 0;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(() {
      if (_scroll.position.pixels > _scroll.position.maxScrollExtent - 300) _loadMore();
    });
    _reload();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _onSearch(String _) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), _reload);
  }

  Future<void> _reload() async {
    final id = ++_requestId;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final page = await ref
          .read(conversationRepositoryProvider)
          .listPage(page: 0, type: _kind.apiValue, query: _search.text);
      if (!mounted || id != _requestId) return;
      setState(() {
        _items
          ..clear()
          ..addAll(page.content);
        _page = 0;
        _hasMore = page.hasMore;
      });
    } catch (e) {
      if (mounted && id == _requestId) setState(() => _error = e);
    } finally {
      if (mounted && id == _requestId) setState(() => _loading = false);
    }
  }

  Future<void> _loadMore() async {
    if (_loading || _loadingMore || !_hasMore) return;
    final id = _requestId;
    setState(() => _loadingMore = true);
    try {
      final page = await ref
          .read(conversationRepositoryProvider)
          .listPage(page: _page + 1, type: _kind.apiValue, query: _search.text);
      if (!mounted || id != _requestId) return;
      setState(() {
        _items.addAll(page.content);
        _page = page.page;
        _hasMore = page.hasMore;
      });
    } catch (_) {
      // Fica como está; a próxima vez que chegar ao fim tenta outra vez.
    } finally {
      if (mounted) setState(() => _loadingMore = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final offline = ref.watch(isOfflineProvider);
    final query = _search.text.trim();

    Widget body;
    if (_loading && _items.isEmpty) {
      body = const LgEsqueletoLista(
        semanticLabel: 'A carregar histórico',
        avatar: 40,
        squareAvatar: true,
        gap: 18,
        header: true,
        widths: [(150, 220), (110, 220), (170, 220), (120, 220), (140, 220), (100, 220)],
      );
    } else if (_error != null && _items.isEmpty) {
      final network = ApiError.from(_error!).isNetwork;
      body = LgEstado(
        icone: network ? LgEstadoIcone.offline : LgEstadoIcone.erro,
        titulo: network ? 'Sem ligação' : 'Não foi possível carregar o histórico',
        texto: network
            ? 'O histórico abre assim que voltares a estar online.'
            : 'As tuas conversas estão seguras. Tenta de novo daqui a pouco.',
        acao: 'Tentar de novo',
        onAcao: _reload,
      );
    } else if (_items.isEmpty && (query.isNotEmpty || _kind != ConversationKind.todas)) {
      body = LgEstado(
        icone: LgEstadoIcone.pesquisa,
        titulo: query.isEmpty ? 'Nada com este filtro' : 'Nada encontrado para «$query»',
        texto: 'Experimenta outro nome, cidade ou língua — ou muda o filtro.',
        acao: 'Limpar pesquisa',
        onAcao: () {
          _search.clear();
          setState(() => _kind = ConversationKind.todas);
          _reload();
        },
      );
    } else if (_items.isEmpty) {
      body = const LgEstado(
        icone: LgEstadoIcone.vazio,
        titulo: 'O histórico está vazio',
        texto: 'Todas as conversas — remotas e cara-a-cara — ficam guardadas aqui com data, línguas e local.',
      );
    } else {
      body = RefreshIndicator(
        color: context.lg.texto,
        onRefresh: _reload,
        child: _GroupedList(
          items: _items,
          controller: _scroll,
          loadingMore: _loadingMore,
          onOpen: (conversation) => context.push('/conversation/${conversation.id}'),
        ),
      );
    }

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const LgTituloEcra('Histórico'),
            if (offline) const LgBannerSemRede('Sem ligação. A pesquisa funciona no que está guardado.'),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
              child: LgPesquisa(
                controller: _search,
                hint: 'Pessoa, cidade ou língua',
                semanticLabel: 'Pesquisar no histórico',
                onChanged: _onSearch,
                onSubmitted: (_) => _reload(),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 6),
              child: LgFiltros<ConversationKind>(
                options: ConversationKind.options,
                selected: _kind,
                onChanged: (kind) {
                  setState(() => _kind = kind);
                  _reload();
                },
              ),
            ),
            Expanded(child: body),
          ],
        ),
      ),
    );
  }
}

/// A lista agrupada: «Hoje», «Ontem», «Esta semana», «Outubro»…
class _GroupedList extends StatelessWidget {
  const _GroupedList({
    required this.items,
    required this.controller,
    required this.loadingMore,
    required this.onOpen,
  });

  final List<Conversation> items;
  final ScrollController controller;
  final bool loadingMore;
  final void Function(Conversation conversation) onOpen;

  @override
  Widget build(BuildContext context) {
    final rows = <Widget>[];
    String? currentGroup;
    for (final conversation in items) {
      final group = historyGroup(conversation.lastActivity);
      if (group != currentGroup) {
        currentGroup = group;
        rows.add(LgTituloSecao(group, padding: const EdgeInsets.fromLTRB(20, 12, 20, 2)));
      }
      rows.add(
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: HistoryTile(conversation: conversation, onTap: () => onOpen(conversation)),
        ),
      );
    }
    if (loadingMore) {
      rows.add(const Padding(padding: EdgeInsets.all(16), child: Center(child: LgSpinner())));
    }
    return ListView(
      controller: controller,
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.only(bottom: 24),
      children: rows,
    );
  }
}

/// Uma conversa no Histórico (também usada no cartão do Mapa, com [dense] e sem local).
class HistoryTile extends StatelessWidget {
  const HistoryTile({
    super.key,
    required this.conversation,
    required this.onTap,
    this.dense = false,
    this.showPlace = true,
    this.whenOverride,
  });

  final Conversation conversation;
  final VoidCallback onTap;
  final bool dense;
  final bool showPlace;
  final String? whenOverride;

  @override
  Widget build(BuildContext context) {
    final mine = conversation.me?.language ?? 'pt-PT';
    final theirs = conversation.other?.language ?? mine;
    final pair = Language.pair(mine, theirs);
    final place = conversation.location?.label;
    final messages = plural(conversation.messageCount, 'mensagem', 'mensagens');
    final faceToFace = conversation.isFaceToFace;
    final title = faceToFace ? 'Cara-a-cara' : conversation.title;
    final when = whenOverride ?? formatTimestamp(conversation.lastActivity);

    final subtitle = [
      if (dense && !faceToFace) 'Remota',
      pair,
      if (showPlace) place ?? 'Sem local',
      messages,
    ].join(' · ');

    final semantic = [
      faceToFace ? 'Conversa cara-a-cara' : 'Conversa remota com $title',
      Language.pairSpoken(mine, theirs),
      if (showPlace && place != null) place,
      messages,
      when,
    ].join(', ');

    return LgItemHistorico(
      faceToFace: faceToFace,
      title: title,
      subtitle: subtitle,
      when: when,
      semanticLabel: semantic,
      onTap: onTap,
      dense: dense,
    );
  }
}
