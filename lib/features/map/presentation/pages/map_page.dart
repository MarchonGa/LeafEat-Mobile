import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:leafeat_mobile/app/session/app_session.dart';
import 'package:leafeat_mobile/core/theme/app_colors.dart';
import 'package:leafeat_mobile/features/establishments/data/establishments_repository.dart';
import 'package:leafeat_mobile/features/establishments/domain/models/establishment.dart';
import 'package:leafeat_mobile/features/explore/presentation/pages/establishment_detail_page.dart';
import 'map_support.dart';

class MapPage extends StatefulWidget {
  const MapPage({super.key});
  @override
  State<MapPage> createState() => _MapPageState();
}

class _MapPageState extends State<MapPage> {
  final _map = MapController();
  List<Establishment> _items = [];
  bool _initialized = false;
  bool _loading = true;
  bool _locating = false;
  bool _mapReady = false;
  bool _initialFitDone = false;
  String? _error;
  String _query = '';
  LatLng? _location;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    _initialized = true;
    _load();
  }

  @override
  void dispose() {
    _map.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final session = AppSessionScope.maybeRead(context);
    if (session == null) {
      setState(() => _loading = false);
      return;
    }
    setState(() { _loading = true; _error = null; });
    try {
      final items = await EstablishmentsRepository(session.apiClient).listSummaries();
      if (!mounted) return;
      setState(() => _items = items);
      _initialFit();
    } catch (_) {
      if (mounted) setState(() => _error = 'Não foi possível carregar os estabelecimentos.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  List<Establishment> get _matches => _items.where((item) =>
      '${item.name} ${item.category} ${item.address}'.toLowerCase().contains(_query.toLowerCase())).toList();

  bool _hasPoint(Establishment item) => item.latitude != null && item.longitude != null;

  void _fitResults() {
    if (!_mapReady) return;
    final points = _matches.where(_hasPoint)
        .map((item) => LatLng(item.latitude!, item.longitude!)).toSet().toList();
    if (points.isEmpty) return;
    if (points.length == 1) {
      _map.move(points.first, 16);
    } else {
      _map.fitCamera(CameraFit.bounds(bounds: LatLngBounds.fromPoints(points),
          padding: const EdgeInsets.all(64), maxZoom: 16));
    }
  }

  void _initialFit() {
    if (!_mapReady || _initialFitDone || !_matches.any(_hasPoint)) return;
    _initialFitDone = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _location == null) _fitResults();
    });
  }

  Future<void> _locate() async {
    setState(() => _locating = true);
    try {
      final point = await currentMapLocation();
      if (!mounted) return;
      setState(() => _location = point);
      _map.move(point, 15);
    } catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error.toString())));
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  Future<void> _openDetail(Establishment item) async {
    final session = AppSessionScope.maybeRead(context);
    if (session == null) return;
    try {
      final detail = await EstablishmentsRepository(session.apiClient).detail(item.id);
      if (!mounted) return;
      await Navigator.of(context).push(MaterialPageRoute<void>(
        builder: (_) => EstablishmentDetailPage(establishment: detail),
      ));
    } catch (_) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Não foi possível abrir o restaurante. Tente novamente.')),
      );
    }
  }

  void _open(List<Establishment> items) {
    showModalBottomSheet<void>(context: context, builder: (context) => SafeArea(
      child: ListView(shrinkWrap: true, children: [
        for (final item in items) ListTile(
          title: Text(item.name),
          subtitle: Text(_hasPoint(item) ? item.address : '${item.address}\nLocalização no mapa pendente'),
          trailing: Row(mainAxisSize: MainAxisSize.min, children: [
            if (_hasPoint(item)) IconButton(
              tooltip: 'Localizar no mapa',
              icon: const Icon(Icons.location_on),
              onPressed: () {
                Navigator.pop(context);
                if (_mapReady) _map.move(LatLng(item.latitude!, item.longitude!), 17);
              },
            ),
            const Icon(Icons.chevron_right),
          ]),
          onTap: () {
            Navigator.pop(context);
            _openDetail(item);
          },
        ),
      ]),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final matches = _matches;
    final markers = matches.where(_hasPoint).toList();
    final groups = <(double, double), List<Establishment>>{};
    for (final item in markers) {
      groups.putIfAbsent((item.latitude!, item.longitude!), () => []).add(item);
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Mapa'), backgroundColor: AppColors.primary, foregroundColor: AppColors.onPrimary, actions: [
        IconButton(tooltip: 'Atualizar estabelecimentos', onPressed: _loading ? null : _load, icon: const Icon(Icons.refresh)),
      ]),
      body: Column(children: [
        Padding(padding: const EdgeInsets.all(12), child: TextField(
          decoration: const InputDecoration(labelText: 'Buscar restaurantes', prefixIcon: Icon(Icons.search), border: OutlineInputBorder()),
          textInputAction: TextInputAction.search,
          onChanged: (value) => setState(() => _query = value.trim()),
          onSubmitted: (_) => _fitResults(),
        )),
        if (_loading) const LinearProgressIndicator(),
        if (_error != null) Text(_error!),
        if (!_loading && _error == null) Padding(padding: const EdgeInsets.all(8), child: Text(matches.isEmpty ? 'Nenhum restaurante encontrado.' : '${matches.length} restaurante(s) encontrado(s) · ${markers.length} no mapa${matches.length > markers.length ? ' · ${matches.length - markers.length} sem localização' : ''}')),
        Expanded(child: Stack(children: [
          FlutterMap(mapController: _map, options: MapOptions(initialCenter: initialMapCenter, initialZoom: 4, maxZoom: 19, onMapReady: () { _mapReady = true; _initialFit(); }), children: [
            osmTiles(),
            MarkerLayer(markers: [
              for (final entry in groups.entries) Marker(
                point: LatLng(entry.key.$1, entry.key.$2), width: 48, height: 48,
                alignment: entry.value.length == 1 ? Alignment.topCenter : Alignment.center,
                child: IconButton(
                  tooltip: entry.value.length == 1 ? entry.value.first.name : '${entry.value.length} restaurantes neste ponto',
                  onPressed: () => _open(entry.value),
                  padding: EdgeInsets.zero,
                  icon: entry.value.length == 1
                    ? const Icon(Icons.location_pin, size: 48, color: AppColors.primary)
                    : CircleAvatar(backgroundColor: AppColors.primary, foregroundColor: AppColors.onPrimary, child: Text('${entry.value.length}')),
                ),
              ),
              if (_location != null) Marker(point: _location!, child: const Icon(Icons.my_location, color: Colors.blue)),
            ]),
            osmAttribution(),
          ]),
          Positioned(right: 12, top: 12, child: Column(children: [
            FloatingActionButton.small(heroTag: 'map-location', tooltip: 'Minha localização', onPressed: _locating ? null : _locate, child: const Icon(Icons.my_location)),
            if (matches.isNotEmpty) FloatingActionButton.small(heroTag: 'map-restaurants', tooltip: 'Listar restaurantes encontrados', onPressed: () => _open(matches), child: const Icon(Icons.list)),
            if (markers.isNotEmpty) FloatingActionButton.small(heroTag: 'map-fit', tooltip: 'Enquadrar restaurantes no mapa', onPressed: _fitResults, child: const Icon(Icons.fit_screen)),
          ])),
        ])),
      ]),
    );
  }
}
