import 'package:package_info_plus/package_info_plus.dart';

import '../log/bitacora.dart';

/// Nivel mínimo que se escribe en la bitácora (ver `core/log/bitacora.dart`).
enum NivelLog { debug, info, error }

/// Ambiente actual, leído de `--dart-define-from-file=config/<ambiente>.json`.
///
/// - `mock.json`: dev con back simulado (también el botón ▶ sin argumentos).
/// - `dev.json` / `device.json`: dev contra el back en la laptop.
/// - `prod.json`: el APK release de la entrega (`flutter build apk --release ...`).
abstract final class AppConfig {
  static const env = String.fromEnvironment('ENV', defaultValue: 'dev');

  /// Vacío = no se pasó config: se usa el back simulado.
  static const apiBaseUrl = String.fromEnvironment('API_BASE_URL');
  /// `APP_VERSION` del config, si viene; si no, la del APK instalado (la del pubspec), que pone [cargarVersion].
  static const _versionDefinida = String.fromEnvironment('APP_VERSION');
  static String version = _versionDefinida.isEmpty ? '1.0.0' : _versionDefinida;
  static const logHttp = bool.fromEnvironment('LOG_HTTP');

  /// Back simulado: con `config/mock.json`, o si se corre sin `--dart-define-from-file`.
  static const usarMocks = bool.fromEnvironment('USE_MOCKS') || apiBaseUrl == '';

  /// Push (FCM) con el proyecto real de Firebase (antes: `flutterfire configure`).
  static const usarFirebase = bool.fromEnvironment('FIREBASE');

  static bool get esProd => env == 'prod';

  /// Lee la versión del APK (`version:` del pubspec) para mostrarla en el perfil.
  /// Si falla, se queda la de arriba.
  static Future<void> cargarVersion() async {
    if (_versionDefinida.isNotEmpty) return;
    try {
      version = (await PackageInfo.fromPlatform()).version;
    } catch (e) {
      Bitacora.error('No se pudo leer la versión de la app', e);
    }
  }

  /// dev escribe todo, qa desde info y prod solo errores.
  static NivelLog get nivelLog => nivelPara(env);

  static NivelLog nivelPara(String ambiente) => switch (ambiente.toLowerCase()) {
    'prod' => NivelLog.error,
    'qa' => NivelLog.info,
    _ => NivelLog.debug,
  };
}
