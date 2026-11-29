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
import '../../domain/repositories/incidencias_repository.dart';
import '../../domain/repositories/reportes_ciudadano_repository.dart';
import '../incidencia/detalle_incidencia_viewmodel.dart';
import '../incidencia/ruta_detalle.dart';
import '../incidencia/vista_detalle.dart';
import '../routing/rutas.dart';
import 'asignadas/asignadas_screen.dart';
import 'asignadas/asignadas_viewmodel.dart';
import 'mapa/mapa_asignadas_screen.dart';
import 'mapa/mapa_asignadas_viewmodel.dart';
import 'operativo_shell.dart';
import 'reabierta/reabierta_screen.dart';
import 'solucion/solucion_screen.dart';
import 'solucion/solucion_viewmodel.dart';
import '../perfil/perfil_screen.dart';
import '../perfil/perfil_viewmodel.dart';

/// Rutas del operativo. Solo quien trabaja este rol toca este archivo.
List<RouteBase> rutasOperativo() => [
  StatefulShellRoute.indexedStack(
    builder: (context, state, shell) => AvisosDelRol(
      rol: Rol.operativo,
      // El punto de avisos va en la campana (CampanaAvisos), no en la barra
      construirShell: (_) => OperativoShell(shell: shell),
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
              // D4 va antes que `:id` (D2): las dos cuelgan de D1
              GoRoute(
                path: 'reabierta/:id',
                builder: (context, state) => ChangeNotifierProvider(
                  create: (context) => DetalleIncidenciaViewModel(
                    id: int.tryParse(state.pathParameters['id'] ?? '') ?? 0,
                    vista: VistaDetalle.operativo,
                    incidenciasRepository: context.read<IncidenciasRepository>(),
                    direccionRepository: context.read<DireccionRepository>(),
                    operativoRepository: context.read<OperativoRepository>(),
                    reportesRepository: context.read<ReportesCiudadanoRepository>(),
                  )..iniciar(),
                  child: const ReabiertaScreen(),
                ),
              ),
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
            path: Rutas.perfilOperativo,
            builder: (context, state) => ChangeNotifierProvider(
              create: (context) => PerfilViewModel(authRepository: context.read<AuthRepository>())..cargar(),
              child: const PerfilScreen(comoPestana: true),
            ),
          ),
        ],
      ),
    ],
  ),
  // La campana abre D6 encima de las pestañas, como E7 en el admin
  GoRoute(
    path: Rutas.avisosOperativo,
    builder: (context, state) => ChangeNotifierProvider(
      create: (context) => AvisosViewModel(avisosRepository: context.read<AvisosRepository>())..cargar(),
      child: const AvisosScreen(rol: Rol.operativo),
    ),
  ),
];
