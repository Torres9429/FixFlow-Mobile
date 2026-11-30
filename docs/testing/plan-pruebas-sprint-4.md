# FixFlow

30 de noviembre del 2026

## HU-12 — RECIBIR NOTIFICACIONES

Como ciudadano quiero recibir notificaciones cuando cambie el estado de mi reporte para mantenerme informado sobre su atención.

| Historia de Usuario | ¿Qué comprueba? | Tipo | Criterio de Aprobación | Tests |
| --- | --- | --- | --- | ---: |
| HU-12 | Push cuando la app está cerrada, en segundo plano y en primer plano | Unitaria | Un aviso recibido se procesa y puede abrir el reporte correspondiente sin duplicar la navegación | 3 |
| HU-12 | Ruta del aviso según rol y acción | Unitaria | Ciudadano, Operativo y Administrador navegan al detalle correspondiente; reapertura del Operativo navega a D4 | 1 |
| HU-12 | Mapeo de acciones del backend | Unitaria | Acciones conocidas se traducen y una acción desconocida se maneja sin romper la app | 1 |
| HU-12 | Bandeja de avisos y contador | Unitaria | Agrupa avisos, marca como leídos, se recarga al llegar un push y mantiene el estado si falla el backend | 5 |
| HU-12 | Presentación y estado vacío de la bandeja | Interfaz | Los avisos se muestran agrupados y se explica el estado sin avisos | 2 |
| HU-12 | Entrega push real y apertura del reporte | Dispositivo real | FCM entrega el aviso al rol/dispositivo esperado, indica el nuevo estado y abre el reporte correcto al tocarlo | Manual |
| HU-12 | No duplicar avisos del mismo cambio de estado | Dispositivo real | Un cambio único produce un solo aviso visible | Manual |
| | | | **Total automatizado relacionado existente** | **12** |

Pruebas: `test/unitaria/avisos_push_test.dart`, `test/unitaria/bandeja_avisos_test.dart` y `test/interfaz/avisos_screen_test.dart`.

## HU-13 — VALIDAR RESOLUCIÓN

Como ciudadano quiero revisar la evidencia de la solución realizada para confirmar que la incidencia fue atendida o indicar que el problema continúa.

| Historia de Usuario | ¿Qué comprueba? | Tipo | Criterio de Aprobación | Tests |
| --- | --- | --- | --- | ---: |
| HU-13 | Elegibilidad y solicitud de confirmación | Unitaria | Solo el ciudadano dueño confirma una incidencia `RESUELTA`; el repositorio envía la confirmación y un envío repetido no duplica la solicitud | 3 |
| HU-13 | Acciones disponibles por estado y confirmación desde C2 | Interfaz | En `RESUELTA` se muestra y ejecuta la confirmación; en `CERRADA` no aparecen acciones | 2; uno se comparte con HU-23 |
| HU-13 | Respuesta del backend y actualización de detalle | Integración | Al confirmar, el estado cambia a `CERRADA` y se actualizan detalle e historial; conflicto o falta de conexión no muestran éxito | 1 |
| HU-13 | Evidencia y confirmación desde el teléfono del Ciudadano | Dispositivo real | El ciudadano revisa la evidencia, confirma y observa `CERRADA` y el evento correspondiente en el historial | Manual |
| | | | **Total automatizado relacionado (1 test de estado se comparte con HU-23)** | **6** |

Pruebas: `test/unitaria/confirmar_resolucion_test.dart`, `test/interfaz/detalle_incidencia_screen_test.dart` e `integration_test/confirmar_resolucion_flow_test.dart`. Los tres tests de interfaz incluyen aserciones de reapertura y se contabilizan una sola vez en esta tabla.

## HU-18 — FILTRAR INCIDENCIAS

Como administrador municipal quiero filtrar las incidencias para localizar rápidamente los reportes que requieren atención específica.

