import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'estado/albergue_provider.dart';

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
      home: const Scaffold(
        body: Center(child: Text('Base HuellaAlerta lista')),
      ),
    );
  }
}
