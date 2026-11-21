import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_error.dart';
import '../../../core/services/connectivity_service.dart';
import '../../../core/theme/lg_colors.dart';
import '../../../core/theme/lg_text.dart';
import '../../../core/utils/formatters.dart';
import '../../../shared/models/language.dart';
import '../../../shared/widgets/lg/lg.dart';
import '../../conversations/data/conversation_models.dart';
import '../data/agent_repository.dart';

/// Os três separadores do LgFolhaAgente.
enum AgentTab { explicar, sugestoes, resumo }

/// Abre o painel do agente (artboard «Agente») por cima da conversa.
///
/// [message] é a mensagem a explicar (a do link «Explicar»); sem ela, explica a última
/// mensagem da outra pessoa. [onSend] envia uma sugestão como se fosse escrita à mão.
Future<void> showAgentSheet(
  BuildContext context, {
  required Conversation conversation,
  required List<ChatMessage> messages,
  required Future<void> Function(String text) onSend,
  AgentTab initialTab = AgentTab.explicar,
  ChatMessage? message,
}) {
  return showLgFolha<void>(
    context,
    builder: (_) => AgentSheet(
      conversation: conversation,
      messages: messages,
      onSend: onSend,
      initialTab: initialTab,
      message: message,
    ),
  );
}

class AgentSheet extends ConsumerStatefulWidget {
  const AgentSheet({
    super.key,
    required this.conversation,
    required this.messages,
    required this.onSend,
    this.initialTab = AgentTab.explicar,
    this.message,
  });

  final Conversation conversation;
  final List<ChatMessage> messages;
  final Future<void> Function(String text) onSend;
  final AgentTab initialTab;
  final ChatMessage? message;

  @override
  ConsumerState<AgentSheet> createState() => _AgentSheetState();
}

class _AgentSheetState extends ConsumerState<AgentSheet> {
  late AgentTab _tab = widget.initialTab;

  // Cada separador só pede ao servidor quando é aberto, e guarda o resultado.
  Future<Explanation>? _explanation;
  Future<List<Suggestion>>? _suggestions;
  Future<ConversationSummary>? _summary;

  AgentRepository get _repository => ref.read(agentRepositoryProvider);

  /// A mensagem a explicar: a escolhida, ou a última da outra pessoa.
  ChatMessage? get _target =>
      widget.message ??
      widget.messages.reversed
          .where((m) => m.senderParticipantId != widget.conversation.myParticipantId)
          .firstOrNull;

  void _ensureLoaded() {
    switch (_tab) {
      case AgentTab.explicar:
        final target = _target;
        if (target != null) _explanation ??= _repository.explain(target.id);
      case AgentTab.sugestoes:
        _suggestions ??= _repository.suggestions(widget.conversation.id);
      case AgentTab.resumo:
        _summary ??= _loadSummary();
    }
  }

  /// Usa o último resumo guardado; só gera um novo se não houver ou se já houver mensagens
  /// mais recentes do que ele.
  Future<ConversationSummary> _loadSummary() async {
    final latest = await _repository.latestSummary(widget.conversation.id);
    final lastActivity = widget.messages.isEmpty ? null : widget.messages.last.createdAt;
    if (latest != null && (lastActivity == null || !latest.createdAt.isBefore(lastActivity))) {
      return latest;
    }
    return _repository.summarize(widget.conversation.id);
  }

  void _retry() => setState(() {
        switch (_tab) {
          case AgentTab.explicar:
            _explanation = null;
          case AgentTab.sugestoes:
            _suggestions = null;
          case AgentTab.resumo:
            _summary = null;
        }
      });

