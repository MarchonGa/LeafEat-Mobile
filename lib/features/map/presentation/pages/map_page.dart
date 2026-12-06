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
    } catch (_) {
      if (mounted) setState(() => _error = 'Não foi possível carregar os estabelecimentos.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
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
          subtitle: Text(item.address),
          trailing: const Icon(Icons.chevron_right),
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
    final markers = _items.where((item) => item.latitude != null && item.longitude != null &&
      '${item.name} ${item.category} ${item.address}'.toLowerCase().contains(_query.toLowerCase())).toList();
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
          onChanged: (value) => setState(() => _query = value.trim()),
        )),
        if (_loading) const LinearProgressIndicator(),
        if (_error != null) Text(_error!),
        if (!_loading && _error == null) Padding(padding: const EdgeInsets.all(8), child: Text(markers.isEmpty ? 'Nenhum estabelecimento com localização publicada nesta busca.' : '${markers.length} estabelecimento(s) no mapa')),
        Expanded(child: Stack(children: [
          FlutterMap(mapController: _map, options: const MapOptions(initialCenter: initialMapCenter, initialZoom: 4, maxZoom: 19), children: [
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
            if (markers.isNotEmpty) FloatingActionButton.small(heroTag: 'map-restaurants', tooltip: 'Listar restaurantes no mapa', onPressed: () => _open(markers), child: const Icon(Icons.list)),
          ])),
        ])),
      ]),
    );
  }
}
