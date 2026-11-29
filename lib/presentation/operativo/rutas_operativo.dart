import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../domain/entities/rol.dart';
import '../../domain/repositories/avisos_repository.dart';
import '../avisos/avisos_del_rol.dart';
import '../avisos/avisos_screen.dart';
import '../avisos/avisos_viewmodel.dart';
import '../../domain/repositories/auth_repository.dart';
import '../../domain/repositories/direccion_repository.dart';
import '../../domain/repositories/evidencia_repository.dart';
import '../../domain/repositories/operativo_repository.dart';
import '../../domain/repositories/ubicacion_repository.dart';
import '../incidencia/ruta_detalle.dart';
import '../incidencia/vista_detalle.dart';
import '../routing/rutas.dart';
import 'asignadas/asignadas_screen.dart';
import 'asignadas/asignadas_viewmodel.dart';
import 'mapa/mapa_asignadas_screen.dart';
import 'mapa/mapa_asignadas_viewmodel.dart';
import 'operativo_shell.dart';
import 'solucion/solucion_screen.dart';
import 'solucion/solucion_viewmodel.dart';

/// Rutas del operativo. Solo quien trabaja este rol toca este archivo.
List<RouteBase> rutasOperativo() => [
  StatefulShellRoute.indexedStack(
    builder: (context, state, shell) => AvisosDelRol(
      rol: Rol.operativo,
      construirShell: (hayNoLeidos) => OperativoShell(shell: shell, avisosNoLeidos: hayNoLeidos),
    ),
    branches: [
      StatefulShellBranch(
        routes: [
          GoRoute(
            path: Rutas.homeOperativo,
            builder: (context, state) => ChangeNotifierProvider(
              create: (context) => AsignadasViewModel(
                operativoRepository: context.read<OperativoRepository>(),
                ubicacionRepository: context.read<UbicacionRepository>(),
                authRepository: context.read<AuthRepository>(),
              )..iniciar(),
              child: const AsignadasScreen(),
            ),
            routes: [
              rutaDetalle(
                VistaDetalle.operativo,
                acciones: [
                  GoRoute(
                    path: 'solucion',
                    builder: (context, state) => ChangeNotifierProvider(
                      create: (context) => SolucionViewModel(
                        id: int.tryParse(state.pathParameters['id'] ?? '') ?? 0,
                        operativoRepository: context.read<OperativoRepository>(),
                        evidenciaRepository: context.read<EvidenciaRepository>(),
                        ubicacionRepository: context.read<UbicacionRepository>(),
                        authRepository: context.read<AuthRepository>(),
                      )..iniciar(),
                      child: const SolucionScreen(),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
      StatefulShellBranch(
        routes: [
          GoRoute(
            path: Rutas.mapaOperativo,
            builder: (context, state) => ChangeNotifierProvider(
              create: (context) => MapaAsignadasViewModel(
                operativoRepository: context.read<OperativoRepository>(),
                ubicacionRepository: context.read<UbicacionRepository>(),
                direccionRepository: context.read<DireccionRepository>(),
              )..iniciar(),
              child: const MapaAsignadasScreen(),
            ),
          ),
        ],
      ),
      StatefulShellBranch(
        routes: [
          GoRoute(
            path: Rutas.avisosOperativo,
            builder: (context, state) => ChangeNotifierProvider(
              create: (context) => AvisosViewModel(avisosRepository: context.read<AvisosRepository>())..cargar(),
              child: const AvisosScreen(rol: Rol.operativo),
            ),
          ),
        ],
      ),
    ],
  ),
];