  @override
  Widget build(BuildContext context) {
    final c = context.lg;
    final offline = ref.watch(isOfflineProvider);
    if (!offline) _ensureLoaded();

    final other = widget.conversation.other;
    final mine = widget.conversation.me?.language ?? '';
    final theirs = other?.language ?? mine;
    final subtitle = widget.conversation.isFaceToFace
        ? 'Cara-a-cara · ${Language.pair(mine, theirs)}'
        : 'Conversa com ${firstName(other?.displayName ?? '')} · ${Language.pair(mine, theirs)}';

    final Widget panel = offline
        ? const LgEstado(
            icone: LgEstadoIcone.offline,
            titulo: 'O agente precisa de internet',
            texto: 'Quando voltares a estar online, podes pedir explicações, sugestões e o resumo.',
          )
        : switch (_tab) {
            AgentTab.explicar => _explainPanel(),
            AgentTab.sugestoes => _suggestionsPanel(),
            AgentTab.resumo => _summaryPanel(),
          };

    return Semantics(
      scopesRoute: true,
      namesRoute: true,
      label: 'Agente',
      child: SizedBox(
        height: MediaQuery.sizeOf(context).height * 0.86,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Padding(padding: EdgeInsets.only(top: 8), child: LgPega()),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 6, 8, 6),
              child: Row(
                children: [
                  LgIcon(LgIcons.agente, color: c.destaque),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Agente', style: LgText.titulo.copyWith(color: c.texto)),
                        Text(subtitle, style: LgText.pequeno.copyWith(color: c.textoSecundario)),
                      ],
                    ),
                  ),
                  LgBotaoIcone(
                    icon: LgIcons.fechar,
                    tooltip: 'Fechar',
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
              child: LgSegmentado<AgentTab>(
                semanticLabel: 'O que o agente faz',
                selected: _tab,
                onChanged: (tab) => setState(() => _tab = tab),
                options: const [
                  LgOpcao(AgentTab.explicar, 'Explicar'),
                  LgOpcao(AgentTab.sugestoes, 'Sugestões'),
                  LgOpcao(AgentTab.resumo, 'Resumo'),
                ],
              ),
            ),
            Expanded(child: panel),
          ],
        ),
      ),
    );
  }

  /// Corpo comum: conteúdo com scroll + a nota «Gerado pelo agente — pode conter erros.»
  Widget _scrollable(List<Widget> children, {bool disclaimer = true}) {
    final c = context.lg;
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
      children: [
        for (var i = 0; i < children.length; i++) ...[if (i > 0) const SizedBox(height: 14), children[i]],
        if (disclaimer) ...[
          const SizedBox(height: 20),
          Text('Gerado pelo agente — pode conter erros.', style: LgText.pequeno.copyWith(fontSize: 12, color: c.textoSecundario)),
        ],
      ],
    );
  }

  /// Desenha um separador a partir de um Future: a pensar → erro → conteúdo.
  Widget _async<T>(Future<T>? future, Widget Function(T data) builder) {
    if (future == null) return const SizedBox.shrink();
    return FutureBuilder<T>(
      future: future,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) return const _Thinking();
        if (snapshot.hasError) {
          final error = ApiError.from(snapshot.error!);
          if (error.code == 'agent_disabled') {
            return const LgEstado(
              icone: LgEstadoIcone.erro,
              titulo: 'O agente está desligado',
              texto: 'Este servidor não tem o agente ativo. A conversa continua normalmente.',
            );
          }
          return LgEstado(
            icone: error.isNetwork ? LgEstadoIcone.offline : LgEstadoIcone.erro,
            titulo: error.status == 429 ? 'Chegaste ao limite por agora' : 'O agente não conseguiu responder',
            texto: error.status == 429
                ? error.message
                : 'Pode ter sido uma falha momentânea. A conversa continua normalmente.',
            acao: 'Tentar de novo',
            onAcao: _retry,
          );
        }
        return builder(snapshot.data as T);
      },
    );
  }

  Widget _explainPanel() {
    final c = context.lg;
    final target = _target;
    if (target == null) {
      return const LgEstado(
        icone: LgEstadoIcone.vazio,
        titulo: 'Ainda não há nada para explicar',
        texto: 'Quando a outra pessoa te escrever, o agente explica calão, expressões e diferenças culturais.',
      );
    }
    final sender = widget.conversation.participants
            .where((p) => p.id == target.senderParticipantId)
            .firstOrNull
            ?.displayName ??
        '';

    final quoted = Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: BoxDecoration(color: c.superficie, borderRadius: BorderRadius.circular(18)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          LgLegenda('Mensagem de ${firstName(sender)} · ${formatTime(target.createdAt)}', color: c.textoSecundario),
          const SizedBox(height: 4),
          Text(
            target.originalText,
            locale: Language.localeOf(target.originalLanguage),
            style: LgText.item.copyWith(height: 1.4, color: c.texto),
          ),
        ],
      ),
    );

    return _async<Explanation>(_explanation, (explanation) {
      final meaningStyle = LgText.corpo.copyWith(color: c.texto.withValues(alpha: 0.85));
      return _scrollable([
        quoted,
        if (explanation.explanation.isNotEmpty) Text(explanation.explanation, style: meaningStyle),
        if (explanation.terms.isNotEmpty)
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final term in explanation.terms)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: MergeSemantics(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '«${term.term}»',
                          locale: Language.localeOf(target.originalLanguage),
                          style: LgText.corpo.copyWith(fontWeight: FontWeight.w700, color: c.texto),
                        ),
                        const SizedBox(height: 2),
                        Text(term.meaning, style: meaningStyle),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        if (explanation.culturalNote != null)
          Container(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
            decoration: BoxDecoration(
              border: Border.all(color: c.texto, width: 1.5),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const LgLegenda('Diferença cultural'),
                const SizedBox(height: 4),
                Text(explanation.culturalNote!, style: LgText.rotulo.copyWith(fontWeight: FontWeight.w400, height: 1.5, color: c.texto)),
              ],
            ),
          ),
      ]);
    });
  }

  Widget _suggestionsPanel() {
    final c = context.lg;
    final other = widget.conversation.other;
    final mine = Language.of(widget.conversation.me?.language ?? 'pt-PT');
    final theirs = other?.language ?? mine.code;
    return _async<List<Suggestion>>(_suggestions, (suggestions) {
      if (suggestions.isEmpty) {
        return const LgEstado(
          icone: LgEstadoIcone.vazio,
          titulo: 'Ainda sem sugestões',
          texto: 'As sugestões aparecem quando a conversa já tem algumas mensagens.',
        );
      }
      return _scrollable([
        Text(
          'Toca numa resposta para a enviar. Vês o que escreves em ${mine.portuguese.toLowerCase()} '
          'e o que ${widget.conversation.isFaceToFace ? 'a outra pessoa' : firstName(other?.displayName ?? '')} vai receber.',
          style: LgText.rotulo.copyWith(fontWeight: FontWeight.w400, height: 1.5, color: c.textoSecundario),
        ),
        for (final suggestion in suggestions)
          _SuggestionCard(
            suggestion: suggestion,
            targetLanguage: theirs,
            onTap: () async {
              Navigator.of(context).pop();
              await widget.onSend(suggestion.text);
            },
          ),
      ]);
    });
  }

  Widget _summaryPanel() {
    final c = context.lg;
    final conversation = widget.conversation;
    if (widget.messages.isEmpty) {
      return const LgEstado(
        icone: LgEstadoIcone.vazio,
        titulo: 'Ainda não há nada para resumir',
        texto: 'O resumo fica disponível quando a conversa tiver mensagens.',
      );
    }
    final count = conversation.messageCount > 0 ? conversation.messageCount : widget.messages.length;
    return _async<ConversationSummary>(_summary, (summary) {
      return _scrollable([
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            LgChipEstado(conversation.isFaceToFace ? 'Cara-a-cara' : 'Remota'),
            LgChipEstado(formatDate(conversation.createdAt)),
            if (conversation.location?.label != null) LgChipEstado(conversation.location!.label!),
            LgChipEstado(plural(count, 'mensagem', 'mensagens')),
          ],
        ),
        Text(summary.summary, style: LgText.corpo.copyWith(fontSize: 17, height: 1.55, color: c.texto)),
        if (summary.pending.isNotEmpty)
          Container(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
            decoration: BoxDecoration(color: c.superficie, borderRadius: BorderRadius.circular(16)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                LgLegenda('Pendente', color: c.textoSecundario),
                const SizedBox(height: 6),
                for (final item in summary.pending)
                  Text(item, style: LgText.corpo.copyWith(height: 1.5, color: c.texto)),
              ],
            ),
          ),
        Align(
          alignment: Alignment.centerLeft,
          child: LgBotao.secundario(
            label: 'Copiar resumo',
            icon: LgIcon(LgIcons.copiar, size: 18, color: c.texto),
            expand: false,
            height: 48,
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: summary.toClipboardText()));
              if (context.mounted) showLgToast(context, 'Resumo copiado.');
            },
          ),
        ),
      ]);
    });
  }
}

