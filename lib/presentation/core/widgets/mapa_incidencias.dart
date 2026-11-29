import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

import '../../../domain/entities/coordenada.dart';
import '../../../domain/entities/incidencia_resumen.dart';
import '../theme/app_colors.dart';
import 'iconos_mapa.dart';

/// Mapa interactivo con un pin numerado por incidencia, del color de su prioridad.
///
/// Lo usan D5 (asignadas del operativo) y E3 (filtro por zona del admin). Cada pantalla
/// pone encima sus propios controles; para moverlos usa el controller de [onMapaCreado].
class MapaIncidencias extends StatefulWidget {
  const MapaIncidencias({
    super.key,
    required this.incidencias,
    this.seleccionadaId,
    this.etiquetaSeleccionada,
    this.posicion,
    this.onTocarPunto,
    this.onTocarMapa,
    this.onMapaCreado,
    this.circulos = const {},
    this.polilineas = const {},
    this.iconos,
  });

  final List<IncidenciaResumen> incidencias;

  /// Pin resaltado (más grande y con [etiquetaSeleccionada] junto al número).
  final int? seleccionadaId;

  /// Texto junto al número del pin elegido; en D5 es la distancia («1.2 km»).
  final String? etiquetaSeleccionada;

  /// Posición del usuario: dibuja «Tú estás aquí» con su halo y entra en el encuadre inicial.
  final Coordenada? posicion;

  final ValueChanged<int>? onTocarPunto;
  final ValueChanged<LatLng>? onTocarMapa;
  final ValueChanged<GoogleMapController>? onMapaCreado;

  /// Círculos extra de la pantalla (por ejemplo, la zona de E3).
  final Set<Circle> circulos;
  final Set<Polyline> polilineas;

  /// Solo para pruebas: permite pasar íconos ya dibujados.
  final IconosMapa? iconos;

  /// Centro de Cuernavaca: se usa cuando no hay posición ni incidencias.
  static const centroRespaldo = LatLng(18.9220, -99.2340);

  @override
  State<MapaIncidencias> createState() => _MapaIncidenciasState();
}

class _MapaIncidenciasState extends State<MapaIncidencias> {
  late final IconosMapa _iconos = widget.iconos ?? IconosMapa();
  GoogleMapController? _controller;
  bool _mapaListo = false;
  bool _camaraAjustada = false;

  @override
  void didUpdateWidget(MapaIncidencias anterior) {
    super.didUpdateWidget(anterior);
    if (!_mapaListo) return;
    unawaited(_prepararIconos());
    _encuadrarUnaVez();
  }

  @override
  void dispose() {
    _controller = null;
    super.dispose();
  }

  List<LatLng> get _puntos => [
    for (final item in widget.incidencias) LatLng(item.latitud, item.longitud),
    if (widget.posicion case final p?) LatLng(p.latitud, p.longitud),
  ];

  /// Al abrir el mapa, la cámara encuadra todos los puntos una sola vez.
  void _encuadrarUnaVez() {
    final controller = _controller;
    if (controller == null || _camaraAjustada || widget.incidencias.isEmpty) return;
    _camaraAjustada = true;
    unawaited(encuadrarMapa(controller, _puntos));
  }

  /// Dibuja con Canvas los pines que faltan. Solo corre con el mapa ya creado:
  /// mientras tanto (y en las pruebas, donde no hay mapa nativo) se usan los de respaldo.
  Future<void> _prepararIconos() async {
    if (!_mapaListo) return;
    var huboNuevos = false;

    for (final (indice, item) in widget.incidencias.indexed) {
      final elegido = item.id == widget.seleccionadaId;
      final etiqueta = elegido ? widget.etiquetaSeleccionada : null;
      final numero = indice + 1;
      if (_iconos.iconoCacheado(prioridad: item.prioridad, numero: numero, seleccionado: elegido, etiqueta: etiqueta) ==
          null) {
        await _iconos.obtenerPin(prioridad: item.prioridad, numero: numero, seleccionado: elegido, etiqueta: etiqueta);
        huboNuevos = true;
      }
    }

    if (widget.posicion != null && _iconos.miPosicionCacheado == null) {
      await _iconos.obtenerMiPosicion();
      huboNuevos = true;
    }

    if (huboNuevos && mounted) setState(() {});
  }

