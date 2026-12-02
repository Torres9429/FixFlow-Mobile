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
    test('Carga asignadas, totales por filtro y calcula distancia en km como D1', () async {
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
      // Mismo formato que D1 aunque esté a menos de 1 km: bache131 a ~370 m → «a 0.4 km»
      expect(vm.distancia(DatosDemo.bache131), 'a 0.4 km');
      expect(vm.distanciaCorta(DatosDemo.bache131), '0.4 km');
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

    test('Si el GPS no respondió al abrir, se puede volver a pedir y no se pierde la posición', () async {
      final respuestas = <Coordenada?>[null, const Coordenada(18.922, -99.234), null];
      when(() => mockUbicacion.posicionActual()).thenAnswer((_) async => respuestas.removeAt(0));
      when(() => mockOperativo.asignadas(pagina: 0)).thenAnswer(
        (_) async => Result.ok(Pagina(contenido: [DatosDemo.bache131], numero: 0, totalPaginas: 1)),
      );
      final vm = MapaAsignadasViewModel(
        operativoRepository: mockOperativo,
        ubicacionRepository: mockUbicacion,
        direccionRepository: mockDireccion,
      );

      await vm.iniciar();
      await Future<void>.delayed(Duration.zero);
      expect(vm.posicion, isNull);
      expect(vm.distancia(DatosDemo.bache131), isNull);

      // Por ejemplo, al tocar «Centrar» después de encender la ubicación
      await vm.actualizarPosicion();
      expect(vm.posicion, isNotNull);
      expect(vm.distancia(DatosDemo.bache131), isNotNull);

      // Si un intento posterior falla, se queda la última posición buena
      await vm.actualizarPosicion();
      expect(vm.posicion, isNotNull);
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