class _Thinking extends StatelessWidget {
  const _Thinking();

  @override
  Widget build(BuildContext context) {
    final c = context.lg;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            liveRegion: true,
            child: Row(
              children: [
                const LgSpinner(),
                const SizedBox(width: 10),
                Text('O agente está a pensar…', style: LgText.corpo.copyWith(fontWeight: FontWeight.w700, color: c.texto)),
              ],
            ),
          ),
          const SizedBox(height: 14),
          LgBrilho(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                LgEsqueleto(height: 70, radius: 18, color: c.superficie),
                const SizedBox(height: 10),
                const FractionallySizedBox(widthFactor: 0.4, child: LgEsqueleto(height: 14)),
                const SizedBox(height: 10),
                const FractionallySizedBox(widthFactor: 0.92, child: LgEsqueleto(height: 14)),
                const SizedBox(height: 10),
                const FractionallySizedBox(widthFactor: 0.8, child: LgEsqueleto(height: 14)),
                const SizedBox(height: 18),
                const FractionallySizedBox(widthFactor: 0.35, child: LgEsqueleto(height: 14)),
                const SizedBox(height: 10),
                const FractionallySizedBox(widthFactor: 0.88, child: LgEsqueleto(height: 14)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SuggestionCard extends StatelessWidget {
  const _SuggestionCard({required this.suggestion, required this.targetLanguage, required this.onTap});

  final Suggestion suggestion;
  final String targetLanguage;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.lg;
    return Semantics(
      button: true,
      label: 'Enviar: ${suggestion.text}',
      excludeSemantics: true,
      child: Material(
        color: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(color: c.linha, width: 1.5),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 10, 12),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(suggestion.text, style: LgText.item.copyWith(height: 1.35, color: c.texto)),
                      if (suggestion.translation.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Padding(
                              padding: const EdgeInsets.only(top: 2),
                              child: LgEtiquetaLingua(Language.tagOf(targetLanguage)),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                suggestion.translation,
                                locale: Language.localeOf(targetLanguage),
                                style: LgText.original.copyWith(fontSize: 14, color: c.textoSecundario),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(color: c.primario, shape: BoxShape.circle),
                  alignment: Alignment.center,
                  child: LgIcon(LgIcons.setaEnviar, size: 20, color: c.sobrePrimario),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
