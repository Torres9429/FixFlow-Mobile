import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../domain/entities/estado_incidencia.dart';
import '../../../domain/entities/incidencia_resumen.dart';
import '../../../domain/entities/prioridad.dart';
import '../../avisos/campana_avisos.dart';
import '../../core/estado_consulta.dart';
import '../../core/formato_fecha.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/barra_principal.dart';
import '../../core/widgets/chips_filtro.dart';
import '../../core/widgets/esqueleto_tarjetas.dart';
import '../../core/widgets/estado_vacio.dart';
import '../../core/widgets/incidencia_card.dart';
import '../../core/widgets/lista_incidencias.dart';
import '../../routing/rutas.dart';
import '../zona/filtro_zona_viewmodel.dart';
import 'incidencias_admin_viewmodel.dart';
import '../../../domain/entities/rol.dart';

/// E2 Incidencias del municipio (HU-17).
class IncidenciasAdminScreen extends StatelessWidget {
  const IncidenciasAdminScreen({super.key});

  /// RN-14: todos los estados menos Rechazada (fuera de alcance). Cada chip se pide al back.
  static const _filtros = <(EstadoIncidencia?, String)>[
    (null, 'Todas'),
    (EstadoIncidencia.pendiente, 'Pendientes'),
    (EstadoIncidencia.asignada, 'Asignadas'),
    (EstadoIncidencia.enProceso, 'En proceso'),
    (EstadoIncidencia.resuelta, 'Resueltas'),
    (EstadoIncidencia.reabierta, 'Reabiertas'),
    (EstadoIncidencia.cerrada, 'Cerradas'),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: BarraPrincipal(
        accion: const CampanaAvisos(rol: Rol.admin),
      ),
      body: Consumer<IncidenciasAdminViewModel>(
        builder: (context, vm, _) => ListaIncidencias(
          onRecargar: vm.cargar,
          onFinal: vm.cargarMas,
          encabezado: [_Encabezado(vm: vm, filtros: _filtros)],
          contenido: _contenido(context, vm),
        ),
      ),
    );
  }

  List<Widget> _contenido(BuildContext context, IncidenciasAdminViewModel vm) => switch (vm.estado) {
    Cargando() => const [Padding(padding: EdgeInsets.symmetric(horizontal: 20), child: EsqueletoTarjetas())],
    ConError(:final mensaje) => [EstadoVacio.error(mensaje: mensaje, onReintentar: vm.cargar)],
    Listo() when vm.incidencias.isEmpty => const [
      EstadoVacio(
        icono: Icons.inbox_outlined,
        titulo: 'Sin incidencias',
        mensaje: 'No hay incidencias que coincidan con la búsqueda o los filtros elegidos.',
      ),
    ],
    Listo() => _lista(context, vm),
  };

  List<Widget> _lista(BuildContext context, IncidenciasAdminViewModel vm) => [
    ...conSeparacion(
      vm.incidencias.map(
        (i) => IncidenciaCard(
          incidencia: i,
          meta: '${i.folio} · ${formatearFechaCorta(i.ultimaActualizacion)}',
          onTap: () => _abrir(context, vm, i),
        ),
      ),
    ),
    if (vm.cargandoMas)
      const Padding(
        padding: EdgeInsets.all(16),
        child: Center(child: CircularProgressIndicator()),
      ),
    if (vm.esUltima) const _Pie(),
  ];

  /// Pendiente → directo a asignar (E5); el resto → ficha (E4).
  /// Al volver se recarga solo la lista: el catálogo de tipos no cambia al asignar.
  Future<void> _abrir(BuildContext context, IncidenciasAdminViewModel vm, IncidenciaResumen i) async {
    if (i.estado == EstadoIncidencia.pendiente) {
      await context.push(Rutas.asignarAdmin(i.id));
    } else {
      await context.push(Rutas.detalleAdmin(i.id));
    }
    if (!context.mounted) return;
    await vm.cargar();
  }
}

class _Encabezado extends StatelessWidget {
  const _Encabezado({required this.vm, required this.filtros});

  final IncidenciasAdminViewModel vm;
  final List<(EstadoIncidencia?, String)> filtros;

