import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:provider/provider.dart';

import '../../../domain/entities/coordenada.dart';
import '../../../domain/entities/estado_incidencia.dart';
import '../../../domain/entities/incidencia_resumen.dart';
import '../../../domain/entities/prioridad.dart';
import '../../core/estado_consulta.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/barra_principal.dart';
import '../../core/widgets/estado_chip.dart';
import '../../core/widgets/estado_vacio.dart';
import '../../core/widgets/prioridad_simbolo.dart';
import '../../routing/rutas.dart';
import '../confirmar_inicio_atencion.dart';
import 'iconos_mapa.dart';
import 'mapa_asignadas_viewmodel.dart';

/// D5 Mapa de asignadas (HU-14): muestra incidencias asignadas con el color de
/// su prioridad, distancia desde el operativo y ficha rápida al tocar un punto.
class MapaAsignadasScreen extends StatefulWidget {
  const MapaAsignadasScreen({super.key});

  @override
  State<MapaAsignadasScreen> createState() => _MapaAsignadasScreenState();
}

class _MapaAsignadasScreenState extends State<MapaAsignadasScreen> {
  static const _centroRespaldo = LatLng(18.9220, -99.2340);

  final _iconos = IconosMapa();
  GoogleMapController? _controller;
  bool _mapaListo = false;
  bool _camaraAjustada = false;

  @override
  void dispose() {
    _controller = null;
    super.dispose();
  }

  Future<void> _prepararIconos(MapaAsignadasViewModel vm) async {
    if (!_mapaListo) return;
    var huboNuevos = false;
    final seleccion = vm.seleccionada?.id;

    for (final (indice, item) in vm.incidencias.indexed) {
      final numero = indice + 1;
      final esSeleccionado = item.id == seleccion;
      final distancia = esSeleccionado ? vm.distanciaCorta(item) : null;
      if (_iconos.iconoCacheado(
            prioridad: item.prioridad,
            numero: numero,
            seleccionado: esSeleccionado,
            distancia: distancia,
          ) ==
          null) {
        await _iconos.obtenerPin(
          prioridad: item.prioridad,
          numero: numero,
          seleccionado: esSeleccionado,
          distancia: distancia,
        );
        huboNuevos = true;
      }
    }

    if (vm.posicion != null && _iconos.miPosicionCacheado == null) {
      await _iconos.obtenerMiPosicion();
      huboNuevos = true;
    }

    if (huboNuevos && mounted) {
      setState(() {});
    }
  }

  CameraPosition _camaraInicial(MapaAsignadasViewModel vm) {
    final pos = vm.posicion;
    if (pos != null) {
      return CameraPosition(target: LatLng(pos.latitud, pos.longitud), zoom: 13.5);
    }
    final items = vm.incidencias;
    if (items.isNotEmpty) {
      return CameraPosition(target: LatLng(items.first.latitud, items.first.longitud), zoom: 13.5);
    }
    return const CameraPosition(target: _centroRespaldo, zoom: 13.5);
  }

  Future<void> _ajustarCamara(MapaAsignadasViewModel vm) async {
    final controller = _controller;
    if (controller == null) return;
    final puntos = <LatLng>[
      for (final item in vm.incidencias) LatLng(item.latitud, item.longitud),
      if (vm.posicion case final p?) LatLng(p.latitud, p.longitud),
    ];
    if (puntos.isEmpty) return;
    if (puntos.length == 1) {
      await controller.animateCamera(CameraUpdate.newLatLngZoom(puntos.first, 15));
      return;
    }

    var minLat = puntos.first.latitude;
    var maxLat = puntos.first.latitude;
    var minLng = puntos.first.longitude;
    var maxLng = puntos.first.longitude;
    for (final p in puntos.skip(1)) {
      minLat = math.min(minLat, p.latitude);
      maxLat = math.max(maxLat, p.latitude);
      minLng = math.min(minLng, p.longitude);
      maxLng = math.max(maxLng, p.longitude);
    }

    // Evita bounds degenerados si todos los puntos coinciden exactamente
    if ((maxLat - minLat).abs() < 0.0005 && (maxLng - minLng).abs() < 0.0005) {
      await controller.animateCamera(CameraUpdate.newLatLngZoom(puntos.first, 15));
      return;
    }

    final bounds = LatLngBounds(
      southwest: LatLng(minLat, minLng),
      northeast: LatLng(maxLat, maxLng),
    );
    await controller.animateCamera(CameraUpdate.newLatLngBounds(bounds, 72));
  }

