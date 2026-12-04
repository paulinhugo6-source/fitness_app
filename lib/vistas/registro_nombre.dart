import 'package:material_ui/material_ui.dart';

import 'package:fitness_app/datos/datos_registro.dart';
import 'package:fitness_app/vistas/plantilla_cuestionario.dart';
import 'package:fitness_app/vistas/registro_cumpleanos.dart';

/// Registro - Paso 2 de 9: "¿Como te llamas?"
class PantallaNombre extends StatefulWidget {
  const PantallaNombre({super.key, required this.datos});

  final DatosRegistro datos;

  @override
  State<PantallaNombre> createState() => _PantallaNombreState();
}

class _PantallaNombreState extends State<PantallaNombre> {
  late final TextEditingController _nombre;
  late final TextEditingController _apellido;

  @override
  void initState() {
    super.initState();
    // Si el usuario regreso a esta pantalla, se muestran sus respuestas.
    _nombre = TextEditingController(text: widget.datos.nombre);
    _apellido = TextEditingController(text: widget.datos.apellido);
    _nombre.addListener(_actualizar);
  }

  @override
  void dispose() {
    _nombre.removeListener(_actualizar);
    _nombre.dispose();
    _apellido.dispose();
    super.dispose();
  }

  void _actualizar() => setState(() {});

  bool get _valido => _nombre.text.trim().length >= 2;

  void _continuar() {
    widget.datos.nombre = _nombre.text.trim();
    widget.datos.apellido = _apellido.text.trim();
    FocusScope.of(context).unfocus();
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => PantallaCumpleanos(datos: widget.datos)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return PlantillaCuestionario(
      paso: 2,
      titulo: '¿Cómo te llamas?',
      subtitulo: 'Así aparecerás en tu perfil de Daily Effort.',
      habilitado: _valido,
      alContinuar: _continuar,
      contenido: <Widget>[
        TextField(
          controller: _nombre,
          autofocus: true,
          textCapitalization: TextCapitalization.words,
          textInputAction: TextInputAction.next,
          decoration: const InputDecoration(
            labelText: 'Nombre',
            prefixIcon: Icon(Icons.person_outline),
          ),
        ),
        const SizedBox(height: 14),
        TextField(
          controller: _apellido,
          textCapitalization: TextCapitalization.words,
          textInputAction: TextInputAction.done,
          onSubmitted: (_) {
            if (_valido) {
              _continuar();
            }
          },
          decoration: const InputDecoration(
            labelText: 'Apellido',
            prefixIcon: Icon(Icons.badge_outlined),
          ),
        ),
      ],
    );
  }
}
