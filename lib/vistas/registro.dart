import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:fitness_app/datos/auth_service.dart';
import 'package:fitness_app/datos/datos_registro.dart';
import 'package:fitness_app/utils/rutas.dart';
import 'package:fitness_app/utils/tema_app.dart';
import 'package:fitness_app/vistas/dialogo_permiso.dart';
import 'package:fitness_app/vistas/indicador_contrasena.dart';
import 'package:fitness_app/vistas/plantilla_cuestionario.dart';
import 'package:fitness_app/vistas/registro_nombre.dart';

/// Registro - Paso 1 de 9: "Crea una cuenta" (correo y contrasena).
///
/// Revisa que el correo NO exista antes de continuar, para no llenar todo
/// el cuestionario y fallar al final. La cuenta se crea en el ultimo paso.
class PantallaRegistro extends StatefulWidget {
  const PantallaRegistro({super.key});

  @override
  State<PantallaRegistro> createState() => _PantallaRegistroState();
}

class _PantallaRegistroState extends State<PantallaRegistro> {
  final GlobalKey<FormState> _formulario = GlobalKey<FormState>();
  final TextEditingController _correo = TextEditingController();
  final TextEditingController _contrasena = TextEditingController();
  final TextEditingController _confirmacion = TextEditingController();

  bool _ocultar = true;
  bool _procesando = false;

  @override
  void initState() {
    super.initState();
    // Redibuja el indicador de seguridad mientras se escribe.
    _contrasena.addListener(_actualizar);
    _correo.addListener(_actualizar);
  }

  void _actualizar() => setState(() {});

  /// true si la contrasena cumple TODOS los requisitos de seguridad.
  bool get _contrasenaSegura =>
      AuthService.esContrasenaSegura(_contrasena.text, correo: _correo.text);

  @override
  void dispose() {
    _contrasena.removeListener(_actualizar);
    _correo.removeListener(_actualizar);
    _correo.dispose();
    _contrasena.dispose();
    _confirmacion.dispose();
    super.dispose();
  }

  Future<void> _continuar() async {
    final FormState? formulario = _formulario.currentState;
    if (formulario == null || !formulario.validate()) {
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() => _procesando = true);

    final bool existe = await context.read<AuthService>().existeCorreo(_correo.text);
    if (!mounted) {
      return;
    }
    setState(() => _procesando = false);

    if (existe) {
      mostrarAviso(
        context,
        'Ya existe una cuenta con ese correo. Inicia sesión.',
        tipo: TipoAviso.error,
      );
      return;
    }

    final DatosRegistro datos = DatosRegistro(
      correo: _correo.text.trim().toLowerCase(),
      contrasena: _contrasena.text,
    );
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => PantallaNombre(datos: datos)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final TextTheme textos = Theme.of(context).textTheme;

    return PlantillaCuestionario(
      paso: 1,
      titulo: 'Crea una cuenta',
      subtitulo: 'Tu cuenta y tus entrenamientos se guardan solo en este teléfono.',
      textoBoton: 'Continuar',
      procesando: _procesando,
      habilitado: _contrasenaSegura && AuthService.esCorreoValido(_correo.text),
      alContinuar: _continuar,
      textoOmitir: '¿Ya tienes cuenta? Inicia sesión',
      alOmitir: () => Navigator.pushReplacementNamed(context, Rutas.login),
      contenido: <Widget>[
        Form(
          key: _formulario,
          child: Column(
            children: <Widget>[
              TextFormField(
                controller: _correo,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                autofillHints: const <String>[AutofillHints.email],
                decoration: const InputDecoration(
                  labelText: 'Correo electrónico',
                  prefixIcon: Icon(Icons.mail_outline),
                ),
                validator: (String? valor) {
                  if (valor == null || !AuthService.esCorreoValido(valor)) {
                    return 'Escribe un correo válido.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _contrasena,
                obscureText: _ocultar,
                textInputAction: TextInputAction.next,
                decoration: InputDecoration(
                  labelText: 'Contraseña',
                  prefixIcon: const Icon(Icons.lock_outline),
                  suffixIcon: IconButton(
                    tooltip: _ocultar ? 'Mostrar contraseña' : 'Ocultar contraseña',
                    icon: Icon(_ocultar ? Icons.visibility : Icons.visibility_off),
                    onPressed: () => setState(() => _ocultar = !_ocultar),
                  ),
                ),
                validator: (String? valor) {
                  if (valor == null || !AuthService.esContrasenaSegura(valor, correo: _correo.text)) {
                    return 'La contraseña no cumple todos los requisitos.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              // Indicador de seguridad en vivo
              IndicadorContrasena(contrasena: _contrasena.text, correo: _correo.text),
              const SizedBox(height: 14),
              TextFormField(
                controller: _confirmacion,
                obscureText: _ocultar,
                textInputAction: TextInputAction.done,
                onFieldSubmitted: (_) => _continuar(),
                decoration: const InputDecoration(
                  labelText: 'Confirmar contraseña',
                  prefixIcon: Icon(Icons.lock_reset),
                ),
                validator: (String? valor) {
                  if (valor != _contrasena.text) {
                    return 'Las contraseñas no coinciden.';
                  }
                  return null;
                },
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            const Icon(Icons.shield_outlined, color: TemaApp.acento, size: 20),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'Tu contraseña se guarda cifrada (SHA-256). Tu huella nunca se guarda en la app.',
                style: textos.bodySmall,
              ),
            ),
          ],
        ),
      ],
    );
  }
}
