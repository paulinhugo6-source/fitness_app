import 'package:material_ui/material_ui.dart';

import 'package:fitness_app/datos/datos_registro.dart';
import 'package:fitness_app/vistas/registro_datos_fisicos.dart';
import 'package:fitness_app/utils/constantes.dart';
import 'package:fitness_app/vistas/opcion_seleccion.dart';
import 'package:fitness_app/vistas/plantilla_cuestionario.dart';

/// Registro - Paso 4 de 9: "¿Cual es tu genero?" (una sola opcion).
class PantallaGenero extends StatefulWidget {
  const PantallaGenero({super.key, required this.datos});

  final DatosRegistro datos;

  @override
  State<PantallaGenero> createState() => _PantallaGeneroState();
}

class _PantallaGeneroState extends State<PantallaGenero> {
  String? _elegido;

  @override
  void initState() {
    super.initState();
    _elegido = widget.datos.genero;
  }

  void _continuar() {
    widget.datos.genero = _elegido;
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => PantallaDatosFisicos(datos: widget.datos)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return PlantillaCuestionario(
      paso: 4,
      titulo: '¿Cuál es tu género?',
      subtitulo: 'Esta información nos ayuda a estimar mejor tus calorías. '
          'Tu perfil es privado y se guarda solo en tu teléfono.',
      habilitado: _elegido != null,
      alContinuar: _continuar,
      contenido: Constantes.generos.map((String genero) {
        return OpcionSeleccion(
          titulo: genero,
          seleccionado: _elegido == genero,
          alTocar: () => setState(() => _elegido = genero),
        );
      }).toList(),
    );
  }
}
