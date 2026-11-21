import 'package:flutter/material.dart';

import '../../../core/theme/lg_colors.dart';
import '../../../core/theme/lg_text.dart';
import 'lg_icon.dart';

/// LgCampoTexto: rótulo por cima, campo de 52 com cantos 14, erro em coral por baixo.
class LgCampoTexto extends StatefulWidget {
  const LgCampoTexto({
    super.key,
    required this.label,
    required this.controller,
    this.hint,
    this.error,
    this.helper,
    this.obscure = false,
    this.keyboardType,
    this.autofillHints,
    this.textInputAction,
    this.onSubmitted,
    this.onChanged,
    this.enabled = true,
    this.autofocus = false,
    this.borderColor,
    this.letterSpacing,
    this.textCapitalization = TextCapitalization.none,
  });

  final String label;
  final TextEditingController controller;
  final String? hint;
  final String? error;
  final String? helper;
  final bool obscure;
  final TextInputType? keyboardType;
  final Iterable<String>? autofillHints;
  final TextInputAction? textInputAction;
  final ValueChanged<String>? onSubmitted;
  final ValueChanged<String>? onChanged;
  final bool enabled;
  final bool autofocus;
  final Color? borderColor;
  final double? letterSpacing;
  final TextCapitalization textCapitalization;

  @override
  State<LgCampoTexto> createState() => _LgCampoTextoState();
}

class _LgCampoTextoState extends State<LgCampoTexto> {
  bool _hidden = true;

  @override
  Widget build(BuildContext context) {
    final c = context.lg;
    final hasError = widget.error != null;
    final border = widget.borderColor ?? (hasError ? c.destaque : c.borda);
    final outline = OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide(color: border, width: 1.5),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(widget.label, style: LgText.rotulo.copyWith(color: c.texto)),
        const SizedBox(height: 6),
        TextField(
          controller: widget.controller,
          enabled: widget.enabled,
          autofocus: widget.autofocus,
          obscureText: widget.obscure && _hidden,
          keyboardType: widget.keyboardType,
          autofillHints: widget.autofillHints,
          textInputAction: widget.textInputAction,
          textCapitalization: widget.textCapitalization,
          onSubmitted: widget.onSubmitted,
          onChanged: widget.onChanged,
          style: LgText.corpo.copyWith(fontSize: 16, color: c.texto, letterSpacing: widget.letterSpacing),
          decoration: InputDecoration(
            hintText: widget.hint,
            hintStyle: LgText.corpo.copyWith(fontSize: 16, color: c.textoSecundario),
            isDense: true,
            constraints: const BoxConstraints(minHeight: 52),
            contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
            enabledBorder: outline,
            disabledBorder: outline,
            focusedBorder: outline.copyWith(
              borderSide: BorderSide(color: hasError ? c.destaque : c.texto, width: 1.5),
            ),
            suffixIcon: widget.obscure
                ? IconButton(
                    tooltip: _hidden ? 'Mostrar palavra-passe' : 'Esconder palavra-passe',
                    onPressed: () => setState(() => _hidden = !_hidden),
                    icon: LgIcon(_hidden ? LgIcons.ver : LgIcons.esconder, size: 20, color: c.textoSecundario),
                  )
                : null,
          ),
        ),
        if (hasError) ...[
          const SizedBox(height: 6),
          Semantics(
            liveRegion: true,
            child: Row(
              children: [
                LgIcon(LgIcons.aviso, size: 16, color: c.destaque),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(widget.error!, style: LgText.pequenoForte.copyWith(color: c.destaque)),
                ),
              ],
            ),
          ),
        ] else if (widget.helper != null) ...[
          const SizedBox(height: 6),
          Text(widget.helper!, style: LgText.pequeno.copyWith(color: c.textoSecundario)),
        ],
      ],
    );
  }
}

/// LgPesquisa: pílula cinzenta com lupa. Altura 48 (52 na Nova conversa), botão de limpar.
class LgPesquisa extends StatelessWidget {
  const LgPesquisa({
    super.key,
    required this.controller,
    required this.hint,
    required this.semanticLabel,
    this.onChanged,
    this.onSubmitted,
    this.height = 48,
    this.background,
    this.focusNode,
    this.autofocus = false,
    this.highlightWhenFilled = false,
    this.shadow = false,
    this.enabled = true,
  });

