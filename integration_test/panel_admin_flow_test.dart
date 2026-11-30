// Test de integración en teléfono: panel prioritario E1 y detalle E4 con datos mock.

import 'package:fix_flow/app.dart';
import 'package:fix_flow/data/datasources/local/session_storage.dart';
import 'package:fix_flow/data/datasources/remote/fake_auth_remote_datasource.dart';
import 'package:fix_flow/data/repositories/auth_repository_impl.dart';
import 'package:fix_flow/presentation/admin/admin_shell.dart';
import 'package:fix_flow/presentation/incidencia/detalle_incidencia_screen.dart';
import 'package:fix_flow/presentation/core/widgets/mini_mapa.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import '../test/mocks.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'HU-20: panel prioritario abre el detalle con ubicación y evidencia (mock)',
    (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 1;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      Future<void> esperar() async {
        for (var i = 0; i < 6; i++) {
          await tester.pump(const Duration(milliseconds: 400));
        }
        await tester.pumpAndSettle();
      }

      final session = SessionStorage(crearStorageEnMemoria());
      final auth = AuthRepositoryImpl(
        remote: FakeAuthRemoteDataSource(),
        session: session,
      );

      await tester.pumpWidget(FixFlowApp(authRepository: auth));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const Key('login_correo')),
        'admin@fixflow.mx',
      );
      await tester.enterText(
        find.byKey(const Key('login_password')),
        FakeAuthRemoteDataSource.passwordDemo,
      );
      await tester.ensureVisible(find.byKey(const Key('login_entrar')));
      await tester.tap(find.byKey(const Key('login_entrar')));
      await esperar();

      expect(find.byType(AdminShell), findsOneWidget);
      expect(find.text('Prioridad alta sin atender'), findsOneWidget);

      final motivo = find.text('Sin resolver por más de 7 días');
      await tester.scrollUntilVisible(motivo, 300);
      expect(motivo, findsOneWidget);

      await tester.tap(find.text('Bache').first);
      await esperar();

      expect(find.byType(DetalleIncidenciaScreen), findsOneWidget);
      expect(find.text('Prioridad alta'), findsOneWidget);
      expect(find.text('Ubicación'), findsOneWidget);
      expect(find.byType(MiniMapa), findsOneWidget);
      expect(find.text('Fotos de evidencia'), findsOneWidget);
      expect(find.text('Reporte'), findsOneWidget);
    },
  );
}