| Historia de Usuario | ¿Qué comprueba? | Tipo | Criterio de Aprobación | Tests |
| --- | --- | --- | --- | ---: |
| HU-18 | Filtros de estado, tipo, prioridad y texto, individualmente y combinados | Unitaria / Interfaz | Cada filtro se envía en la consulta; la combinación se conserva al paginar y al volver desde E3 | 3 (2 unitarios, 1 interfaz) |
| HU-18 | Paginación y error del listado E2 | Unitaria | Se carga la primera página, las siguientes se agregan y la pérdida de conexión se presenta como error controlado | 3 |
| HU-18 | Aplicación y limpieza del filtro de zona en E2/E3 | Unitaria / Interfaz | Se conserva el centro/radio y los filtros activos al aplicar zona; borrar zona vuelve a E2 sin ella | 2 |
| HU-18 | Geometría, centro, radio y parámetros enviados al backend | Unitaria | Se incluyen puntos dentro del círculo, se excluyen los externos y se envían `lat`, `lng` y `radioKm` | 3 |
| HU-18 | Mover el centro, cambiar radio y actualizar el conteo | Interfaz | E3 dibuja la zona, permite mover el centro y cambiar radio; el conteo corresponde a incidencias dentro del círculo | 2 |
| HU-18 | Selección de una incidencia encontrada por zona | Dispositivo real | El Administrador aplica zona, encuentra el reporte de prueba y abre su detalle | Manual |
| | | | **Total automatizado relacionado** | **13** |

Pruebas: `test/unitaria/incidencias_admin_viewmodel_test.dart`, `test/interfaz/incidencias_admin_screen_test.dart`, `test/unitaria/filtro_zona_test.dart` y `test/interfaz/filtro_zona_screen_test.dart`.

## HU-20 — CONSULTAR INCIDENCIAS PRIORITARIAS

Como administrador municipal quiero identificar las incidencias con mayor prioridad para facilitar la organización de las actividades de atención.

| Historia de Usuario | ¿Qué comprueba? | Tipo | Criterio de Aprobación | Tests |
| --- | --- | --- | --- | ---: |
| HU-20 | Consulta de incidencias de prioridad alta pendientes | Unitaria | La petición solicita prioridad `ALTA` y estado `PENDIENTE`, y limita los resultados mostrados | 1 |
| HU-20 | Error de red al cargar el panel | Unitaria | Se presenta un error de conexión sin mostrar cifras como si la carga hubiera sido exitosa | 1 |
| HU-20 | Sin incidencias prioritarias | Interfaz | Se muestra el estado vacío cuando la consulta no devuelve incidencias de prioridad alta pendientes | 1 |
| HU-20 | Visualización de prioridad, motivo, detalle, ubicación y evidencia | Interfaz / integración en dispositivo | El Administrador puede consultar el motivo y abrir el reporte para ver ubicación y evidencia | 2 nuevas de interfaz; 1 integración con datos mock |
| HU-20 | Aparición y retiro del reporte prioritario durante el ciclo | Dispositivo real | Aparece mientras está pendiente; deja de mostrarse después de asignarlo/cambiar estado | Manual |
| | | | **Total automatizado relacionado** | **7 (2 unitarios + 4 de interfaz + 1 integración en dispositivo con mock)** |

Pruebas: `test/unitaria/homes_test.dart`, `test/interfaz/panel_screen_test.dart`, `test/interfaz/detalle_incidencia_screen_test.dart` e `integration_test/hu20_panel_admin_flow_test.dart`.

## HU-23 — REABRIR UNA INCIDENCIA NO RESUELTA

Como ciudadano quiero indicar que una incidencia no fue solucionada correctamente para solicitar que vuelva a ser atendida.

| Historia de Usuario | ¿Qué comprueba? | Tipo | Criterio de Aprobación | Tests |
| --- | --- | --- | --- | ---: |
| HU-23 | Solicitud, validación de motivo, permisos, límite y conflicto | Unitaria | Envía la operación correcta; exige justificación de 10–500 caracteres; solo el ciudadano dueño reabre en `RESUELTA`, hasta 2 veces; un 409 se presenta como error | 6 |
| HU-23 | Formulario C3: motivo inválido y reapertura válida | Interfaz | Muestra el campo y notas; motivo corto no envía; motivo válido reabre y comunica resultado | 3 |
| HU-23 | Pantalla D4 para el Operativo | Interfaz | D4 muestra motivo, autor, solución anterior e historial; permite iniciar atención y regresar a D2 | 4 |
| HU-23 | Acciones en C2 según estado y número de reaperturas | Interfaz | En `RESUELTA` se muestra la opción de reapertura; con 2 reaperturas se bloquea; en `CERRADA` se ocultan acciones | 2; uno compartido con HU-13 |
| HU-23 | Aviso y visibilidad del motivo para Admin y Operativo | Dispositivo real | Al reabrir, los roles correspondientes reciben/consultan la actualización; Operativo puede iniciar de nuevo la atención | Manual |
| HU-23 | Consulta puntual de una reapertura en el teléfono del Administrador u Operativo | Dispositivo real | Ante un evento de reapertura ya generado, el rol autorizado abre el folio, ve el motivo y el estado `REABIERTA` | Manual |
| | | | **Total HU-23 relacionado existente (1 test compartido con HU-13)** | **15** |