  final TextEditingController controller;
  final String hint;
  final String semanticLabel;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final double height;
  final Color? background;
  final FocusNode? focusNode;
  final bool autofocus;

  /// Na Nova conversa o campo ganha contorno preto quando tem texto.
  final bool highlightWhenFilled;

  /// No mapa o campo flutua por cima do mapa, com sombra.
  final bool shadow;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final c = context.lg;
    return ValueListenableBuilder<TextEditingValue>(
      valueListenable: controller,
      builder: (context, value, _) {
        final filled = value.text.isNotEmpty;
        return Container(
          height: height,
          decoration: BoxDecoration(
            color: background ?? c.superficie,
            borderRadius: BorderRadius.circular(height / 2),
            border: Border.all(
              color: highlightWhenFilled && filled ? c.texto : Colors.transparent,
              width: 1.5,
            ),
            boxShadow: shadow
                ? const [BoxShadow(color: Color(0x1F000000), blurRadius: 10, offset: Offset(0, 2))]
                : null,
          ),
          padding: EdgeInsets.only(left: 16, right: filled ? 4 : 16),
          child: Row(
            children: [
              LgIcon(LgIcons.pesquisa, size: 18, color: c.textoSecundario),
              const SizedBox(width: 10),
              Expanded(
                child: Semantics(
                  label: semanticLabel,
                  textField: true,
                  child: TextField(
                    controller: controller,
                    focusNode: focusNode,
                    autofocus: autofocus,
                    enabled: enabled,
                    onChanged: onChanged,
                    onSubmitted: onSubmitted,
                    textInputAction: TextInputAction.search,
                    style: LgText.corpo.copyWith(fontSize: 16, color: c.texto),
                    decoration: InputDecoration(
                      isCollapsed: true,
                      border: InputBorder.none,
                      hintText: hint,
                      hintStyle: LgText.corpo.copyWith(fontSize: 16, color: c.textoSecundario),
                    ),
                  ),
                ),
              ),
              if (filled)
                IconButton(
                  tooltip: 'Limpar pesquisa',
                  onPressed: () {
                    controller.clear();
                    onChanged?.call('');
                  },
                  icon: LgIcon(LgIcons.fechar, size: 18, color: c.textoSecundario),
                ),
            ],
          ),
        );
      },
    );
  }
}

/// LgInterruptor: 48×28, preto quando ligado, cinzento quando desligado, área de toque 52×48.
class LgInterruptor extends StatelessWidget {
  const LgInterruptor({
    super.key,
    required this.value,
    required this.onChanged,
    required this.label,
    this.description,
  });

  final bool value;
  final ValueChanged<bool>? onChanged;
  final String label;
  final String? description;

