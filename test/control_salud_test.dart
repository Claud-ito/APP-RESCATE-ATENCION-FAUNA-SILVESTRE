import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:huella_alerta_sm_se_js_jg_sa/datos/almacenamiento/repositorio_albergue.dart';
import 'package:huella_alerta_sm_se_js_jg_sa/datos/modelos/rescatado.dart';
import 'package:huella_alerta_sm_se_js_jg_sa/estado/albergue_provider.dart';
import 'package:huella_alerta_sm_se_js_jg_sa/main.dart';

import 'pantalla_poblacion_test.dart' show crearRescatado;

const _clave = 'expedientes_huella_alerta';

void prepararExpediente(Rescatado rescatado) {
  SharedPreferences.setMockInitialValues({
    _clave: jsonEncode([rescatado.toJson()]),
  });
}

class _RepositorioConFallo extends RepositorioAlbergue {
  bool fallar = true;

  @override
  Future<void> guardarPoblacion(List<Rescatado> poblacion) async {
    if (fallar) throw StateError('Almacenamiento no disponible.');
    await super.guardarPoblacion(poblacion);
  }
}

Future<AlbergueProvider> abrirDetalle(
  WidgetTester tester, {
  Rescatado? rescatado,
  DateTime Function()? reloj,
  RepositorioAlbergue? repositorio,
  Size pantalla = const Size(400, 900),
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = pantalla;
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.view.resetPhysicalSize);
  prepararExpediente(rescatado ?? crearRescatado());
  final albergue = AlbergueProvider(reloj: reloj, repositorio: repositorio);
  await albergue.inicializarAlbergue();
  await tester.pumpWidget(
    ChangeNotifierProvider.value(
      value: albergue,
      child: const HuellaAlertaApp(),
    ),
  );
  await tester.pumpAndSettle();
  await tester.scrollUntilVisible(
    find.text(albergue.poblacion.single.aliasEspecie),
    150,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.tap(find.text(albergue.poblacion.single.aliasEspecie));
  await tester.pumpAndSettle();
  addTearDown(() async {
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    albergue.dispose();
  });
  return albergue;
}

Finder boton(String texto) => find.ancestor(
  of: find.text(texto),
  matching: find.byWidgetPredicate((widget) => widget is FilledButton),
);

Future<void> pulsar(WidgetTester tester, String texto) async {
  await tester.ensureVisible(find.text(texto));
  await tester.tap(find.text(texto));
  await tester.pumpAndSettle();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'Dieta y hogar respetan ambos criterios, incluido el límite de 2 kg',
    () {
      for (final caso in [
        (peso: 1.99, estado: 'Saludable', dieta: true, hogar: false),
        (peso: 2.0, estado: 'Desnutrido', dieta: true, hogar: false),
        (peso: 3.0, estado: 'En recuperación', dieta: false, hogar: false),
        (peso: 2.0, estado: 'Saludable', dieta: false, hogar: true),
      ]) {
        final rescatado = crearRescatado(peso: caso.peso, estado: caso.estado);
        expect(rescatado.requiereDietaEspecial, caso.dieta);
        expect(rescatado.aptoHogarTemporal, caso.hogar);
      }
    },
  );

  test(
    'La ración persiste y solo se desbloquea en otro turno o fecha',
    () async {
      prepararExpediente(crearRescatado());
      var ahora = DateTime(2026, 12, 3, 5, 59);
      var albergue = AlbergueProvider(reloj: () => ahora);
      await albergue.inicializarAlbergue();
      await albergue.registrarRacionDiaria('Luna - Perro');
      albergue = AlbergueProvider(reloj: () => ahora);
      await albergue.inicializarAlbergue();
      expect(albergue.poblacion.single.recibioRacionEnTurno(ahora), isTrue);
      await expectLater(
        albergue.registrarRacionDiaria('Luna - Perro'),
        throwsStateError,
      );
      ahora = DateTime(2026, 12, 3, 6);
      await albergue.registrarRacionDiaria('Luna - Perro');
      expect(
        albergue.poblacion.single.horaUltimaRacion,
        ahora.toIso8601String(),
      );
      ahora = DateTime(2026, 12, 4, 6);
      expect(albergue.poblacion.single.recibioRacionEnTurno(ahora), isFalse);
      await albergue.registrarRacionDiaria('Luna - Perro');
      ahora = DateTime(2026, 12, 4, 23, 59);
      await albergue.registrarRacionDiaria('Luna - Perro');
      ahora = DateTime(2026, 12, 5);
      expect(albergue.poblacion.single.recibioRacionEnTurno(ahora), isFalse);
    },
  );

  test('Dos solicitudes simultáneas no registran una doble ración', () async {
    prepararExpediente(crearRescatado());
    final albergue = AlbergueProvider(reloj: () => DateTime(2026, 12, 3, 10));
    await albergue.inicializarAlbergue();
    final primera = albergue.registrarRacionDiaria('Luna - Perro');
    final duplicada = albergue.registrarRacionDiaria('Luna - Perro');
    await expectLater(duplicada, throwsStateError);
    await primera;
  });

  test(
    'Valida salud y revoca la aprobación si vuelve a necesitar cuidados',
    () async {
      prepararExpediente(crearRescatado());
      final albergue = AlbergueProvider();
      await albergue.inicializarAlbergue();
      await expectLater(
        albergue.aprobarHogarTemporal('Luna - Perro'),
        throwsStateError,
      );
      for (final peso in [0.0, -1.0, double.nan, double.infinity]) {
        await expectLater(
          albergue.actualizarSeguimientoClinico(
            idRescatado: 'Luna - Perro',
            nuevoPesoKg: peso,
            nuevoEstadoNutricional: 'Saludable',
          ),
          throwsArgumentError,
        );
      }
      await albergue.actualizarSeguimientoClinico(
        idRescatado: 'Luna - Perro',
        nuevoPesoKg: 2,
        nuevoEstadoNutricional: 'Saludable',
      );
      await albergue.aprobarHogarTemporal('Luna - Perro');
      await expectLater(
        albergue.registrarRacionDiaria('Luna - Perro'),
        throwsStateError,
      );
      var recargado = AlbergueProvider();
      await recargado.inicializarAlbergue();
      expect(recargado.poblacion.single.enHogarTemporal, isTrue);
      await albergue.actualizarSeguimientoClinico(
        idRescatado: 'Luna - Perro',
        nuevoPesoKg: 1.8,
        nuevoEstadoNutricional: 'Saludable',
      );
      expect(albergue.poblacion.single.enHogarTemporal, isFalse);
      await albergue.darDeBajaRescatado('Luna - Perro');
      recargado = AlbergueProvider();
      await recargado.inicializarAlbergue();
      expect(recargado.poblacion, isEmpty);
    },
  );

  test(
    'Un fallo no altera la ración, salud, hogar ni baja y permite reintentar',
    () async {
      prepararExpediente(crearRescatado(peso: 3, estado: 'Saludable'));
      final repositorio = _RepositorioConFallo();
      final albergue = AlbergueProvider(repositorio: repositorio);
      await albergue.inicializarAlbergue();
      final antes = jsonEncode(albergue.poblacion.single.toJson());
      for (final accion in <Future<void> Function()>[
        () => albergue.registrarRacionDiaria('Luna - Perro'),
        () => albergue.actualizarSeguimientoClinico(
          idRescatado: 'Luna - Perro',
          nuevoPesoKg: 1,
          nuevoEstadoNutricional: 'Desnutrido',
        ),
        () => albergue.aprobarHogarTemporal('Luna - Perro'),
        () => albergue.darDeBajaRescatado('Luna - Perro'),
      ]) {
        await expectLater(accion(), throwsStateError);
        expect(jsonEncode(albergue.poblacion.single.toJson()), antes);
      }
      repositorio.fallar = false;
      await albergue.registrarRacionDiaria('Luna - Perro');
      expect(
        albergue.poblacion.single.recibioRacionEnTurno(albergue.horaActual),
        isTrue,
      );
    },
  );

  testWidgets(
    'Expediente, dieta y edición desbloquean hogar y actualizan el inicio',
    (tester) async {
      final albergue = await abrirDetalle(tester);
      expect(find.text('Edad aproximada: 1 año'), findsOneWidget);
      expect(find.byType(Image), findsOneWidget);
      expect(find.text('Dieta especial cada 6 horas'), findsOneWidget);
      expect(
        tester.widget<FilledButton>(boton('Aprobar Hogar Temporal')).onPressed,
        isNull,
      );
      await pulsar(tester, 'Actualizar peso y estado nutricional');
      await tester.enterText(find.byType(TextFormField), '0');
      await pulsar(tester, 'Guardar seguimiento');
      expect(find.text('Ingresa un peso válido mayor a 0 kg.'), findsOneWidget);
      await tester.enterText(find.byType(TextFormField), '2,5');
      await tester.tap(find.byType(DropdownButtonFormField<String>));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Saludable').last);
      await tester.pumpAndSettle();
      await pulsar(tester, 'Guardar seguimiento');
      expect(find.text('Dieta especial cada 6 horas'), findsNothing);
      expect(
        tester.widget<FilledButton>(boton('Aprobar Hogar Temporal')).onPressed,
        isNotNull,
      );
      await pulsar(tester, 'Aprobar Hogar Temporal');
      expect(find.text('En hogar temporal. Caso cerrado.'), findsOneWidget);
      expect(albergue.poblacion.single.enHogarTemporal, isTrue);
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.text('Peso: 2.5 kg'), findsOneWidget);
      expect(find.text('En hogar temporal'), findsOneWidget);
    },
  );

  testWidgets('La ración se bloquea y cambia de turno sin salir del detalle', (
    tester,
  ) async {
    var ahora = DateTime(2026, 12, 3, 5, 59, 59);
    final albergue = await abrirDetalle(tester, reloj: () => ahora);
    await pulsar(tester, 'Registrar ración del turno');
    expect(
      tester.widget<FilledButton>(boton('Ración entregada')).onPressed,
      isNull,
    );
    expect(albergue.poblacion.single.horaUltimaRacion, ahora.toIso8601String());
    ahora = DateTime(2026, 12, 3, 6);
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<FilledButton>(boton('Registrar ración del turno'))
          .onPressed,
      isNotNull,
    );
    expect(find.text('Turno actual: 06:00 – 12:00'), findsOneWidget);
  });

  testWidgets(
    'La baja pide confirmación, permite cancelar y persiste al aceptar',
    (tester) async {
      final albergue = await abrirDetalle(tester);
      await pulsar(tester, 'Dar de baja el expediente');
      await pulsar(tester, 'Cancelar');
      expect(albergue.poblacion, hasLength(1));
      await pulsar(tester, 'Dar de baja el expediente');
      await pulsar(tester, 'Eliminar expediente');
      expect(
        find.text('Todavía no hay rescatados registrados.'),
        findsOneWidget,
      );
      expect(albergue.poblacion, isEmpty);
    },
  );

  testWidgets(
    'Un error de guardado muestra el fallo y conserva el expediente',
    (tester) async {
      final albergue = await abrirDetalle(
        tester,
        repositorio: _RepositorioConFallo(),
      );
      await pulsar(tester, 'Registrar ración del turno');
      expect(find.text('Almacenamiento no disponible.'), findsOneWidget);
      expect(albergue.poblacion.single.racionEntregadaTurno, isFalse);
      expect(
        tester
            .widget<FilledButton>(boton('Registrar ración del turno'))
            .onPressed,
        isNotNull,
      );
    },
  );

  for (final pantalla in [
    const Size(320, 640),
    const Size(640, 360),
    const Size(1440, 900),
  ]) {
    testWidgets('Detalle adaptable y foto dañada en $pantalla', (tester) async {
      await abrirDetalle(
        tester,
        pantalla: pantalla,
        rescatado: crearRescatado(foto: 'foto inválida'),
      );
      expect(find.bySemanticsLabel('Foto no disponible'), findsOneWidget);
      await pulsar(tester, 'Actualizar peso y estado nutricional');
      expect(tester.takeException(), isNull);
      await pulsar(tester, 'Cancelar');
      await tester.ensureVisible(find.text('Dar de baja el expediente'));
      expect(tester.takeException(), isNull);
    });
  }
}
