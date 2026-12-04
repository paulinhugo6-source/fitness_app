// ignore_for_file: prefer_interpolation_to_compose_strings

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:fitness_app/datos/auth_service.dart';
import 'package:fitness_app/datos/biometria_service.dart';
import 'package:fitness_app/datos/usuario.dart';
import 'package:fitness_app/utils/rutas.dart';
import 'package:fitness_app/utils/tema_app.dart';
import 'package:fitness_app/vistas/dialogo_permiso.dart';

/// Inicio de sesion (criterio #1: acceso con huella).
///
/// - Primero se muestra el formulario de correo y contrasena.
/// - Si la cuenta tiene la huella activada, DESPUES de la contrasena se pide
///   la huella: el acceso solo se concede tras validarla (RF-01).
/// - Si el telefono recuerda una cuenta con huella activada, abajo aparece el
///   boton "Toca para entrar con huella": el lector SOLO se abre al tocarlo.
/// - Alertas visibles de exito (verde) y fallo (rojo).
class PantallaLogin extends StatefulWidget {
  const PantallaLogin({super.key});

  @override
  State<PantallaLogin> createState() => _PantallaLoginState();
}

/// Resultado visual del ultimo intento.
enum _EstadoIntento { ninguno, exito, fallo }

class _PantallaLoginState extends State<PantallaLogin> {
  final GlobalKey<FormState> _formulario = GlobalKey<FormState>();
  final TextEditingController _correo = TextEditingController();
  final TextEditingController _contrasena = TextEditingController();

  bool _cargando = true;
  bool _procesando = false;
  bool _ocultarContrasena = true;
  bool _mostrarFormulario = false;

  Usuario? _recordado;
  EstadoBiometria _estadoBiometria = EstadoBiometria.error;
  _EstadoIntento _ultimoIntento = _EstadoIntento.ninguno;
  String _mensajeIntento = '';

  bool get _puedeUsarHuella =>
      _recordado != null &&
          _recordado!.huellaActivada &&
          _estadoBiometria == EstadoBiometria.disponible;

  @override
  void initState() {
    super.initState();
    _preparar();
  }

  @override
  void dispose() {
    _correo.dispose();
    _contrasena.dispose();
    super.dispose();
  }

  /// Revisa si hay un usuario recordado y si el telefono tiene huella.
  Future<void> _preparar() async {
    final AuthService auth = context.read<AuthService>();
    final BiometriaService biometria = context.read<BiometriaService>();

    final Usuario? recordado = await auth.usuarioRecordado();
    final EstadoBiometria estado = await biometria.verificarDisponibilidad();
    if (!mounted) {
      return;
    }
    setState(() {
      _recordado = recordado;
      _estadoBiometria = estado;
      _cargando = false;
      // Siempre se muestra primero el correo y la contrasena (en blanco).
      _mostrarFormulario = true;
    });
  }

  // =====================================================================
  // ACCIONES
  // =====================================================================

  Future<void> _entrarConHuella() async {
    final Usuario? usuario = _recordado;
    if (usuario == null || _procesando) {
      return;
    }
    setState(() => _procesando = true);

    final ResultadoBiometria resultado = await context.read<BiometriaService>().autenticar(
      motivo: 'Hola ' + usuario.primerNombre + ', coloca tu dedo para entrar',
    );
    if (!mounted) {
      return;
    }

    if (resultado.exito) {
      final ResultadoAuth acceso = await context.read<AuthService>().iniciarSesionConHuella(usuario);
      if (!mounted) {
        return;
      }
      _mostrarResultado(acceso.exito, acceso.mensaje);
      if (acceso.exito) {
        _irAlInicio();
      } else {
        await _preparar(); // si la cuenta fue borrada, desaparece el boton de huella
      }
    } else {
      _mostrarResultado(false, resultado.mensaje, cancelado: resultado.cancelado);
    }
    if (mounted) {
      setState(() => _procesando = false);
    }
  }

  Future<void> _entrarConContrasena() async {
    final FormState? formulario = _formulario.currentState;
    if (formulario == null || !formulario.validate() || _procesando) {
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() => _procesando = true);

    final AuthService auth = context.read<AuthService>();

    final ResultadoAuth acceso = await auth.iniciarSesionConContrasena(
      _correo.text,
      _contrasena.text,
    );
    if (!mounted) {
      return;
    }
    if (!acceso.exito || acceso.usuario == null) {
      _mostrarResultado(false, acceso.mensaje);
      setState(() => _procesando = false);
      return;
    }

    // Huella PREVIA al acceso (RF-01): si la cuenta la tiene activada, la
    // contrasena no basta; el perfil solo se abre tras validar la huella.
    final Usuario usuario = acceso.usuario!;
    if (usuario.huellaActivada) {
      final BiometriaService biometria = context.read<BiometriaService>();
      final EstadoBiometria estado = await biometria.verificarDisponibilidad();
      if (!mounted) {
        return;
      }
      if (estado == EstadoBiometria.disponible) {
        final ResultadoBiometria huella = await biometria.autenticar(
          motivo: 'Confirma con tu huella para entrar a tu perfil',
        );
        if (!mounted) {
          return;
        }
        if (!huella.exito) {
          auth.cerrarSesion(); // la contrasena sola no abre el perfil
          _mostrarResultado(
            false,
            huella.cancelado ? 'Necesitas confirmar tu huella para entrar.' : huella.mensaje,
          );
          setState(() => _procesando = false);
          return;
        }
      }
    }

    _mostrarResultado(true, acceso.mensaje);
    setState(() => _procesando = false);
    _irAlInicio();
  }