Pruebas: `test/unitaria/reabrir_reporte_test.dart`, `test/interfaz/reabrir_reporte_screen_test.dart`, `test/interfaz/reabierta_screen_test.dart` y las aserciones de elegibilidad en `test/interfaz/detalle_incidencia_screen_test.dart`.

## TARJETAS COMPLEMENTARIAS DEL SPRINT 4

### HU-14 — CONSULTAR INCIDENCIAS ASIGNADAS (mejoras #75, #74, #76)

| Historia de Usuario / Tarjeta | ¿Qué comprueba? | Tipo | Criterio de Aprobación | Tests |
| --- | --- | --- | --- | ---: |
| HU-14 / #75 / #74 | Carga de asignadas, páginas, conteos por filtro y distancias | Unitaria | El mapa representa todas las asignadas con coordenadas; filtros Alta/En proceso y selección se reflejan correctamente | 6 |
| HU-14 / #75 / #74 | Pines por prioridad, posición actual, selección, ficha y navegación a D2 | Interfaz | Al tocar un pin se muestra folio/tipo/prioridad/distancia; Ver detalle abre la incidencia correcta | 5 |
| HU-14 / #75 / #74 | Iniciar atención desde la ficha del mapa, lista vacía y error con reintento | Interfaz | Se solicita confirmación, se ejecuta una sola vez, y los estados vacíos/de error tienen respuesta apropiada | Incluidos en los 5 de interfaz |
| HU-14 / #75 / #74 | Recuperar GPS al centrar y preservar última ubicación válida | Unitaria / dispositivo real | Sin GPS inicial se puede reintentar; en teléfono se valida permiso/ubicación real y centrado | 1 unitario + manual |
| HU-14 / #75 / #76 | Minimapa en B4, C2, D2 y E4 | Interfaz | El minimapa mide 160 px, tiene marcador en las coordenadas del reporte y no admite gestos; las cuatro pantallas lo muestran donde corresponde | 1 widget + 4 pruebas de pantalla relacionadas |
| HU-14 / #75 / #74 / #76 | Mapa de Google, tiles, controles y ubicación física | Dispositivo real | En el dispositivo se carga el mapa real; marcador, centro, controles y coordenadas corresponden a la incidencia | Manual |
| | | | **Total automatizado relacionado en la rama** | **22** |

Pruebas: `test/unitaria/mapa_asignadas_viewmodel_test.dart`, `test/interfaz/mapa_asignadas_screen_test.dart`, `test/interfaz/mapa_incidencias_test.dart`, `test/interfaz/mini_mapa_test.dart`, `test/interfaz/detalle_incidencia_screen_test.dart` y `test/interfaz/revision_reporte_screen_test.dart`. Los tests de detalle se comparten con HU-11/HU-13; no sumar dos veces.

### Reglas visuales y compartidas de mapas

`MapaIncidencias` comprueba pines por prioridad, marcador de posición, círculos, selección y respuesta al toque. Los mapas dibujados por `GoogleMap` en widget tests no verifican tiles, clave/API, permisos ni GPS reales; esos puntos van en la prueba manual física.

## Resumen del Sprint 4

