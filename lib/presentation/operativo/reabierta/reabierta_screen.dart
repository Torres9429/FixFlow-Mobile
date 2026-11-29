import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/result.dart';
import '../../core/estado_consulta.dart';
import '../../core/widgets/esqueleto_tarjetas.dart';
import '../../core/widgets/estado_vacio.dart';
import '../../incidencia/detalle_incidencia_viewmodel.dart';
import '../../incidencia/secciones/barra_acciones.dart';
import '../../incidencia/secciones/encabezado_detalle.dart';
import '../../incidencia/secciones/fotos_detalle.dart';
import '../../incidencia/secciones/solucion_detalle.dart';
import '../../incidencia/secciones/ubicacion_detalle.dart';
import '../../routing/rutas.dart';
import '../confirmar_inicio_atencion.dart';

/// D4 Reabierta: motivo (HU-23). El operativo ve por qué el ciudadano la reabrió, firmado por
/// «Ciudadano» con la fecha, y la solución anterior. «Iniciar atención» lleva a D2 en En proceso.
/// Usa el mismo ViewModel que D2 (`DetalleIncidenciaViewModel` con la vista del operativo).
class ReabiertaScreen extends StatelessWidget {
  const ReabiertaScreen({super.key});

  static const _separacion = SizedBox(height: 24);

  Future<void> _iniciarAtencion(BuildContext context, DetalleIncidenciaViewModel vm) {
    return confirmarInicioAtencion(context, () async {
      final res = await vm.iniciarAtencion();
      // Ya en proceso deja de ser «reabierta»: se sigue en D2, donde se registra la solución
      if (res is Ok && context.mounted) context.pushReplacement(Rutas.detalleOperativo(vm.id));
      return res;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Incidencia reabierta')),
      body: Consumer<DetalleIncidenciaViewModel>(
        builder: (context, vm, _) => switch (vm.estado) {
          Cargando() => const Padding(padding: EdgeInsets.all(20), child: EsqueletoTarjetas()),
          ConError(:final mensaje) => ListView(
            children: [EstadoVacio.error(mensaje: mensaje, onReintentar: vm.iniciar)],
          ),
          Listo(:final datos) => RefreshIndicator(
            onRefresh: vm.iniciar,
            child: ListView(
              key: const Key('reabierta_incidencia'),
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
              children: [
                EncabezadoDetalle(detalle: datos.detalle),
                if (datos.detalle.motivoReapertura case final motivo?) ...[
                  _separacion,
                  ReaperturaDetalle(
                    motivo: motivo,
                    veces: datos.detalle.numReaperturas,
                    firma: vm.ultimaReapertura?.realizadoPor ?? 'Ciudadano',
                    fecha: vm.ultimaReapertura?.fecha,
                  ),
                ],
                if (datos.detalle.descripcionSolucion case final solucion?) ...[
                  _separacion,
                  SolucionDetalle(
                    titulo: 'Solución anterior',
                    descripcion: solucion,
                    operativo: datos.detalle.operativoAsignado,
                    fecha: datos.detalle.fechaResolucion,
                  ),
                ],
                _separacion,
                FotosDetalle(
                  fotoReporte: datos.detalle.fotoReporteUrl,
                  fechaReporte: datos.detalle.resumen.fechaCreacion,
                  fotoSolucion: datos.detalle.fotoSolucionUrl,
                  fechaSolucion: datos.detalle.fechaResolucion,
                  sinSensor: datos.detalle.sinSensor,
                ),
                _separacion,
                UbicacionDetalle(
                  latitud: datos.detalle.resumen.latitud,
                  longitud: datos.detalle.resumen.longitud,
                  direccion: vm.direccion,
                ),
                if (vm.puedeIniciarAtencion) ...[
                  _separacion,
                  BarraAcciones(
                    primario: FilledButton(
                      key: const Key('reabierta_iniciar_atencion'),
                      onPressed: vm.iniciando ? null : () => _iniciarAtencion(context, vm),
                      child: vm.iniciando
                          ? const SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 2))
                          : const Text('Iniciar atención'),
                    ),
                  ),
                ],
              ],
            ),
          ),
        },
      ),
    );
  }
}
