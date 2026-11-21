import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';

import '../../../core/network/api_error.dart';
import '../../../core/services/connectivity_service.dart';
import '../../../core/services/location_service.dart';
import '../../../core/theme/lg_colors.dart';
import '../../../core/theme/lg_text.dart';
import '../../../core/utils/formatters.dart';
import '../../../shared/widgets/lg/lg.dart';
import '../../auth/application/auth_controller.dart';
import '../../conversations/data/conversation_models.dart';
import '../../history/presentation/history_screen.dart';
import '../../profile/application/settings_controller.dart';
import '../data/map_repository.dart';

/// Separador «Mapa» (artboard «Mapa»): onde aconteceram as tuas conversas.
///
/// Sempre que o mapa pára de mexer pedimos ao servidor os círculos da área visível (o
/// PostGIS agrupa as conversas). Tocar num círculo pede a lista exata dessa zona e abre o
/// cartão de baixo. Pesquisa e filtros vão como parâmetros (`q`, `type`) para o servidor.
class MapScreen extends ConsumerStatefulWidget {
  const MapScreen({super.key, this.focusLatitude, this.focusLongitude});

  /// Vindo do Detalhe («Ver no mapa»): centra neste ponto.
  final double? focusLatitude;
  final double? focusLongitude;

  @override
  ConsumerState<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends ConsumerState<MapScreen> {
  final _mapController = MapController();
  final _search = TextEditingController();
  Timer? _debounce;

  ConversationKind _kind = ConversationKind.todas;
  List<MapCluster> _clusters = const [];
  bool _firstLoad = true;
  bool _fitted = false;
  Object? _error;
  int _requestId = 0;

  MapCluster? _selected;
  List<Conversation>? _selectedConversations;
  bool _loadingSelected = false;

  bool get _hasFocus => widget.focusLatitude != null && widget.focusLongitude != null;

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    super.dispose();
  }

  void _scheduleLoad({Duration delay = const Duration(milliseconds: 400)}) {
    _debounce?.cancel();
    _debounce = Timer(delay, _load);
  }

  Future<void> _load() async {
    final id = ++_requestId;
    final camera = _mapController.camera;
    final bounds = camera.visibleBounds;
    try {
      final clusters = await ref.read(mapRepositoryProvider).clusters(
            minLat: bounds.south.clamp(-90.0, 90.0),
            minLng: bounds.west.clamp(-180.0, 180.0),
            maxLat: bounds.north.clamp(-90.0, 90.0),
            maxLng: bounds.east.clamp(-180.0, 180.0),
            zoom: camera.zoom.round(),
            type: _kind.apiValue,
            query: _search.text,
          );
      if (!mounted || id != _requestId) return;
      setState(() {
        _clusters = clusters;
        _error = null;
        _firstLoad = false;
        // O círculo escolhido pode ter mudado de forma com o zoom: larga-o se desapareceu.
        if (_selected != null && !clusters.any((c) => _sameCluster(c, _selected!))) {
          _selected = null;
          _selectedConversations = null;
        }
      });
      _fitOnce(clusters);
    } catch (e) {
      if (mounted && id == _requestId) {
        setState(() {
          _error = e;
          _firstLoad = false;
        });
      }
    }
  }

  /// Na primeira vez (sem foco vindo do Detalhe) enquadra todas as conversas no ecrã.
  void _fitOnce(List<MapCluster> clusters) {
    if (_fitted || _hasFocus || clusters.isEmpty) return;
    _fitted = true;
    final points = [for (final c in clusters) LatLng(c.latitude, c.longitude)];
    if (points.length == 1) {
      _mapController.move(points.single, 11);
    } else {
      _mapController.fitCamera(
        CameraFit.coordinates(coordinates: points, padding: const EdgeInsets.fromLTRB(60, 200, 60, 260)),
      );
    }
  }

  bool _sameCluster(MapCluster a, MapCluster b) =>
      (a.latitude - b.latitude).abs() < 1e-6 && (a.longitude - b.longitude).abs() < 1e-6;

  Future<void> _select(MapCluster cluster) async {
    setState(() {
      _selected = cluster;
      _selectedConversations = null;
      _loadingSelected = true;
    });
    try {
      final bounds = cluster.bounds ??
          MapBounds(cluster.latitude, cluster.longitude, cluster.latitude, cluster.longitude);
      final list = await ref
          .read(mapRepositoryProvider)
          .conversationsIn(bounds, type: _kind.apiValue, query: _search.text);
      if (mounted && _selected == cluster) setState(() => _selectedConversations = list);
    } catch (e) {
      if (mounted) showLgToast(context, ApiError.from(e).message);
    } finally {
      if (mounted) setState(() => _loadingSelected = false);
    }
  }

  Future<void> _centerOnMe() async {
    final location = await ref.read(locationServiceProvider).currentLocation();
    if (!mounted) return;
    if (location == null) {
      showLgToast(context, 'Não foi possível saber onde estás. Confirma a permissão de localização.');
      return;
    }
    _mapController.move(LatLng(location['latitude']!, location['longitude']!), 12);
  }

