import 'package:material_ui/material_ui.dart';

import 'package:fitness_app/datos/auth_service.dart';
import 'package:fitness_app/utils/tema_app.dart';

/// Muestra en vivo que tan segura es una contrasena:
///
///   ▬▬▬▬ ▬▬▬▬ ░░░░   Media
///   ✓ Al menos 8 caracteres
///   ✓ Una letra mayuscula (A-Z)
///   ✗ Un caracter especial (! @ # % & * ? . - _)
///   ...
///
/// Las reglas vienen de AuthService.revisarContrasena, asi la pantalla
/// y el servicio usan exactamente los mismos requisitos.
class IndicadorContrasena extends StatelessWidget {
  const IndicadorContrasena({
    super.key,
    required this.contrasena,
    this.correo = '',
  });

  final String contrasena;

  /// Correo escrito en el formulario (para la regla "No contiene tu correo").
  final String correo;

  @override
  Widget build(BuildContext context) {
    final TextTheme textos = Theme.of(context).textTheme;
    final List<ReglaContrasena> reglas =
    AuthService.revisarContrasena(contrasena, correo: correo);
    final double fuerza = AuthService.fuerzaContrasena(contrasena, correo: correo);
    final bool segura = AuthService.esContrasenaSegura(contrasena, correo: correo);

    // Nivel: 0 = vacia, 1 = debil, 2 = media, 3 = fuerte.
    int nivel = 0;
    String etiqueta = 'Escribe una contraseña';
    Color color = TemaApp.textoSecundario;
    if (contrasena.isNotEmpty) {
      if (segura) {
        nivel = 3;
        etiqueta = 'Fuerte';
        color = TemaApp.acento;
      } else if (fuerza >= 0.6) {
        nivel = 2;
        etiqueta = 'Media';
        color = TemaApp.advertencia;
      } else {
        nivel = 1;
        etiqueta = 'Débil';
        color = TemaApp.error;
      }
    }

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: TemaApp.decoracionTarjeta(colorBorde: contrasena.isEmpty ? null : color),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          // ---------- Barra de fuerza (3 segmentos) ----------
          Row(
            children: <Widget>[
              for (int i = 1; i <= 3; i++) ...<Widget>[
                Expanded(
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 250),
                    height: 6,
                    decoration: BoxDecoration(
                      color: i <= nivel ? color : TemaApp.tarjetaElevada,
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                ),
                if (i < 3) const SizedBox(width: 6),
              ],
              const SizedBox(width: 12),
              Text(
                etiqueta,
                style: textos.labelMedium?.copyWith(color: color, fontWeight: FontWeight.w700),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text('Tu contraseña debe tener:', style: textos.labelMedium),
          const SizedBox(height: 6),

          // ---------- Lista de requisitos ----------
          ...reglas.map((ReglaContrasena regla) {
            final bool cumple = contrasena.isNotEmpty && regla.cumple;
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 3),
              child: Row(
                children: <Widget>[
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 200),
                    child: Icon(
                      cumple ? Icons.check_circle : Icons.radio_button_unchecked,
                      key: ValueKey<bool>(cumple),
                      size: 18,
                      color: cumple ? TemaApp.acento : TemaApp.textoSecundario,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      regla.descripcion,
                      style: textos.bodySmall?.copyWith(
                        color: cumple ? TemaApp.textoPrincipal : TemaApp.textoSecundario,
                      ),
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }
}
