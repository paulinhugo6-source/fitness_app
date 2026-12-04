// ignore_for_file: prefer_interpolation_to_compose_strings

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:fitness_app/datos/auth_service.dart';
import 'package:fitness_app/datos/biometria_service.dart';
import 'package:fitness_app/datos/usuario.dart';
import 'package:fitness_app/utils/tema_app.dart';
import 'package:fitness_app/vistas/dialogo_permiso.dart';
import 'package:fitness_app/vistas/plantilla_cuestionario.dart';
import 'package:fitness_app/vistas/registro_listo.dart';

/// Registro - Paso 9 de 9: "Registra tu huella" (OBLIGATORIO).
///
/// Se muestra cada vez que se crea una cuenta, tambien cuando otra persona
/// crea la suya en el mismo telefono despues de cerrar sesion.
///
/// IMPORTANTE: Android no permite que una app guarde huellas. La huella se
/// registra en el TELEFONO (pantalla oficial de Android) y la app solo
/// pide confirmarla con el lector (BiometricPrompt). Por eso:
///   1. Si el telefono no tiene huellas -> se abre "Registrar huella" de Android.
///   2. Si la persona es nueva en este telefono -> "Agregar mi huella" abre la
///      misma pantalla para que registre SU dedo.
///   3. Despues confirma con el lector y queda activado el acceso con huella.
class PantallaRegistroHuella extends StatefulWidget {
  const PantallaRegistroHuella({super.key, required this.usuario});

  /// Cuenta recien creada.
  final Usuario usuario;

  @override
  State<PantallaRegistroHuella> createState() => _PantallaRegistroHuellaState();
}

