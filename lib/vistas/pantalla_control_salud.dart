import 'dart:async';
import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../datos/modelos/rescatado.dart';
import '../estado/albergue_provider.dart';

class PantallaControlSalud extends StatefulWidget {
  const PantallaControlSalud({super.key});

  @override
  State<PantallaControlSalud> createState() => _PantallaControlSaludState();
}

class _PantallaControlSaludState extends State<PantallaControlSalud>
    with WidgetsBindingObserver {
  Timer? _cambioDeTurno;
  bool _guardando = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _programarCambioDeTurno();
  }

  void _programarCambioDeTurno() {
    _cambioDeTurno?.cancel();
    final ahora = context.read<AlbergueProvider>().horaActual;
    _cambioDeTurno = Timer(
      Rescatado.siguienteTurno(ahora).difference(ahora),
      () {
        if (!mounted) return;
        setState(() {});
        _programarCambioDeTurno();
      },
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState estado) {
    if (estado == AppLifecycleState.resumed && mounted) {
      setState(() {});
      _programarCambioDeTurno();
    }
  }

  @override
  void dispose() {
    _cambioDeTurno?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  void _avisar(String mensaje) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(mensaje)));
  }

  Future<void> _guardar(
    Future<void> Function() accion,
    String confirmacion, {
    bool volver = false,
  }) async {
    if (_guardando) return;
    setState(() => _guardando = true);
    try {
      await accion();
      if (!mounted) return;
      _avisar(confirmacion);
      if (volver) Navigator.of(context).pop(true);
    } catch (error) {
      if (mounted) {
        _avisar(
          error is StateError
              ? error.message.toString()
              : 'No se pudo guardar el cambio. Inténtalo de nuevo.',
        );
      }
    } finally {
      if (mounted) setState(() => _guardando = false);
    }
  }

  Future<void> _actualizarSalud(Rescatado rescatado) async {
    final seguimiento = await showDialog<({double peso, String estado})>(
      context: context,
      builder: (context) => _DialogoSeguimiento(rescatado: rescatado),
    );
    if (!mounted || seguimiento == null) return;
    await _guardar(
      () => context.read<AlbergueProvider>().actualizarSeguimientoClinico(
        idRescatado: rescatado.id,
        nuevoPesoKg: seguimiento.peso,
        nuevoEstadoNutricional: seguimiento.estado,
      ),
      'Seguimiento clínico actualizado.',
    );
  }

  Future<void> _darDeBaja(Rescatado rescatado) async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Dar de baja el expediente'),
        content: Text(
          '¿Eliminar el expediente de ${rescatado.aliasEspecie}? '
          'Se borrarán su foto, punto de hallazgo y seguimiento. '
          'Esta acción no se puede deshacer.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Eliminar expediente'),
          ),
        ],
      ),
    );
    if (!mounted || confirmar != true) return;
    await _guardar(
      () => context.read<AlbergueProvider>().darDeBajaRescatado(rescatado.id),
      'Expediente dado de baja.',
      volver: true,
    );
  }

  Widget _foto(Rescatado rescatado) {
    final sinFoto = ColoredBox(
      color: Colors.grey.shade200,
      child: const Center(
        child: Icon(Icons.pets, size: 72, semanticLabel: 'Foto no disponible'),
      ),
    );
    try {
      final foto = base64Decode(rescatado.fotoBase64);
      if (foto.isEmpty) return sinFoto;
      return Image.memory(
        foto,
        fit: BoxFit.cover,
        semanticLabel: 'Foto de ${rescatado.aliasEspecie}',
        errorBuilder: (context, error, stackTrace) => sinFoto,
      );
    } on FormatException {
      return sinFoto;
    }
  }

  String _hora(DateTime fecha) =>
      '${fecha.hour.toString().padLeft(2, '0')}:'
      '${fecha.minute.toString().padLeft(2, '0')}';

  String _fechaRacion(String? fecha) {
    final registrada = DateTime.tryParse(fecha ?? '')?.toLocal();
    if (registrada == null) return 'Sin raciones registradas';
    return '${registrada.day.toString().padLeft(2, '0')}/'
        '${registrada.month.toString().padLeft(2, '0')}/'
        '${registrada.year} a las ${_hora(registrada)}';
  }

  @override
  Widget build(BuildContext context) {
    final albergue = context.watch<AlbergueProvider>();
    final argumento = ModalRoute.of(context)?.settings.arguments;
    final id = argumento is Rescatado ? argumento.id : null;
    final coincidencias = albergue.poblacion.where((r) => r.id == id);
    final rescatado = coincidencias.isEmpty ? null : coincidencias.first;

    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 80,
        title: const Text('Control de Alimentación y Salud', maxLines: 2),
      ),
      body: rescatado == null
          ? const Center(child: Text('El expediente ya no está disponible.'))
          : SafeArea(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 900),
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: _expediente(albergue, rescatado),
                    ),
                  ),
                ),
              ),
            ),
    );
  }

  List<Widget> _expediente(AlbergueProvider albergue, Rescatado rescatado) {
    final ahora = albergue.horaActual;
    final racionEntregada = rescatado.recibioRacionEnTurno(ahora);
    final inicio = Rescatado.inicioDelTurno(ahora);
    final siguiente = Rescatado.siguienteTurno(ahora);
    final fin = siguiente.day == inicio.day ? _hora(siguiente) : '24:00';

    return [
      Text(
        rescatado.aliasEspecie,
        style: Theme.of(context).textTheme.headlineSmall,
      ),
      const SizedBox(height: 16),
      ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: SizedBox(height: 280, child: _foto(rescatado)),
      ),
      const SizedBox(height: 16),
      Text('Expediente: ${rescatado.id}'),
      Text('Edad aproximada: ${rescatado.edadAproximada}'),
      Text('Peso actual: ${rescatado.pesoKg.toStringAsFixed(2)} kg'),
      Text('Estado nutricional: ${rescatado.estadoNutricional}'),
      const SizedBox(height: 12),
      Text(
        'Punto de hallazgo: '
        '${rescatado.latitudHallazgo.toStringAsFixed(6)}, '
        '${rescatado.longitudHallazgo.toStringAsFixed(6)}',
      ),
      const SizedBox(height: 12),
      Text(
        'Observaciones clínicas',
        style: Theme.of(context).textTheme.titleMedium,
      ),
      Text(rescatado.observacionesClinicas),
      const SizedBox(height: 16),
      if (rescatado.requiereDietaEspecial)
        Card(
          color: Colors.amber.shade100,
          child: const Padding(
            padding: EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.warning_amber_rounded, color: Colors.brown),
                SizedBox(height: 8),
                Text(
                  'Dieta especial cada 6 horas',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                Text(
                  'El peso es menor a 2 kg o el estado es Desnutrido. '
                  'La aprobación de Hogar Temporal está bloqueada.',
                ),
              ],
            ),
          ),
        ),
      const SizedBox(height: 8),
      OutlinedButton.icon(
        onPressed: _guardando ? null : () => _actualizarSalud(rescatado),
        icon: const Icon(Icons.monitor_weight_outlined),
        label: const Text('Actualizar peso y estado nutricional'),
      ),
      const Divider(height: 32),
      Text('Ración Diaria', style: Theme.of(context).textTheme.titleLarge),
      Text('Turno actual: ${_hora(inicio)} – $fin'),
      Text('Última ración: ${_fechaRacion(rescatado.horaUltimaRacion)}'),
      const SizedBox(height: 12),
      FilledButton.icon(
        onPressed: _guardando || racionEntregada || rescatado.enHogarTemporal
            ? null
            : () => _guardar(
                () => albergue.registrarRacionDiaria(rescatado.id),
                'Ración del turno registrada.',
              ),
        icon: Icon(racionEntregada ? Icons.check_circle : Icons.restaurant),
        label: Text(
          racionEntregada ? 'Ración entregada' : 'Registrar ración del turno',
        ),
      ),
      if (racionEntregada && !rescatado.enHogarTemporal)
        Text(
          'Próximo turno: ${_hora(siguiente)}. No se permite una doble ración.',
        ),
      const Divider(height: 32),
      Text('Hogar Temporal', style: Theme.of(context).textTheme.titleLarge),
      if (rescatado.enHogarTemporal)
        const Text('En hogar temporal. Caso cerrado.')
      else if (!rescatado.aptoHogarTemporal)
        const Text(
          'Para aprobar se requiere un peso de al menos 2 kg y estado Saludable.',
        )
      else
        const Text('El rescatado está listo para Hogar Temporal.'),
      const SizedBox(height: 8),
      FilledButton.icon(
        onPressed:
            _guardando ||
                !rescatado.aptoHogarTemporal ||
                rescatado.enHogarTemporal
            ? null
            : () => _guardar(
                () => albergue.aprobarHogarTemporal(rescatado.id),
                'Hogar Temporal aprobado.',
              ),
        icon: const Icon(Icons.home_outlined),
        label: Text(
          rescatado.enHogarTemporal
              ? 'Hogar Temporal aprobado'
              : 'Aprobar Hogar Temporal',
        ),
      ),
      const SizedBox(height: 24),
      TextButton.icon(
        style: TextButton.styleFrom(
          foregroundColor: Theme.of(context).colorScheme.error,
        ),
        onPressed: _guardando ? null : () => _darDeBaja(rescatado),
        icon: const Icon(Icons.delete_outline),
        label: const Text('Dar de baja el expediente'),
      ),
      if (_guardando)
        const LinearProgressIndicator(semanticsLabel: 'Guardando cambios'),
    ];
  }
}

