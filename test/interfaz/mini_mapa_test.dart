// Test tipo Interfaz: verifica MiniMapa reutilizable en B4 y detalle (C2, D2, E4)

import 'package:fix_flow/presentation/core/theme/app_theme.dart';
import 'package:fix_flow/presentation/core/widgets/mini_mapa.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

void main() {
  testWidgets('MiniMapa renderiza GoogleMap de 160 px con marcador en las coordenadas dadas', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: const Scaffold(
          body: MiniMapa(latitud: 18.9242, longitud: -99.2216),
        ),
      ),
    );

    final caja = tester.getSize(find.byType(MiniMapa));
    expect(caja.height, 160);

    final mapa = tester.widget<GoogleMap>(find.byKey(const Key('mini_mapa_google')));
    expect(mapa.initialCameraPosition.target, const LatLng(18.9242, -99.2216));
    expect(mapa.markers, hasLength(1));
    expect(mapa.markers.first.position, const LatLng(18.9242, -99.2216));
    expect(mapa.scrollGesturesEnabled, isFalse);
    expect(mapa.zoomGesturesEnabled, isFalse);
  });
}
