import 'dart:convert';
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../datos/modelos/rescatado.dart';
import '../estado/albergue_provider.dart';

class PantallaPoblacion extends StatefulWidget {
  const PantallaPoblacion({super.key});

  @override
  State<PantallaPoblacion> createState() => _PantallaPoblacionState();
}

class _PantallaPoblacionState extends State<PantallaPoblacion> {
  String busqueda = '';
  String estadoSeleccionado = 'Todos';

  @override
  Widget build(BuildContext context) {
    // watch reconstruye la pantalla cuando el provider avisa que hubo cambios.
    final albergue = context.watch<AlbergueProvider>();
    final rescatados = albergue.poblacion.where((rescatado) {
      final coincideNombre = rescatado.aliasEspecie.toLowerCase().contains(
        busqueda.trim().toLowerCase(),
      );
      final coincideEstado =
          estadoSeleccionado == 'Todos' ||
          rescatado.estadoNutricional == estadoSeleccionado;
      return coincideNombre && coincideEstado;
    }).toList();

    return Scaffold(
      appBar: AppBar(title: const Text('HuellaAlerta')),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 960),
            child: ListView.builder(
              padding: const EdgeInsets.all(16),
              // La primera posición contiene el resumen y los filtros.
              itemCount: rescatados.isEmpty ? 2 : rescatados.length + 1,
              itemBuilder: (context, indice) {
                if (indice == 0) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Población del Albergue',
                        style: Theme.of(context).textTheme.headlineSmall,
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          Chip(
                            avatar: const Icon(Icons.pets),
                            label: Text(
                              'Rescatados: ${albergue.totalRescatados}',
                            ),
                          ),
                          Chip(
                            avatar: const Icon(Icons.restaurant),
                            label: Text(
                              'Dieta especial: ${albergue.totalDietaEspecial}',
                            ),
                          ),
                          Chip(
                            avatar: const Icon(Icons.home_outlined),
                            label: Text(
                              'Listos para hogar: '
                              '${albergue.totalListosHogarTemporal}',
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      TextField(
                        decoration: const InputDecoration(
                          labelText: 'Buscar por nombre o especie',
                          prefixIcon: Icon(Icons.search),
                          border: OutlineInputBorder(),
                        ),
                        onChanged: (texto) {
                          setState(() => busqueda = texto);
                        },
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                        initialValue: estadoSeleccionado,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'Estado nutricional',
                          border: OutlineInputBorder(),
                        ),
                        items: const [
                          DropdownMenuItem(
                            value: 'Todos',
                            child: Text('Todos'),
                          ),
                          DropdownMenuItem(
                            value: 'Desnutrido',
                            child: Text('Desnutrido'),
                          ),
                          DropdownMenuItem(
                            value: 'En recuperación',
                            child: Text('En recuperación'),
                          ),
                          DropdownMenuItem(
                            value: 'Saludable',
                            child: Text('Saludable'),
                          ),
                        ],
                        onChanged: (estado) {
                          setState(
                            () => estadoSeleccionado = estado ?? 'Todos',
                          );
                        },
                      ),
                      const SizedBox(height: 16),
                      FilledButton.icon(
                        onPressed: () {
                          Navigator.pushNamed(context, '/nuevo-rescate');
                        },
                        icon: const Icon(Icons.add),
                        label: const Text('Registrar nuevo rescate'),
                      ),
                      const SizedBox(height: 16),
                    ],
                  );
                }

                if (rescatados.isEmpty) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 32),
                    child: Text(
                      albergue.poblacion.isEmpty
                          ? 'Todavía no hay rescatados registrados.'
                          : 'No hay rescatados que coincidan con la búsqueda '
                                'y el estado seleccionado.',
                      textAlign: TextAlign.center,
                    ),
                  );
                }

                return TarjetaRescatado(rescatado: rescatados[indice - 1]);
              },
            ),
          ),
        ),
      ),
    );
  }
}

class TarjetaRescatado extends StatelessWidget {
  final Rescatado rescatado;

  const TarjetaRescatado({super.key, required this.rescatado});

  Color colorEstado() {
    switch (rescatado.estadoNutricional) {
      case 'Desnutrido':
        return Colors.red.shade800;
      case 'En recuperación':
        return Colors.brown.shade700;
      default:
        return Colors.green.shade800;
    }
  }

  Widget mostrarFoto() {
    final sinFoto = Container(
      color: Colors.grey.shade200,
      alignment: Alignment.center,
      child: const Icon(Icons.pets, semanticLabel: 'Foto no disponible'),
    );

    // Una foto dañada no debe impedir que se vean los demás datos.
    Uint8List foto;
    try {
      foto = base64Decode(rescatado.fotoBase64);
    } on FormatException {
      return sinFoto;
    }
    if (foto.isEmpty) return sinFoto;

    return Image.memory(
      foto,
      fit: BoxFit.cover,
      semanticLabel: 'Foto de ${rescatado.aliasEspecie}',
      errorBuilder: (context, error, stackTrace) => sinFoto,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () {
          // El detalle recibe el rescatado que se seleccionó en la lista.
          Navigator.pushNamed(
            context,
            '/detalle-rescatado',
            arguments: rescatado,
          );
        },
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: SizedBox(width: 80, height: 80, child: mostrarFoto()),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      rescatado.aliasEspecie,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 4),
                    Text('Peso: ${rescatado.pesoKg.toStringAsFixed(1)} kg'),
                    Text(
                      'Punto de hallazgo: '
                      '${rescatado.latitudHallazgo.toStringAsFixed(4)}, '
                      '${rescatado.longitudHallazgo.toStringAsFixed(4)}',
                    ),
                    const SizedBox(height: 4),
                    Text(
                      rescatado.estadoNutricional,
                      style: TextStyle(
                        color: colorEstado(),
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    if (rescatado.requiereDietaEspecial)
                      const Text('Dieta especial cada 6 horas'),
                    if (rescatado.enHogarTemporal)
                      const Text('En hogar temporal')
                    else if (rescatado.aptoHogarTemporal)
                      const Text('Listo para hogar temporal'),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right),
            ],
          ),
        ),
      ),
    );
  }
}