class _DialogoSeguimiento extends StatefulWidget {
  const _DialogoSeguimiento({required this.rescatado});
  final Rescatado rescatado;

  @override
  State<_DialogoSeguimiento> createState() => _DialogoSeguimientoState();
}

class _DialogoSeguimientoState extends State<_DialogoSeguimiento> {
  final _formulario = GlobalKey<FormState>();
  late final _peso = TextEditingController(
    text: widget.rescatado.pesoKg.toString(),
  );
  late String _estado = widget.rescatado.estadoNutricional;

  double? _leerPeso() =>
      double.tryParse(_peso.text.trim().replaceAll(',', '.'));

  @override
  void dispose() {
    _peso.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Actualizar seguimiento clínico'),
    scrollable: true,
    content: SizedBox(
      width: 420,
      child: Form(
        key: _formulario,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextFormField(
              controller: _peso,
              decoration: const InputDecoration(labelText: 'Peso actual (kg)'),
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              validator: (_) {
                final peso = _leerPeso();
                return peso == null || !peso.isFinite || peso <= 0
                    ? 'Ingresa un peso válido mayor a 0 kg.'
                    : null;
              },
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              initialValue: _estado,
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: 'Estado nutricional',
              ),
              items: const [
                DropdownMenuItem(
                  value: 'Desnutrido',
                  child: Text('Desnutrido'),
                ),
                DropdownMenuItem(
                  value: 'En recuperación',
                  child: Text('En recuperación'),
                ),
                DropdownMenuItem(value: 'Saludable', child: Text('Saludable')),
              ],
              onChanged: (estado) => setState(() => _estado = estado!),
            ),
            const SizedBox(height: 12),
            const Text(
              'La dieta especial y la opción de Hogar Temporal se recalculan al guardar.',
            ),
          ],
        ),
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancelar'),
      ),
      FilledButton(
        onPressed: () {
          if (_formulario.currentState!.validate()) {
            Navigator.pop(context, (peso: _leerPeso()!, estado: _estado));
          }
        },
        child: const Text('Guardar seguimiento'),
      ),
    ],
  );
}
