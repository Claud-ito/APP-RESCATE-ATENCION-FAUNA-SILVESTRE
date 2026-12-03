/// Error controlado de GPS o cámara (permiso rechazado, GPS apagado, etc.).
///
/// Lleva un [mensaje] explicativo en español para mostrarlo al usuario y,
/// cuando aplica, una acción para abrir los ajustes del sistema.
class ErrorDispositivo implements Exception {
  const ErrorDispositivo(this.mensaje, {this.abrirAjustes});

  final String mensaje;
  final Future<bool> Function()? abrirAjustes;

  @override
  String toString() => 'ErrorDispositivo: $mensaje';
}
