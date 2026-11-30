// Test tipo Interfaz: E2 → E3 Filtrar por zona → E2 con la zona aplicada (HU-18)

import 'package:fix_flow/core/result.dart';
import 'package:fix_flow/domain/entities/estado_incidencia.dart';
import 'package:fix_flow/domain/entities/incidencia_resumen.dart';
import 'package:fix_flow/domain/entities/pagina.dart';
import 'package:fix_flow/domain/entities/prioridad.dart';
import 'package:fix_flow/domain/entities/tipo_incidencia.dart';
import 'package:fix_flow/domain/entities/zona.dart';
import 'package:fix_flow/presentation/admin/incidencias/incidencias_admin_screen.dart';
import 'package:fix_flow/presentation/admin/incidencias/incidencias_admin_viewmodel.dart';
import 'package:fix_flow/presentation/admin/zona/filtro_zona_screen.dart';
import 'package:fix_flow/presentation/admin/zona/filtro_zona_viewmodel.dart';
import 'package:fix_flow/presentation/core/theme/app_theme.dart';
import 'package:fix_flow/presentation/routing/rutas.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:provider/provider.dart';

import '../mocks.dart';

IncidenciaResumen _incidencia(int id, {required double lat}) => IncidenciaResumen(
  id: id,
  folio: 'FX-2026-000$id',
  tipo: 'Bache',
  tipoCodigo: 'BACHE',
  estado: EstadoIncidencia.pendiente,
  prioridad: Prioridad.alta,
  motivoPrioridad: '',
  latitud: lat,
  longitud: Zona.centroMunicipio.longitud,
  fechaCreacion: DateTime(2026, 11, 1),
  ultimaActualizacion: DateTime(2026, 11, 1),
);

void main() {
  late MockAdminRepository mockAdmin;
  late MockIncidenceTypeRepository mockTipos;
  late IncidenciasAdminViewModel vmE2;

  setUp(() {
    mockAdmin = MockAdminRepository();
    mockTipos = MockIncidenceTypeRepository();
    when(() => mockTipos.obtenerTipos()).thenAnswer((_) async => const Result.ok(<TipoIncidencia>[]));
    // Una a ~1 km del centro del municipio y otra a ~11 km
    when(
      () => mockAdmin.incidencias(
        estado: any(named: 'estado'),
        prioridad: any(named: 'prioridad'),
        tipoId: any(named: 'tipoId'),
        q: any(named: 'q'),
        zona: any(named: 'zona'),
        pagina: any(named: 'pagina'),
        tamano: any(named: 'tamano'),
      ),
    ).thenAnswer(
      (_) async => Result.ok(
        Pagina(contenido: [_incidencia(1, lat: 18.9320), _incidencia(2, lat: 19.0220)], numero: 0, totalPaginas: 1),
      ),
    );
    vmE2 = IncidenciasAdminViewModel(adminRepository: mockAdmin, tiposRepository: mockTipos);
  });

  void configurarPantalla(WidgetTester tester) {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
  }

  /// E2 y E3 con las mismas rutas que en la app (sin las pestañas).
  Widget montar() {
    final router = GoRouter(
      initialLocation: Rutas.incidenciasAdmin,
      routes: [
        GoRoute(
          path: Rutas.incidenciasAdmin,
          builder: (_, _) => ChangeNotifierProvider.value(value: vmE2, child: const IncidenciasAdminScreen()),
        ),
        GoRoute(
          path: Rutas.zonaAdmin,
          builder: (_, state) => ChangeNotifierProvider(
            create: (_) => FiltroZonaViewModel(adminRepository: mockAdmin, filtros: state.extra as FiltrosE2?)..cargar(),
            child: const FiltroZonaScreen(),
          ),
        ),
      ],
    );
    return MaterialApp.router(theme: AppTheme.light, routerConfig: router);
  }

  group('HU-18: E3 Filtrar por zona', () {
    testWidgets('Desde E2 se abre E3, muestra el conteo y «Aplicar zona» filtra la lista', (tester) async {
      configurarPantalla(tester);
      await tester.pumpWidget(montar());
      await vmE2.iniciar();
      await tester.pumpAndSettle();

      expect(find.text('Zona: Todas'), findsOneWidget);
      await tester.tap(find.byKey(const Key('filtro_zona')));
      await tester.pumpAndSettle();

      // E3: círculo de 5 km en el centro del municipio; solo la cercana cae dentro
      expect(find.byType(FiltroZonaScreen), findsOneWidget);
      expect(find.text('Filtrar por zona'), findsOneWidget);
      expect(find.text('5 km'), findsOneWidget);
      expect(find.text('1 incidencia dentro de la zona'), findsOneWidget);
      expect(find.byKey(const Key('zona_borrar')), findsNothing);

      await tester.tap(find.byKey(const Key('zona_aplicar')));
      await tester.pumpAndSettle();

      // De vuelta en E2 con la zona puesta y la lista pedida al back con ella
      expect(find.byType(IncidenciasAdminScreen), findsOneWidget);
      expect(find.text('Zona: 5 km'), findsOneWidget);
      expect(vmE2.zona?.radioKm, 5);
      verify(
        () => mockAdmin.incidencias(
          estado: any(named: 'estado'),
          prioridad: any(named: 'prioridad'),
          tipoId: any(named: 'tipoId'),
          q: any(named: 'q'),
          zona: any(named: 'zona', that: isNotNull),
        ),
      ).called(1);
    });

    testWidgets('Con una zona puesta, «Borrar zona» regresa a E2 sin zona', (tester) async {
      configurarPantalla(tester);
      await tester.pumpWidget(montar());
      await vmE2.iniciar();
      await vmE2.cambiarZona(const Zona(centro: Zona.centroMunicipio, radioKm: 2.5));
      await tester.pumpAndSettle();

      expect(find.text('Zona: 2.5 km'), findsOneWidget);
      await tester.tap(find.byKey(const Key('filtro_zona')));
      await tester.pumpAndSettle();

      // E3 abre con el radio que ya tenía
      expect(find.text('2.5 km'), findsOneWidget);
      await tester.tap(find.byKey(const Key('zona_borrar')));
      await tester.pumpAndSettle();

      expect(find.text('Zona: Todas'), findsOneWidget);
      expect(vmE2.zona, isNull);
    });
  });
}
