import 'coordenada.dart';

/// Zona de búsqueda del administrador (HU-18): un círculo con centro y radio en km.
class Zona {
  const Zona({required this.centro, required this.radioKm});

  final Coordenada centro;
  final double radioKm;

  /// Radio que se puede elegir en E3; el back acepta hasta 50 km.
  static const radioMinKm = 0.5;
  static const radioMaxKm = 10.0;
  static const radioInicialKm = 5.0;

  /// Centro de Cuernavaca: donde empieza el círculo si no hay una zona elegida.
  static const centroMunicipio = Coordenada(18.9220, -99.2340);

  /// Si el punto cae dentro del círculo (misma distancia en línea recta que usa el back).
  bool contiene(double latitud, double longitud) => centro.distanciaKm(Coordenada(latitud, longitud)) <= radioKm;

  /// «2.5 km» o «5 km», para el filtro de E2.
  String get etiqueta => '${radioKm == radioKm.roundToDouble() ? radioKm.toInt() : radioKm} km';
}
