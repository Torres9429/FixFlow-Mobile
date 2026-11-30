import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../domain/entities/rol.dart';
import '../core/widgets/barra_principal.dart';
import '../routing/rutas.dart';
import 'contador_avisos_viewmodel.dart';

/// Campana de la barra superior (B1, D1, D5, E1, E2 y E8): abre la bandeja del rol (C1, D6 o E7)
/// y lleva el punto naranja si hay avisos sin leer.
class CampanaAvisos extends StatelessWidget {
  const CampanaAvisos({super.key, required this.rol});

  final Rol rol;

  String get _ruta => switch (rol) {
    Rol.ciudadano => Rutas.avisosCiudadano,
    Rol.operativo => Rutas.avisosOperativo,
    Rol.admin || Rol.desconocido => Rutas.avisosAdmin,
  };

  @override
  Widget build(BuildContext context) {
    // Opcional: las pruebas de cada pantalla la dibujan sin el shell
    final contador = context.watch<ContadorAvisosViewModel?>();
    return BotonCircular(
      key: const Key('abrir_avisos'),
      icono: Icons.notifications_outlined,
      etiqueta: 'Avisos',
      conPunto: contador?.hayNoLeidos ?? false,
      onPressed: () async {
        await context.push(_ruta);
        // La bandeja vive fuera del shell: al volver se actualiza el punto
        await contador?.cargar();
      },
    );
  }
}
