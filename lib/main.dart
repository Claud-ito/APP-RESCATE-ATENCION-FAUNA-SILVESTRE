import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'estado/albergue_provider.dart';
import 'vistas/pantalla_poblacion.dart';
import 'vistas/pantalla_detalle_pendiente.dart';
import 'vistas/reporte_nuevo_rescate.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final albergueProvider = AlbergueProvider();
  await albergueProvider.inicializarAlbergue();

  runApp(
    ChangeNotifierProvider.value(
      value: albergueProvider,
      child: const HuellaAlertaApp(),
    ),
  );
}

class HuellaAlertaApp extends StatelessWidget {
  const HuellaAlertaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'HuellaAlerta',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.teal),
        useMaterial3: true,
      ),
      home: const PantallaPoblacion(),
      routes: {
        '/nuevo-rescate': (context) => const ReporteNuevoRescate(),
        // Reemplazar este destino al integrar la pantalla de Sergio.
        '/detalle-rescatado': (context) => const PantallaDetallePendiente(),
      },
    );
  }
}