  @override
  Widget build(BuildContext context) {
    final texto = Theme.of(context).textTheme;
    final conDatos = vm.estado is Listo;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Incidencias del municipio',
                style: texto.headlineSmall?.copyWith(fontSize: 24, height: 30 / 24, fontWeight: FontWeight.w800),
              ),
              if (conDatos) ...[
                const SizedBox(height: 4),
                // El total solo se sabe con la última página cargada; antes se muestra sin número.
                Text(
                  vm.esUltima
                      ? '${vm.incidencias.length} incidencias registradas en la demarcación'
                      : 'Incidencias registradas en la demarcación',
                  style: texto.bodyMedium?.copyWith(color: AppColors.textSecondary),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 16),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: TextField(
            key: const Key('incidencias_busqueda'),
            onChanged: vm.buscar,
            decoration: const InputDecoration(
              hintText: 'Buscar por folio o tipo',
              prefixIcon: Icon(Icons.search),
            ),
          ),
        ),
        const SizedBox(height: 16),
        ChipsFiltro<EstadoIncidencia?>(
          opciones: filtros,
          seleccionada: vm.filtro,
          onSeleccionar: vm.cambiarFiltro,
        ),
        const SizedBox(height: 12),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Row(
            children: [
              _Desplegable<Prioridad?>(
                id: 'prioridad',
                etiqueta: 'Prioridad',
                valor: vm.prioridad,
                opciones: const [
                  (null, 'Todas'),
                  (Prioridad.alta, 'Alta'),
                  (Prioridad.media, 'Media'),
                  (Prioridad.baja, 'Baja'),
                ],
                onCambio: vm.cambiarPrioridad,
              ),
              const SizedBox(width: 8),
              _Desplegable<String>(
                id: 'tipo',
                etiqueta: 'Tipo',
                valor: vm.tipoId,
                opciones: [
                  ('', 'Todos'),
                  for (final tipo in vm.tipos) (tipo.id, tipo.nombre),
                ],
                onCambio: vm.cambiarTipo,
              ),
              const SizedBox(width: 8),
              _BotonZona(vm: vm),
            ],
          ),
        ),
      ],
    );
  }
}

/// «Zona: Todas» o «Zona: 5 km». Abre E3 con los filtros actuales y aplica lo que regrese (HU-18).
class _BotonZona extends StatelessWidget {
  const _BotonZona({required this.vm});

  final IncidenciasAdminViewModel vm;

  Future<void> _abrirE3(BuildContext context) async {
    final FiltrosE2 filtros = (
      estado: vm.filtro,
      prioridad: vm.prioridad,
      tipoId: vm.tipoId.isEmpty ? null : vm.tipoId,
      q: vm.busqueda.trim().isEmpty ? null : vm.busqueda.trim(),
      zona: vm.zona,
    );
    final resultado = await context.push<ResultadoZona>(Rutas.zonaAdmin, extra: filtros);
    // Con la flecha de regresar no llega nada y la zona se queda como estaba
    if (resultado != null) await vm.cambiarZona(resultado.zona);
  }

  @override
  Widget build(BuildContext context) {
    final zona = vm.zona;
    final estilo = Theme.of(context).textTheme.bodyMedium?.copyWith(
      fontSize: 12,
      height: 16 / 12,
      fontWeight: FontWeight.w600,
      color: zona == null ? AppColors.textSecondary : AppColors.primary,
    );

    return Expanded(
      child: Material(
        color: AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTheme.radius),
          side: BorderSide(color: zona == null ? AppColors.border : AppColors.primary, width: 1.5),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          key: const Key('filtro_zona'),
          onTap: () => _abrirE3(context),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'Zona: ${zona?.etiqueta ?? 'Todas'}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: estilo,
                  ),
                ),
                const Icon(Icons.map_outlined, size: 16, color: AppColors.textSecondary),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Desplegable<T> extends StatelessWidget {
  const _Desplegable({
    required this.id,
    required this.etiqueta,
    required this.valor,
    required this.opciones,
    required this.onCambio,
  });

  final String id;
  final String etiqueta;
  final T valor;
  final List<(T, String)> opciones;
  final ValueChanged<T> onCambio;

  @override
  Widget build(BuildContext context) {
    final radio = BorderRadius.circular(AppTheme.radius);
    final estilo = Theme.of(context).textTheme.bodyMedium?.copyWith(
      fontSize: 12,
      height: 16 / 12,
      fontWeight: FontWeight.w600,
      color: AppColors.textSecondary,
    );

    return Expanded(
      child: Container(
        key: Key('filtro_$id'),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: radio,
          border: Border.all(color: AppColors.border, width: 1.5),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 10),
        child: DropdownButton<T>(
          value: valor,
          isExpanded: true,
          isDense: true,
          underline: const SizedBox.shrink(),
          style: estilo,
          items: [
            for (final (clave, texto) in opciones)
              DropdownMenuItem(
                value: clave,
                child: Text(texto, maxLines: 1, overflow: TextOverflow.ellipsis),
              ),
          ],
          selectedItemBuilder: (context) => [
            for (final (_, texto) in opciones)
              Text(
                '$etiqueta: $texto',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: estilo,
              ),
          ],
          // El menú solo devuelve null al elegir la opción con valor null («Todas»).
          onChanged: (v) => onCambio(v as T),
        ),
      ),
    );
  }
}

/// «Todas las incidencias del cuadrante sincronizadas», al final de la última página.
class _Pie extends StatelessWidget {
  const _Pie();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.sync, size: 16, color: AppColors.textMuted),
          const SizedBox(width: 8),
          Text(
            'Todas las incidencias del cuadrante sincronizadas',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              fontSize: 13,
              height: 18 / 13,
              fontWeight: FontWeight.w500,
              color: AppColors.textMuted,
            ),
          ),
        ],
      ),
    );
  }
}