  Future<void> _usarOtraCuenta() async {
    await context.read<AuthService>().cambiarDeCuenta();
    if (!mounted) {
      return;
    }
    setState(() {
      _recordado = null;
      _correo.clear();
      _contrasena.clear();
      _mostrarFormulario = true;
      _ultimoIntento = _EstadoIntento.ninguno;
    });
  }

  /// Alerta de exito o fallo (SnackBar + indicador en pantalla).
  void _mostrarResultado(bool exito, String mensaje, {bool cancelado = false}) {
    setState(() {
      _ultimoIntento = exito ? _EstadoIntento.exito : _EstadoIntento.fallo;
      _mensajeIntento = mensaje;
    });
    mostrarAviso(
      context,
      mensaje,
      tipo: exito
          ? TipoAviso.exito
          : (cancelado ? TipoAviso.informacion : TipoAviso.error),
    );
  }

  void _irAlInicio() {
    Navigator.of(context).pushNamedAndRemoveUntil(
      Rutas.principal,
          (Route<dynamic> ruta) => false,
    );
  }

  // =====================================================================
  // INTERFAZ
  // =====================================================================

  @override
  Widget build(BuildContext context) {
    final TextTheme textos = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(),
      body: SafeArea(
        child: _cargando
            ? const Center(child: CircularProgressIndicator())
            : Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Text('Iniciar sesión', style: textos.headlineLarge),
                  const SizedBox(height: 6),
                  Text(
                    'Escribe tu correo y contraseña.',
                    style: textos.bodyMedium?.copyWith(color: TemaApp.textoSecundario),
                  ),
                  const SizedBox(height: 24),


                  if (!_puedeUsarHuella && _recordado != null && _recordado!.huellaActivada)
                    _avisoHuellaNoDisponible(textos),

                  if (_ultimoIntento != _EstadoIntento.ninguno) ...<Widget>[
                    const SizedBox(height: 16),
                    _indicadorResultado(textos),
                  ],

                  if (_mostrarFormulario) ...<Widget>[
                    const SizedBox(height: 20),
                    _formularioContrasena(),
                  ],

                  // La huella se pide SOLO al tocar este boton.
                  if (_puedeUsarHuella) ...<Widget>[
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      onPressed: _procesando ? null : _entrarConHuella,
                      icon: const Icon(Icons.fingerprint, size: 26),
                      label: const Text('Toca para entrar con huella'),
                    ),
                  ],

                  if (_recordado != null) ...<Widget>[
                    const SizedBox(height: 4),
                    TextButton(
                      onPressed: _procesando ? null : _usarOtraCuenta,
                      child: const Text(
                        'Usar otra cuenta',
                        style: TextStyle(color: TemaApp.textoSecundario),
                      ),
                    ),
                  ],
                  TextButton(
                    onPressed: _procesando
                        ? null
                        : () => Navigator.pushReplacementNamed(context, Rutas.registro),
                    child: const Text('¿No tienes cuenta? Crear cuenta'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Mensaje cuando la cuenta usa huella pero el telefono no puede usarla ahora.
  Widget _avisoHuellaNoDisponible(TextTheme textos) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: TemaApp.decoracionTarjeta(colorBorde: TemaApp.advertencia),
      child: Row(
        children: <Widget>[
          const Icon(Icons.fingerprint, color: TemaApp.advertencia),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              BiometriaService.mensajeEstado(_estadoBiometria),
              style: textos.bodyMedium,
            ),
          ),
        ],
      ),
    );
  }

  /// Indicador grande de exito / fallo del ultimo intento.
  Widget _indicadorResultado(TextTheme textos) {
    final bool exito = _ultimoIntento == _EstadoIntento.exito;
    final Color color = exito ? TemaApp.exito : TemaApp.error;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withValues(alpha: 0.6)),
      ),
      child: Row(
        children: <Widget>[
          Icon(exito ? Icons.check_circle : Icons.cancel, color: color, size: 28),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              _mensajeIntento,
              style: textos.bodyMedium?.copyWith(color: color, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }

  Widget _formularioContrasena() {
    return Form(
      key: _formulario,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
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
              if (valor == null || valor.trim().isEmpty) {
                return 'Escribe tu correo.';
              }
              if (!AuthService.esCorreoValido(valor)) {
                return 'El correo no es válido.';
              }
              return null;
            },
          ),
          const SizedBox(height: 14),
          TextFormField(
            controller: _contrasena,
            obscureText: _ocultarContrasena,
            textInputAction: TextInputAction.done,
            onFieldSubmitted: (_) => _entrarConContrasena(),
            decoration: InputDecoration(
              labelText: 'Contraseña',
              prefixIcon: const Icon(Icons.lock_outline),
              suffixIcon: IconButton(
                tooltip: _ocultarContrasena ? 'Mostrar contraseña' : 'Ocultar contraseña',
                icon: Icon(_ocultarContrasena ? Icons.visibility : Icons.visibility_off),
                onPressed: () => setState(() => _ocultarContrasena = !_ocultarContrasena),
              ),
            ),
            validator: (String? valor) {
              if (valor == null || valor.isEmpty) {
                return 'Escribe tu contraseña.';
              }
              return null;
            },
          ),
          const SizedBox(height: 22),
          ElevatedButton(
            onPressed: _procesando ? null : _entrarConContrasena,
            child: _procesando
                ? const SizedBox(
              width: 22,
              height: 22,
              child: CircularProgressIndicator(strokeWidth: 2.5),
            )
                : const Text('Entrar'),
          ),
        ],
      ),
    );
  }
}
