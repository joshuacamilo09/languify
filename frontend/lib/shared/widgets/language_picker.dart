import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/api_client.dart';
import '../../core/network/api_error.dart';
import '../../core/theme/lg_colors.dart';
import '../../core/theme/lg_text.dart';
import '../models/language.dart';
import 'lg/lg.dart';

/// Línguas suportadas pelo servidor (GET /languages, pública).
///
/// Os nomes vêm da lista local ([Language.all]); do servidor só interessa QUAIS existem.
/// Se falhar, o ecrã mostra o estado de erro/sem rede do design com «Tentar de novo».
final languagesProvider = FutureProvider<List<Language>>((ref) async {
  try {
    final response = await ref.read(dioProvider).get<List<dynamic>>('/languages');
    return response.data!.map((e) => Language.fromJson(e as Map<String, dynamic>)).toList();
  } catch (e) {
    throw ApiError.from(e);
  }
});

/// Lista de escolha de língua com pesquisa (usada no ecrã «Qual é a tua língua?» e na folha
/// de língua do cara-a-cara).
class LanguageList extends StatelessWidget {
  const LanguageList({
    super.key,
    required this.languages,
    required this.selected,
    required this.onSelected,
    this.query = '',
    this.padding = const EdgeInsets.symmetric(horizontal: 8),
  });

  final List<Language> languages;
  final String? selected;
  final ValueChanged<String> onSelected;
  final String query;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    final filtered = languages.where((l) => l.matches(query)).toList();
    return Semantics(
      label: 'Língua nativa',
      container: true,
      child: ListView.builder(
        padding: padding,
        itemCount: filtered.length,
        itemBuilder: (context, index) {
          final language = filtered[index];
          return LgOpcaoRadio(
            selected: language.code == selected,
            title: language.name,
            trailing: language.portuguese == language.native ? null : language.portuguese,
            locale: language.locale,
            onTap: () => onSelected(language.code),
          );
        },
      ),
    );
  }
}

/// Abre uma folha para escolher uma língua (cara-a-cara). Devolve o código ou null.
Future<String?> showLanguageSheet(
  BuildContext context, {
  required String selected,
  String title = 'Escolhe a língua',
}) {
  return showLgFolha<String>(
    context,
    builder: (sheetContext) => _LanguageSheet(selected: selected, title: title),
  );
}

class _LanguageSheet extends ConsumerStatefulWidget {
  const _LanguageSheet({required this.selected, required this.title});

  final String selected;
  final String title;

  @override
  ConsumerState<_LanguageSheet> createState() => _LanguageSheetState();
}

class _LanguageSheetState extends ConsumerState<_LanguageSheet> {
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.lg;
    // Na folha usamos a lista local como reserva: a conversa já está aberta e não faz sentido
    // bloquear a escolha por causa de um pedido falhado.
    final languages = ref.watch(languagesProvider).valueOrNull ?? Language.all;
    return SizedBox(
      height: MediaQuery.sizeOf(context).height * 0.75,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Padding(padding: EdgeInsets.only(top: 8), child: LgPega()),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 10, 8, 4),
            child: Row(
              children: [
                Expanded(child: Text(widget.title, style: LgText.titulo.copyWith(color: c.texto))),
                LgBotaoIcone(
                  icon: LgIcons.fechar,
                  tooltip: 'Fechar',
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: LgPesquisa(
              controller: _search,
              hint: 'Pesquisar língua',
              semanticLabel: 'Pesquisar língua',
              onChanged: (_) => setState(() {}),
            ),
          ),
          Expanded(
            child: LanguageList(
              languages: languages,
              selected: widget.selected,
              query: _search.text,
              onSelected: (code) => Navigator.of(context).pop(code),
            ),
          ),
        ],
      ),
    );
  }
}
