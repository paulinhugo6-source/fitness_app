import 'package:material_ui/material_ui.dart';

import 'package:fitness_app/datos/datos_registro.dart';
import 'package:fitness_app/vistas/registro_finalidad.dart';
import 'package:fitness_app/utils/constantes.dart';
import 'package:fitness_app/vistas/opcion_seleccion.dart';
import 'package:fitness_app/vistas/plantilla_cuestionario.dart';

/// Registro - Paso 7 de 9: "¿Cual es tu condicion fisica?" (una sola opcion).
class PantallaCondicion extends StatefulWidget {
  const PantallaCondicion({super.key, required this.datos});

  final DatosRegistro datos;

  @override
  State<PantallaCondicion> createState() => _PantallaCondicionState();
}

class _PantallaCondicionState extends State<PantallaCondicion> {
  String? _elegida;

  @override
  void initState() {
    super.initState();
    _elegida = widget.datos.condicionFisica;
  }

  void _continuar() {
    widget.datos.condicionFisica = _elegida;
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => PantallaFinalidad(datos: widget.datos)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return PlantillaCuestionario(
      paso: 7,
      titulo: '¿Cuál es tu condición física?',
      subtitulo: 'Daily Effort es para personas de todos los niveles, desde principiantes '
          'hasta atletas profesionales.',
      habilitado: _elegida != null,
      alContinuar: _continuar,
      contenido: Constantes.condicionesFisicas.map((OpcionTexto opcion) {
        return OpcionSeleccion(
          titulo: opcion.titulo,
          descripcion: opcion.descripcion,
          seleccionado: _elegida == opcion.titulo,
          alTocar: () => setState(() => _elegida = opcion.titulo),
        );
      }).toList(),
    );
  }
}
