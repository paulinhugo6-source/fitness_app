import 'package:material_ui/material_ui.dart';

import 'package:fitness_app/utils/tema_app.dart';

/// Muestra un dialogo que EXPLICA para que se necesita un permiso
/// ANTES de que aparezca el dialogo del sistema Android (RNF-02).
///
/// Devuelve true si el usuario toca el boton principal ("Continuar",
/// "Abrir ajustes", etc.) y false si lo cancela.
Future<bool> mostrarDialogoPermiso(
    BuildContext context, {
      required IconData icono,
      required String titulo,
      required String mensaje,
      List<String> detalles = const <String>[],
      String textoAceptar = 'Continuar',
      String textoCancelar = 'Ahora no',
      Color color = TemaApp.acento,
    }) async {
  final bool? respuesta = await showDialog<bool>(
    context: context,
    barrierDismissible: false, // Obliga a elegir una opcion.
    builder: (BuildContext contextoDialogo) {
      return DialogoPermiso(
        icono: icono,
        titulo: titulo,
        mensaje: mensaje,
        detalles: detalles,
        textoAceptar: textoAceptar,
        textoCancelar: textoCancelar,
        color: color,
      );
    },
  );
  return respuesta ?? false;
}

/// Dialogo visual con icono grande, titulo, explicacion y lista de usos.
class DialogoPermiso extends StatelessWidget {
  const DialogoPermiso({
    super.key,
    required this.icono,
    required this.titulo,
    required this.mensaje,
    required this.detalles,
    required this.textoAceptar,
    required this.textoCancelar,
    required this.color,
  });

  final IconData icono;
  final String titulo;
  final String mensaje;
  final List<String> detalles;
  final String textoAceptar;
  final String textoCancelar;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final TextTheme textos = Theme.of(context).textTheme;

    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 28, 24, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              // Icono
              Container(
                width: 76,
                height: 76,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.15),
                  shape: BoxShape.circle,
                ),
                child: Icon(icono, color: color, size: 40),
              ),
              const SizedBox(height: 18),

              // Titulo y explicacion
              Text(titulo, style: textos.headlineSmall, textAlign: TextAlign.center),
              const SizedBox(height: 10),
              Text(
                mensaje,
                style: textos.bodyMedium?.copyWith(color: TemaApp.textoSecundario),
                textAlign: TextAlign.center,
              ),

              // Lista de usos
              if (detalles.isNotEmpty) ...<Widget>[
                const SizedBox(height: 16),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: TemaApp.tarjetaElevada,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: detalles.map((String detalle) {
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Icon(Icons.check_circle, color: color, size: 18),
                            const SizedBox(width: 10),
                            Expanded(child: Text(detalle, style: textos.bodyMedium)),
                          ],
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ],
              const SizedBox(height: 22),

              // Botones
              ElevatedButton(
                onPressed: () => Navigator.of(context).pop(true),
                style: ElevatedButton.styleFrom(backgroundColor: color),
                child: Text(textoAceptar),
              ),
              const SizedBox(height: 4),
              TextButton(
                onPressed: () => Navigator.of(context).pop(false),
                child: Text(
                  textoCancelar,
                  style: const TextStyle(color: TemaApp.textoSecundario),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Tipos de aviso para las alertas inferiores.
enum TipoAviso { exito, error, advertencia, informacion }

/// Muestra una alerta inferior (SnackBar) con icono y color segun el tipo.
/// Se usa para las alertas de exito/fallo de la huella (criterio #1),
/// guardado de entrenamientos, permisos denegados, etc.
void mostrarAviso(
    BuildContext context,
    String mensaje, {
      TipoAviso tipo = TipoAviso.informacion,
    }) {
  final IconData icono;
  final Color color;
  switch (tipo) {
    case TipoAviso.exito:
      icono = Icons.check_circle;
      color = TemaApp.exito;
    case TipoAviso.error:
      icono = Icons.error;
      color = TemaApp.error;
    case TipoAviso.advertencia:
      icono = Icons.warning_amber_rounded;
      color = TemaApp.advertencia;
    case TipoAviso.informacion:
      icono = Icons.info;
      color = TemaApp.distancia;
  }

  final ScaffoldMessengerState mensajero = ScaffoldMessenger.of(context);
  mensajero.hideCurrentSnackBar(); // Evita que se acumulen avisos.
  mensajero.showSnackBar(
    SnackBar(
      duration: const Duration(seconds: 3),
      content: Row(
        children: <Widget>[
          Icon(icono, color: color),
          const SizedBox(width: 12),
          Expanded(child: Text(mensaje)),
        ],
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: color.withValues(alpha: 0.6)),
      ),
    ),
  );
}
