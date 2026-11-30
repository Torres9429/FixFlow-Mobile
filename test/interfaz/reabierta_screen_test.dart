// Test tipo Interfaz: D4 Reabierta (HU-23): motivo firmado, solución anterior e «Iniciar atención» → D2

import 'package:fix_flow/core/result.dart';
import 'package:fix_flow/domain/entities/accion_aviso.dart';
import 'package:fix_flow/domain/entities/estado_incidencia.dart';
import 'package:fix_flow/domain/entities/evento_historial.dart';
import 'package:fix_flow/domain/entities/incidencia_detalle.dart';
import 'package:fix_flow/domain/entities/incidencia_resumen.dart';
import 'package:fix_flow/domain/entities/pagina.dart';
import 'package:fix_flow/domain/entities/prioridad.dart';
import 'package:fix_flow/domain/entities/rol.dart';
import 'package:fix_flow/domain/repositories/direccion_repository.dart';
import 'package:fix_flow/presentation/avisos/ruta_aviso.dart';
import 'package:fix_flow/presentation/core/theme/app_theme.dart';
import 'package:fix_flow/presentation/incidencia/detalle_incidencia_viewmodel.dart';
import 'package:fix_flow/presentation/incidencia/vista_detalle.dart';
import 'package:fix_flow/presentation/operativo/asignadas/asignadas_screen.dart';
import 'package:fix_flow/presentation/operativo/asignadas/asignadas_viewmodel.dart';
import 'package:fix_flow/presentation/operativo/reabierta/reabierta_screen.dart';
import 'package:fix_flow/presentation/routing/rutas.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:provider/provider.dart';

import '../mocks.dart';

class _MockDireccionRepository extends Mock implements DireccionRepository {}

final _reabierta = IncidenciaResumen(
  id: 97,
  folio: 'FX-2026-000097',
  tipo: 'Fuga de agua',
  tipoCodigo: 'FUGA',
  estado: EstadoIncidencia.reabierta,
  prioridad: Prioridad.alta,
  motivoPrioridad: 'Reabierta por el ciudadano',
  latitud: 18.92,
  longitud: -99.23,
  fechaCreacion: DateTime(2026, 11, 12),
  ultimaActualizacion: DateTime(2026, 11, 28),
  operativo: 'Luis Ramírez',
);

final _detalle = IncidenciaDetalle(
  resumen: _reabierta,
  descripcion: 'Fuga junto a la banqueta.',
  numReaperturas: 1,
  descripcionSolucion: 'Se cambió el tramo de tubería dañado.',
  fechaResolucion: DateTime(2026, 11, 20, 9, 0),
  motivoReapertura: 'Sigue saliendo agua junto a la banqueta.',
  operativoAsignado: 'Luis Ramírez',
);

/// Del más reciente al más antiguo, como lo entrega el back.
final _historial = [
  EventoHistorial(
    id: 3,
    accion: AccionHistorial.reapertura,
    realizadoPor: 'Ciudadano',
    fecha: DateTime(2026, 11, 28, 10, 30),
    estadoNuevo: EstadoIncidencia.reabierta,
    comentario: 'Sigue saliendo agua junto a la banqueta.',
  ),
  EventoHistorial(
    id: 2,
    accion: AccionHistorial.solucion,
    realizadoPor: 'Luis Ramírez',
    fecha: DateTime(2026, 11, 20, 9, 0),
  ),
];

