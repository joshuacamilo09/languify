import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/network/api_error.dart';
import '../../../core/services/connectivity_service.dart';
import '../../../core/theme/lg_colors.dart';
import '../../../core/theme/lg_text.dart';
import '../../../shared/widgets/lg/lg.dart';
import '../../auth/application/auth_controller.dart';
import '../data/user_repository.dart';

/// «Privacidade e dados» (artboard «Privacidade»): o que guardamos, exportar os dados
/// (RGPD, art. 20.º) e apagar a conta (art. 17.º) com confirmação escrita.
class PrivacyScreen extends ConsumerStatefulWidget {
  const PrivacyScreen({super.key});

  @override
  ConsumerState<PrivacyScreen> createState() => _PrivacyScreenState();
}

enum _Export { idle, running, done, error }

class _PrivacyScreenState extends ConsumerState<PrivacyScreen> {
  _Export _export = _Export.idle;
  double? _progress;
  String? _file;

  Future<void> _startExport() async {
    setState(() {
      _export = _Export.running;
      _progress = null;
    });
    try {
      final path = await ref.read(userRepositoryProvider).exportData(
            onProgress: (p) {
              if (mounted) setState(() => _progress = p);
            },
          );
      if (mounted) {
        setState(() {
          _file = path;
          _export = _Export.done;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _export = _Export.error);
    }
  }

  /// "Descarregar": abre a folha de partilha do sistema (guardar em Ficheiros, enviar por
  /// email, Drive…), que é a forma normal de guardar um ficheiro no iOS e no Android.
  Future<void> _download() async {
    final path = _file;
    if (path == null) return;
    await Share.shareXFiles([XFile(path, mimeType: 'application/json')], subject: 'Os meus dados do Languify');
  }

  Future<void> _confirmDelete() async {
    final deleted = await showLgFolha<bool>(context, builder: (_) => const _DeleteSheet());
    if (deleted == true) {
      // A conta já não existe: limpa a sessão local (o router volta ao início).
      await ref.read(authControllerProvider.notifier).logout();
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.lg;
    final offline = ref.watch(isOfflineProvider);

    Widget bullet(String title, String text) => Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                margin: const EdgeInsets.only(top: 7),
                width: 8,
                height: 8,
                decoration: BoxDecoration(color: c.texto, shape: BoxShape.circle),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text.rich(
                  TextSpan(
                    style: LgText.corpo.copyWith(color: c.texto),
                    children: [
                      TextSpan(text: title, style: const TextStyle(fontWeight: FontWeight.w700)),
                      TextSpan(text: ' — $text'),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );

    Widget card({required Color border, required LgIcons icon, Color? iconColor, required String title, required String text, required Widget child}) =>
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            border: Border.all(color: border, width: 1.5),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  LgIcon(icon, size: 20, color: iconColor ?? c.texto),
                  const SizedBox(width: 10),
                  Text(title, style: LgText.item.copyWith(color: c.texto)),
                ],
              ),
              const SizedBox(height: 10),
              Text(text, style: LgText.rotulo.copyWith(fontWeight: FontWeight.w400, height: 1.5, color: c.textoSecundario)),
              const SizedBox(height: 10),
              child,
            ],
          ),
        );

    final Widget exportState = switch (_export) {
      _Export.idle => Align(
          alignment: Alignment.centerLeft,
          child: LgBotao(label: 'Exportar', expand: false, height: 48, onPressed: offline ? null : _startExport),
        ),
      _Export.running => Semantics(
          liveRegion: true,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const LgSpinner(size: 18),
                  const SizedBox(width: 8),
                  Text(
                    _progress == null
                        ? 'A preparar o ficheiro…'
                        : 'A preparar o ficheiro… ${(_progress! * 100).round()}%',
                    style: LgText.rotulo.copyWith(color: c.texto),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(3),
                child: LinearProgressIndicator(
                  minHeight: 6,
                  value: _progress,
                  color: c.texto,
                  backgroundColor: c.esqueleto,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Pode demorar alguns segundos se tiveres muitas conversas.',
                style: LgText.pequeno.copyWith(color: c.textoSecundario),
              ),
            ],
          ),
        ),
      _Export.done => Container(
          padding: const EdgeInsets.fromLTRB(14, 8, 8, 8),
          decoration: BoxDecoration(color: c.superficie, borderRadius: BorderRadius.circular(14)),
          child: Row(
            children: [
              LgIcon(LgIcons.entregue, size: 20, color: c.texto),
              const SizedBox(width: 10),
              Expanded(child: Text('O ficheiro está pronto.', style: LgText.rotulo.copyWith(color: c.texto))),
              LgBotao(label: 'Descarregar', compact: true, expand: false, onPressed: _download),
            ],
          ),
        ),
      _Export.error => Semantics(
          liveRegion: true,
          child: Row(
            children: [
              LgIcon(LgIcons.aviso, size: 18, color: c.destaque),
              const SizedBox(width: 8),
              Text('A exportação falhou.', style: LgText.rotulo.copyWith(color: c.destaque)),
              LgLink(label: 'Tentar de novo', onPressed: _startExport),
            ],
          ),
        ),
    };

