// Test tipo Interfaz: verifica D5 Mapa de asignadas y su navegación al detalle

import 'package:fix_flow/core/result.dart';
import 'package:fix_flow/data/repositories/fakes/datos_demo.dart';
import 'package:fix_flow/data/repositories/fakes/fake_push_repository.dart';
import 'package:fix_flow/domain/entities/coordenada.dart';
import 'package:fix_flow/domain/entities/evento_historial.dart';
import 'package:fix_flow/domain/entities/incidencia_detalle.dart';
import 'package:fix_flow/domain/entities/incidencia_resumen.dart';
import 'package:fix_flow/domain/entities/pagina.dart';
import 'package:fix_flow/domain/errors/falla_red.dart';
import 'package:fix_flow/domain/repositories/auth_repository.dart';
import 'package:fix_flow/domain/repositories/avisos_repository.dart';
import 'package:fix_flow/domain/repositories/direccion_repository.dart';
import 'package:fix_flow/domain/repositories/evidencia_repository.dart';
import 'package:fix_flow/domain/repositories/incidencias_repository.dart';
import 'package:fix_flow/domain/repositories/operativo_repository.dart';
import 'package:fix_flow/domain/repositories/push_repository.dart';
import 'package:fix_flow/domain/repositories/reportes_ciudadano_repository.dart';
import 'package:fix_flow/domain/repositories/ubicacion_repository.dart';
import 'package:fix_flow/presentation/core/theme/app_theme.dart';
import 'package:fix_flow/presentation/incidencia/detalle_incidencia_screen.dart';
import 'package:fix_flow/presentation/operativo/mapa/mapa_asignadas_screen.dart';
import 'package:fix_flow/presentation/operativo/operativo_shell.dart';
import 'package:fix_flow/presentation/operativo/rutas_operativo.dart';
import 'package:fix_flow/presentation/routing/rutas.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:mocktail/mocktail.dart';
import 'package:provider/provider.dart';

import '../mocks.dart';

class _MockDireccionRepository extends Mock implements DireccionRepository {}

