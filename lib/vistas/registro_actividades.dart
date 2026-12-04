// ignore_for_file: prefer_interpolation_to_compose_strings

import 'package:material_ui/material_ui.dart';

import 'package:fitness_app/datos/datos_registro.dart';
import 'package:fitness_app/utils/constantes.dart';
import 'package:fitness_app/utils/tema_app.dart';
import 'package:fitness_app/vistas/plantilla_cuestionario.dart';
import 'package:fitness_app/vistas/registro_condicion.dart';
import 'package:fitness_app/vistas/tarjeta_tipo_entrenamiento.dart';

/// Registro - Paso 6 de 9: "¿Que tipo de actividades te gustan?"
/// Cuadricula de deportes; se pueden elegir varios.
class PantallaActividades extends StatefulWidget {
  const PantallaActividades({super.key, required this.datos});

  final DatosRegistro datos;

  @override
  State<PantallaActividades> createState() => _PantallaActividadesState();
}

class _PantallaActividadesState extends State<PantallaActividades> {
  void _alternar(TipoEntrenamiento tipo) {
    setState(() {
      final Set<String> elegidas = widget.datos.actividades;
      if (elegidas.contains(tipo.name)) {
        elegidas.remove(tipo.name);
      } else {
        elegidas.add(tipo.name);
      }
    });
  }

  void _continuar() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => PantallaCondicion(datos: widget.datos)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final TextTheme textos = Theme.of(context).textTheme;
    final Set<String> elegidas = widget.datos.actividades;
    // Responsivo: 2 columnas en celular, 3 en pantallas anchas.
    final int columnas = MediaQuery.sizeOf(context).width > 600 ? 3 : 2;

    return PlantillaCuestionario(
      paso: 6,
      titulo: '¿Qué tipo de actividades te gustan?',
      subtitulo: 'Te mostraremos primero estos deportes. Cuando llegue el momento de '
          'registrar una actividad, podrás elegir entre todos.',
      habilitado: elegidas.isNotEmpty,
      alContinuar: _continuar,
      contenido: <Widget>[
        GridView.count(
          crossAxisCount: columnas,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          childAspectRatio: 1.45,
          children: TipoEntrenamiento.values.map((TipoEntrenamiento tipo) {
            return MosaicoDeporte(
              tipo: tipo,
              seleccionado: elegidas.contains(tipo.name),
              alTocar: () => _alternar(tipo),
            );
          }).toList(),
        ),
        const SizedBox(height: 12),
        Text(
          elegidas.isEmpty
              ? 'Elige al menos una actividad.'
              : 'Seleccionadas: ' + elegidas.length.toString(),
          style: textos.bodySmall?.copyWith(
            color: elegidas.isEmpty ? TemaApp.textoSecundario : TemaApp.acento,
          ),
        ),
      ],
    );
  }
}
