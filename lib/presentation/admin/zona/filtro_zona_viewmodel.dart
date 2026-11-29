import 'package:flutter/foundation.dart';

import '../../../core/result.dart';
import '../../../domain/entities/coordenada.dart';
import '../../../domain/entities/estado_incidencia.dart';
import '../../../domain/entities/incidencia_resumen.dart';
import '../../../domain/entities/prioridad.dart';
import '../../../domain/entities/zona.dart';
import '../../../domain/repositories/admin_repository.dart';
import '../../core/estado_consulta.dart';
import '../../core/mensajes.dart';
import '../../core/notificador_seguro.dart';

/// Lo que E2 le pasa a E3 al abrirlo: sus filtros actuales y la zona que ya tenía.
typedef FiltrosE2 = ({EstadoIncidencia? estado, Prioridad? prioridad, String? tipoId, String? q, Zona? zona});

/// Lo que E3 le regresa a E2: «Aplicar zona» trae el círculo y «Borrar zona», `zona: null`.
/// Si se regresa con la flecha, E3 no devuelve nada y E2 se queda como estaba.
typedef ResultadoZona = ({Zona? zona});

/// E3 Filtrar por zona (HU-18): el admin toca el mapa para mover el centro del círculo,
/// elige el radio y ve cuántas incidencias (con los demás filtros de E2) caen dentro.
class FiltroZonaViewModel extends ChangeNotifier with NotificadorSeguro {
  FiltroZonaViewModel({required this._adminRepository, FiltrosE2? filtros})
    : _filtros = filtros,
      centro = filtros?.zona?.centro ?? Zona.centroMunicipio,
      radioKm = filtros?.zona?.radioKm ?? Zona.radioInicialKm;

  final AdminRepository _adminRepository;
  final FiltrosE2? _filtros;

  /// Tamaño máximo de página que acepta el back.
  static const _tamano = 50;

  /// Tope de páginas para el conteo (500 incidencias): el mapa es de un municipio.
  static const _maxPaginas = 10;

  EstadoConsulta<List<IncidenciaResumen>> estado = const Cargando();
  Coordenada centro;
  double radioKm;

  /// Si E2 ya tenía una zona: entonces «Borrar zona» tiene sentido.
  bool get habiaZona => _filtros?.zona != null;

  Zona get zona => Zona(centro: centro, radioKm: radioKm);

  /// Todas las incidencias con los demás filtros de E2 (los puntos del mapa).
  List<IncidenciaResumen> get incidencias => switch (estado) {
    Listo(:final datos) => datos,
    _ => const [],
  };

  /// Las que caen dentro del círculo: el mismo cálculo que hace el back.
  List<IncidenciaResumen> get dentro {
    final z = zona;
    return incidencias.where((i) => z.contiene(i.latitud, i.longitud)).toList(growable: false);
  }

  /// «8 incidencias dentro de la zona» (design.md, E3).
  String get textoConteo {
    final n = dentro.length;
    return '$n ${n == 1 ? 'incidencia' : 'incidencias'} dentro de la zona';
  }

  /// Trae todas las páginas sin zona; el conteo se calcula aquí cada vez que se mueve el círculo,
  /// así no se le pregunta al back en cada toque.
  Future<void> cargar() async {
    estado = const Cargando();
    notifyListeners();

    final todas = <IncidenciaResumen>[];
    for (var pagina = 0; pagina < _maxPaginas; pagina++) {
      final res = await _adminRepository.incidencias(
        estado: _filtros?.estado,
        prioridad: _filtros?.prioridad,
        tipoId: _filtros?.tipoId,
        q: _filtros?.q,
        pagina: pagina,
        tamano: _tamano,
      );
      switch (res) {
        case Ok(:final value):
          todas.addAll(value.contenido);
          if (value.esUltima || value.contenido.isEmpty) {
            estado = Listo(List.unmodifiable(todas));
            notifyListeners();
            return;
          }
        case Error(error: final falla):
          estado = ConError(mensajePara(falla));
          notifyListeners();
          return;
      }
    }
    estado = Listo(List.unmodifiable(todas));
    notifyListeners();
  }

  /// Tocar el mapa mueve el centro del círculo.
  void moverCentro(Coordenada nuevo) {
    centro = nuevo;
    notifyListeners();
  }

  /// De 0.5 en 0.5, entre 0.5 y 10 km.
  void cambiarRadio(double km) {
    final ajustado = ((km * 2).round() / 2).clamp(Zona.radioMinKm, Zona.radioMaxKm);
    if (ajustado == radioKm) return;
    radioKm = ajustado;
    notifyListeners();
  }
}
