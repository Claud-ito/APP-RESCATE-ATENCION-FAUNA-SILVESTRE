import 'package:material_ui/material_ui.dart';

import '../datos/almacenamiento/repositorio_albergue.dart';
import '../datos/modelos/rescatado.dart';

class AlbergueProvider extends ChangeNotifier {
  AlbergueProvider({
    RepositorioAlbergue? repositorio,
    DateTime Function()? reloj,
  }) : _repositorio = repositorio ?? RepositorioAlbergue(),
       _reloj = reloj ?? DateTime.now;

  final RepositorioAlbergue _repositorio;
  final DateTime Function() _reloj;
  List<Rescatado> _poblacion = [];
  Future<void> _guardadoPendiente = Future<void>.value();

  DateTime get horaActual => _reloj();

  // Resumen rápido para el encabezado de Pantalla 1 (Sebastian)
  int get totalRescatados => _poblacion.length;
  int get totalDietaEspecial =>
      _poblacion.where((r) => r.requiereDietaEspecial).length;
  int get totalListosHogarTemporal =>
      _poblacion.where((r) => r.aptoHogarTemporal && !r.enHogarTemporal).length;
  List<Rescatado> get poblacion => List.unmodifiable(_poblacion);

  Future<void> inicializarAlbergue() async {
    _poblacion = await _repositorio.cargarPoblacion();
    notifyListeners();
  }

  // Publicar solo después de guardar evita mostrar cambios que se perderían.
  // La cola también impide que dos pulsaciones dupliquen una ración.
  Future<void> _guardarCambio(void Function(List<Rescatado>) cambiar) {
    final guardado = _guardadoPendiente.then((_) async {
      final poblacionActualizada = _poblacion
          .map((rescatado) => Rescatado.fromJson(rescatado.toJson()))
          .toList();
      cambiar(poblacionActualizada);
      await _repositorio.guardarPoblacion(poblacionActualizada);
      _poblacion = poblacionActualizada;
      notifyListeners();
    });
    _guardadoPendiente = guardado.then<void>((_) {}, onError: (Object _) {});
    return guardado;
  }

  Rescatado _buscarRescatado(List<Rescatado> poblacion, String id) =>
      poblacion.firstWhere(
        (rescatado) => rescatado.id == id,
        orElse: () => throw StateError('El expediente ya no está disponible.'),
      );

  Future<void> registrarRescatado(Rescatado nuevoRescatado) =>
      _guardarCambio((poblacion) {
        poblacion.add(Rescatado.fromJson(nuevoRescatado.toJson()));
      });

  Future<void> registrarRacionDiaria(String idRescatado) =>
      _guardarCambio((poblacion) {
        final rescatado = _buscarRescatado(poblacion, idRescatado);
        final ahora = horaActual;
        if (rescatado.enHogarTemporal) {
          throw StateError('El rescatado ya se encuentra en hogar temporal.');
        }
        if (rescatado.recibioRacionEnTurno(ahora)) {
          throw StateError('La ración de este turno ya fue entregada.');
        }
        rescatado.racionEntregadaTurno = true;
        rescatado.horaUltimaRacion = ahora.toIso8601String();
      });

  Future<void> actualizarSeguimientoClinico({
    required String idRescatado,
    required double nuevoPesoKg,
    required String nuevoEstadoNutricional,
  }) => _guardarCambio((poblacion) {
    if (!nuevoPesoKg.isFinite || nuevoPesoKg <= 0) {
      throw ArgumentError('El peso debe ser un número mayor a 0 kg.');
    }
    if (!const [
      'Desnutrido',
      'En recuperación',
      'Saludable',
    ].contains(nuevoEstadoNutricional)) {
      throw ArgumentError('Selecciona un estado nutricional válido.');
    }
    final rescatado = _buscarRescatado(poblacion, idRescatado);
    rescatado.pesoKg = nuevoPesoKg;
    rescatado.estadoNutricional = nuevoEstadoNutricional;
    if (!rescatado.aptoHogarTemporal) rescatado.enHogarTemporal = false;
  });

  Future<void> darDeBajaRescatado(String idRescatado) =>
      _guardarCambio((poblacion) {
        _buscarRescatado(poblacion, idRescatado);
        poblacion.removeWhere((rescatado) => rescatado.id == idRescatado);
      });

  Future<void> aprobarHogarTemporal(String idRescatado) => _guardarCambio((
    poblacion,
  ) {
    final rescatado = _buscarRescatado(poblacion, idRescatado);
    if (!rescatado.aptoHogarTemporal) {
      throw StateError(
        'Se requiere al menos 2 kg y estado Saludable para aprobar el hogar.',
      );
    }
    rescatado.enHogarTemporal = true;
  });
}