class _PantallaRegistroHuellaState extends State<PantallaRegistroHuella>
    with WidgetsBindingObserver {
  EstadoBiometria? _estado;
  bool _procesando = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _revisar();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// Al regresar de los Ajustes de Android se revisa si ya hay huella.
  @override
  void didChangeAppLifecycleState(AppLifecycleState estado) {
    if (estado == AppLifecycleState.resumed) {
      _revisar();
    }
  }

  Future<void> _revisar() async {
    final EstadoBiometria estado =
        await context.read<BiometriaService>().verificarDisponibilidad();
    if (mounted) {
      setState(() => _estado = estado);
    }
  }

  /// Abre la pantalla oficial de Android para registrar una huella.
  Future<void> _registrarEnTelefono() async {
    final bool abrio = await context.read<BiometriaService>().abrirRegistroDeHuella();
    if (!abrio && mounted) {
      mostrarAviso(
        context,
        'Abre Ajustes > Seguridad > Huella digital y registra tu dedo.',
        tipo: TipoAviso.advertencia,
      );
    }
  }

  /// Otra persona en el mismo telefono: explica donde agregar su dedo
  /// y abre los Ajustes de seguridad de Android.
  Future<void> _agregarOtraHuella() async {
    final bool continuar = await mostrarDialogoPermiso(
      context,
      icono: Icons.fingerprint,
      titulo: 'Agrega tu huella al teléfono',
      mensaje: 'Se abrirán los Ajustes de Android. Ahí entra a:',
      detalles: const <String>[
        'Seguridad (o Datos biométricos y seguridad)',
        'Huellas digitales',
        'Agregar huella, y sigue los pasos',
        'Al terminar, regresa a Daily Effort y confirma tu huella',
      ],
      textoAceptar: 'Abrir Ajustes',
      textoCancelar: 'Cancelar',
    );
    if (!continuar || !mounted) {
      return;
    }
    final bool abrio =
        await context.read<BiometriaService>().abrirRegistroDeHuella(agregarOtra: true);
    if (!abrio && mounted) {
      mostrarAviso(
        context,
        'Abre Ajustes > Seguridad > Huellas digitales > Agregar huella.',
        tipo: TipoAviso.advertencia,
      );
    }
  }

  /// Confirma la huella con el lector y activa el acceso con huella.
  Future<void> _confirmarHuella() async {
    if (_procesando) {
      return;
    }
    setState(() => _procesando = true);
    final BiometriaService biometria = context.read<BiometriaService>();
    final AuthService auth = context.read<AuthService>();

    final ResultadoBiometria prueba = await biometria.autenticar(
      motivo: 'Coloca tu dedo para registrar tu huella en Daily Effort',
    );
    if (!mounted) {
      return;
    }
    if (!prueba.exito) {
      setState(() => _procesando = false);
      mostrarAviso(
        context,
        prueba.mensaje,
        tipo: prueba.cancelado ? TipoAviso.informacion : TipoAviso.error,
      );
      return;
    }
    await auth.actualizarPerfil(widget.usuario.copiarCon(huellaActivada: true));
    if (!mounted) {
      return;
    }
    mostrarAviso(context, 'Huella registrada. La próxima vez entra con tu dedo.',
        tipo: TipoAviso.exito);
    _terminar();
  }

  /// Solo para telefonos SIN lector de huella.
  void _continuarSinHuella() {
    mostrarAviso(
      context,
      'Este teléfono no tiene lector de huella: entrarás con tu contraseña.',
      tipo: TipoAviso.informacion,
    );
    _terminar();
  }

  void _terminar() {
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute<void>(
        builder: (_) => PantallaListo(nombre: widget.usuario.primerNombre),
      ),
      (Route<dynamic> ruta) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final EstadoBiometria? estado = _estado;
    final bool sinLector =
        estado == EstadoBiometria.sinHardware || estado == EstadoBiometria.error;
    final bool sinHuellas = estado == EstadoBiometria.sinHuellasRegistradas;
    final bool lista = estado == EstadoBiometria.disponible;

    final String textoBoton;
    final VoidCallback accion;
    if (sinLector) {
      textoBoton = 'Continuar';
      accion = _continuarSinHuella;
    } else if (sinHuellas) {
      textoBoton = 'Registrar huella en el teléfono';
      accion = _registrarEnTelefono;
    } else if (lista) {
      textoBoton = 'Confirmar mi huella';
      accion = _confirmarHuella;
    } else {
      textoBoton = 'Reintentar';
      accion = _revisar;
    }

    return PopScope(
      canPop: false, // la cuenta ya existe: no se regresa al cuestionario
      child: PlantillaCuestionario(
        paso: 9,
        titulo: 'Registra tu huella',
        subtitulo: 'Protege tu cuenta: solo tu dedo podrá abrir tu perfil.',
        textoBoton: textoBoton,
        habilitado: estado != null,
        procesando: _procesando,
        alContinuar: accion,
        contenido: <Widget>[
          Center(
            child: Container(
              width: 150,
              height: 150,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: lista ? TemaApp.acentoSuave : TemaApp.tarjetaElevada,
                border: Border.all(color: lista ? TemaApp.acento : TemaApp.borde, width: 3),
              ),
              child: Icon(
                Icons.fingerprint,
                size: 96,
                color: lista ? TemaApp.acento : TemaApp.textoSecundario,
              ),
            ),
          ),
          const SizedBox(height: 24),
          _Paso(
            numero: 1,
            texto: 'Registra tu dedo en el teléfono (pantalla oficial de Android).',
            hecho: lista,
          ),
          _Paso(
            numero: 2,
            texto: 'Confírmalo con el lector para activarlo en tu cuenta.',
            hecho: false,
          ),
          const SizedBox(height: 8),
          Text(
            _mensaje(estado),
            style: Theme.of(context).textTheme.bodySmall,
          ),
          // Otra persona en el mismo telefono: debe agregar SU huella.
          if (lista)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: TextButton.icon(
                onPressed: _agregarOtraHuella,
                icon: const Icon(Icons.add_circle_outline),
                label: const Text('Mi huella aún no está en este teléfono'),
              ),
            ),
        ],
      ),
    );
  }

  String _mensaje(EstadoBiometria? estado) {
    switch (estado) {
      case null:
        return 'Revisando el lector de huella...';
      case EstadoBiometria.disponible:
        return 'Si este teléfono es de otra persona, primero agrega tu dedo '
            'con el botón de abajo y luego confírmalo.';
      case EstadoBiometria.sinHuellasRegistradas:
        return 'Este teléfono aún no tiene huellas. Toca el botón para registrar la tuya; '
            'al terminar regresa a Daily Effort.';
      case EstadoBiometria.sinHardware:
      case EstadoBiometria.error:
      case EstadoBiometria.noDisponibleTemporalmente:
        return BiometriaService.mensajeEstado(estado);
    }
  }
}

class _Paso extends StatelessWidget {
  const _Paso({required this.numero, required this.texto, required this.hecho});

  final int numero;
  final String texto;
  final bool hecho;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: <Widget>[
          CircleAvatar(
            radius: 14,
            backgroundColor: hecho ? TemaApp.exito : TemaApp.acento,
            child: hecho
                ? const Icon(Icons.check, size: 16, color: TemaApp.sobreAcento)
                : Text(
                    numero.toString(),
                    style: const TextStyle(
                      color: TemaApp.sobreAcento,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
          ),
          const SizedBox(width: 12),
          Expanded(child: Text(texto, style: Theme.of(context).textTheme.bodyMedium)),
        ],
      ),
    );
  }
}
