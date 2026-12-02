abstract final class Rutas {
  static const login = '/login';
  static const registro = '/registro';

  // Ciudadano: pestañas Mis reportes · Reportar · Perfil, y la campana
  static const homeCiudadano = '/ciudadano/reportes'; // B1
  static const perfilCiudadano = '/ciudadano/perfil'; // A3 como pestaña
  static const avisosCiudadano = '/ciudadano/avisos'; // C1, desde la campana
  static const nuevoReporte = '/reporte/nuevo'; // B2
  static const reporteEnviado = '/reporte/enviado'; // B5

  // Operativo: pestañas Asignadas · Mapa · Perfil, y la campana
  static const homeOperativo = '/operativo/asignadas'; // D1
  static const mapaOperativo = '/operativo/mapa'; // D5
  static const perfilOperativo = '/operativo/perfil'; // A3 como pestaña
  static const avisosOperativo = '/operativo/avisos'; // D6, desde la campana

  // Admin: pestañas Inicio · Personal · Incidencias · Perfil, y la campana
  static const homeAdmin = '/admin/inicio'; // E1
  static const personal = '/admin/personal'; // E8
  static const nuevoOperativo = '/admin/personal/nuevo';
  static const incidenciasAdmin = '/admin/incidencias'; // E2
  static const perfilAdmin = '/admin/perfil'; // A3 como pestaña
  static const avisosAdmin = '/admin/avisos'; // E7
  static const zonaAdmin = '/admin/zona'; // E3, desde E2 con sus filtros en `extra`

  // Catálogo de tipos: se abre desde E1, encima de las pestañas
  static const catalogoTipos = '/admin/tipos'; // E10
  static const nuevoTipo = '$catalogoTipos/nuevo'; // E11
  static const editarTipo = '$catalogoTipos/editar'; // E12, con el tipo en `extra`

  // Base de editar datos y cambiar contraseña (el perfil de cada rol es una pestaña)
  static const perfil = '/perfil'; // A3
  static const editarDatos = '/perfil/datos';
  static const cambiarPassword = '/perfil/password';

  // Detalle de la incidencia, dentro de la pestaña de donde se abre
  static String detalleCiudadano(int id) => '$homeCiudadano/$id'; // C2
  static String reabrirCiudadano(int id) => '${detalleCiudadano(id)}/reabrir'; // C3, desde el detalle
  static String detalleOperativo(int id) => '$homeOperativo/$id'; // D2
  static String reabiertaOperativo(int id) => '$homeOperativo/reabierta/$id'; // D4, desde D1 o el aviso
  static String solucionOperativo(int id) =>
      '${detalleOperativo(id)}/solucion'; // D3, desde el detalle
  static String detalleAdmin(int id) => '$homeAdmin/$id'; // E4
  static String asignarAdmin(int id) =>
      '${detalleAdmin(id)}/asignar'; // E5, desde el detalle
}
