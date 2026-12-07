import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';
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
  Future<void> _searchAddress() async {
    final profile = widget.profile;
    final controller = TextEditingController(text: [
      if (profile.street != null) profile.street!,
      if (profile.addressNumber != null) profile.addressNumber!,
      if (profile.neighborhood != null) profile.neighborhood!,
      if (profile.city != null) profile.city!,
      if (profile.state != null) profile.state!,
      if (profile.zipCode != null) 'CEP ${profile.zipCode}',
      'Brasil',
    ].join(', '));
    final address = await showDialog<String>(context: context, builder: (context) => AlertDialog(
      title: const Text('Buscar endereço comercial'),
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        const Text('Complete com rua, número, bairro, cidade e estado. O endereço comercial será enviado ao Geoapify para localizar sugestões.'),
        const SizedBox(height: 12),
        TextField(controller: controller, maxLength: 300, maxLines: 3,
          decoration: const InputDecoration(labelText: 'Endereço completo', border: OutlineInputBorder())),
      ]),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancelar')),
        FilledButton(onPressed: () => Navigator.pop(context, controller.text.trim()), child: const Text('Pesquisar')),
      ],
    ));
    // Allow the dialog's closing animation to finish before disposing its controller.
    await Future<void>.delayed(const Duration(milliseconds: 300));
    controller.dispose();
    if (!mounted || address == null || address.isEmpty) return;
    final session = AppSessionScope.read(context);
    if (session.token == null) return;
    setState(() => _busy = true);
    try {
      final query = Uri(queryParameters: {'address': address}).query;
      final response = await session.apiClient.get('/api/profile/restaurant/geocode?$query', token: session.token);
      if (!mounted) return;
      final results = (response as List<dynamic>).cast<Map<String, dynamic>>();
      if (results.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Endereço não encontrado. Ajuste o endereço ou marque manualmente.')));
        return;
      }
      final selected = await showDialog<Map<String, dynamic>>(context: context, builder: (context) => SimpleDialog(
        title: const Text('Escolha uma sugestão'),
        children: [
          const Padding(padding: EdgeInsets.all(16), child: Text('Os pontos são aproximados. Confira a entrada do restaurante no mapa antes de publicar.')),
          for (final result in results) SimpleDialogOption(
            onPressed: () => Navigator.pop(context, result),
            child: Padding(padding: const EdgeInsets.symmetric(vertical: 8), child: Text(result['label']?.toString() ?? 'Endereço sugerido')),
          ),
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancelar')),
        ],
      ));
      if (!mounted || selected == null) return;
      final point = LatLng((selected['latitude'] as num).toDouble(), (selected['longitude'] as num).toDouble());
      setState(() => _point = point);
      _map.move(point, 17);
    } catch (_) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Busca por endereço indisponível. Use o GPS ou marque no mapa.')));
    } finally {
      if (mounted) setState(() => _busy = false);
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
      IconButton(tooltip: 'Buscar endereço', onPressed: _busy ? null : _searchAddress, icon: const Icon(Icons.search)),
      IconButton(tooltip: 'Minha localização', onPressed: _busy ? null : _locate, icon: const Icon(Icons.my_location)),
      IconButton(tooltip: 'Remover marcador', onPressed: _busy ? null : () => _save(null), icon: const Icon(Icons.location_off)),
    ]),
    body: Column(children: [
      const Padding(padding: EdgeInsets.all(12), child: Text('Toque no mapa para marcar o endereço comercial. Confira a posição antes de publicar.')),
      if (_busy) const LinearProgressIndicator(),
      if (widget.profile.latitude == null || widget.profile.longitude == null)
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: OutlinedButton.icon(
            onPressed: _busy ? null : _searchAddress,
            icon: const Icon(Icons.search),
            label: const Text('Sugerir localização pelo endereço cadastrado'),
          ),
        ),
      TextButton(onPressed: () => launchUrl(Uri.parse('https://www.geoapify.com/')), child: const Text('Busca de endereço: Powered by Geoapify')),
      Expanded(child: FlutterMap(mapController: _map, options: MapOptions(initialCenter: _point ?? initialMapCenter, initialZoom: _point == null ? 4 : 17, maxZoom: 19, onTap: (_, point) { if (!_busy) setState(() => _point = point); }), children: [
        osmTiles(),
        if (_point != null) MarkerLayer(markers: [Marker(point: _point!, width: 48, height: 48, alignment: Alignment.topCenter, child: const Icon(Icons.location_pin, color: Colors.red, size: 48))]),
        osmAttribution(),
      ])),
      SafeArea(minimum: const EdgeInsets.all(12), child: FilledButton(onPressed: _point == null || _busy ? null : () => _save(_point), child: const Text('Salvar marcador público'))),
    ]),
  );
}
