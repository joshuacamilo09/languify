import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/network/api_error.dart';
import '../../../core/services/connectivity_service.dart';
import '../../../core/services/location_service.dart';
import '../../../core/theme/lg_colors.dart';
import '../../../core/theme/lg_text.dart';
import '../../../shared/models/language.dart';
import '../../../shared/widgets/lg/lg.dart';
import '../../auth/application/auth_controller.dart';
import '../data/conversation_models.dart';
import '../data/conversation_repository.dart';

/// «Nova conversa» (artboard «NovaConversa»): pesquisar pessoas por nome ou email.
class NewConversationScreen extends ConsumerStatefulWidget {
  const NewConversationScreen({super.key});

  @override
  ConsumerState<NewConversationScreen> createState() => _NewConversationScreenState();
}

class _NewConversationScreenState extends ConsumerState<NewConversationScreen> {
  final _search = TextEditingController();
  Timer? _debounce;

  /// null = ainda não pesquisou; lista vazia = pesquisou e não encontrou.
  List<UserSummary>? _results;
  bool _loading = false;
  Object? _error;
  String? _starting;

  /// Ignora respostas antigas quando a pessoa continua a escrever.
  int _requestId = 0;

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    super.dispose();
  }

  void _onChanged(String value) {
    _debounce?.cancel();
    if (value.trim().length < 2) {
      setState(() {
        _results = null;
        _loading = false;
        _error = null;
      });
      return;
    }
    setState(() => _loading = true);
    _debounce = Timer(const Duration(milliseconds: 300), () => _run(value.trim()));
  }

  Future<void> _run(String query) async {
    final id = ++_requestId;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final results = await ref.read(conversationRepositoryProvider).searchUsers(query);
      if (mounted && id == _requestId) setState(() => _results = results);
    } catch (e) {
      if (mounted && id == _requestId) setState(() => _error = e);
    } finally {
      if (mounted && id == _requestId) setState(() => _loading = false);
    }
  }

  Future<void> _start(UserSummary person) async {
    if (_starting != null) return;
    setState(() => _starting = person.id);
    try {
      final consent = ref.read(authControllerProvider).user?.settings.locationConsent ?? false;
      final location = consent ? await ref.read(locationServiceProvider).currentLocation() : null;
      final conversation =
          await ref.read(conversationRepositoryProvider).createRemote(person.id, location: location);
      if (mounted) context.pushReplacement('/chat/${conversation.id}');
    } catch (e) {
      if (mounted) showLgToast(context, ApiError.from(e).message);
    } finally {
      if (mounted) setState(() => _starting = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.lg;
    final offline = ref.watch(isOfflineProvider);

    Widget body;
    if (offline && _results == null) {
      body = LgEstado(
        icone: LgEstadoIcone.offline,
        titulo: 'Sem ligação',
        texto: 'Assim que voltares a estar online, podes procurar pessoas.',
        acao: 'Tentar de novo',
        onAcao: () => ref.invalidate(onlineProvider),
      );
    } else if (_loading) {
      body = const LgEsqueletoLista(
        semanticLabel: 'A pesquisar',
        avatar: 44,
        gap: 20,
        widths: [(150, 120), (120, 120), (170, 120)],
      );
    } else if (_error != null) {
      final networkError = ApiError.from(_error!).isNetwork;
      body = LgEstado(
        icone: networkError ? LgEstadoIcone.offline : LgEstadoIcone.erro,
        titulo: networkError ? 'Sem ligação' : 'A pesquisa falhou',
        texto: networkError
            ? 'Assim que voltares a estar online, podes procurar pessoas.'
            : 'Não conseguimos procurar agora. Tenta de novo daqui a pouco.',
        acao: 'Tentar de novo',
        onAcao: () => _run(_search.text.trim()),
      );
    } else if (_results == null) {
      body = const LgEstado(
        icone: LgEstadoIcone.pesquisa,
        titulo: 'Com quem queres falar?',
        texto: 'Escreve o nome ou o email da pessoa. Ela vê as mensagens na língua dela.',
      );
    } else if (_results!.isEmpty) {
      body = const LgEstado(
        icone: LgEstadoIcone.pesquisa,
        titulo: 'Ninguém com esse nome',
        texto: 'Confirma a ortografia ou pesquisa pelo email completo.',
      );
    } else {
      final results = _results!;
      body = ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 4),
            child: Semantics(
              liveRegion: true,
              child: Text(
                results.length == 1 ? '1 pessoa encontrada' : '${results.length} pessoas encontradas',
                style: LgText.pequenoForte.copyWith(color: c.textoSecundario),
              ),
            ),
          ),
          for (final person in results)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: _PersonTile(
                person: person,
                starting: _starting == person.id,
                onTap: () => _start(person),
              ),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
            child: Text(
              'Só aparecem pessoas com conta no Languify. Por privacidade, o email nunca é mostrado.',
              style: LgText.pequeno.copyWith(color: c.textoSecundario, height: 1.5),
            ),
          ),
        ],
      );
    }

    return Scaffold(
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            LgCabecalho(title: 'Nova conversa', backLabel: 'Voltar às conversas'),
            if (offline) const LgBannerSemRede('Sem ligação. A pesquisa precisa de internet.'),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
              child: LgPesquisa(
                controller: _search,
                hint: 'Nome ou email',
                semanticLabel: 'Pesquisar pessoas por nome ou email',
                height: 52,
                autofocus: true,
                highlightWhenFilled: !offline,
                onChanged: _onChanged,
                onSubmitted: (value) {
                  if (value.trim().length >= 2) _run(value.trim());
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

class _PersonTile extends StatelessWidget {
  const _PersonTile({required this.person, required this.starting, required this.onTap});

  final UserSummary person;
  final bool starting;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.lg;
    final language = Language.of(person.nativeLanguage);
    return Semantics(
      button: true,
      label: 'Conversar com ${person.name}, língua nativa ${language.native}',
      excludeSemantics: true,
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: starting ? null : onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 68),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: Row(
                children: [
                  LgAvatar(name: person.name, size: 44, online: person.online),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(person.name, style: LgText.item.copyWith(color: c.texto)),
                        const SizedBox(height: 2),
                        Text.rich(
                          TextSpan(
                            text: 'Língua nativa: ',
                            children: [TextSpan(text: language.native, locale: language.locale)],
                          ),
                          style: LgText.pequeno.copyWith(color: c.textoSecundario),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    height: 36,
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      border: Border.all(color: c.texto, width: 1.5),
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: starting
                        ? const LgSpinner(size: 18)
                        : Text('Conversar', style: LgText.rotulo.copyWith(color: c.texto)),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