    return Scaffold(
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const LgCabecalho(title: 'Privacidade e dados', backLabel: 'Voltar ao perfil'),
            if (offline) const LgBannerSemRede('Sem ligação. Exportar e apagar precisam de internet.'),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
                children: [
                  const LgTituloSecao('O que guardamos', padding: EdgeInsets.only(bottom: 10)),
                  bullet('Perfil', 'nome, email, língua nativa e data de registo.'),
                  bullet('Conversas', 'cada mensagem original e traduzida. O áudio só é usado para transcrever e não fica guardado.'),
                  bullet('Local', 'cidade e país de cada conversa, só se a localização estiver ligada.'),
                  const SizedBox(height: 8),
                  card(
                    border: c.linha,
                    icon: LgIcons.descarregar,
                    title: 'Exportar os meus dados',
                    text: 'Recebe um ficheiro com o teu perfil e todas as conversas.',
                    child: exportState,
                  ),
                  const SizedBox(height: 18),
                  card(
                    border: c.destaque,
                    icon: LgIcons.apagar,
                    iconColor: c.destaque,
                    title: 'Apagar conta',
                    text: 'Apaga o teu perfil e todas as conversas, de forma permanente. Não é possível desfazer.',
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: LgBotao(
                        label: 'Apagar conta',
                        tipo: LgBotaoTipo.perigo,
                        expand: false,
                        height: 48,
                        onPressed: offline ? null : _confirmDelete,
                      ),
                    ),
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

/// Folha de confirmação: só deixa apagar depois de escrever «APAGAR».
class _DeleteSheet extends ConsumerStatefulWidget {
  const _DeleteSheet();

  @override
  ConsumerState<_DeleteSheet> createState() => _DeleteSheetState();
}

class _DeleteSheetState extends ConsumerState<_DeleteSheet> {
  final _typed = TextEditingController();
  bool _deleting = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _typed.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _typed.dispose();
    super.dispose();
  }

  Future<void> _delete() async {
    setState(() {
      _deleting = true;
      _error = null;
    });
    try {
      await ref.read(userRepositoryProvider).deleteAccount();
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      if (mounted) {
        setState(() {
          _deleting = false;
          _error = ApiError.from(e).message;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.lg;
    final confirmed = _typed.text.trim().toUpperCase() == 'APAGAR';
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 10, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const LgPega(),
            const SizedBox(height: 14),
            Semantics(
              header: true,
              child: Text('Apagar a conta?', style: LgText.display.copyWith(fontSize: 22, height: 1.25, color: c.texto)),
            ),
            const SizedBox(height: 14),
            Text(
              'Vais perder o perfil e todas as conversas — texto, traduções e locais. '
              'Se quiseres guardar uma cópia, exporta os dados primeiro.',
              style: LgText.corpo.copyWith(color: c.textoSecundario),
            ),
            const SizedBox(height: 14),
            LgCampoTexto(
              label: 'Escreve APAGAR para confirmar',
              controller: _typed,
              autofocus: true,
              borderColor: c.texto,
              letterSpacing: 1,
              textCapitalization: TextCapitalization.characters,
              error: _error,
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: LgBotao.secundario(
                    label: 'Cancelar',
                    onPressed: _deleting ? null : () => Navigator.of(context).pop(false),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: LgBotao(
                    label: 'Apagar conta',
                    tipo: LgBotaoTipo.perigoCheio,
                    loading: _deleting,
                    loadingLabel: 'A apagar…',
                    onPressed: confirmed ? _delete : null,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
