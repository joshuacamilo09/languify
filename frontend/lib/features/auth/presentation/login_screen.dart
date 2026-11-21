import 'dart:io' show Platform;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/network/api_error.dart';
import '../../../core/services/connectivity_service.dart';
import '../../../core/storage/preferences.dart';
import '../../../core/theme/lg_colors.dart';
import '../../../core/theme/lg_text.dart';
import '../../../shared/widgets/lg/lg.dart';
import '../application/auth_controller.dart';

/// Entrar / Criar conta (artboard «Login»), com duas vistas:
/// - **opções**: email, Google, Apple;
/// - **email**: formulário (nome só ao criar conta).
///
/// O modo (entrar ↔ criar conta) troca com o link de baixo, sem mudar de ecrã.
class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

enum _View { options, email }

enum _Busy { none, email, google, apple }

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();

  _View _view = _View.options;
  bool _create = false;
  _Busy _busy = _Busy.none;

  /// Erro do login social (cartão coral na vista de opções).
  String? _socialError;

  /// Erro do formulário (por baixo da palavra-passe, com os campos a coral).
  String? _formError;
  String? _emailError;
  String? _nameError;

  bool get _showApple => !kIsWeb && (Platform.isIOS || Platform.isMacOS);

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  String get _nativeLanguage => ref.read(onboardingProvider).language ?? deviceLanguageCode();

  Future<void> _social(_Busy which) async {
    setState(() {
      _busy = which;
      _socialError = null;
    });
    final auth = ref.read(authControllerProvider.notifier);
    try {
      if (which == _Busy.google) {
        await auth.loginWithGoogle(nativeLanguage: _nativeLanguage);
      } else {
        await auth.loginWithApple(nativeLanguage: _nativeLanguage);
      }
    } catch (e) {
      final provider = which == _Busy.google ? 'Google' : 'Apple';
      if (mounted) setState(() => _socialError = 'Não foi possível continuar com o $provider.');
    } finally {
      if (mounted) setState(() => _busy = _Busy.none);
    }
  }

  bool _validate() {
    final email = _email.text.trim();
    final emailOk = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email);
    setState(() {
      _formError = null;
      _emailError = emailOk ? null : 'Este email não parece completo.';
      _nameError = _create && _name.text.trim().isEmpty ? 'Escreve o teu nome.' : null;
      if (_create && _password.text.length < 8) _formError = 'A palavra-passe precisa de pelo menos 8 caracteres.';
      if (!_create && _password.text.isEmpty) _formError = 'Escreve a palavra-passe.';
    });
    return _emailError == null && _nameError == null && _formError == null;
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (!_validate()) return;
    setState(() => _busy = _Busy.email);
    final auth = ref.read(authControllerProvider.notifier);
    try {
      if (_create) {
        await auth.register(
          name: _name.text,
          email: _email.text,
          password: _password.text,
          nativeLanguage: _nativeLanguage,
        );
      } else {
        await auth.login(_email.text, _password.text);
      }
      // O router muda para /conversations assim que o estado passa a "autenticado".
    } catch (e) {
      final error = ApiError.from(e);
      final message = switch (error.status) {
        409 => 'Este email já tem conta. Experimenta entrar.',
        401 => 'Email ou palavra-passe incorretos.',
        _ => error.fieldErrors.values.firstOrNull ?? error.message,
      };
      if (mounted) setState(() => _formError = message);
    } finally {
      if (mounted) setState(() => _busy = _Busy.none);
    }
  }

  void _switchMode() => setState(() {
        _create = !_create;
        _formError = null;
        _emailError = null;
        _nameError = null;
        _socialError = null;
      });

  @override
  Widget build(BuildContext context) {
    final offline = ref.watch(isOfflineProvider);
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            if (offline)
              const Padding(
                padding: EdgeInsets.only(top: 12),
                child: LgBannerSemRede('Sem ligação. Precisas de internet para entrar.'),
              ),
            Expanded(
              child: AnimatedSwitcher(
                duration: context.reduceMotion ? Duration.zero : const Duration(milliseconds: 200),
                child: _view == _View.options ? _options(offline) : _emailForm(offline),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _options(bool offline) {
    final c = context.lg;
    final busy = _busy != _Busy.none;
    final disabled = busy || offline;
    final title = _create ? 'Cria a tua conta' : 'Entra na tua conta';

    return LayoutBuilder(
      key: const ValueKey('options'),
      builder: (context, constraints) => SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: constraints.maxHeight - 24),
          child: IntrinsicHeight(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 24),
                      const LgMarca(size: 22),
                      const SizedBox(height: 10),
                      Text(
                        'Fala com qualquer pessoa, na tua língua.',
                        style: LgText.corpo.copyWith(color: c.textoSecundario),
                      ),
                      const SizedBox(height: 24),
                    ],
                  ),
                ),
                Semantics(header: true, child: Text(title, style: LgText.display.copyWith(color: c.texto))),
                const SizedBox(height: 12),
                Text('Escolhe como queres continuar.', style: LgText.corpo.copyWith(color: c.textoSecundario)),
                const SizedBox(height: 16),
                if (_socialError != null) ...[
                  LgAlerta(
                    icon: LgIcons.aviso,
                    title: _socialError!,
                    text: 'Tenta de novo ou usa outro método.',
                    danger: true,
                  ),
                  const SizedBox(height: 12),
                ],
                _ProviderButton(
                  label: 'Continuar com email',
                  leading: LgIcon(LgIcons.email, color: c.texto),
                  onPressed: disabled ? null : () => setState(() => _view = _View.email),
                ),
                const SizedBox(height: 12),
                _ProviderButton(
                  label: _busy == _Busy.google ? 'A ligar ao Google…' : 'Continuar com Google',
                  leading: _busy == _Busy.google
                      ? const LgSpinner(size: 20)
                      : const _BrandPlaceholder(semantic: 'Google'),
                  onPressed: disabled ? null : () => _social(_Busy.google),
                  dimmed: offline,
                ),
                if (_showApple) ...[
                  const SizedBox(height: 12),
                  _ProviderButton(
                    label: _busy == _Busy.apple ? 'A ligar à Apple…' : 'Continuar com Apple',
                    leading: _busy == _Busy.apple
                        ? const LgSpinner(size: 20)
                        : const _BrandPlaceholder(semantic: 'Apple'),
                    onPressed: disabled ? null : () => _social(_Busy.apple),
                  ),
                ],
                const SizedBox(height: 6),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      _create ? 'Já tens conta?' : 'Ainda não tens conta?',
                      style: LgText.corpo.copyWith(color: c.textoSecundario),
                    ),
                    LgBotao.texto(label: _create ? 'Entrar' : 'Criar conta', onPressed: _switchMode),
                  ],
                ),
                Text.rich(
                  TextSpan(
                    style: LgText.pequeno.copyWith(fontSize: 12, color: c.textoSecundario),
                    children: [
                      const TextSpan(text: 'Ao continuar, aceitas os '),
                      TextSpan(text: 'Termos', style: TextStyle(fontWeight: FontWeight.w700, color: c.texto)),
                      const TextSpan(text: ' e a '),
                      TextSpan(
                        text: 'Política de Privacidade',
                        style: TextStyle(fontWeight: FontWeight.w700, color: c.texto),
                      ),
                      const TextSpan(text: '.'),
                    ],
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _emailForm(bool offline) {
    final c = context.lg;
    final loading = _busy == _Busy.email;
    final hasFormError = _formError != null;

    return Column(
      key: const ValueKey('email'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 4, 4, 0),
          child: Row(
            children: [
              LgBotaoIcone(
                icon: LgIcons.voltar,
                iconSize: 24,
                tooltip: 'Voltar às opções',
                onPressed: () => setState(() {
                  _view = _View.options;
                  _formError = null;
                }),
              ),
            ],
          ),
        ),
        Expanded(
          child: AutofillGroup(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(24, 4, 24, 24),
              children: [
                Semantics(
                  header: true,
                  child: Text(
                    _create ? 'Cria a tua conta' : 'Entra na tua conta',
                    style: LgText.display.copyWith(color: c.texto),
                  ),
                ),
                const SizedBox(height: 20),
                if (_create) ...[
                  LgCampoTexto(
                    label: 'Nome',
                    controller: _name,
                    hint: 'Como te chamas?',
                    error: _nameError,
                    autofillHints: const [AutofillHints.name],
                    textInputAction: TextInputAction.next,
                    textCapitalization: TextCapitalization.words,
                  ),
                  const SizedBox(height: 16),
                ],
                LgCampoTexto(
                  label: 'Email',
                  controller: _email,
                  error: _emailError,
                  borderColor: hasFormError ? c.destaque : null,
                  keyboardType: TextInputType.emailAddress,
                  autofillHints: const [AutofillHints.email],
                  textInputAction: TextInputAction.next,
                ),
                const SizedBox(height: 16),
                LgCampoTexto(
                  label: 'Palavra-passe',
                  controller: _password,
                  obscure: true,
                  error: _formError,
                  helper: _create ? 'Pelo menos 8 caracteres.' : null,
                  autofillHints: [_create ? AutofillHints.newPassword : AutofillHints.password],
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) => _submit(),
                ),
                if (!_create)
                  Align(
                    alignment: Alignment.centerLeft,
                    child: LgBotao.texto(
                      label: 'Esqueci-me da palavra-passe',
                      onPressed: () => showLgToast(
                        context,
                        'A recuperação por email ainda não está disponível. Se criaste a conta com Google ou Apple, entra por aí.',
                      ),
                    ),
                  ),
                const SizedBox(height: 24),
                LgBotao(
                  label: _create ? 'Criar conta' : 'Entrar',
                  loading: loading,
                  loadingLabel: _create ? 'A criar a conta…' : 'A entrar…',
                  onPressed: offline ? null : _submit,
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      _create ? 'Já tens conta?' : 'Ainda não tens conta?',
                      style: LgText.corpo.copyWith(color: c.textoSecundario),
                    ),
                    LgBotao.texto(label: _create ? 'Entrar' : 'Criar conta', onPressed: _switchMode),
                  ],
                ),
                if (!ref.watch(onboardingProvider).seen)
                  LgBotao.texto(label: 'Ver a apresentação', onPressed: () => context.go('/welcome')),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// Botão de fornecedor: contorno preto, ícone à esquerda e texto centrado (grelha 24 · 1fr · 24).
class _ProviderButton extends StatelessWidget {
  const _ProviderButton({required this.label, required this.leading, required this.onPressed, this.dimmed = false});

  final String label;
  final Widget leading;
  final VoidCallback? onPressed;
  final bool dimmed;

  @override
  Widget build(BuildContext context) {
    final c = context.lg;
    return Semantics(
      button: true,
      enabled: onPressed != null,
      label: label,
      excludeSemantics: true,
      child: Opacity(
        opacity: onPressed == null || dimmed ? 0.45 : 1,
        child: Material(
          color: c.fundo,
          shape: StadiumBorder(side: BorderSide(color: c.texto, width: 1.5)),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onPressed,
            child: SizedBox(
              height: 52,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 18),
                child: Row(
                  children: [
                    SizedBox(width: 24, child: Center(child: leading)),
                    Expanded(
                      child: Text(label, textAlign: TextAlign.center, style: LgText.botao.copyWith(color: c.texto)),
                    ),
                    const SizedBox(width: 24),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Lugar do logótipo oficial (Google/Apple), tal como no design.
///
/// As regras de marca do Google e da Apple obrigam a usar os logótipos OFICIAIS, sem
/// alterações — por isso não os desenhamos à mão. Para os pores: descarrega-os dos kits de
/// marca, mete em `assets/brand/` e troca este widget por um `Image.asset` (ver README).
class _BrandPlaceholder extends StatelessWidget {
  const _BrandPlaceholder({required this.semantic});

  final String semantic;

  @override
  Widget build(BuildContext context) => Semantics(
        label: 'Logótipo $semantic',
        child: CustomPaint(size: const Size(22, 22), painter: _DashedCirclePainter(context.lg.desligado)),
      );
}

class _DashedCirclePainter extends CustomPainter {
  _DashedCirclePainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    final rect = Offset.zero & size;
    const dashes = 12;
    const sweep = 3.14159 * 2 / dashes;
    for (var i = 0; i < dashes; i++) {
      canvas.drawArc(rect.deflate(0.75), i * sweep, sweep * 0.55, false, paint);
    }
  }

  @override
  bool shouldRepaint(_DashedCirclePainter oldDelegate) => oldDelegate.color != color;
}
