import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

import '../../../domain/entities/prioridad.dart';
import '../../core/theme/app_colors.dart';

/// Genera los íconos de marcadores para el mapa de asignadas (D5).
///
/// Usa `Canvas` para dibujar pines numerados con el color de la prioridad y el
/// indicador «Tú estás aquí», con respaldo síncrono mediante hue estándar.
class IconosMapa {
  final Map<String, BitmapDescriptor> _cache = {};
  BitmapDescriptor? _miPosicion;

  static Color colorPrioridad(Prioridad prioridad) => switch (prioridad) {
    Prioridad.alta => AppColors.prioridadAlta,
    Prioridad.media => AppColors.prioridadMedia,
    Prioridad.baja => AppColors.prioridadBaja,
  };

  static BitmapDescriptor respaldoPrioridad(Prioridad prioridad) => switch (prioridad) {
    Prioridad.alta => BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueRed),
    Prioridad.media => BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueOrange),
    Prioridad.baja => BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueAzure),
  };

  BitmapDescriptor? iconoCacheado({
    required Prioridad prioridad,
    required int numero,
    required bool seleccionado,
    String? distancia,
  }) => _cache[_clave(prioridad, numero, seleccionado, distancia)];

  BitmapDescriptor? get miPosicionCacheado => _miPosicion;

  Future<BitmapDescriptor> obtenerPin({
    required Prioridad prioridad,
    required int numero,
    required bool seleccionado,
    String? distancia,
  }) async {
    final clave = _clave(prioridad, numero, seleccionado, distancia);
    final existente = _cache[clave];
    if (existente != null) return existente;

    final icono = await _dibujarPin(
      color: colorPrioridad(prioridad),
      numero: numero,
      seleccionado: seleccionado,
      distancia: distancia,
    );
    _cache[clave] = icono;
    return icono;
  }

  Future<BitmapDescriptor> obtenerMiPosicion() async {
    final existente = _miPosicion;
    if (existente != null) return existente;
    final icono = await _dibujarMiPosicion();
    _miPosicion = icono;
    return icono;
  }

  static String _clave(Prioridad p, int numero, bool seleccionado, String? distancia) =>
      '${p.name}_${numero}_${seleccionado}_${distancia ?? ''}';

  Future<BitmapDescriptor> _dibujarPin({
    required Color color,
    required int numero,
    required bool seleccionado,
    String? distancia,
  }) async {
    const escala = 2.5;
    final etiqueta = seleccionado && distancia != null ? '$numero · $distancia' : '$numero';
    final painterEtiqueta = TextPainter(
      text: TextSpan(
        text: etiqueta,
        style: TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w700,
          color: seleccionado ? Colors.white : AppColors.textPrimary,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();

    final anchoPill = (painterEtiqueta.width + 16).clamp(26.0, 150.0);
    const altoPill = 22.0;
    const separacionPill = 4.0;
    final radioPin = seleccionado ? 17.0 : 15.0;
    const altoPunta = 7.0;
    const padding = 4.0;

    final anchoLogico = (anchoPill > radioPin * 2 ? anchoPill : radioPin * 2) + padding * 2;
    final altoLogico = altoPill + separacionPill + radioPin * 2 + altoPunta + padding * 2;

    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    canvas.scale(escala, escala);

    final centroX = anchoLogico / 2;

    // Píldora superior con el número (y distancia cuando está seleccionado)
    final rectPill = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset(centroX, padding + altoPill / 2), width: anchoPill, height: altoPill),
      const Radius.circular(999),
    );
    canvas.drawRRect(
      rectPill,
      Paint()..color = seleccionado ? AppColors.primary : AppColors.surface,
    );
    if (!seleccionado) {
      canvas.drawRRect(
        rectPill,
        Paint()
          ..color = AppColors.borderSubtle
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2,
      );
    }
    painterEtiqueta.paint(
      canvas,
      Offset(centroX - painterEtiqueta.width / 2, padding + (altoPill - painterEtiqueta.height) / 2),
    );

    // Punta inferior del pin
    final centroPinY = padding + altoPill + separacionPill + radioPin;
    final punta = Path()
      ..moveTo(centroX - 5.5, centroPinY + radioPin - 3)
      ..lineTo(centroX, centroPinY + radioPin + altoPunta)
      ..lineTo(centroX + 5.5, centroPinY + radioPin - 3)
      ..close();
    canvas.drawPath(punta, Paint()..color = color);

    // Círculo principal del pin con borde blanco
    final centroPin = Offset(centroX, centroPinY);
    canvas.drawCircle(centroPin, radioPin, Paint()..color = color);
    canvas.drawCircle(
      centroPin,
      radioPin,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = seleccionado ? 2.5 : 2.0,
    );

    // Número dentro del círculo
    final painterNum = TextPainter(
      text: TextSpan(
        text: '$numero',
        style: TextStyle(
          fontSize: seleccionado ? 14 : 13,
          fontWeight: FontWeight.w800,
          color: Colors.white,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    painterNum.paint(
      canvas,
      Offset(centroX - painterNum.width / 2, centroPinY - painterNum.height / 2),
    );

    final imagen = await recorder.endRecording().toImage(
      (anchoLogico * escala).ceil(),
      (altoLogico * escala).ceil(),
    );
    final datos = await imagen.toByteData(format: ui.ImageByteFormat.png);
    return BitmapDescriptor.bytes(datos!.buffer.asUint8List(), width: anchoLogico);
  }

  Future<BitmapDescriptor> _dibujarMiPosicion() async {
    const escala = 2.5;
    final painter = TextPainter(
      text: const TextSpan(
        text: 'Tú estás aquí',
        style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Colors.white),
      ),
      textDirection: TextDirection.ltr,
    )..layout();

    final anchoPill = painter.width + 18;
    const altoPill = 22.0;
    const radioPunto = 10.0;
    const padding = 6.0;
    final anchoLogico = (anchoPill > radioPunto * 2 ? anchoPill : radioPunto * 2) + padding * 2;
    final altoLogico = radioPunto * 2 + 6 + altoPill + padding * 2;

    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    canvas.scale(escala, escala);

    final centroX = anchoLogico / 2;
    final centroPuntoY = padding + radioPunto;

    canvas.drawCircle(Offset(centroX, centroPuntoY), radioPunto + 3, Paint()..color = AppColors.primary.withValues(alpha: 0.2));
    canvas.drawCircle(Offset(centroX, centroPuntoY), radioPunto, Paint()..color = Colors.white);
    canvas.drawCircle(Offset(centroX, centroPuntoY), radioPunto - 2.5, Paint()..color = AppColors.primary);

    final pillY = padding + radioPunto * 2 + 6;
    final rectPill = RRect.fromRectAndRadius(
      Rect.fromLTWH(centroX - anchoPill / 2, pillY, anchoPill, altoPill),
      const Radius.circular(999),
    );
    canvas.drawRRect(rectPill, Paint()..color = AppColors.primary);
    painter.paint(canvas, Offset(centroX - painter.width / 2, pillY + (altoPill - painter.height) / 2));

    final imagen = await recorder.endRecording().toImage(
      (anchoLogico * escala).ceil(),
      (altoLogico * escala).ceil(),
    );
    final datos = await imagen.toByteData(format: ui.ImageByteFormat.png);
    return BitmapDescriptor.bytes(datos!.buffer.asUint8List(), width: anchoLogico);
  }
}
