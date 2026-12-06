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

  void _open(Establishment item) {
    showModalBottomSheet<void>(context: context, builder: (context) => SafeArea(child: ListTile(
      title: Text(item.name),
      subtitle: Text(item.address),
      trailing: const Icon(Icons.chevron_right),
      onTap: () {
        Navigator.pop(context);
        Navigator.of(this.context).push(MaterialPageRoute<void>(builder: (_) => EstablishmentDetailPage(establishment: item)));
      },
    )));
  }

  @override
  Widget build(BuildContext context) {
    final markers = _items.where((item) => item.latitude != null && item.longitude != null &&
      '${item.name} ${item.category} ${item.address}'.toLowerCase().contains(_query.toLowerCase())).toList();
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
              for (final item in markers) Marker(point: LatLng(item.latitude!, item.longitude!), width: 48, height: 48, child: IconButton(tooltip: item.name, onPressed: () => _open(item), icon: const Icon(Icons.location_pin, size: 36, color: AppColors.primary))),
              if (_location != null) Marker(point: _location!, child: const Icon(Icons.my_location, color: Colors.blue)),
            ]),
            osmAttribution(),
          ]),
          Positioned(right: 12, top: 12, child: Column(children: [
            FloatingActionButton.small(heroTag: 'map-location', tooltip: 'Minha localização', onPressed: _locating ? null : _locate, child: const Icon(Icons.my_location)),
            if (markers.isNotEmpty) FloatingActionButton.small(heroTag: 'map-restaurants', tooltip: 'Ver primeiro restaurante', onPressed: () => _map.move(LatLng(markers.first.latitude!, markers.first.longitude!), 15), child: const Icon(Icons.restaurant)),
          ])),
        ])),
      ]),
    );
  }
}
