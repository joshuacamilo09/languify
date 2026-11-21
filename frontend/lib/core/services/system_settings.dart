import 'package:geolocator/geolocator.dart';

/// Abre as definições da app no sistema (para dar permissão ao microfone ou à localização
/// depois de a pessoa ter recusado). Usa o geolocator, que já é uma dependência, em vez de
/// juntar outro pacote só para isto.
Future<void> openAppSystemSettings() => Geolocator.openAppSettings();
