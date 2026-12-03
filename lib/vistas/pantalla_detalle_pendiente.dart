import 'package:material_ui/material_ui.dart';

import '../datos/modelos/rescatado.dart';

// Destino temporal hasta que esté disponible el módulo de Sergio.
class PantallaDetallePendiente extends StatelessWidget {
  const PantallaDetallePendiente({super.key});

  @override
  Widget build(BuildContext context) {
    final rescatado = ModalRoute.of(context)!.settings.arguments as Rescatado;

    return Scaffold(
      appBar: AppBar(title: const Text('Control de Alimentación y Salud')),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Text(
          'Rescatado seleccionado: ${rescatado.aliasEspecie}\n\n'
          'El seguimiento clínico se conectará aquí cuando esté disponible '
          'el módulo de Sergio.',
        ),
      ),
    );
  }
}
