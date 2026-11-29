// Test tipo Unitarias: se prueba el ViewModel del Mapa de asignadas (D5) sin pantalla ni red real

import 'package:fix_flow/core/result.dart';
import 'package:fix_flow/data/repositories/fakes/datos_demo.dart';
import 'package:fix_flow/data/repositories/fakes/fake_operativo_repository.dart';
import 'package:fix_flow/data/repositories/fakes/fake_ubicacion_repository.dart';
import 'package:fix_flow/domain/entities/coordenada.dart';
import 'package:fix_flow/domain/entities/estado_incidencia.dart';
import 'package:fix_flow/domain/entities/incidencia_resumen.dart';
import 'package:fix_flow/domain/entities/pagina.dart';
import 'package:fix_flow/domain/entities/prioridad.dart';
import 'package:fix_flow/domain/errors/falla_red.dart';
import 'package:fix_flow/domain/repositories/direccion_repository.dart';
import 'package:fix_flow/presentation/core/estado_consulta.dart';
import 'package:fix_flow/presentation/operativo/mapa/mapa_asignadas_viewmodel.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../mocks.dart';

class _MockDireccionRepository extends Mock implements DireccionRepository {}

void main() {
  late MockOperativoRepository mockOperativo;
  late MockUbicacionRepository mockUbicacion;
  late _MockDireccionRepository mockDireccion;

  setUp(() {
    mockOperativo = MockOperativoRepository();
    mockUbicacion = MockUbicacionRepository();
    mockDireccion = _MockDireccionRepository();
  });

  group('HU-14 / D5: MapaAsignadasViewModel', () {
    test('Carga asignadas, totales por filtro y calcula distancia en metros y kilómetros', () async {
      final vm = MapaAsignadasViewModel(
        operativoRepository: FakeOperativoRepository(),
        ubicacionRepository: FakeUbicacionRepository(),
        direccionRepository: mockDireccion,
      );

      await vm.iniciar();

      expect(vm.estado, isA<Listo<List<IncidenciaResumen>>>());
      expect(vm.totalTodas, 4);
      expect(vm.totalAlta, 2);
      expect(vm.totalEnProceso, 1);
      expect(vm.posicion, isNotNull);
      // bache131 está a ~370 m del centro fake de Cuernavaca
      expect(vm.distancia(DatosDemo.bache131), matches(RegExp(r'^a \d+ m$')));
      // luminaria118 está a > 1 km del centro fake de Cuernavaca
      expect(vm.distancia(DatosDemo.luminaria118), matches(RegExp(r'^a \d+\.\d km$')));
    });

    test('Carga múltiples páginas automáticamente para mostrar todos los puntos en el mapa', () async {
      when(() => mockUbicacion.posicionActual()).thenAnswer((_) async => null);
      when(() => mockOperativo.asignadas(pagina: 0)).thenAnswer(
        (_) async => Result.ok(Pagina(contenido: [DatosDemo.bache131], numero: 0, totalPaginas: 2)),
      );
      when(() => mockOperativo.asignadas(pagina: 1)).thenAnswer(
        (_) async => Result.ok(Pagina(contenido: [DatosDemo.bache123], numero: 1, totalPaginas: 2)),
      );

      final vm = MapaAsignadasViewModel(
        operativoRepository: mockOperativo,
        ubicacionRepository: mockUbicacion,
        direccionRepository: mockDireccion,
      );

      await vm.iniciar();

      expect(vm.incidencias.map((i) => i.id), [DatosDemo.bache131.id, DatosDemo.bache123.id]);
      expect(vm.distancia(DatosDemo.bache131), isNull);
    });

    test('Cambiar filtro filtra puntos y limpia la selección si el punto ya no es visible', () async {
      when(() => mockDireccion.direccion(any(), any())).thenAnswer((_) async => 'Av. Morelos 10');

      final vm = MapaAsignadasViewModel(
        operativoRepository: FakeOperativoRepository(),
        ubicacionRepository: FakeUbicacionRepository(),
        direccionRepository: mockDireccion,
      );

      await vm.iniciar();
      await vm.seleccionar(DatosDemo.bache131.id);
      expect(vm.seleccionada?.id, DatosDemo.bache131.id);
      expect(vm.direccionSeleccionada, 'Av. Morelos 10');

      // Al volver a seleccionarla reutiliza caché sin volver a llamar a geocoding
      await vm.seleccionar(DatosDemo.bache131.id);
      verify(() => mockDireccion.direccion(any(), any())).called(1);

      // Filtrar por En proceso oculta bache131 (Asignada) y limpia selección
      vm.cambiarFiltro(FiltroMapaOperativo.enProceso);
      expect(vm.incidencias.every((i) => i.estado == EstadoIncidencia.enProceso), isTrue);
      expect(vm.seleccionada, isNull);

      vm.cambiarFiltro(FiltroMapaOperativo.alta);
      expect(vm.incidencias.every((i) => i.prioridad == Prioridad.alta), isTrue);
    });

    test('Iniciar atención actualiza el estado y recarga la lista', () async {
      final vm = MapaAsignadasViewModel(
        operativoRepository: FakeOperativoRepository(),
        ubicacionRepository: FakeUbicacionRepository(),
        direccionRepository: mockDireccion,
      );

      await vm.iniciar();
      expect(vm.totalEnProceso, 1);

      final res = await vm.iniciarAtencion(DatosDemo.bache131.id);
      expect(res, isA<Ok<void>>());
      expect(vm.totalEnProceso, 2);
    });

    test('Sin conexión cambia estado a ConError con mensaje traducido', () async {
      when(() => mockUbicacion.posicionActual()).thenAnswer((_) async => const Coordenada(18.922, -99.234));
      when(() => mockOperativo.asignadas(pagina: 0)).thenAnswer((_) async => const Result.error(SinConexion()));

      final vm = MapaAsignadasViewModel(
        operativoRepository: mockOperativo,
        ubicacionRepository: mockUbicacion,
        direccionRepository: mockDireccion,
      );

      await vm.iniciar();

      expect(vm.estado, isA<ConError<List<IncidenciaResumen>>>());
      expect((vm.estado as ConError<List<IncidenciaResumen>>).mensaje, contains('Revisa tu internet'));
    });
  });
}
