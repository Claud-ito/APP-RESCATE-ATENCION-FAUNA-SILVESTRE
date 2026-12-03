import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../modelos/rescatado.dart';

class RepositorioAlbergue {
  static const String _claveAlmacenamiento = 'expedientes_huella_alerta';

  Future<void> guardarPoblacion(List<Rescatado> poblacion) async {
    final prefs = await SharedPreferences.getInstance();
    final String datosCodificados = jsonEncode(
      poblacion.map((rescatado) => rescatado.toJson()).toList(),
    );
    final guardado = await prefs.setString(_claveAlmacenamiento, datosCodificados);
    if (!guardado) {
      throw StateError('No se pudo guardar la población del albergue.');
    }
  }

  Future<List<Rescatado>> cargarPoblacion() async {
    final prefs = await SharedPreferences.getInstance();
    final String? datosCrudos = prefs.getString(_claveAlmacenamiento);

    if (datosCrudos == null || datosCrudos.isEmpty) return [];

    final List<dynamic> decodificados = jsonDecode(datosCrudos);
    return decodificados
        .map((registro) => Rescatado.fromJson(registro))
        .toList();
  }
}