void main() {
  late MockOperativoRepository mockOperativo;
  late MockUbicacionRepository mockUbicacion;
  late _MockDireccionRepository mockDireccion;
  late MockIncidenciasRepository mockIncidencias;
  late MockAuthRepository mockAuth;
  late MockAvisosRepository mockAvisos;

  setUp(() {
    mockOperativo = MockOperativoRepository();
    mockUbicacion = MockUbicacionRepository();
    mockDireccion = _MockDireccionRepository();
    mockIncidencias = MockIncidenciasRepository();
    mockAuth = MockAuthRepository();
    mockAvisos = MockAvisosRepository();

    when(() => mockAuth.nombreUsuario()).thenAnswer((_) async => 'Luis');
    when(() => mockAvisos.noLeidos()).thenAnswer((_) async => const Result.ok(0));
    when(() => mockUbicacion.posicionActual()).thenAnswer(
      (_) async => const Coordenada(18.9220, -99.2340, precision: 10),
    );
    when(() => mockDireccion.direccion(any(), any())).thenAnswer(
      (_) async => 'Calle Morelos 892, Centro',
    );
    when(() => mockOperativo.asignadas(pagina: any(named: 'pagina'))).thenAnswer(
      (_) async => Result.ok(Pagina(contenido: DatosDemo.asignadasLuis, numero: 0, totalPaginas: 1)),
    );
  });

  void configurarPantalla(WidgetTester tester) {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
  }

  Widget montarConRutasOperativo() {
    final router = GoRouter(
      initialLocation: Rutas.mapaOperativo,
      routes: rutasOperativo(),
    );

    return MultiProvider(
      providers: [
        Provider<AuthRepository>.value(value: mockAuth),
        Provider<OperativoRepository>.value(value: mockOperativo),
        Provider<UbicacionRepository>.value(value: mockUbicacion),
        Provider<DireccionRepository>.value(value: mockDireccion),
        Provider<IncidenciasRepository>.value(value: mockIncidencias),
        Provider<EvidenciaRepository>(create: (_) => MockEvidenciaRepository()),
        Provider<ReportesCiudadanoRepository>(create: (_) => MockReportesCiudadanoRepository()),
        Provider<AvisosRepository>.value(value: mockAvisos),
        Provider<PushRepository>(create: (_) => FakePushRepository()),
      ],
      child: MaterialApp.router(theme: AppTheme.light, routerConfig: router),
    );
  }

  group('HU-14 / D5: Mapa de asignadas', () {
    testWidgets('Muestra pines con color de prioridad y filtros con conteo', (tester) async {
      configurarPantalla(tester);

      await tester.pumpWidget(montarConRutasOperativo());
      await tester.pumpAndSettle();

      expect(find.byType(OperativoShell), findsOneWidget);
      expect(find.byType(MapaAsignadasScreen), findsOneWidget);
      expect(find.text('Todas (4)'), findsOneWidget);
      expect(find.text('Alta (2)'), findsOneWidget);
      expect(find.text('En proceso (1)'), findsOneWidget);

      final mapa = tester.widget<GoogleMap>(find.byKey(const Key('mapa_asignadas_google')));
      // 4 incidencias + 1 marcador de posición actual
      expect(mapa.markers, hasLength(5));

      final marcadorAlta = mapa.markers.firstWhere((m) => m.markerId.value == 'incidencia_${DatosDemo.bache131.id}');
      final marcadorMedia = mapa.markers.firstWhere((m) => m.markerId.value == 'incidencia_${DatosDemo.bache123.id}');
      expect(marcadorAlta.icon.toJson(), BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueRed).toJson());
      expect(marcadorMedia.icon.toJson(), BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueOrange).toJson());

      // Filtrar a Alta (2) deja 2 incidencias + posición actual
      await tester.tap(find.byKey(const Key('mapa_filtro_alta')));
      await tester.pumpAndSettle();

      final mapaFiltrado = tester.widget<GoogleMap>(find.byKey(const Key('mapa_asignadas_google')));
      expect(mapaFiltrado.markers, hasLength(3));
    });

    testWidgets('Al tocar un punto muestra ficha con tipo, folio, prioridad, distancia y abre detalle', (tester) async {
      configurarPantalla(tester);
      when(() => mockIncidencias.detalle(DatosDemo.bache131.id)).thenAnswer(
        (_) async => Result.ok(
          IncidenciaDetalle(
            resumen: DatosDemo.bache131,
            descripcion: 'Bache profundo',
            numReaperturas: 0,
            operativoAsignado: 'Luis Ramírez',
          ),
        ),
      );
      when(() => mockIncidencias.historial(DatosDemo.bache131.id))
          .thenAnswer((_) async => const Result.ok(<EventoHistorial>[]));

      await tester.pumpWidget(montarConRutasOperativo());
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('mapa_ficha_incidencia')), findsNothing);

      final mapa = tester.widget<GoogleMap>(find.byKey(const Key('mapa_asignadas_google')));
      final marcador = mapa.markers.firstWhere((m) => m.markerId.value == 'incidencia_${DatosDemo.bache131.id}');
      marcador.onTap!();
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('mapa_ficha_incidencia')), findsOneWidget);
      expect(find.text('Bache'), findsOneWidget);
      expect(find.text('Prioridad alta'), findsOneWidget);
      expect(find.textContaining(DatosDemo.bache131.folio), findsOneWidget);
      expect(find.textContaining('Calle Morelos 892, Centro'), findsOneWidget);
      expect(find.byKey(const Key('mapa_ficha_distancia')), findsOneWidget);

      // Dibuja línea punteada entre operativo y punto elegido
      final mapaConRuta = tester.widget<GoogleMap>(find.byKey(const Key('mapa_asignadas_google')));
      expect(mapaConRuta.polylines, hasLength(1));

      // «Ver detalle» abre la ficha completa D2 y regresar vuelve al mapa
      await tester.tap(find.byKey(const Key('mapa_ver_detalle')));
      await tester.pumpAndSettle();

      expect(find.byType(DetalleIncidenciaScreen), findsOneWidget);
      expect(find.textContaining(DatosDemo.bache131.folio), findsOneWidget);

      await tester.tap(find.byTooltip('Back'));
      await tester.pumpAndSettle();
      expect(find.byType(MapaAsignadasScreen), findsOneWidget);
    });

    testWidgets('Permite iniciar atención desde la ficha inferior del mapa', (tester) async {
      configurarPantalla(tester);
      when(() => mockOperativo.iniciarAtencion(DatosDemo.bache131.id)).thenAnswer((_) async => const Result.ok(null));

      await tester.pumpWidget(montarConRutasOperativo());
      await tester.pumpAndSettle();

      final mapa = tester.widget<GoogleMap>(find.byKey(const Key('mapa_asignadas_google')));
      final marcador = mapa.markers.firstWhere((m) => m.markerId.value == 'incidencia_${DatosDemo.bache131.id}');
      marcador.onTap!();
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('mapa_iniciar_atencion')));
      await tester.pumpAndSettle();

      expect(find.text('¿Iniciar atención?'), findsOneWidget);
      await tester.tap(find.text('Iniciar atención').last);
      await tester.pumpAndSettle();

      verify(() => mockOperativo.iniciarAtencion(DatosDemo.bache131.id)).called(1);
    });

    testWidgets('Sin incidencias asignadas muestra estado vacío', (tester) async {
      configurarPantalla(tester);
      when(() => mockOperativo.asignadas(pagina: any(named: 'pagina'))).thenAnswer(
        (_) async => const Result.ok(Pagina(contenido: <IncidenciaResumen>[], numero: 0, totalPaginas: 1)),
      );

      await tester.pumpWidget(montarConRutasOperativo());
      await tester.pumpAndSettle();

      expect(find.text('No tienes incidencias asignadas'), findsOneWidget);
    });

    testWidgets('Error de red muestra aviso y botón de reintentar', (tester) async {
      configurarPantalla(tester);
      when(() => mockOperativo.asignadas(pagina: any(named: 'pagina')))
          .thenAnswer((_) async => const Result.error(SinConexion()));

      await tester.pumpWidget(montarConRutasOperativo());
      await tester.pumpAndSettle();

      expect(find.textContaining('Revisa tu internet'), findsOneWidget);
      expect(find.text('Reintentar'), findsOneWidget);
    });
  });
}
