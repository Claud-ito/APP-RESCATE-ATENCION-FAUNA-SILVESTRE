import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:huella_alerta_sm_se_js_jg_sa/datos/modelos/rescatado.dart';
import 'package:huella_alerta_sm_se_js_jg_sa/estado/albergue_provider.dart';
import 'package:huella_alerta_sm_se_js_jg_sa/main.dart';
import 'package:huella_alerta_sm_se_js_jg_sa/vistas/pantalla_poblacion.dart';
import 'package:huella_alerta_sm_se_js_jg_sa/vistas/reporte_nuevo_rescate.dart';

const fotoPrueba =
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVQIHWP4z8DwHwAF'
    'gAI/ScLbtAAAAABJRU5ErkJggg==';

Rescatado crearRescatado({
  String nombre = 'Luna - Perro',
  double peso = 1.5,
  String estado = 'Desnutrido',
  String foto = fotoPrueba,
}) {
  return Rescatado(
    id: nombre,
    aliasEspecie: nombre,
    edadAproximada: '1 año',
    pesoKg: peso,
    latitudHallazgo: -17.7833,
    longitudHallazgo: -63.1821,
    fotoBase64: foto,
    estadoNutricional: estado,
    observacionesClinicas: 'En observación',
  );
}

Future<AlbergueProvider> abrirAlbergue(
  WidgetTester tester,
  List<Rescatado> rescatados, {
  Size pantalla = const Size(400, 1000),
  Widget aplicacion = const HuellaAlertaApp(),
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = pantalla;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  SharedPreferences.setMockInitialValues({
    'expedientes_huella_alerta': jsonEncode(
      rescatados.map((rescatado) => rescatado.toJson()).toList(),
    ),
  });
  final albergue = AlbergueProvider();
  await albergue.inicializarAlbergue();
  await tester.pumpWidget(
    ChangeNotifierProvider.value(value: albergue, child: aplicacion),
  );
  await tester.pumpAndSettle();
  return albergue;
}

void main() {
  testWidgets('Muestra el albergue vacío y permite ir al registro y volver', (
    tester,
  ) async {
    await abrirAlbergue(tester, []);
    expect(find.text('Rescatados: 0'), findsOneWidget);
    expect(find.text('Todavía no hay rescatados registrados.'), findsOneWidget);

    await tester.tap(find.text('Registrar nuevo rescate'));
    await tester.pumpAndSettle();
    expect(find.text('Reporte de Nuevo Rescate'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Población del Albergue'), findsOneWidget);
  });

  testWidgets('Muestra resumen, datos y fotos Base64 de los rescatados', (
    tester,
  ) async {
    await abrirAlbergue(tester, [
      crearRescatado(),
      crearRescatado(nombre: 'Milo - Gato', peso: 3, estado: 'Saludable'),
    ]);
    expect(find.text('Rescatados: 2'), findsOneWidget);
    expect(find.text('Dieta especial: 1'), findsOneWidget);
    expect(find.text('Listos para hogar: 1'), findsOneWidget);
    expect(find.text('Peso: 1.5 kg'), findsOneWidget);
    expect(
      find.text('Punto de hallazgo: -17.7833, -63.1821'),
      findsNWidgets(2),
    );
    expect(find.text('Dieta especial cada 6 horas'), findsOneWidget);
    expect(find.byType(Image), findsNWidgets(2));
    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is Icon && widget.semanticLabel == 'Foto no disponible',
      ),
      findsNothing,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('Combina búsqueda y filtro sin cambiar el resumen total', (
    tester,
  ) async {
    await abrirAlbergue(tester, [
      crearRescatado(),
      crearRescatado(nombre: 'Milo - Gato', peso: 3, estado: 'Saludable'),
    ]);
    await tester.enterText(find.byType(TextField), '  LUNA  ');
    await tester.pumpAndSettle();
    expect(find.text('Luna - Perro'), findsOneWidget);
    expect(find.text('Milo - Gato'), findsNothing);
    expect(find.text('Rescatados: 2'), findsOneWidget);

    await tester.tap(find.byType(DropdownButtonFormField<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Saludable').last);
    await tester.pumpAndSettle();
    expect(find.byType(TarjetaRescatado), findsNothing);
    expect(
      find.textContaining('No hay rescatados que coincidan'),
      findsOneWidget,
    );

    await tester.enterText(find.byType(TextField), '');
    await tester.pumpAndSettle();
    expect(find.text('Milo - Gato'), findsOneWidget);
    expect(find.text('Luna - Perro'), findsNothing);
  });

  testWidgets('Pasa el rescatado al detalle y refleja cambios al regresar', (
    tester,
  ) async {
    final albergue = await abrirAlbergue(tester, [crearRescatado()]);
    await tester.tap(find.text('Luna - Perro'));
    await tester.pumpAndSettle();
    expect(find.text('Control de Alimentación y Salud'), findsOneWidget);
    expect(find.text('Expediente: Luna - Perro'), findsOneWidget);

    await albergue.actualizarSeguimientoClinico(
      idRescatado: 'Luna - Perro',
      nuevoPesoKg: 3,
      nuevoEstadoNutricional: 'Saludable',
    );
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Peso: 3.0 kg'), findsOneWidget);
    expect(find.text('Dieta especial: 0'), findsOneWidget);
    expect(find.text('Listos para hogar: 1'), findsOneWidget);

    await albergue.darDeBajaRescatado('Luna - Perro');
    await tester.pumpAndSettle();
    expect(find.text('Rescatados: 0'), findsOneWidget);
    expect(find.text('Todavía no hay rescatados registrados.'), findsOneWidget);
  });

  testWidgets(
    'El formulario guarda y regresa al inicio con el nuevo rescatado',
    (tester) async {
      // Simulamos solo la cámara y el GPS; el formulario y el guardado son reales.
      await abrirAlbergue(
        tester,
        [],
        aplicacion: MaterialApp(
          home: const PantallaPoblacion(),
          routes: {
            '/nuevo-rescate': (context) => ReporteNuevoRescate(
              capturarFoto: () async => base64Decode(fotoPrueba),
              capturarUbicacion: () async =>
                  (latitud: -17.7833, longitud: -63.1821),
            ),
          },
        ),
      );
      await tester.tap(find.text('Registrar nuevo rescate'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField).at(0), 'Luna - Perro');
      await tester.enterText(find.byType(TextFormField).at(1), '1 año');
      await tester.enterText(find.byType(TextFormField).at(2), '1.5');
      await tester.enterText(
        find.byType(TextFormField).at(3),
        'En observación',
      );
      await tester.tap(find.byType(DropdownButtonFormField<String>));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Desnutrido').last);
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Capturar foto del rescatado'));
      await tester.tap(find.text('Capturar foto del rescatado'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Capturar ubicación del rescate'));
      await tester.tap(find.text('Capturar ubicación del rescate'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Guardar rescate'));
      await tester.tap(find.text('Guardar rescate'));
      await tester.pumpAndSettle();
      expect(find.text('Rescatados: 1'), findsOneWidget);
      expect(find.text('Luna - Perro'), findsOneWidget);
      final preferencias = await SharedPreferences.getInstance();
      expect(
        preferencias.getString('expedientes_huella_alerta'),
        contains('Luna - Perro'),
      );
    },
  );

  for (final foto in [
    '',
    'foto incorrecta',
    base64Encode([1, 2, 3]),
  ]) {
    testWidgets('Tolera una foto vacía o dañada: $foto', (tester) async {
      await abrirAlbergue(tester, [crearRescatado(foto: foto)]);
      expect(find.text('Luna - Perro'), findsOneWidget);
      expect(
        find.byWidgetPredicate(
          (widget) =>
              widget is Icon && widget.semanticLabel == 'Foto no disponible',
        ),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });
  }

  for (final pantalla in [
    const Size(320, 640),
    const Size(640, 360),
    const Size(1440, 900),
  ]) {
    testWidgets('Se adapta a ${pantalla.width} x ${pantalla.height}', (
      tester,
    ) async {
      await abrirAlbergue(tester, [
        crearRescatado(nombre: 'Luna - Perro rescatado en el centro'),
      ], pantalla: pantalla);
      await tester.scrollUntilVisible(
        find.byType(TarjetaRescatado),
        150,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      expect(find.text('Luna - Perro rescatado en el centro'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
