class Rescatado {
  final String id;
  final String aliasEspecie;
  final String edadAproximada;
  double pesoKg;
  final double latitudHallazgo;
  final double longitudHallazgo;
  final String fotoBase64; // Aquí persiste la imagen para Android y Chrome
  String estadoNutricional; // 'Desnutrido', 'En recuperación', 'Saludable'
  final String observacionesClinicas;
  bool racionEntregadaTurno;
  String? horaUltimaRacion;
  bool enHogarTemporal;

  Rescatado({
    required this.id,
    required this.aliasEspecie,
    required this.edadAproximada,
    required this.pesoKg,
    required this.latitudHallazgo,
    required this.longitudHallazgo,
    required this.fotoBase64,
    required this.estadoNutricional,
    required this.observacionesClinicas,
    this.racionEntregadaTurno = false,
    this.horaUltimaRacion,
    this.enHogarTemporal = false,
  });

  // Regla de Negocio #2: Dieta especial obligatoria
  bool get requiereDietaEspecial =>
      pesoKg < 2.0 || estadoNutricional == 'Desnutrido';

  // Regla de Negocio #2: Elegible para Hogar Temporal
  bool get aptoHogarTemporal =>
      !requiereDietaEspecial && estadoNutricional == 'Saludable';

  // Turnos locales de seis horas: 00–06, 06–12, 12–18 y 18–24.
  static DateTime inicioDelTurno(DateTime fecha) {
    final local = fecha.toLocal();
    return DateTime(local.year, local.month, local.day, local.hour ~/ 6 * 6);
  }

  static DateTime siguienteTurno(DateTime fecha) {
    final inicio = inicioDelTurno(fecha);
    return DateTime(inicio.year, inicio.month, inicio.day, inicio.hour + 6);
  }

  bool recibioRacionEnTurno(DateTime fecha) {
    final ultimaRacion = DateTime.tryParse(horaUltimaRacion ?? '')?.toLocal();
    if (!racionEntregadaTurno || ultimaRacion == null) return false;
    return !ultimaRacion.isBefore(inicioDelTurno(fecha)) &&
        ultimaRacion.isBefore(siguienteTurno(fecha));
  }

  bool get expedienteValido =>
      aliasEspecie.trim().isNotEmpty &&
      pesoKg > 0 &&
      fotoBase64.isNotEmpty &&
      (latitudHallazgo != 0.0 || longitudHallazgo != 0.0);

  Map<String, dynamic> toJson() => {
    'id': id,
    'aliasEspecie': aliasEspecie,
    'edadAproximada': edadAproximada,
    'pesoKg': pesoKg,
    'latitudHallazgo': latitudHallazgo,
    'longitudHallazgo': longitudHallazgo,
    'fotoBase64': fotoBase64,
    'estadoNutricional': estadoNutricional,
    'observacionesClinicas': observacionesClinicas,
    'racionEntregadaTurno': racionEntregadaTurno,
    'horaUltimaRacion': horaUltimaRacion,
    'enHogarTemporal': enHogarTemporal,
  };

  factory Rescatado.fromJson(Map<String, dynamic> mapa) => Rescatado(
    id: mapa['id'],
    aliasEspecie: mapa['aliasEspecie'],
    edadAproximada: mapa['edadAproximada'],
    pesoKg: (mapa['pesoKg'] as num).toDouble(),
    latitudHallazgo: (mapa['latitudHallazgo'] as num).toDouble(),
    longitudHallazgo: (mapa['longitudHallazgo'] as num).toDouble(),
    fotoBase64: mapa['fotoBase64'],
    estadoNutricional: mapa['estadoNutricional'],
    observacionesClinicas: mapa['observacionesClinicas'],
    racionEntregadaTurno: mapa['racionEntregadaTurno'] ?? false,
    horaUltimaRacion: mapa['horaUltimaRacion'],
    enHogarTemporal: mapa['enHogarTemporal'] ?? false,
  );
}
