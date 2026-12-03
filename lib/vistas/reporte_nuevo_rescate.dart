import 'dart:convert';
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../datos/dispositivo/error_dispositivo.dart';
import '../datos/dispositivo/servicio_camara.dart';
import '../datos/dispositivo/servicio_ubicacion.dart';
import '../datos/modelos/rescatado.dart';
import '../estado/albergue_provider.dart';
import 'componentes/aviso_permiso.dart';

typedef PuntoDeHallazgo = ({double latitud, double longitud});
typedef CapturarEvidencia<T> = Future<T?> Function();

class ReporteNuevoRescate extends StatefulWidget {
  const ReporteNuevoRescate({
    super.key,
    this.capturarFoto,
    this.capturarUbicacion,
  });

  final CapturarEvidencia<Uint8List>? capturarFoto;
  final CapturarEvidencia<PuntoDeHallazgo>? capturarUbicacion;

  @override
  State<ReporteNuevoRescate> createState() => _ReporteNuevoRescateState();
}

class _ReporteNuevoRescateState extends State<ReporteNuevoRescate> {
  static const _estadosNutricionales = [
    'Desnutrido',
    'En recuperación',
    'Saludable',
  ];

  final _formulario = GlobalKey<FormState>();
  final _aliasEspecie = TextEditingController();
  final _edad = TextEditingController();
  final _peso = TextEditingController();
  final _observaciones = TextEditingController();
  String? _estadoNutricional;
  Uint8List? _foto;
  PuntoDeHallazgo? _ubicacion;
  bool _capturando = false;
  bool _guardando = false;
  bool _intentoGuardar = false;

  double? _leerPeso() =>
      double.tryParse(_peso.text.trim().replaceAll(',', '.'));

  @override
  void dispose() {
    _aliasEspecie.dispose();
    _edad.dispose();
    _peso.dispose();
    _observaciones.dispose();
    super.dispose();
  }