  CameraPosition get _camaraInicial {
    final pos = widget.posicion;
    final primera = widget.incidencias.firstOrNull;
    final centro = pos != null
        ? LatLng(pos.latitud, pos.longitud)
        : primera != null
        ? LatLng(primera.latitud, primera.longitud)
        : MapaIncidencias.centroRespaldo;
    return CameraPosition(target: centro, zoom: 13.5);
  }

  Set<Marker> get _marcadores {
    final markers = <Marker>{};

    for (final (indice, item) in widget.incidencias.indexed) {
      final elegido = item.id == widget.seleccionadaId;
      final etiqueta = elegido ? widget.etiquetaSeleccionada : null;
      final dibujado = _iconos.iconoCacheado(
        prioridad: item.prioridad,
        numero: indice + 1,
        seleccionado: elegido,
        etiqueta: etiqueta,
      );
      final onTocarPunto = widget.onTocarPunto;

      markers.add(
        Marker(
          markerId: MarkerId('incidencia_${item.id}'),
          position: LatLng(item.latitud, item.longitud),
          icon: dibujado ?? IconosMapa.respaldoPrioridad(item.prioridad),
          // La punta del pin dibujado queda un poco arriba del borde; la del de respaldo, en el borde
          anchor: dibujado != null ? anclaPin : anclaRespaldo,
          zIndexInt: elegido ? 2 : 1,
          onTap: onTocarPunto == null ? null : () => onTocarPunto(item.id),
        ),
      );
    }

    if (widget.posicion case final Coordenada pos) {
      final dibujado = _iconos.miPosicionCacheado;
      markers.add(
        Marker(
          markerId: const MarkerId('mi_posicion'),
          position: LatLng(pos.latitud, pos.longitud),
          icon: dibujado ?? BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueBlue),
          // En el ícono dibujado el punto azul va arriba y la píldora «Tú estás aquí» debajo
          anchor: dibujado != null ? anclaMiPosicion : anclaRespaldo,
          zIndexInt: 3,
          infoWindow: const InfoWindow(title: 'Tú estás aquí'),
        ),
      );
    }

    return markers;
  }

  Set<Circle> get _circulos {
    final pos = widget.posicion;
    return {
      ...widget.circulos,
      if (pos != null)
        Circle(
          circleId: const CircleId('mi_posicion_halo'),
          center: LatLng(pos.latitud, pos.longitud),
          radius: 60,
          fillColor: AppColors.primary.withValues(alpha: 0.14),
          strokeWidth: 0,
        ),
    };
  }

  @override
  Widget build(BuildContext context) {
    return GoogleMap(
      initialCameraPosition: _camaraInicial,
      markers: _marcadores,
      circles: _circulos,
      polylines: widget.polilineas,
      compassEnabled: false,
      mapToolbarEnabled: false,
      myLocationButtonEnabled: false,
      myLocationEnabled: false,
      zoomControlsEnabled: false,
      onTap: widget.onTocarMapa,
      onMapCreated: (controller) {
        _controller = controller;
        _mapaListo = true;
        widget.onMapaCreado?.call(controller);
        unawaited(_prepararIconos());
        _encuadrarUnaVez();
      },
    );
  }
}

/// Anclas de los marcadores (fracción del ícono que cae sobre la coordenada).
const anclaPin = Offset(0.5, 0.93);
const anclaMiPosicion = Offset(0.5, 0.27);
const anclaRespaldo = Offset(0.5, 1.0);

/// Mueve la cámara para que se vean todos los [puntos]; con uno solo (o todos juntos) hace zoom 15.
Future<void> encuadrarMapa(GoogleMapController controller, List<LatLng> puntos) async {
  if (puntos.isEmpty) return;

  var minLat = puntos.first.latitude;
  var maxLat = minLat;
  var minLng = puntos.first.longitude;
  var maxLng = minLng;
  for (final p in puntos.skip(1)) {
    minLat = math.min(minLat, p.latitude);
    maxLat = math.max(maxLat, p.latitude);
    minLng = math.min(minLng, p.longitude);
    maxLng = math.max(maxLng, p.longitude);
  }

  // Evita límites degenerados si todos los puntos coinciden
  if (maxLat - minLat < 0.0005 && maxLng - minLng < 0.0005) {
    await controller.animateCamera(CameraUpdate.newLatLngZoom(puntos.first, 15));
    return;
  }
  await controller.animateCamera(
    CameraUpdate.newLatLngBounds(
      LatLngBounds(southwest: LatLng(minLat, minLng), northeast: LatLng(maxLat, maxLng)),
      72,
    ),
  );
}
