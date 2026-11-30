import 'package:flutter/material.dart';

import '../../core/formato_fecha.dart';
import 'seccion.dart';

/// La solución que registró el operativo (C2 la muestra antes de confirmar).
class SolucionDetalle extends StatelessWidget {
  const SolucionDetalle({
    super.key,
    required this.descripcion,
    this.titulo = 'Solución',
    this.operativo,
    this.fecha,
  });

  final String descripcion;
  final String titulo;
  final String? operativo;
  final DateTime? fecha;

  @override
  Widget build(BuildContext context) {
    final meta = [?operativo, if (fecha != null) formatearFechaCorta(fecha!)].join(' · ');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TituloSeccion(titulo),
        BloqueSeccion(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(descripcion, style: estiloCuerpo(context)),
              if (meta.isNotEmpty) ...[const SizedBox(height: 6), Text(meta, style: estiloMeta(context))],
            ],
          ),
        ),
      ],
    );
  }
}

/// Por qué el ciudadano reabrió la incidencia (RN-14). En D4 va firmado con [firma] y [fecha].
class ReaperturaDetalle extends StatelessWidget {
  const ReaperturaDetalle({super.key, required this.motivo, required this.veces, this.firma, this.fecha});

  final String motivo;
  final int veces;

  /// Quién la reabrió; para el operativo, «Ciudadano» (RNF-04).
  final String? firma;
  final DateTime? fecha;

  @override
  Widget build(BuildContext context) {
    final meta = [?firma, if (fecha != null) formatearFechaCorta(fecha!)].join(' · ');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TituloSeccion('Motivo de la reapertura', dato: veces == 1 ? '1 reapertura' : '$veces reaperturas'),
        BloqueSeccion(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(motivo, key: const Key('reapertura_motivo'), style: estiloCuerpo(context)),
              if (meta.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(meta, key: const Key('reapertura_firma'), style: estiloMeta(context)),
              ],
            ],
          ),
        ),
      ],
    );
  }
}
