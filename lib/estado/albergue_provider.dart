import 'package:material_ui/material_ui.dart';

import '../datos/almacenamiento/repositorio_albergue.dart';
import '../datos/modelos/rescatado.dart';

class AlbergueProvider extends ChangeNotifier {
  final RepositorioAlbergue _repositorio = RepositorioAlbergue();
  List<Rescatado> _poblacion = [];

  // Resumen rápido para el encabezado de Pantalla 1 (Sebastian)
  int get totalRescatados => _poblacion.length;
  int get totalDietaEspecial =>
      _poblacion.where((r) => r.requiereDietaEspecial).length;
  int get totalListosHogarTemporal =>
      _poblacion.where((r) => r.aptoHogarTemporal && !r.enHogarTemporal).length;
  List<Rescatado> get poblacion => _poblacion;

  Future<void> inicializarAlbergue() async {
    _poblacion = await _repositorio.cargarPoblacion();
    notifyListeners();
  }

  Future<void> registrarRescatado(Rescatado nuevoRescatado) async {
    _poblacion.add(nuevoRescatado);
    try {
      await _repositorio.guardarPoblacion(_poblacion);
    } catch (_) {
      _poblacion.remove(nuevoRescatado);
      rethrow;
    }
    notifyListeners();
  }

  Future<void> registrarRacionDiaria(String idRescatado, String hora) async {
    final indice = _poblacion.indexWhere((r) => r.id == idRescatado);
    if (indice != -1) {
      _poblacion[indice].racionEntregadaTurno = true;
      _poblacion[indice].horaUltimaRacion = hora;
      await _repositorio.guardarPoblacion(_poblacion);
      notifyListeners();
    }
  }

  Future<void> actualizarSeguimientoClinico({
    required String idRescatado,
    required double nuevoPesoKg,
    required String nuevoEstadoNutricional,
  }) async {
    final indice = _poblacion.indexWhere((r) => r.id == idRescatado);
    if (indice != -1) {
      _poblacion[indice].pesoKg = nuevoPesoKg;
      _poblacion[indice].estadoNutricional = nuevoEstadoNutricional;
      await _repositorio.guardarPoblacion(_poblacion);
      notifyListeners();
    }
  }

  Future<void> darDeBajaRescatado(String idRescatado) async {
    _poblacion.removeWhere((r) => r.id == idRescatado);
    await _repositorio.guardarPoblacion(_poblacion);
    notifyListeners();
  }

// Acción de salida para Pantalla 3 (Sergio)
  Future<void> aprobarHogarTemporal(String idRescatado) async {
  final indice = _poblacion.indexWhere((r) => r.id == idRescatado);
  if (indice != -1 && _poblacion[indice].aptoHogarTemporal) {
    _poblacion[indice].enHogarTemporal = true;
    await _repositorio.guardarPoblacion(_poblacion);
    notifyListeners();
  }
}
}
