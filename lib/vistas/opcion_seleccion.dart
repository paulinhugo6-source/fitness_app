import 'package:material_ui/material_ui.dart';

import 'package:fitness_app/utils/tema_app.dart';

/// Boton de opcion del cuestionario de registro
/// (ej. "Principiante", "Hombre", "Cuidar la salud").
///
/// - Sin seleccionar: fondo gris.
/// - Seleccionado: fondo rojo oscuro, borde rojo y marca de verificacion.
/// - [multiple] = true muestra una casilla (se pueden elegir varias);
///   false muestra un circulo (solo una).
class OpcionSeleccion extends StatelessWidget {
  const OpcionSeleccion({
    super.key,
    required this.titulo,
    required this.seleccionado,
    required this.alTocar,
    this.descripcion,
    this.multiple = false,
  });

  final String titulo;
  final String? descripcion;
  final bool seleccionado;
  final VoidCallback alTocar;
  final bool multiple;

  @override
  Widget build(BuildContext context) {
    final TextTheme textos = Theme.of(context).textTheme;

    final IconData icono = multiple
        ? (seleccionado ? Icons.check_box : Icons.check_box_outline_blank)
        : (seleccionado ? Icons.radio_button_checked : Icons.radio_button_unchecked);

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Semantics(
        button: true,
        selected: seleccionado,
        label: titulo,
        child: Material(
          color: seleccionado ? TemaApp.acentoSuave : TemaApp.tarjetaElevada,
          borderRadius: BorderRadius.circular(14),
          child: InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: alTocar,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: seleccionado ? TemaApp.acento : const Color(0x00000000),
                  width: 1.5,
                ),
              ),
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          titulo,
                          style: textos.titleSmall?.copyWith(
                            color: seleccionado ? TemaApp.acento : TemaApp.textoPrincipal,
                          ),
                        ),
                        if (descripcion != null) ...<Widget>[
                          const SizedBox(height: 4),
                          Text(descripcion!, style: textos.bodySmall),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Icon(
                    icono,
                    color: seleccionado ? TemaApp.acento : TemaApp.textoSecundario,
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
