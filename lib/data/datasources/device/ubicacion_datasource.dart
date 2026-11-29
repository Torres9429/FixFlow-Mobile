import 'package:geolocator/geolocator.dart';

import '../../../core/log/bitacora.dart';
import '../../../domain/entities/coordenada.dart';
import '../../../domain/repositories/ubicacion_repository.dart';

/// GPS real con `geolocator`. Pide lo que falte en el momento en que se necesita la ubicación:
/// el permiso (si todavía no se ha decidido) y, en Android, encender la ubicación del teléfono.
class UbicacionDataSource implements UbicacionRepository {
  @override
  Future<Coordenada?> posicionActual() async {
    try {
      var permiso = await Geolocator.checkPermission();
      if (permiso == LocationPermission.denied) permiso = await Geolocator.requestPermission();
      if (permiso == LocationPermission.denied || permiso == LocationPermission.deniedForever) return null;

      // Con la ubicación apagada no se sale antes: en Android, getCurrentPosition muestra el diálogo
      // de Google «Activar ubicación». El límite de tiempo incluye lo que tarda la persona en aceptarlo,
      // por eso en ese caso es más largo.
      final encendida = await Geolocator.isLocationServiceEnabled();
      final posicion = await Geolocator.getCurrentPosition(
        locationSettings: LocationSettings(timeLimit: Duration(seconds: encendida ? 10 : 30)),
      );
      return Coordenada(posicion.latitude, posicion.longitude, precision: posicion.accuracy);
    } on LocationServiceDisabledException {
      // No aceptó encender la ubicación (o el teléfono no puede mostrar el diálogo)
      return null;
    } catch (e) {
      Bitacora.error('No se pudo leer el GPS', e);
      return _ultimaConocida();
    }
  }

  /// Si el GPS tarda demasiado (por ejemplo, en interiores), usa la última posición que guardó el teléfono.
  Future<Coordenada?> _ultimaConocida() async {
    try {
      final ultima = await Geolocator.getLastKnownPosition();
      return ultima == null ? null : Coordenada(ultima.latitude, ultima.longitude, precision: ultima.accuracy);
    } catch (_) {
      return null;
    }
  }
}