  @override
  Widget build(BuildContext context) {
    final c = context.lg;
    final duration = context.reduceMotion ? Duration.zero : const Duration(milliseconds: 160);
    return MergeSemantics(
      child: Semantics(
        toggled: value,
        child: InkWell(
          onTap: onChanged == null ? null : () => onChanged!(!value),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 60),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(label, style: LgText.corpo.copyWith(color: c.texto)),
                        if (description != null) ...[
                          const SizedBox(height: 2),
                          Text(description!, style: LgText.pequeno.copyWith(color: c.textoSecundario)),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  SizedBox(
                    width: 52,
                    height: 48,
                    child: Center(
                      child: AnimatedContainer(
                        duration: duration,
                        width: 48,
                        height: 28,
                        decoration: BoxDecoration(
                          color: value ? c.primario : c.desligado,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: AnimatedAlign(
                          duration: duration,
                          alignment: value ? Alignment.centerRight : Alignment.centerLeft,
                          child: Container(
                            margin: const EdgeInsets.all(3),
                            width: 22,
                            height: 22,
                            decoration: BoxDecoration(
                              color: value ? c.sobrePrimario : const Color(0xFFFFFFFF),
                              shape: BoxShape.circle,
                              boxShadow: const [BoxShadow(color: Color(0x33000000), blurRadius: 2, offset: Offset(0, 1))],
                            ),
                          ),
                        ),
                      ),
                    ),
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

/// Uma opção do LgSegmentado.
class LgOpcao<T> {
  const LgOpcao(this.value, this.label);

  final T value;
  final String label;
}

/// LgSegmentado: pílula cinzenta com 2–3 opções; a escolhida fica branca com sombra suave.
/// Também serve de barra de separadores (Explicar / Sugestões / Resumo).
class LgSegmentado<T> extends StatelessWidget {
  const LgSegmentado({
    super.key,
    required this.options,
    required this.selected,
    required this.onChanged,
    required this.semanticLabel,
  });

  final List<LgOpcao<T>> options;
  final T selected;
  final ValueChanged<T>? onChanged;
  final String semanticLabel;

  @override
  Widget build(BuildContext context) {
    final c = context.lg;
    final selectedBg = Theme.of(context).brightness == Brightness.dark ? c.linha : c.fundo;
    return Semantics(
      label: semanticLabel,
      container: true,
      child: Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(color: c.superficie, borderRadius: BorderRadius.circular(24)),
        child: Row(
          children: [
            for (var i = 0; i < options.length; i++) ...[
              if (i > 0) const SizedBox(width: 4),
              Expanded(
                child: Semantics(
                  inMutuallyExclusiveGroup: true,
                  checked: options[i].value == selected,
                  button: true,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: onChanged == null ? null : () => onChanged!(options[i].value),
                    child: AnimatedContainer(
                      duration: context.reduceMotion ? Duration.zero : const Duration(milliseconds: 150),
                      height: 40,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: options[i].value == selected ? selectedBg : Colors.transparent,
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: options[i].value == selected
                            ? const [BoxShadow(color: Color(0x1F000000), blurRadius: 2, offset: Offset(0, 1))]
                            : null,
                      ),
                      child: Text(
                        options[i].label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: LgText.rotulo.copyWith(
                          color: c.texto,
                          fontWeight: options[i].value == selected ? FontWeight.w700 : FontWeight.w400,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Filtros «Todas / Remotas / Cara-a-cara» (pílulas de 36; a escolhida fica preta).
class LgFiltros<T> extends StatelessWidget {
  const LgFiltros({
    super.key,
    required this.options,
    required this.selected,
    required this.onChanged,
    this.floating = false,
  });

  final List<LgOpcao<T>> options;
  final T selected;
  final ValueChanged<T> onChanged;

  /// No mapa: fundo branco, sem contorno, sombra leve.
  final bool floating;

  @override
  Widget build(BuildContext context) {
    final c = context.lg;
    return Semantics(
      label: 'Tipo de conversa',
      container: true,
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final option in options)
            Semantics(
              inMutuallyExclusiveGroup: true,
              checked: option.value == selected,
              button: true,
              child: Material(
                color: option.value == selected ? c.primario : c.fundo,
                shape: StadiumBorder(
                  side: BorderSide(
                    color: option.value == selected
                        ? c.primario
                        : (floating ? c.fundo : c.borda),
                    width: 1.5,
                  ),
                ),
                elevation: floating ? 1 : 0,
                shadowColor: const Color(0x14000000),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: () => onChanged(option.value),
                  child: Container(
                    height: 36,
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    alignment: Alignment.center,
                    child: Text(
                      option.label,
                      style: LgText.rotulo.copyWith(
                        color: option.value == selected ? c.sobrePrimario : c.texto,
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Linha de escolha única (lista de línguas): anel de 22, linha de 56, fundo quando escolhida.
class LgOpcaoRadio extends StatelessWidget {
  const LgOpcaoRadio({
    super.key,
    required this.selected,
    required this.title,
    required this.onTap,
    this.trailing,
    this.locale,
  });

  final bool selected;
  final String title;
  final String? trailing;
  final VoidCallback onTap;

  /// Para o leitor de ecrã pronunciar «日本語» em japonês.
  final Locale? locale;

  @override
  Widget build(BuildContext context) {
    final c = context.lg;
    return Semantics(
      inMutuallyExclusiveGroup: true,
      checked: selected,
      button: true,
      child: Material(
        color: selected ? c.superficie : Colors.transparent,
        borderRadius: BorderRadius.circular(14),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: SizedBox(
            height: 56,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Row(
                children: [
                  Container(
                    width: 22,
                    height: 22,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: selected ? c.texto : c.desligado, width: 2),
                    ),
                    child: selected
                        ? Container(
                            width: 10,
                            height: 10,
                            decoration: BoxDecoration(color: c.texto, shape: BoxShape.circle),
                          )
                        : null,
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Text(
                      title,
                      locale: locale,
                      style: LgText.item.copyWith(color: c.texto),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (trailing != null)
                    Text(trailing!, style: LgText.rotulo.copyWith(color: c.textoSecundario, fontWeight: FontWeight.w400)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
