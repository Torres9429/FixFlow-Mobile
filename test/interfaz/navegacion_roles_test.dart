// Test tipo Interfaz: ciudadano y operativo con Perfil como pestaña y los avisos en la campana, como el admin

import 'package:fix_flow/core/result.dart';
import 'package:fix_flow/data/repositories/fakes/fake_push_repository.dart';
import 'package:fix_flow/domain/entities/aviso.dart';
import 'package:fix_flow/domain/entities/incidencia_resumen.dart';
import 'package:fix_flow/domain/entities/pagina.dart';
import 'package:fix_flow/domain/entities/perfil.dart';
import 'package:fix_flow/domain/entities/rol.dart';
import 'package:fix_flow/domain/repositories/auth_repository.dart';
import 'package:fix_flow/domain/repositories/avisos_repository.dart';
import 'package:fix_flow/domain/repositories/direccion_repository.dart';
import 'package:fix_flow/domain/repositories/evidencia_repository.dart';
import 'package:fix_flow/domain/repositories/incidencias_repository.dart';
import 'package:fix_flow/domain/repositories/operativo_repository.dart';
import 'package:fix_flow/domain/repositories/push_repository.dart';
import 'package:fix_flow/domain/repositories/reportes_ciudadano_repository.dart';
import 'package:fix_flow/domain/repositories/ubicacion_repository.dart';
import 'package:fix_flow/presentation/avisos/avisos_screen.dart';
import 'package:fix_flow/presentation/ciudadano/rutas_ciudadano.dart';
import 'package:fix_flow/presentation/core/theme/app_theme.dart';
import 'package:fix_flow/presentation/core/widgets/barra_principal.dart';
import 'package:fix_flow/presentation/operativo/rutas_operativo.dart';
import 'package:fix_flow/presentation/perfil/perfil_screen.dart';
import 'package:fix_flow/presentation/routing/rutas.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:provider/provider.dart';

import '../mocks.dart';

class _MockDireccionRepository extends Mock implements DireccionRepository {}

void main() {
  late MockAuthRepository mockAuth;
  late MockAvisosRepository mockAvisos;
  late MockOperativoRepository mockOperativo;
  late MockReportesCiudadanoRepository mockReportes;
  late MockUbicacionRepository mockUbicacion;

  const vacia = Pagina(contenido: <IncidenciaResumen>[], numero: 0, totalPaginas: 1);

  setUp(() {
    mockAuth = MockAuthRepository();
    mockAvisos = MockAvisosRepository();
    mockOperativo = MockOperativoRepository();
    mockReportes = MockReportesCiudadanoRepository();
    mockUbicacion = MockUbicacionRepository();

    when(() => mockAuth.nombreUsuario()).thenAnswer((_) async => 'Luis');
    when(() => mockAuth.miPerfil()).thenAnswer(
      (_) async => const Result.ok(Perfil(id: 1, nombre: 'Luis', apellidos: 'Ramírez', correo: 'l@mail.com', rol: Rol.operativo)),
    );
    // 2 avisos sin leer: la campana lleva el punto naranja
    when(() => mockAvisos.noLeidos()).thenAnswer((_) async => const Result.ok(2));
    when(() => mockAvisos.avisos(pagina: any(named: 'pagina')))
        .thenAnswer((_) async => const Result.ok(Pagina(contenido: <Aviso>[], numero: 0, totalPaginas: 1)));
    when(() => mockUbicacion.posicionActual()).thenAnswer((_) async => null);
    when(() => mockOperativo.asignadas(estado: any(named: 'estado'), pagina: any(named: 'pagina')))
        .thenAnswer((_) async => const Result.ok(vacia));
    when(() => mockReportes.misReportes(estado: any(named: 'estado'), pagina: any(named: 'pagina')))
        .thenAnswer((_) async => const Result.ok(vacia));
  });

  void configurarPantalla(WidgetTester tester) {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
  }

  Widget montar(List<RouteBase> rutas, String inicio) {
    return MultiProvider(
      providers: [
        Provider<AuthRepository>.value(value: mockAuth),
        Provider<AvisosRepository>.value(value: mockAvisos),
        Provider<OperativoRepository>.value(value: mockOperativo),
        Provider<ReportesCiudadanoRepository>.value(value: mockReportes),
        Provider<UbicacionRepository>.value(value: mockUbicacion),
        Provider<DireccionRepository>(create: (_) => _MockDireccionRepository()),
        Provider<IncidenciasRepository>(create: (_) => MockIncidenciasRepository()),
        Provider<EvidenciaRepository>(create: (_) => MockEvidenciaRepository()),
        Provider<PushRepository>(create: (_) => FakePushRepository()),
      ],
      child: MaterialApp.router(
        theme: AppTheme.light,
        routerConfig: GoRouter(initialLocation: inicio, routes: rutas),
      ),
    );
  }

  Future<void> revisarCampanaYPerfil(WidgetTester tester) async {
    // La campana lleva el punto y abre la bandeja encima de las pestañas
    expect(tester.widget<BotonCircular>(find.byKey(const Key('abrir_avisos'))).conPunto, isTrue);
    await tester.tap(find.byKey(const Key('abrir_avisos')));
    await tester.pumpAndSettle();
    expect(find.byType(AvisosScreen), findsOneWidget);
    expect(find.byTooltip('Back'), findsOneWidget);

    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();

    // La tercera pestaña ya no es Avisos sino Perfil
    expect(find.text('Avisos'), findsNothing);
    await tester.tap(find.text('Perfil'));
    await tester.pumpAndSettle();
    expect(find.byType(PerfilScreen), findsOneWidget);
  }

  group('HU-12 / HU-25: Perfil como pestaña y avisos en la campana', () {
    testWidgets('Operativo: Asignadas · Mapa · Perfil y la campana abre D6', (tester) async {
      configurarPantalla(tester);
      await tester.pumpWidget(montar(rutasOperativo(), Rutas.homeOperativo));
      await tester.pumpAndSettle();

      expect(find.text('Asignadas'), findsOneWidget);
      expect(find.text('Mapa'), findsOneWidget);
      await revisarCampanaYPerfil(tester);
    });

    testWidgets('Ciudadano: Mis reportes · Reportar · Perfil y la campana abre C1', (tester) async {
      configurarPantalla(tester);
      await tester.pumpWidget(montar(rutasCiudadano(), Rutas.homeCiudadano));
      await tester.pumpAndSettle();

      expect(find.text('Mis reportes'), findsOneWidget);
      expect(find.byKey(const Key('boton_reportar')), findsOneWidget);
      await revisarCampanaYPerfil(tester);
    });
  });
}
