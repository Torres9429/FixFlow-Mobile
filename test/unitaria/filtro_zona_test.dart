// Test tipo Unitarias: filtro por zona (HU-18) sin pantalla ni red real

import 'package:dio/dio.dart';
import 'package:fix_flow/core/result.dart';
import 'package:fix_flow/data/repositories/admin_repository_impl.dart';
import 'package:fix_flow/domain/entities/coordenada.dart';
import 'package:fix_flow/domain/entities/estado_incidencia.dart';
import 'package:fix_flow/domain/entities/incidencia_resumen.dart';
import 'package:fix_flow/domain/entities/pagina.dart';
import 'package:fix_flow/domain/entities/prioridad.dart';
import 'package:fix_flow/domain/entities/tipo_incidencia.dart';
import 'package:fix_flow/domain/entities/zona.dart';
import 'package:fix_flow/presentation/admin/incidencias/incidencias_admin_viewmodel.dart';
import 'package:fix_flow/presentation/admin/zona/filtro_zona_viewmodel.dart';
import 'package:fix_flow/presentation/core/estado_consulta.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../mocks.dart';

class _MockDio extends Mock implements Dio {}

/// Centro de las pruebas y dos puntos: uno a ~1.1 km y otro a ~11 km.
const _centro = Coordenada(18.9220, -99.2340);

IncidenciaResumen _incidencia(int id, {required double lat}) => IncidenciaResumen(
  id: id,
  folio: 'FX-2026-000$id',
  tipo: 'Bache',
  tipoCodigo: 'BACHE',
  estado: EstadoIncidencia.pendiente,
  prioridad: Prioridad.alta,
  motivoPrioridad: '',
  latitud: lat,
  longitud: _centro.longitud,
  fechaCreacion: DateTime(2026, 11, 1),
  ultimaActualizacion: DateTime(2026, 11, 1),
);

final _cerca = _incidencia(1, lat: 18.9320); // ~1.1 km al norte
final _lejos = _incidencia(2, lat: 19.0220); // ~11 km al norte

void main() {
  late MockAdminRepository mockAdmin;

  setUp(() {
    mockAdmin = MockAdminRepository();
  });

  group('HU-18: Filtrar incidencias por zona', () {
    test('La zona contiene los puntos dentro del radio y se escribe sin decimales de sobra', () {
      const zona = Zona(centro: _centro, radioKm: 2);

      expect(zona.contiene(_cerca.latitud, _cerca.longitud), isTrue);
      expect(zona.contiene(_lejos.latitud, _lejos.longitud), isFalse);
      expect(zona.etiqueta, '2 km');
      expect(const Zona(centro: _centro, radioKm: 2.5).etiqueta, '2.5 km');
    });

    test('AdminRepositoryImpl manda la zona como lat, lng y radioKm a GET /admin/incidencias', () async {
      final dio = _MockDio();
      when(
        () => dio.get<Map<String, dynamic>>('/admin/incidencias', queryParameters: any(named: 'queryParameters')),
      ).thenAnswer(
        (_) async => Response(
          data: {
            'result': {
              'content': <dynamic>[],
              'page': {'number': 0, 'totalPages': 0},
            },
            'type': 'SUCCESS',
          },
          statusCode: 200,
          requestOptions: RequestOptions(path: '/admin/incidencias'),
        ),
      );

      await AdminRepositoryImpl(dio).incidencias(zona: const Zona(centro: _centro, radioKm: 2.5));

      final parametros =
          verify(
                () => dio.get<Map<String, dynamic>>(
                  '/admin/incidencias',
                  queryParameters: captureAny(named: 'queryParameters'),
                ),
              ).captured.single
              as Map<String, dynamic>;
      expect(parametros['lat'], _centro.latitud);
      expect(parametros['lng'], _centro.longitud);
      expect(parametros['radioKm'], 2.5);
    });

    test('E3 trae todas las páginas con los filtros de E2 y cuenta las que caen dentro', () async {
      when(
        () => mockAdmin.incidencias(prioridad: Prioridad.alta, pagina: 0, tamano: 50),
      ).thenAnswer((_) async => Result.ok(Pagina(contenido: [_cerca], numero: 0, totalPaginas: 2)));
      when(
        () => mockAdmin.incidencias(prioridad: Prioridad.alta, pagina: 1, tamano: 50),
      ).thenAnswer((_) async => Result.ok(Pagina(contenido: [_lejos], numero: 1, totalPaginas: 2)));

      final vm = FiltroZonaViewModel(
        adminRepository: mockAdmin,
        filtros: (estado: null, prioridad: Prioridad.alta, tipoId: null, q: null, zona: null),
      );
      await vm.cargar();

      expect(vm.incidencias, hasLength(2));
      // Empieza en el centro del municipio con 5 km
      expect(vm.radioKm, Zona.radioInicialKm);
      expect(vm.textoConteo, '1 incidencia dentro de la zona');

      // Radio máximo (10 km): la lejana sigue fuera; con el centro entre las dos (~5 km de cada una), entran ambas
      vm.cambiarRadio(10);
      expect(vm.dentro, [_cerca]);
      vm.moverCentro(Coordenada((_cerca.latitud + _lejos.latitud) / 2, _centro.longitud));
      expect(vm.textoConteo, '2 incidencias dentro de la zona');
    });

    test('El radio va de 0.5 en 0.5 y no sale de 0.5 a 10 km', () {
      final vm = FiltroZonaViewModel(adminRepository: mockAdmin);

      vm.cambiarRadio(2.3);
      expect(vm.radioKm, 2.5);
      vm.cambiarRadio(0.1);
      expect(vm.radioKm, Zona.radioMinKm);
      vm.cambiarRadio(30);
      expect(vm.radioKm, Zona.radioMaxKm);
    });

    test('E2 combina la zona con los demás filtros y al borrarla vuelve a pedir sin zona', () async {
      final mockTipos = MockIncidenceTypeRepository();
      when(() => mockTipos.obtenerTipos()).thenAnswer((_) async => const Result.ok(<TipoIncidencia>[]));
      when(
        () => mockAdmin.incidencias(
          estado: any(named: 'estado'),
          prioridad: any(named: 'prioridad'),
          tipoId: any(named: 'tipoId'),
          q: any(named: 'q'),
          zona: any(named: 'zona'),
        ),
      ).thenAnswer((_) async => const Result.ok(Pagina(contenido: <IncidenciaResumen>[], numero: 0, totalPaginas: 1)));
      final vm = IncidenciasAdminViewModel(adminRepository: mockAdmin, tiposRepository: mockTipos);
      const zona = Zona(centro: _centro, radioKm: 3);

      await vm.cambiarPrioridad(Prioridad.alta);
      await vm.cambiarZona(zona);

      expect(vm.zona, zona);
      expect(vm.estado, isA<Listo<List<IncidenciaResumen>>>());
      verify(() => mockAdmin.incidencias(prioridad: Prioridad.alta, zona: zona)).called(1);

      await vm.cambiarZona(null);
      expect(vm.zona, isNull);
      verify(() => mockAdmin.incidencias(prioridad: Prioridad.alta)).called(2);
    });
  });
}
