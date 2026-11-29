// Test tipo Interfaz: widget compartido MapaIncidencias (D5 y E3) y los pines dibujados de IconosMapa

import 'package:fix_flow/data/repositories/fakes/datos_demo.dart';
import 'package:fix_flow/domain/entities/coordenada.dart';
import 'package:fix_flow/domain/entities/prioridad.dart';
import 'package:fix_flow/presentation/core/theme/app_colors.dart';
import 'package:fix_flow/presentation/core/theme/app_theme.dart';
import 'package:fix_flow/presentation/core/widgets/iconos_mapa.dart';
import 'package:fix_flow/presentation/core/widgets/mapa_incidencias.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

void main() {
  // bache131 (alta) y bache123 (media)
  final incidencias = [DatosDemo.bache131, DatosDemo.bache123];

  Widget montar(MapaIncidencias mapa) => MaterialApp(theme: AppTheme.light, home: Scaffold(body: mapa));

  GoogleMap mapaGoogle(WidgetTester tester) => tester.widget<GoogleMap>(find.byType(GoogleMap));

  Marker marcador(WidgetTester tester, String id) => mapaGoogle(tester).markers.firstWhere((m) => m.markerId.value == id);

  group('Mapas: IconosMapa', () {
    test('El color del pin sale de AppColors según la prioridad', () {
      expect(IconosMapa.colorPrioridad(Prioridad.alta), AppColors.prioridadAlta);
      expect(IconosMapa.colorPrioridad(Prioridad.media), AppColors.prioridadMedia);
      expect(IconosMapa.colorPrioridad(Prioridad.baja), AppColors.prioridadBaja);
    });

    testWidgets('Dibuja el pin una vez y después lo toma de la caché', (tester) async {
      final iconos = IconosMapa();

      // Dibujar con Canvas necesita tiempo real, no el reloj falso de las pruebas
      await tester.runAsync(() async {
        expect(iconos.iconoCacheado(prioridad: Prioridad.alta, numero: 1, seleccionado: false), isNull);

        final primero = await iconos.obtenerPin(prioridad: Prioridad.alta, numero: 1, seleccionado: false);
        final segundo = await iconos.obtenerPin(prioridad: Prioridad.alta, numero: 1, seleccionado: false);
        expect(identical(primero, segundo), isTrue);
        expect(iconos.iconoCacheado(prioridad: Prioridad.alta, numero: 1, seleccionado: false), same(primero));

        // El pin elegido con etiqueta es otro ícono
        final elegido = await iconos.obtenerPin(
          prioridad: Prioridad.alta,
          numero: 1,
          seleccionado: true,
          etiqueta: '0.4 km',
        );
        expect(identical(elegido, primero), isFalse);
      });
    });
  });

  group('Mapas: MapaIncidencias', () {
    testWidgets('Sin pines dibujados usa el marcador de respaldo con la punta en el borde', (tester) async {
      await tester.pumpWidget(montar(MapaIncidencias(incidencias: incidencias)));

      final alta = marcador(tester, 'incidencia_${DatosDemo.bache131.id}');
      expect(mapaGoogle(tester).markers, hasLength(2));
      expect(alta.icon.toJson(), IconosMapa.respaldoPrioridad(Prioridad.alta).toJson());
      expect(alta.anchor, anclaRespaldo);
    });

    testWidgets('Con el pin ya dibujado lo usa con su propia ancla', (tester) async {
      final iconos = IconosMapa();
      late BitmapDescriptor dibujado;
      await tester.runAsync(() async {
        dibujado = await iconos.obtenerPin(prioridad: Prioridad.alta, numero: 1, seleccionado: true, etiqueta: '0.4 km');
      });

      await tester.pumpWidget(
        montar(
          MapaIncidencias(
            incidencias: incidencias,
            seleccionadaId: DatosDemo.bache131.id,
            etiquetaSeleccionada: '0.4 km',
            iconos: iconos,
          ),
        ),
      );

      final alta = marcador(tester, 'incidencia_${DatosDemo.bache131.id}');
      expect(alta.icon, same(dibujado));
      expect(alta.anchor, anclaPin);
      expect(alta.zIndexInt, 2);

      // bache123 todavía no tiene su pin dibujado: respaldo
      expect(marcador(tester, 'incidencia_${DatosDemo.bache123.id}').anchor, anclaRespaldo);
    });

    testWidgets('Avisa qué punto se tocó y combina la posición con los círculos de la pantalla', (tester) async {
      int? tocado;
      final zona = Circle(circleId: CircleId('zona'), center: LatLng(18.92, -99.23), radius: 1000);

      await tester.pumpWidget(
        montar(
          MapaIncidencias(
            incidencias: incidencias,
            posicion: const Coordenada(18.9220, -99.2340),
            circulos: {zona},
            onTocarPunto: (id) => tocado = id,
          ),
        ),
      );

      marcador(tester, 'incidencia_${DatosDemo.bache123.id}').onTap!();
      expect(tocado, DatosDemo.bache123.id);

      final mapa = mapaGoogle(tester);
      expect(mapa.markers.map((m) => m.markerId.value), contains('mi_posicion'));
      expect(mapa.circles.map((c) => c.circleId.value), containsAll(['zona', 'mi_posicion_halo']));
    });
  });
}
