import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../core/result.dart';
import '../../../domain/entities/coordenada.dart';
import '../../../domain/entities/estado_incidencia.dart';
import '../../../domain/entities/incidencia_resumen.dart';
import '../../../domain/entities/prioridad.dart';
import '../../../domain/repositories/direccion_repository.dart';
import '../../../domain/repositories/operativo_repository.dart';
import '../../../domain/repositories/ubicacion_repository.dart';
import '../../core/estado_consulta.dart';
import '../../core/mensajes.dart';
import '../../core/notificador_seguro.dart';

/// Filtros disponibles en el mapa del operativo (D5).
enum FiltroMapaOperativo { todas, alta, enProceso }

/// D5 Mapa de asignadas (HU-14): puntos por color de prioridad, distancia y ficha rápida.
class MapaAsignadasViewModel extends ChangeNotifier with NotificadorSeguro {
  MapaAsignadasViewModel({
    required this._operativoRepository,
    required this._ubicacionRepository,
    required this._direccionRepository,
  });

  final OperativoRepository _operativoRepository;
  final UbicacionRepository _ubicacionRepository;
  final DireccionRepository _direccionRepository;

  EstadoConsulta<List<IncidenciaResumen>> estado = const Cargando();
  FiltroMapaOperativo filtro = FiltroMapaOperativo.todas;
  Coordenada? posicion;
  int? seleccionadaId;
  int? iniciandoId;

  final Map<int, String?> _direcciones = {};

  List<IncidenciaResumen> get _todas => switch (estado) {
    Listo(:final datos) => datos,
    _ => const [],
  };

  int get totalTodas => _todas.length;
  int get totalAlta => _todas.where((i) => i.prioridad == Prioridad.alta).length;
  int get totalEnProceso => _todas.where((i) => i.estado == EstadoIncidencia.enProceso).length;

  /// Incidencias visibles en el mapa según el filtro activo.
  List<IncidenciaResumen> get incidencias => switch (filtro) {
    FiltroMapaOperativo.todas => _todas,
    FiltroMapaOperativo.alta => _todas.where((i) => i.prioridad == Prioridad.alta).toList(growable: false),
    FiltroMapaOperativo.enProceso =>
      _todas.where((i) => i.estado == EstadoIncidencia.enProceso).toList(growable: false),
  };

  /// Incidencia del marcador seleccionado actualmente, o `null` si no hay ninguno visible.
  IncidenciaResumen? get seleccionada {
    final id = seleccionadaId;
    if (id == null) return null;
    for (final item in incidencias) {
      if (item.id == id) return item;
    }
    return null;
  }

  /// Dirección escrita de la incidencia seleccionada, si ya se resolvió.
  String? get direccionSeleccionada {
    final item = seleccionada;
    if (item == null) return null;
    return _direcciones[item.id];
  }

  /// «a 1.2 km», igual que en D1, o `null` si no hay GPS.
  String? distancia(IncidenciaResumen i) {
    final corto = distanciaCorta(i);
    return corto == null ? null : 'a $corto';
  }

  /// Distancia sin prefijo («1.2 km») para la etiqueta del pin elegido.
  String? distanciaCorta(IncidenciaResumen i) {
    final pos = posicion;
    if (pos == null) return null;
    return '${pos.distanciaKm(Coordenada(i.latitud, i.longitud)).toStringAsFixed(1)} km';
  }

  Future<void> iniciar() async {
    // El GPS no bloquea la carga del mapa: la distancia y «Tú estás aquí» aparecen al llegar.
    unawaited(actualizarPosicion());
    await cargar();
  }

  /// Pide el GPS (permiso y encender la ubicación si hace falta). Si no se obtiene,
  /// conserva la posición que ya había.
  Future<void> actualizarPosicion() async {
    final nueva = await _ubicacionRepository.posicionActual();
    if (nueva == null) return;
    posicion = nueva;
    notifyListeners();
  }

  Future<void> cargar() async {
    if (estado is! Listo) {
      estado = const Cargando();
      notifyListeners();
    }

    final acumuladas = <IncidenciaResumen>[];
    var pagina = 0;

    while (true) {
      final res = await _operativoRepository.asignadas(pagina: pagina);
      switch (res) {
        case Ok(:final value):
          acumuladas.addAll(value.contenido);
          if (value.esUltima || value.contenido.isEmpty) {
            estado = Listo(List.unmodifiable(acumuladas));
            _sincronizarSeleccion();
            notifyListeners();
            return;
          }
          pagina += 1;
        case Error(error: final falla):
          estado = ConError(mensajePara(falla));
          seleccionadaId = null;
          notifyListeners();
          return;
      }
    }
  }

  void cambiarFiltro(FiltroMapaOperativo nuevo) {
    if (nuevo == filtro) return;
    filtro = nuevo;
    _sincronizarSeleccion();
    notifyListeners();
  }

  Future<void> seleccionar(int incidenciaId) async {
    seleccionadaId = incidenciaId;
    notifyListeners();

    final item = seleccionada;
    if (item == null || _direcciones.containsKey(incidenciaId)) return;

    final dir = await _direccionRepository.direccion(item.latitud, item.longitud);
    _direcciones[incidenciaId] = dir;
    if (seleccionadaId == incidenciaId && dir != null) {
      notifyListeners();
    }
  }

  void limpiarSeleccion() {
    if (seleccionadaId == null) return;
    seleccionadaId = null;
    notifyListeners();
  }

  Future<Result<void>> iniciarAtencion(int incidenciaId) async {
    if (iniciandoId != null) return const Result.ok(null);
    iniciandoId = incidenciaId;
    notifyListeners();

    final res = await _operativoRepository.iniciarAtencion(incidenciaId);
    iniciandoId = null;
    if (res is Ok) {
      await cargar();
    } else {
      notifyListeners();
    }
    return res;
  }

  void _sincronizarSeleccion() {
    if (seleccionada == null) {
      seleccionadaId = null;
    }
  }
}