void main() {
  late MockIncidenciasRepository mockIncidencias;
  late MockOperativoRepository mockOperativo;
  late _MockDireccionRepository mockDireccion;

  setUp(() {
    mockIncidencias = MockIncidenciasRepository();
    mockOperativo = MockOperativoRepository();
    mockDireccion = _MockDireccionRepository();
    when(() => mockIncidencias.detalle(97)).thenAnswer((_) async => Result.ok(_detalle));
    when(() => mockIncidencias.historial(97)).thenAnswer((_) async => Result.ok(_historial));
    when(() => mockDireccion.direccion(any(), any())).thenAnswer((_) async => 'Calle Morelos 892, Centro');
  });

  void configurarPantalla(WidgetTester tester) {
    tester.view.physicalSize = const Size(1080, 2600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
  }

  DetalleIncidenciaViewModel crearVm() => DetalleIncidenciaViewModel(
    id: 97,
    vista: VistaDetalle.operativo,
    incidenciasRepository: mockIncidencias,
    direccionRepository: mockDireccion,
    operativoRepository: mockOperativo,
    reportesRepository: MockReportesCiudadanoRepository(),
  );

  group('HU-23: D4 Incidencia reabierta (operativo)', () {
    test('Un aviso de reapertura lleva al operativo a D4; los demás, a D2', () {
      expect(rutaDeAviso(Rol.operativo, 97, AccionAviso.reapertura), Rutas.reabiertaOperativo(97));
      expect(rutaDeAviso(Rol.operativo, 97, AccionAviso.asignacion), Rutas.detalleOperativo(97));
    });

    test('ultimaReapertura toma la reapertura más reciente del historial', () async {
      final vm = crearVm();
      await vm.iniciar();

      expect(vm.ultimaReapertura?.realizadoPor, 'Ciudadano');
      expect(vm.ultimaReapertura?.fecha, DateTime(2026, 11, 28, 10, 30));
    });

    testWidgets('D4 muestra el motivo firmado por «Ciudadano», la solución anterior y lleva a D2 al iniciar', (tester) async {
      configurarPantalla(tester);
      when(() => mockOperativo.iniciarAtencion(97)).thenAnswer((_) async => const Result.ok(null));
      final router = GoRouter(
        initialLocation: Rutas.reabiertaOperativo(97),
        routes: [
          GoRoute(
            path: '/operativo/asignadas/reabierta/:id',
            builder: (_, _) => ChangeNotifierProvider(create: (_) => crearVm()..iniciar(), child: const ReabiertaScreen()),
          ),
          GoRoute(path: '/operativo/asignadas/:id', builder: (_, _) => const Scaffold(body: Text('D2'))),
        ],
      );

      await tester.pumpWidget(MaterialApp.router(theme: AppTheme.light, routerConfig: router));
      await tester.pumpAndSettle();

      expect(find.text('Incidencia reabierta'), findsOneWidget);
      expect(find.text('Sigue saliendo agua junto a la banqueta.'), findsOneWidget);
      expect(find.textContaining('Ciudadano · '), findsOneWidget);
      expect(find.text('Solución anterior'), findsOneWidget);
      expect(find.text('Se cambió el tramo de tubería dañado.'), findsOneWidget);

      await tester.ensureVisible(find.byKey(const Key('reabierta_iniciar_atencion')));
      await tester.tap(find.byKey(const Key('reabierta_iniciar_atencion')));
      await tester.pumpAndSettle();
      expect(find.text('¿Iniciar atención?'), findsOneWidget);
      await tester.tap(find.text('Iniciar atención').last);
      await tester.pumpAndSettle();

      verify(() => mockOperativo.iniciarAtencion(97)).called(1);
      expect(find.text('D2'), findsOneWidget);
    });

    testWidgets('En D1, la tarjeta Reabierta abre D4', (tester) async {
      configurarPantalla(tester);
      final mockUbicacion = MockUbicacionRepository();
      final mockAuth = MockAuthRepository();
      when(() => mockAuth.nombreUsuario()).thenAnswer((_) async => 'Luis');
      when(() => mockUbicacion.posicionActual()).thenAnswer((_) async => null);
      when(() => mockOperativo.asignadas(estado: any(named: 'estado'), pagina: any(named: 'pagina'))).thenAnswer(
        (_) async => Result.ok(Pagina(contenido: [_reabierta], numero: 0, totalPaginas: 1)),
      );
      final router = GoRouter(
        initialLocation: Rutas.homeOperativo,
        routes: [
          GoRoute(
            path: Rutas.homeOperativo,
            builder: (_, _) => ChangeNotifierProvider(
              create: (_) => AsignadasViewModel(
                operativoRepository: mockOperativo,
                ubicacionRepository: mockUbicacion,
                authRepository: mockAuth,
              )..iniciar(),
              child: const AsignadasScreen(),
            ),
            routes: [
              GoRoute(path: 'reabierta/:id', builder: (_, _) => const Scaffold(body: Text('D4'))),
              GoRoute(path: ':id', builder: (_, _) => const Scaffold(body: Text('D2'))),
            ],
          ),
        ],
      );

      await tester.pumpWidget(MaterialApp.router(theme: AppTheme.light, routerConfig: router));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Fuga de agua'));
      await tester.pumpAndSettle();

      expect(find.text('D4'), findsOneWidget);
    });
  });
}
