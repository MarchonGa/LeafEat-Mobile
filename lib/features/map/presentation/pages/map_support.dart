import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';

TileLayer osmTiles() => TileLayer(
  urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
  userAgentPackageName: 'br.com.leafeat.leafeat_mobile',
  maxNativeZoom: 19,
);

Widget osmAttribution() => RichAttributionWidget(
  attributions: [
    TextSourceAttribution('© OpenStreetMap contributors', onTap: () => launchUrl(Uri.parse('https://www.openstreetmap.org/copyright'))),
    TextSourceAttribution('Geocoding: Geoapify', onTap: () => launchUrl(Uri.parse('https://www.geoapify.com/'))),
  ],
);

Future<LatLng> currentMapLocation() async {
  if (!await Geolocator.isLocationServiceEnabled()) {
    throw StateError('Ative a localização do dispositivo.');
  }
  var permission = await Geolocator.checkPermission();
  if (permission == LocationPermission.denied) permission = await Geolocator.requestPermission();
  if (permission == LocationPermission.denied || permission == LocationPermission.deniedForever) {
    throw StateError('Permissão de localização não concedida.');
  }
  final position = await Geolocator.getCurrentPosition(locationSettings: const LocationSettings(accuracy: LocationAccuracy.high, timeLimit: Duration(seconds: 20)));
  return LatLng(position.latitude, position.longitude);
}

const initialMapCenter = LatLng(-14.235, -51.9253);
