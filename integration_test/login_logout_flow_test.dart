// Test tipo Integración: la app completa en el emulador, con los servicios simulados

import 'package:fix_flow/app.dart';
import 'package:fix_flow/data/datasources/local/session_storage.dart';
import 'package:fix_flow/data/datasources/remote/fake_auth_remote_datasource.dart';
import 'package:fix_flow/data/repositories/auth_repository_impl.dart';
import 'package:fix_flow/presentation/admin/admin_shell.dart';
import 'package:fix_flow/presentation/auth/login/login_screen.dart';
import 'package:fix_flow/presentation/ciudadano/ciudadano_shell.dart';
import 'package:fix_flow/presentation/operativo/operativo_shell.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:mocktail/mocktail.dart';

import '../test/mocks.dart';

void main() {
  // Conecta el motor de pruebas con el emulador: es OBLIGATORIO
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  // Cuenta demo del back simulado → estructura de su rol y cómo se llega al perfil
  final flujos = {
    // Los tres roles tienen el perfil como pestaña; los avisos van en la campana
    'ciudadano@fixflow.mx': (CiudadanoShell, find.byKey(const Key('tab_perfil'))),
    'operativo@fixflow.mx': (OperativoShell, find.text('Perfil')),
    'admin@fixflow.mx': (AdminShell, find.text('Perfil')),
  };

  group('HU-02: Login y cierre de sesión de punta a punta', () {
    for (final MapEntry(key: correo, value: (home, irAPerfil)) in flujos.entries) {
      testWidgets('$correo: login → su home → cerrar sesión → login y la sesión queda borrada', (tester) async {
        // Repositorio real con el back simulado; el token va a un almacenamiento en memoria NUEVO
        final storage = crearStorageEnMemoria();
        final session = SessionStorage(storage);
        final repo = AuthRepositoryImpl(remote: FakeAuthRemoteDataSource(), session: session);

        await tester.pumpWidget(FixFlowApp(authRepository: repo));
        await tester.pumpAndSettle();

        // PASO 1: login
        await tester.enterText(find.byKey(const Key('login_correo')), correo);
        await tester.enterText(find.byKey(const Key('login_password')), FakeAuthRemoteDataSource.passwordDemo);
        await tester.ensureVisible(find.byKey(const Key('login_entrar')));
        await tester.tap(find.byKey(const Key('login_entrar')));
        await tester.pumpAndSettle();

        // PASO 2: llega a la home de su rol con el token y el refresh token guardados
        expect(find.byType(home), findsOneWidget);
        expect(await session.leerToken(), isNotNull);
        expect(await session.leerRefreshToken(), isNotNull);

        // PASO 3: desde el perfil, cerrar sesión regresa al login y borra los dos tokens
        await tester.tap(irAPerfil);
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.byKey(const Key('cerrar_sesion')));
        await tester.tap(find.byKey(const Key('cerrar_sesion')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('confirmar_cerrar_sesion')));
        await tester.pumpAndSettle();

        expect(find.byType(LoginScreen), findsOneWidget);
        verify(() => storage.delete(key: 'token')).called(1);
        verify(() => storage.delete(key: 'refreshToken')).called(1);
        expect(await session.leerToken(), isNull);
        expect(await session.leerRefreshToken(), isNull);
      });
    }
  });
}