  Future<void> _enableLocation() async {
    try {
      await ref.read(settingsControllerProvider).update((s) => s.copyWith(locationConsent: true));
      // Pede já a permissão do sistema, para a próxima conversa ficar no mapa.
      await ref.read(locationServiceProvider).currentLocation();
    } catch (e) {
      if (mounted) showLgToast(context, 'Não foi possível guardar.', action: 'Tentar de novo', onAction: _enableLocation);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.lg;
    final offline = ref.watch(isOfflineProvider);
    final locationOn = ref.watch(authControllerProvider.select((s) => s.user?.settings.locationConsent ?? false));
    final filtering = _search.text.trim().isNotEmpty || _kind != ConversationKind.todas;

    final showEmpty = !_firstLoad && _error == null && _clusters.isEmpty && !filtering && !offline;
    final showError = _error != null && !offline && _clusters.isEmpty;
    final showOffline = offline && _clusters.isEmpty;
    final dimMap = _firstLoad || showOffline || showError;

    final initialCenter = _hasFocus
        ? LatLng(widget.focusLatitude!, widget.focusLongitude!)
        : const LatLng(40.0, -4.0); // Península Ibérica, até sabermos onde estão as conversas

    return Scaffold(
      body: Stack(
        children: [
          AnimatedOpacity(
            duration: context.reduceMotion ? Duration.zero : const Duration(milliseconds: 200),
            opacity: dimMap ? 0.35 : 1,
            child: FlutterMap(
              mapController: _mapController,
              options: MapOptions(
                initialCenter: initialCenter,
                initialZoom: _hasFocus ? 12 : 4,
                minZoom: 2,
                maxZoom: 18,
                backgroundColor: c.superficie,
                onMapReady: () => _scheduleLoad(delay: Duration.zero),
                onPositionChanged: (camera, hasGesture) => _scheduleLoad(),
                onTap: (_, __) => setState(() {
                  _selected = null;
                  _selectedConversations = null;
                }),
                interactionOptions: const InteractionOptions(
                  flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
                ),
              ),
              children: [
                const LgTileLayer(),
                MarkerLayer(
                  markers: [
                    for (final cluster in _clusters)
                      Marker(
                        point: LatLng(cluster.latitude, cluster.longitude),
                        width: 120,
                        height: 84,
                        child: _ClusterPin(
                          cluster: cluster,
                          selected: _selected != null && _sameCluster(cluster, _selected!),
                          onTap: () => _select(cluster),
                        ),
                      ),
                  ],
                ),
                const LgMapAttribution(alignment: AttributionAlignment.bottomLeft),
              ],
            ),
          ),
          // Pesquisa, filtros e aviso da localização, a flutuar por cima do mapa.
          SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  LgPesquisa(
                    controller: _search,
                    hint: 'Cidade, país ou pessoa',
                    semanticLabel: 'Pesquisar no mapa',
                    height: 52,
                    background: c.fundo,
                    shadow: true,
                    onChanged: (_) => _scheduleLoad(),
                    onSubmitted: (_) => _scheduleLoad(delay: Duration.zero),
                  ),
                  const SizedBox(height: 10),
                  LgFiltros<ConversationKind>(
                    options: ConversationKind.options,
                    selected: _kind,
                    floating: true,
                    onChanged: (kind) {
                      setState(() {
                        _kind = kind;
                        _selected = null;
                        _selectedConversations = null;
                      });
                      _scheduleLoad(delay: Duration.zero);
                    },
                  ),
                  if (!locationOn) ...[
                    const SizedBox(height: 10),
                    LgAlerta(
                      icon: LgIcons.semLocal,
                      title: 'A localização está desligada',
                      text: 'As conversas novas não ficam no mapa. As antigas continuam aqui.',
                      action: 'Ativar',
                      onAction: _enableLocation,
                      filled: true,
                      actionBelow: false,
                    ),
                  ],
                  const SizedBox(height: 10),
                  Align(
                    alignment: Alignment.centerRight,
                    child: Material(
                      color: c.fundo,
                      shape: const CircleBorder(),
                      elevation: 3,
                      shadowColor: const Color(0x24000000),
                      child: LgBotaoIcone(
                        icon: LgIcons.centrar,
                        tooltip: 'Centrar no sítio onde estou',
                        onPressed: _centerOnMe,
                      ),
                    ),
                  ),
                  if (showEmpty || showError || showOffline) ...[
                    const SizedBox(height: 24),
                    _FloatingCard(
                      child: showOffline
                          ? LgEstado(
                              icone: LgEstadoIcone.offline,
                              titulo: 'O mapa precisa de internet',
                              texto: 'As tuas conversas continuam no histórico, mesmo sem ligação.',
                              acao: 'Abrir histórico',
                              onAcao: () => context.go('/history'),
                            )
                          : showError
                              ? LgEstado(
                                  icone: LgEstadoIcone.erro,
                                  titulo: 'Não foi possível carregar o mapa',
                                  texto: 'Tenta outra vez daqui a pouco.',
                                  acao: 'Tentar de novo',
                                  onAcao: () => _scheduleLoad(delay: Duration.zero),
                                )
                              : const LgEstado(
                                  icone: LgEstadoIcone.local,
                                  titulo: 'Ainda não há conversas no mapa',
                                  texto:
                                      'Cada conversa fica guardada no sítio onde aconteceu — se a localização estiver ligada.',
                                ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          if (_firstLoad && !offline)
            Center(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                decoration: BoxDecoration(
                  color: c.fundo,
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: const [BoxShadow(color: Color(0x24000000), blurRadius: 10, offset: Offset(0, 2))],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const LgSpinner(),
                    const SizedBox(width: 10),
                    Text('A carregar o mapa…', style: LgText.rotulo.copyWith(color: c.texto)),
                  ],
                ),
              ),
            ),
          if (_selected != null)
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: _ClusterCard(
                cluster: _selected!,
                conversations: _selectedConversations,
                loading: _loadingSelected,
                onOpen: (conversation) => context.push('/conversation/${conversation.id}'),
                onSeeAll: () => context.go('/history?q=${Uri.encodeQueryComponent(_selected!.cityLabel)}'),
              ),
            ),
        ],
      ),
    );
  }
}

/// Um círculo do mapa: número de conversas + nome da cidade por baixo.
class _ClusterPin extends StatelessWidget {
  const _ClusterPin({required this.cluster, required this.selected, required this.onTap});

