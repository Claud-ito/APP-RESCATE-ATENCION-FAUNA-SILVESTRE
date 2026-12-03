import 'package:material_ui/material_ui.dart';

import '../../datos/dispositivo/error_dispositivo.dart';

/// Explica por qué falló la cámara o el GPS y deja reintentar sin cerrar la app.
/// Devuelve `true` si el usuario pide reintentar.
Future<bool> mostrarAvisoDePermiso(
  BuildContext context,
  ErrorDispositivo fallo,
) async {
  final abrirAjustes = fallo.abrirAjustes;
  final reintentar = await showDialog<bool>(
    context: context,
    builder: (contexto) => AlertDialog(
      title: const Text('Permiso necesario'),
      content: Text(fallo.mensaje),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(contexto).pop(false),
          child: const Text('Ahora no'),
        ),
        if (abrirAjustes != null)
          TextButton(
            onPressed: () => abrirAjustes(),
            child: const Text('Abrir ajustes'),
          ),
        FilledButton(
          onPressed: () => Navigator.of(contexto).pop(true),
          child: const Text('Reintentar'),
        ),
      ],
    ),
  );
  return reintentar ?? false;
}
