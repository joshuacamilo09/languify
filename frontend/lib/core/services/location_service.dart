import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';

final locationServiceProvider = Provider<LocationService>((ref) => LocationService());

/// Posição atual do telemóvel, usada para pôr as conversas no mapa.
///
/// Só é chamada se o utilizador deu consentimento nas definições, e falha em
/// silêncio (devolve null): a localização é um extra, nunca impede uma conversa.
class LocationService {
  Future<Map<String, double>?> currentLocation() async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) return null;
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        return null;
      }
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          // Precisão baixa chega (o servidor arredonda a ~100 m) e gasta menos bateria.
          accuracy: LocationAccuracy.low,
          timeLimit: Duration(seconds: 5),
        ),
      );
      return {'latitude': position.latitude, 'longitude': position.longitude};
    } catch (_) {
      return null;
    }
  }
}