  Future<void> _centrar(MapaAsignadasViewModel vm) async {
    final controller = _controller;
    if (controller == null) return;
    final pos = vm.posicion;
    if (pos != null) {
      await controller.animateCamera(
        CameraUpdate.newLatLngZoom(LatLng(pos.latitud, pos.longitud), 14.5),
      );
      return;
    }
    await _ajustarCamara(vm);
  }

  Set<Marker> _marcadores(MapaAsignadasViewModel vm) {
    final markers = <Marker>{};
    final seleccion = vm.seleccionada?.id;

    for (final (indice, item) in vm.incidencias.indexed) {
      final numero = indice + 1;
      final esSeleccionado = item.id == seleccion;
      final distancia = esSeleccionado ? vm.distanciaCorta(item) : null;
      final icono =
          _iconos.iconoCacheado(
            prioridad: item.prioridad,
            numero: numero,
            seleccionado: esSeleccionado,
            distancia: distancia,
          ) ??
          IconosMapa.respaldoPrioridad(item.prioridad);

      markers.add(
        Marker(
          markerId: MarkerId('incidencia_${item.id}'),
          position: LatLng(item.latitud, item.longitud),
          icon: icono,
          anchor: _mapaListo ? const Offset(0.5, 0.93) : const Offset(0.5, 1.0),
          zIndexInt: esSeleccionado ? 2 : 1,
          onTap: () => vm.seleccionar(item.id),
        ),
      );
    }

    if (vm.posicion case final Coordenada pos) {
      markers.add(
        Marker(
          markerId: const MarkerId('mi_posicion'),
          position: LatLng(pos.latitud, pos.longitud),
          icon: _iconos.miPosicionCacheado ?? BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueBlue),
          anchor: _mapaListo ? const Offset(0.5, 0.27) : const Offset(0.5, 1.0),
          zIndexInt: 3,
          infoWindow: const InfoWindow(title: 'Tú estás aquí'),
        ),
      );
    }

    return markers;
  }

  Set<Circle> _circulos(MapaAsignadasViewModel vm) {
    final pos = vm.posicion;
    if (pos == null) return const {};
    return {
      Circle(
        circleId: const CircleId('mi_posicion_halo'),
        center: LatLng(pos.latitud, pos.longitud),
        radius: 60,
        fillColor: AppColors.primary.withValues(alpha: 0.14),
        strokeWidth: 0,
      ),
    };
  }

  Set<Polyline> _rutas(MapaAsignadasViewModel vm) {
    final pos = vm.posicion;
    final item = vm.seleccionada;
    if (pos == null || item == null) return const {};
    return {
      Polyline(
        polylineId: const PolylineId('ruta_seleccionada'),
        points: [
          LatLng(pos.latitud, pos.longitud),
          LatLng(item.latitud, item.longitud),
        ],
        color: AppColors.primary,
        width: 4,
        patterns: [PatternItem.dash(18), PatternItem.gap(12)],
        geodesic: true,
      ),
    };
  }

  Future<void> _abrirDetalle(BuildContext context, MapaAsignadasViewModel vm, int id) async {
    await context.push(Rutas.detalleOperativo(id));
    if (!context.mounted) return;
    await vm.cargar();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: BarraPrincipal(
        accion: BotonCircular(
          key: const Key('abrir_perfil'),
          icono: Icons.person_outline,
          etiqueta: 'Perfil',
          onPressed: () => context.push(Rutas.perfil),
        ),
      ),
      body: Consumer<MapaAsignadasViewModel>(
        builder: (context, vm, _) {
          if (_mapaListo && vm.estado is Listo) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (!mounted) return;
              unawaited(_prepararIconos(vm));
              if (!_camaraAjustada && vm.incidencias.isNotEmpty) {
                _camaraAjustada = true;
                unawaited(_ajustarCamara(vm));
              }
            });
          }

          return switch (vm.estado) {
            Cargando() => const Center(child: CircularProgressIndicator()),
            ConError(:final mensaje) => EstadoVacio.error(mensaje: mensaje, onReintentar: vm.cargar),
            Listo() when vm.totalTodas == 0 => const EstadoVacio(
              icono: Icons.inbox_outlined,
              titulo: 'No tienes incidencias asignadas',
              mensaje: 'Cuando el administrador te asigne una, aparecerá aquí.',
            ),
            Listo() => Stack(
              children: [
                GoogleMap(
                  key: const Key('mapa_asignadas_google'),
                  initialCameraPosition: _camaraInicial(vm),
                  markers: _marcadores(vm),
                  circles: _circulos(vm),
                  polylines: _rutas(vm),
                  compassEnabled: false,
                  mapToolbarEnabled: false,
                  myLocationButtonEnabled: false,
                  myLocationEnabled: false,
                  zoomControlsEnabled: false,
                  onTap: (_) => vm.limpiarSeleccion(),
                  onMapCreated: (controller) {
                    _controller = controller;
                    _mapaListo = true;
                    unawaited(_prepararIconos(vm));
                    if (vm.incidencias.isNotEmpty) {
                      _camaraAjustada = true;
                      unawaited(_ajustarCamara(vm));
                    }
                  },
                ),
                Positioned(
                  top: 12,
                  left: 0,
                  right: 0,
                  child: _BarraFiltrosMapa(vm: vm),
                ),
                if (vm.incidencias.isEmpty)
                  const Positioned(
                    top: 60,
                    left: 16,
                    child: _AvisoSinCoincidencias(),
                  ),
                Positioned(
                  top: 64,
                  right: 16,
                  child: _ControlesMapa(
                    onCentrar: () => _centrar(vm),
                    onAcercar: () => _controller?.animateCamera(CameraUpdate.zoomIn()),
                    onAlejar: () => _controller?.animateCamera(CameraUpdate.zoomOut()),
                  ),
                ),
                if (vm.seleccionada case final item?)
                  Positioned(
                    left: 16,
                    right: 16,
                    bottom: 16,
                    child: _FichaIncidenciaMapa(
                      incidencia: item,
                      direccion: vm.direccionSeleccionada,
                      distancia: vm.distancia(item),
                      iniciando: vm.iniciandoId == item.id,
                      onVerDetalle: () => _abrirDetalle(context, vm, item.id),
                      onIniciarAtencion: () => confirmarInicioAtencion(
                        context,
                        () => vm.iniciarAtencion(item.id),
                      ),
                    ),
                  ),
              ],
            ),
          };
        },
      ),
    );
  }
}

