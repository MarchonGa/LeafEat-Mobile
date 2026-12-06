import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:leafeat_mobile/app/session/app_session.dart';
import 'package:leafeat_mobile/features/profile/data/account_profile.dart';
import 'package:leafeat_mobile/features/profile/data/profile_repository.dart';
import 'map_support.dart';

class LocationPickerPage extends StatefulWidget {
  const LocationPickerPage({required this.profile, super.key});
  final AccountProfile profile;
  @override
  State<LocationPickerPage> createState() => _LocationPickerPageState();
}

class _LocationPickerPageState extends State<LocationPickerPage> {
  final _map = MapController();
  LatLng? _point;
  bool _busy = false;
  @override
  void initState() {
    super.initState();
    if (widget.profile.latitude != null && widget.profile.longitude != null) {
      _point = LatLng(widget.profile.latitude!, widget.profile.longitude!);
    }
  }
  @override
  void dispose() {
    _map.dispose();
    super.dispose();
  }
  Future<void> _locate() async {
    try {
      final point = await currentMapLocation();
      if (!mounted) return;
      _map.move(point, 17);
      setState(() => _point = point);
    } catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error.toString())));
    }
  }
  Future<void> _save(LatLng? point) async {
    final confirmed = await showDialog<bool>(context: context, builder: (context) => AlertDialog(
      title: Text(point == null ? 'Remover marcador?' : 'Publicar localização?'),
      content: Text(point == null ? 'O estabelecimento deixará de aparecer no mapa.' : 'Confirme que o marcador representa o endereço comercial. A localização ficará pública.'),
      actions: [TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancelar')), FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Confirmar'))],
    ));
    if (confirmed != true || !mounted) return;
    final session = AppSessionScope.read(context);
    if (session.token == null) return;
    setState(() => _busy = true);
    try {
      final updated = await ProfileRepository(session.apiClient, session.token!).updateLocation(point?.latitude, point?.longitude);
      if (mounted) Navigator.pop(context, updated);
    } catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error.toString())));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Localização comercial'), actions: [
      IconButton(tooltip: 'Minha localização', onPressed: _busy ? null : _locate, icon: const Icon(Icons.my_location)),
      IconButton(tooltip: 'Remover marcador', onPressed: _busy ? null : () => _save(null), icon: const Icon(Icons.location_off)),
    ]),
    body: Column(children: [
      const Padding(padding: EdgeInsets.all(12), child: Text('Toque no mapa para marcar o endereço comercial. Confira a posição antes de publicar.')),
      Expanded(child: FlutterMap(mapController: _map, options: MapOptions(initialCenter: _point ?? initialMapCenter, initialZoom: _point == null ? 4 : 17, maxZoom: 19, onTap: (_, point) => setState(() => _point = point)), children: [
        osmTiles(),
        if (_point != null) MarkerLayer(markers: [Marker(point: _point!, width: 48, height: 48, child: const Icon(Icons.location_pin, color: Colors.red, size: 48))]),
        osmAttribution(),
      ])),
      SafeArea(minimum: const EdgeInsets.all(12), child: FilledButton(onPressed: _point == null || _busy ? null : () => _save(_point), child: const Text('Salvar marcador público'))),
    ]),
  );
}