| Bloque / HU | Tests automatizados existentes relacionados |
| --- | ---: |
| HU-12 — Recibir notificaciones | 12 |
| HU-13 — Confirmar resolución | 5 |
| HU-18 — Filtrar incidencias / zona | 14 |
| HU-20 — Consultar incidencias prioritarias y panel | 7 |
| HU-23 — Reabrir una incidencia | 15 (2 se comparten con HU-13) |
| HU-14 — Mapas de asignadas y minimapas (#74 / #76) | 21 |
| **Ejecución dirigida de suites Sprint 4 (anterior)** | **70 pasaron; validación focalizada posterior HU-18/HU-20: 19 pasaron** |
| **Suite completa `flutter test`** | **243 pasaron** |

Los conteos por HU describen pruebas relacionadas y tienen solapamientos: detalle, notificaciones y mapas reutilizan widgets/casos entre historias. No sumarlos como si fueran casos exclusivos. El 29 de noviembre de 2026, la ejecución dirigida terminó con **70 pruebas aprobadas** y la suite completa `flutter test` terminó con **237 aprobadas**, ambas con `All tests passed!`. El 30 de noviembre pasaron **19 pruebas focalizadas** de HU-18/HU-20, la suite completa `flutter test` terminó con **243 aprobadas** (`All tests passed!`). La verificación del ciclo con backend real debe registrar resultado y evidencia. El recorrido integrado de los tres roles no forma parte de este documento.

## Correspondencia con tarjetas del tablero

| Issue / PR | Tarjeta | HUs / alcance que cubre | Estado |
| --- | --- | --- | --- |
| #65 | HU-12 — Recibir notificaciones | HU-12 | Done |
| #60 | HU-20 — Consultar incidencias prioritarias | HU-20 | Done |
| #66 / #71 / PR #82 | HU-13 — Validar / confirmar resolución | HU-13 | #66 y #71 Done; PR #82 merged |
| #68 | HU-18 — Filtrar incidencias | HU-18 | Backlog; progreso 1/1 (100%) |
| #69 / #72 / PR #83 | HU-23 — Reabrir una incidencia no resuelta | HU-23 | #69 y #72 Done; implementación integrada |
| #73 / PR #86 | Filtro por zona | HU-18 / E3 | Done; se refleja como 1/1 en #68 |
| #74 / PR #85 | Mapa de asignadas | HU-14 / D5 | Done |
| #75 | Mejoras HU-14 | HU-14 / mapas | Done; 2/2 sub-issues completados |
| #76 / PR #85 | Minimapas | B4, C2, D2, E4 | Done |
| #79 | Plan de pruebas del Sprint 4 y recorrido | Plan y pruebas por historia; recorrido integrado gestionado aparte | In progress |

## ¿Qué queda fuera?

- Pruebas internas del servidor/SQL, reglas de Firebase Console y procesos externos, salvo la comprobación observable de entrega push en los dispositivos.
- Validación de tiles/API de Google Maps y GPS/cámara/FCM físicos mediante widget tests; se valida en teléfonos reales.
- Ejecución de la política programada de cierre automático a los siete días (RF-29), que pertenece al backend y no se simula en este plan móvil.
- Recorrido integrado de Ciudadano, Administrador y Operativo en tres teléfonos; se documenta y ejecuta fuera de este plan como parte separada de #79.

## ANEXOS

### Tipos

| Prueba | ¿Qué es? | Herramienta |
| --- | --- | --- |
| Unitaria | Función, validador, entidad, repositorio o ViewModel aislado | `flutter_test` + `mocktail` + `http_mock_adapter` |
| Interfaz | Widget/pantalla: renderizado, textos, `Key`, diálogos, gestos y rutas | `testWidgets` |
| Integración | Varias pantallas/servicios colaborando con dependencias simuladas o backend de prueba | `flutter_test` / pruebas de integración |
| Dispositivo real (manual) | Comprobación puntual de un criterio que dependa de cámara, GPS, mapas o FCM reales | Teléfono(s) físico(s) según el caso |

### Reglas de negocio verificadas en este sprint

| ID | Regla | HUs / tarjetas |
| --- | --- | --- |
| RN-05 | Restricción y aislamiento de acciones y vistas según el rol autenticado | HU-12, HU-13, HU-18, HU-20, HU-23 |
| RN-09 | Captura de evidencia principal y de solución en vivo desde cámara | Fuera de las pruebas específicas de HU-12 a HU-23 |
| RN-10 | Asociación de coordenadas GPS durante la captura | HU-18, #74, #76 |
| RN-13 | Clasificación/consulta prioritaria y prioridad alta por reapertura | HU-20, HU-23 |
| RN-14 | Transiciones válidas (`PENDIENTE` → `ASIGNADA` → `EN_PROCESO` → `RESUELTA` → `REABIERTA` / `CERRADA`) | HU-13, HU-23 |
| RN-15 | Trazabilidad cronológica de asignaciones, soluciones, reaperturas y cierres | HU-13, HU-23 |
| RN-17 | Justificación de reapertura de 10–500 caracteres y máximo 2 reaperturas | HU-23 |
| RN-18 | Notificaciones de eventos sin duplicados y avisos a los roles correspondientes | HU-12, HU-23 |