  void _avisar(String mensaje) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(mensaje)));
  }

  Future<void> _capturar<T>(
    CapturarEvidencia<T> capturar,
    ValueChanged<T> recibir,
    String error,
  ) async {
    setState(() => _capturando = true);
    var reintentar = false;
    try {
      final evidencia = await capturar();
      if (mounted && evidencia != null) setState(() => recibir(evidencia));
    } on ErrorDispositivo catch (fallo) {
      // Permiso rechazado o GPS apagado: se explica y se deja reintentar.
      if (mounted) reintentar = await mostrarAvisoDePermiso(context, fallo);
    } catch (_) {
      if (mounted) _avisar(error);
    } finally {
      if (mounted) setState(() => _capturando = false);
    }
    if (reintentar && mounted) await _capturar(capturar, recibir, error);
  }

  Future<void> _guardar() async {
    if (_guardando || _capturando) return;

    setState(() => _intentoGuardar = true);
    final camposValidos = _formulario.currentState!.validate();
    final foto = _foto;
    final ubicacion = _ubicacion;
    if (foto == null || foto.isEmpty || ubicacion == null) {
      _avisar('Completa la evidencia del rescate antes de guardar.');
      return;
    }
    if (!camposValidos) return;

    final rescatado = Rescatado(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      aliasEspecie: _aliasEspecie.text.trim(),
      edadAproximada: _edad.text.trim(),
      pesoKg: _leerPeso()!,
      estadoNutricional: _estadoNutricional!,
      observacionesClinicas: _observaciones.text.trim(),
      latitudHallazgo: ubicacion.latitud,
      longitudHallazgo: ubicacion.longitud,
      fotoBase64: base64Encode(foto),
    );
    setState(() => _guardando = true);
    try {
      await context.read<AlbergueProvider>().registrarRescatado(rescatado);
      if (!mounted) return;
      _avisar('El rescate se guardó correctamente.');
      final navegador = Navigator.of(context);
      if (navegador.canPop()) {
        navegador.pop(true);
      } else {
        _formulario.currentState!.reset();
        _aliasEspecie.clear();
        _edad.clear();
        _peso.clear();
        _observaciones.clear();
        setState(() {
          _estadoNutricional = null;
          _foto = null;
          _ubicacion = null;
          _intentoGuardar = false;
        });
      }
    } catch (_) {
      if (mounted)
        _avisar('No se pudo guardar el rescate. Inténtalo de nuevo.');
    } finally {
      if (mounted) setState(() => _guardando = false);
    }
  }

  Widget _campoObligatorio(
    TextEditingController controlador,
    String etiqueta,
    String mensaje, {
    int lineas = 1,
  }) {
    return TextFormField(
      controller: controlador,
      enabled: !_guardando,
      maxLines: lineas,
      decoration: InputDecoration(labelText: etiqueta),
      validator: (valor) => (valor ?? '').trim().isEmpty ? mensaje : null,
    );
  }

  @override
  Widget build(BuildContext context) {
    // Por defecto se usan la cámara y el GPS reales del dispositivo.
    final capturarFoto =
        widget.capturarFoto ?? ServicioCamara.capturarFotoRescatado;
    final capturarUbicacion =
        widget.capturarUbicacion ?? ServicioUbicacion.capturarPuntoDeHallazgo;
    final tieneFoto = _foto?.isNotEmpty ?? false;
    final tieneUbicacion = _ubicacion != null;
    final ocupado = _capturando || _guardando;

    return Scaffold(
      appBar: AppBar(title: const Text('Reporte de Nuevo Rescate')),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: Form(
              key: _formulario,
              autovalidateMode: _intentoGuardar
                  ? AutovalidateMode.onUserInteraction
                  : AutovalidateMode.disabled,
              child: ListView(
                padding: const EdgeInsets.all(24),
                children: [
                  _campoObligatorio(
                    _aliasEspecie,
                    'Especie o alias',
                    'Ingresa la especie o el alias del rescatado.',
                  ),
                  _campoObligatorio(
                    _edad,
                    'Edad aproximada',
                    'Ingresa la edad aproximada del rescatado.',
                  ),
                  TextFormField(
                    controller: _peso,
                    enabled: !_guardando,
                    decoration: const InputDecoration(labelText: 'Peso (kg)'),
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    validator: (valor) {
                      if ((valor ?? '').trim().isEmpty)
                        return 'Ingresa el peso.';
                      final peso = _leerPeso();
                      if (peso == null || !peso.isFinite)
                        return 'Ingresa un peso válido.';
                      if (peso <= 0) return 'El peso debe ser mayor a 0 kg.';
                      return null;
                    },
                  ),
                  DropdownButtonFormField<String>(
                    decoration: const InputDecoration(
                      labelText: 'Estado nutricional',
                    ),
                    items: _estadosNutricionales.map((estado) {
                      return DropdownMenuItem(
                        value: estado,
                        child: Text(estado),
                      );
                    }).toList(),
                    onChanged: _guardando
                        ? null
                        : (estado) => _estadoNutricional = estado,
                    validator: (estado) => estado == null
                        ? 'Selecciona el estado nutricional.'
                        : null,
                  ),
                  _campoObligatorio(
                    _observaciones,
                    'Observaciones clínicas',
                    'Ingresa las observaciones clínicas.',
                    lineas: 3,
                  ),
                  const SizedBox(height: 24),
                  Text(
                    'Evidencia del rescate',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const Text('Se requieren una foto y el punto de hallazgo.'),
                  OutlinedButton.icon(
                    icon: Icon(
                      tieneFoto ? Icons.check : Icons.photo_camera_outlined,
                    ),
                    label: Text(
                      tieneFoto
                          ? 'Foto capturada'
                          : 'Capturar foto del rescatado',
                    ),
                    onPressed: ocupado || capturarFoto == null
                        ? null
                        : () => _capturar(
                            capturarFoto,
                            (foto) {
                              if (foto.isNotEmpty) _foto = foto;
                            },
                            'No se pudo capturar la foto. Inténtalo de nuevo.',
                          ),
                  ),
                  if (tieneFoto)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: Image.memory(
                          _foto!,
                          height: 180,
                          fit: BoxFit.cover,
                        ),
                      ),
                    ),
                  if (_intentoGuardar && !tieneFoto)
                    const _ErrorEvidencia('Falta la foto del rescatado.'),
                  OutlinedButton.icon(
                    icon: Icon(
                      tieneUbicacion ? Icons.check : Icons.location_on_outlined,
                    ),
                    label: Text(
                      tieneUbicacion
                          ? 'Punto de hallazgo capturado'
                          : 'Capturar ubicación del rescate',
                    ),
                    onPressed: ocupado || capturarUbicacion == null
                        ? null
                        : () => _capturar(
                            capturarUbicacion,
                            (punto) {
                              if (punto.latitud.abs() <= 90 &&
                                  punto.longitud.abs() <= 180) {
                                _ubicacion = punto;
                              } else {
                                _avisar(
                                  'Las coordenadas del punto de hallazgo no son válidas.',
                                );
                              }
                            },
                            'No se pudo capturar la ubicación. Inténtalo de nuevo.',
                          ),
                  ),
                  if (_ubicacion != null)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Text(
                        'Latitud: ${_ubicacion!.latitud.toStringAsFixed(6)}\n'
                        'Longitud: ${_ubicacion!.longitud.toStringAsFixed(6)}',
                      ),
                    ),
                  if (_intentoGuardar && !tieneUbicacion)
                    const _ErrorEvidencia('Falta el punto de hallazgo.'),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: ocupado ? null : _guardar,
                    child: Text(_guardando ? 'Guardando…' : 'Guardar rescate'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ErrorEvidencia extends StatelessWidget {
  const _ErrorEvidencia(this.mensaje);

  final String mensaje;

  @override
  Widget build(BuildContext context) {
    return Text(
      mensaje,
      style: TextStyle(color: Theme.of(context).colorScheme.error),
    );
  }
}