  final MapCluster cluster;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.lg;
    final size = cluster.count >= 10 ? 52.0 : (cluster.count >= 3 ? 46.0 : 40.0);
    final label = cluster.cityLabel;
    return Semantics(
      button: true,
      selected: selected,
      label: '${label.isEmpty ? 'Zona' : label}: ${plural(cluster.count, 'conversa', 'conversas')}',
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onTap,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: size,
              height: size,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: selected ? LgColors.light.destaque : LgColors.light.primario,
                shape: BoxShape.circle,
                border: Border.all(color: const Color(0xFFFFFFFF), width: 3),
                boxShadow: const [BoxShadow(color: Color(0x33000000), blurRadius: 8, offset: Offset(0, 2))],
              ),
              child: Text(
                cluster.count > 999 ? '999+' : '${cluster.count}',
                style: LgText.corpo.copyWith(fontWeight: FontWeight.w700, color: const Color(0xFFFFFFFF)),
              ),
            ),
            if (label.isNotEmpty) ...[
              const SizedBox(height: 4),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: c.fundo,
                  borderRadius: BorderRadius.circular(10),
                  boxShadow: const [BoxShadow(color: Color(0x1F000000), blurRadius: 4, offset: Offset(0, 1))],
                ),
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: LgText.pequenoForte.copyWith(fontSize: 12, color: c.texto),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _FloatingCard extends StatelessWidget {
  const _FloatingCard({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
        decoration: BoxDecoration(
          color: context.lg.fundo,
          borderRadius: BorderRadius.circular(20),
          boxShadow: const [BoxShadow(color: Color(0x24000000), blurRadius: 20, offset: Offset(0, 4))],
        ),
        child: child,
      );
}

/// O cartão de baixo: «Madrid, Espanha · 5 conversas», as duas mais recentes e
/// «Ver as 5 no histórico».
class _ClusterCard extends StatelessWidget {
  const _ClusterCard({
    required this.cluster,
    required this.conversations,
    required this.loading,
    required this.onOpen,
    required this.onSeeAll,
  });

  final MapCluster cluster;
  final List<Conversation>? conversations;
  final bool loading;
  final void Function(Conversation conversation) onOpen;
  final VoidCallback onSeeAll;

  @override
  Widget build(BuildContext context) {
    final c = context.lg;
    final items = conversations ?? const [];
    final count = conversations?.length ?? cluster.count;
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
      decoration: BoxDecoration(
        color: c.fundo,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        boxShadow: const [BoxShadow(color: Color(0x1F000000), blurRadius: 20, offset: Offset(0, -4))],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const LgPega(),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Expanded(
                  child: Text(
                    cluster.label.isEmpty ? 'Esta zona' : cluster.label,
                    overflow: TextOverflow.ellipsis,
                    style: LgText.titulo.copyWith(color: c.texto),
                  ),
                ),
                Text(plural(count, 'conversa', 'conversas'), style: LgText.pequeno.copyWith(color: c.textoSecundario)),
              ],
            ),
          ),
          if (loading && conversations == null)
            const LgEsqueletoLista(avatar: 40, squareAvatar: true, gap: 16, widths: [(150, 200), (110, 170)])
          else
            for (final conversation in items.take(2))
              HistoryTile(
                conversation: conversation,
                dense: true,
                showPlace: false,
                whenOverride: formatDay(conversation.lastActivity),
                onTap: () => onOpen(conversation),
              ),
          if (count > 2 || conversations == null)
            Align(
              alignment: Alignment.centerLeft,
              child: LgLink(label: 'Ver as $count no histórico', onPressed: onSeeAll),
            ),
        ],
      ),
    );
  }
}