class _BarraFiltrosMapa extends StatelessWidget {
  const _BarraFiltrosMapa({required this.vm});

  final MapaAsignadasViewModel vm;

  @override
  Widget build(BuildContext context) {
    final opciones = [
      (FiltroMapaOperativo.todas, 'Todas (${vm.totalTodas})', const Key('mapa_filtro_todas')),
      (FiltroMapaOperativo.alta, 'Alta (${vm.totalAlta})', const Key('mapa_filtro_alta')),
      (FiltroMapaOperativo.enProceso, 'En proceso (${vm.totalEnProceso})', const Key('mapa_filtro_en_proceso')),
    ];
    final estilo = Theme.of(context).textTheme.labelMedium?.copyWith(fontSize: 12, fontWeight: FontWeight.w600);

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          for (final (i, (valor, texto, key)) in opciones.indexed) ...[
            if (i > 0) const SizedBox(width: 8),
            Material(
              key: key,
              color: valor == vm.filtro ? AppColors.primary : AppColors.surface,
              borderRadius: BorderRadius.circular(999),
              elevation: 2,
              shadowColor: AppColors.textPrimary.withValues(alpha: 0.12),
              child: InkWell(
                borderRadius: BorderRadius.circular(999),
                onTap: () => vm.cambiarFiltro(valor),
                child: Container(
                  height: 36,
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  alignment: Alignment.center,
                  child: Text(
                    texto,
                    style: estilo?.copyWith(
                      color: valor == vm.filtro ? Colors.white : AppColors.textSecondary,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _ControlesMapa extends StatelessWidget {
  const _ControlesMapa({
    required this.onCentrar,
    required this.onAcercar,
    required this.onAlejar,
  });

  final VoidCallback onCentrar;
  final VoidCallback onAcercar;
  final VoidCallback onAlejar;

  @override
  Widget build(BuildContext context) {
    Widget boton({
      required Key key,
      required IconData icono,
      required String tooltip,
      required VoidCallback onPressed,
    }) => Tooltip(
      message: tooltip,
      child: InkWell(
        key: key,
        onTap: onPressed,
        child: SizedBox.square(
          dimension: 44,
          child: Icon(icono, size: 20, color: AppColors.textPrimary),
        ),
      ),
    );

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Material(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(12),
          elevation: 2,
          shadowColor: AppColors.textPrimary.withValues(alpha: 0.12),
          clipBehavior: Clip.antiAlias,
          child: boton(
            key: const Key('mapa_centrar'),
            icono: Icons.my_location,
            tooltip: 'Centrar en mi ubicación',
            onPressed: onCentrar,
          ),
        ),
        const SizedBox(height: 8),
        Material(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(12),
          elevation: 2,
          shadowColor: AppColors.textPrimary.withValues(alpha: 0.12),
          clipBehavior: Clip.antiAlias,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              boton(
                key: const Key('mapa_zoom_in'),
                icono: Icons.add,
                tooltip: 'Acercar mapa',
                onPressed: onAcercar,
              ),
              const SizedBox(
                width: 28,
                height: 1,
                child: ColoredBox(color: AppColors.borderSubtle),
              ),
              boton(
                key: const Key('mapa_zoom_out'),
                icono: Icons.remove,
                tooltip: 'Alejar mapa',
                onPressed: onAlejar,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _AvisoSinCoincidencias extends StatelessWidget {
  const _AvisoSinCoincidencias();

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(999),
        boxShadow: AppTheme.sombra,
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        child: Text(
          'Sin incidencias en este filtro',
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
            color: AppColors.textSecondary,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}

/// Ficha flotante inferior con tipo, folio, prioridad, distancia y acciones (D5).
class _FichaIncidenciaMapa extends StatelessWidget {
  const _FichaIncidenciaMapa({
    required this.incidencia,
    required this.direccion,
    required this.distancia,
    required this.iniciando,
    required this.onVerDetalle,
    required this.onIniciarAtencion,
  });

  final IncidenciaResumen incidencia;
  final String? direccion;
  final String? distancia;
  final bool iniciando;
  final VoidCallback onVerDetalle;
  final VoidCallback onIniciarAtencion;

  @override
  Widget build(BuildContext context) {
    final texto = Theme.of(context).textTheme;
    final puedeIniciar =
        incidencia.estado == EstadoIncidencia.asignada || incidencia.estado == EstadoIncidencia.reabierta;
    final (etiquetaPrioridad, colorPrioridad) = switch (incidencia.prioridad) {
      Prioridad.alta => ('Prioridad alta', AppColors.prioridadAlta),
      Prioridad.media => ('Prioridad media', AppColors.prioridadMedia),
      Prioridad.baja => ('Prioridad baja', AppColors.prioridadBaja),
    };
    final meta = direccion != null ? '${incidencia.folio} · $direccion' : incidencia.folio;

    return Container(
      key: const Key('mapa_ficha_incidencia'),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppTheme.radius),
        boxShadow: AppTheme.sombra,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              EstadoChip(estado: incidencia.estado),
              const SizedBox(width: 8),
              PrioridadSimbolo(prioridad: incidencia.prioridad),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  etiquetaPrioridad,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: texto.labelMedium?.copyWith(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: colorPrioridad,
                  ),
                ),
              ),
              if (distancia != null) ...[
                const SizedBox(width: 8),
                const Icon(Icons.near_me_outlined, size: 15, color: AppColors.textMuted),
                const SizedBox(width: 4),
                Text(
                  distancia!,
                  key: const Key('mapa_ficha_distancia'),
                  style: texto.bodySmall?.copyWith(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textSecondary,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 10),
          Text(
            incidencia.tipo,
            key: const Key('mapa_ficha_tipo'),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: texto.titleMedium?.copyWith(fontSize: 16, height: 22 / 16, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 4),
          Text(
            meta,
            key: const Key('mapa_ficha_meta'),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: texto.bodySmall?.copyWith(
              fontSize: 13,
              height: 18 / 13,
              fontWeight: FontWeight.w500,
              color: AppColors.textMuted,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(height: 14),
          if (puedeIniciar)
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    key: const Key('mapa_ver_detalle'),
                    style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(46)),
                    onPressed: iniciando ? null : onVerDetalle,
                    child: const Text('Ver detalle'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton(
                    key: const Key('mapa_iniciar_atencion'),
                    style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(46)),
                    onPressed: iniciando ? null : onIniciarAtencion,
                    child: iniciando
                        ? const SizedBox.square(
                            dimension: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Text('Iniciar atención'),
                  ),
                ),
              ],
            )
          else
            FilledButton(
              key: const Key('mapa_ver_detalle'),
              style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(46)),
              onPressed: onVerDetalle,
              child: const Text('Ver detalle'),
            ),
        ],
      ),
    );
  }
}
