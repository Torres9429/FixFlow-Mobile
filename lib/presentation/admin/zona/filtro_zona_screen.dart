import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:provider/provider.dart';

import '../../../domain/entities/coordenada.dart';
import '../../../domain/entities/zona.dart';
import '../../core/estado_consulta.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/estado_vacio.dart';
import '../../core/widgets/mapa_incidencias.dart';
import 'filtro_zona_viewmodel.dart';

/// E3 Filtrar por zona (HU-18): mapa con un círculo que se mueve tocando el mapa,
/// radio de 0.5 a 10 km y «N incidencias dentro de la zona».
class FiltroZonaScreen extends StatelessWidget {
  const FiltroZonaScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Filtrar por zona')),
      body: Consumer<FiltroZonaViewModel>(
        builder: (context, vm, _) => switch (vm.estado) {
          ConError(:final mensaje) => EstadoVacio.error(mensaje: mensaje, onReintentar: vm.cargar),
          _ => Column(
            children: [
              Expanded(
                child: Stack(
                  children: [
                    MapaIncidencias(
                      key: const Key('mapa_zona'),
                      incidencias: vm.incidencias,
                      circulos: {_circulo(vm.zona)},
                      onTocarMapa: (punto) => vm.moverCentro(Coordenada(punto.latitude, punto.longitude)),
                    ),
                    const Positioned(top: 12, left: 16, right: 16, child: _Indicacion()),
                  ],
                ),
              ),
              _Panel(vm: vm),
            ],
          ),
        },
      ),
    );
  }

  Circle _circulo(Zona zona) => Circle(
    circleId: const CircleId('zona'),
    center: LatLng(zona.centro.latitud, zona.centro.longitud),
    radius: zona.radioKm * 1000,
    fillColor: AppColors.primary.withValues(alpha: 0.12),
    strokeColor: AppColors.primary,
    strokeWidth: 2,
  );
}

class _Indicacion extends StatelessWidget {
  const _Indicacion();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(999),
          boxShadow: AppTheme.sombra,
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.touch_app_outlined, size: 16, color: AppColors.textSecondary),
              const SizedBox(width: 6),
              Text(
                'Toca el mapa para mover el centro',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: AppColors.textSecondary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Radio, conteo y acciones, abajo del mapa.
class _Panel extends StatelessWidget {
  const _Panel({required this.vm});

  final FiltroZonaViewModel vm;

  @override
  Widget build(BuildContext context) {
    final texto = Theme.of(context).textTheme;
    final cargando = vm.estado is Cargando;

    return Container(
      decoration: const BoxDecoration(color: AppColors.surface, boxShadow: AppTheme.sombraBarraInferior),
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Text('Radio', style: texto.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
                const Spacer(),
                Text(
                  vm.zona.etiqueta,
                  key: const Key('zona_radio'),
                  style: texto.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: AppColors.primary,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
            Slider(
              key: const Key('zona_slider'),
              value: vm.radioKm,
              min: Zona.radioMinKm,
              max: Zona.radioMaxKm,
              // Pasos de 0.5 km
              divisions: ((Zona.radioMaxKm - Zona.radioMinKm) * 2).round(),
              label: vm.zona.etiqueta,
              onChanged: vm.cambiarRadio,
            ),
            Row(
              children: [
                const Icon(Icons.place_outlined, size: 18, color: AppColors.textSecondary),
                const SizedBox(width: 6),
                Text(
                  cargando ? 'Contando incidencias…' : vm.textoConteo,
                  key: const Key('zona_conteo'),
                  style: texto.bodyMedium?.copyWith(color: AppColors.textSecondary, fontWeight: FontWeight.w600),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                if (vm.habiaZona) ...[
                  Expanded(
                    child: OutlinedButton(
                      key: const Key('zona_borrar'),
                      style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(52)),
                      onPressed: () => context.pop<ResultadoZona>((zona: null)),
                      child: const Text('Borrar zona'),
                    ),
                  ),
                  const SizedBox(width: 12),
                ],
                Expanded(
                  child: FilledButton(
                    key: const Key('zona_aplicar'),
                    style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
                    onPressed: cargando ? null : () => context.pop<ResultadoZona>((zona: vm.zona)),
                    child: const Text('Aplicar zona'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
