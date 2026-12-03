// ignore_for_file: prefer_interpolation_to_compose_strings

import 'package:android_intent_plus/android_intent.dart';
import 'package:local_auth/local_auth.dart';
import 'package:material_ui/material_ui.dart';

/// Estado del lector biometrico del telefono.
enum EstadoBiometria {
  /// Hay lector y al menos una huella registrada: se puede usar.
  disponible,

  /// El telefono no tiene lector de huella.
  sinHardware,

  /// Tiene lector, pero el usuario no ha registrado ninguna huella en Android.
  sinHuellasRegistradas,

  /// El lector existe pero esta ocupado o fallando en este momento.
  noDisponibleTemporalmente,

  /// Error inesperado al consultar.
  error,
}

/// Resultado de un intento de autenticacion.
class ResultadoBiometria {
  const ResultadoBiometria({
    required this.exito,
    required this.mensaje,
    this.cancelado = false,
  });

  /// true = la huella fue validada por Android.
  final bool exito;

  /// Texto listo para mostrar en la alerta de exito o fallo.
  final String mensaje;

  /// true = el usuario cerro el lector (no es un "fallo" de huella).
  final bool cancelado;
}

/// Autenticacion biometrica con la API BiometricPrompt de Android (RF-01).
///
/// IMPORTANTE: la app NUNCA lee ni guarda la huella. Android compara la huella
/// dentro de su zona segura (TEE) y solo responde "exito" o "fallo".
class BiometriaService {
  BiometriaService({LocalAuthentication? autenticacion})
      : _autenticacion = autenticacion ?? LocalAuthentication();

  final LocalAuthentication _autenticacion;

  /// Evita abrir dos lectores al mismo tiempo (doble toque en el boton).
  bool _enProceso = false;

  /// Revisa si el telefono es compatible y tiene huellas registradas.
  Future<EstadoBiometria> verificarDisponibilidad() async {
    try {
      final bool hayHardware = await _autenticacion.canCheckBiometrics;
      final bool soportado = await _autenticacion.isDeviceSupported();
      if (!hayHardware && !soportado) {
        return EstadoBiometria.sinHardware;
      }
      final List<BiometricType> registradas = await _autenticacion.getAvailableBiometrics();
      if (registradas.isEmpty) {
        return hayHardware
            ? EstadoBiometria.sinHuellasRegistradas
            : EstadoBiometria.sinHardware;
      }
      return EstadoBiometria.disponible;
    } on LocalAuthException catch (error) {
      return _estadoDesdeCodigo(error.code);
    } catch (error) {
      debugPrint('Error al verificar biometria: ' + error.toString());
      return EstadoBiometria.error;
    }
  }

  /// Mensaje informativo para cada estado (se muestra al usuario).
  static String mensajeEstado(EstadoBiometria estado) {
    switch (estado) {
      case EstadoBiometria.disponible:
        return 'Lector de huella disponible.';
      case EstadoBiometria.sinHardware:
        return 'Este teléfono no tiene lector de huella. Inicia sesión con tu contraseña.';
      case EstadoBiometria.sinHuellasRegistradas:
        return 'No hay huellas registradas. Agrega una en Ajustes > Seguridad > Huella digital.';
      case EstadoBiometria.noDisponibleTemporalmente:
        return 'El lector de huella no está disponible en este momento. Intenta más tarde.';
      case EstadoBiometria.error:
        return 'No se pudo comprobar el lector de huella.';
    }
  }

  /// Muestra el lector de huella del sistema y devuelve el resultado.
  Future<ResultadoBiometria> autenticar({
    String motivo = 'Coloca tu dedo en el lector para entrar a Daily Effort',
  }) async {
    if (_enProceso) {
      return const ResultadoBiometria(
        exito: false,
        mensaje: 'Ya hay una verificación en curso.',
        cancelado: true,
      );
    }

    // 1. Comprobar compatibilidad antes de mostrar el lector.
    final EstadoBiometria estado = await verificarDisponibilidad();
    if (estado != EstadoBiometria.disponible) {
      return ResultadoBiometria(exito: false, mensaje: mensajeEstado(estado));
    }

    // 2. Mostrar el lector (BiometricPrompt de Android).
    _enProceso = true;
    try {
      final bool valida = await _autenticacion.authenticate(
        localizedReason: motivo,
        biometricOnly: true, // Solo huella/rostro, no PIN.
        persistAcrossBackgrounding: true, // Reintenta si la app se minimiza.
      );
      if (valida) {
        return const ResultadoBiometria(exito: true, mensaje: 'Huella verificada correctamente.');
      }
      return const ResultadoBiometria(
        exito: false,
        mensaje: 'Huella no reconocida. Acceso denegado.',
      );
    } on LocalAuthException catch (error) {
      return _resultadoDesdeExcepcion(error);
    } catch (error) {
      debugPrint('Error de autenticacion: ' + error.toString());
      return const ResultadoBiometria(
        exito: false,
        mensaje: 'Ocurrió un error al verificar la huella.',
      );
    } finally {
      _enProceso = false;
    }
  }

  // ================= TRADUCCION DE ERRORES =================

  EstadoBiometria _estadoDesdeCodigo(LocalAuthExceptionCode codigo) {
    if (codigo == LocalAuthExceptionCode.noBiometricHardware) {
      return EstadoBiometria.sinHardware;
    }
    if (codigo == LocalAuthExceptionCode.noBiometricsEnrolled ||
        codigo == LocalAuthExceptionCode.noCredentialsSet) {
      return EstadoBiometria.sinHuellasRegistradas;
    }
    if (codigo == LocalAuthExceptionCode.biometricHardwareTemporarilyUnavailable) {
      return EstadoBiometria.noDisponibleTemporalmente;
    }
    return EstadoBiometria.error;
  }

  ResultadoBiometria _resultadoDesdeExcepcion(LocalAuthException error) {
    final LocalAuthExceptionCode codigo = error.code;

    if (codigo == LocalAuthExceptionCode.userCanceled ||
        codigo == LocalAuthExceptionCode.systemCanceled ||
        codigo == LocalAuthExceptionCode.userRequestedFallback) {
      return const ResultadoBiometria(
        exito: false,
        mensaje: 'Verificación cancelada.',
        cancelado: true,
      );
    }
    if (codigo == LocalAuthExceptionCode.temporaryLockout) {
      return const ResultadoBiometria(
        exito: false,
        mensaje: 'Demasiados intentos fallidos. Espera 30 segundos e intenta de nuevo.',
      );
    }
    if (codigo == LocalAuthExceptionCode.biometricLockout) {
      return const ResultadoBiometria(
        exito: false,
        mensaje: 'Huella bloqueada por intentos fallidos. Desbloquea el teléfono con tu PIN y vuelve a intentar.',
      );
    }
    if (codigo == LocalAuthExceptionCode.timeout) {
      return const ResultadoBiometria(
        exito: false,
        mensaje: 'Se agotó el tiempo para colocar tu huella.',
      );
    }
    if (codigo == LocalAuthExceptionCode.uiUnavailable) {
      return const ResultadoBiometria(
        exito: false,
        mensaje: 'No se pudo mostrar el lector. Revisa que MainActivity use FlutterFragmentActivity.',
      );
    }
    if (codigo == LocalAuthExceptionCode.authInProgress) {
      return const ResultadoBiometria(
        exito: false,
        mensaje: 'Ya hay una verificación en curso.',
        cancelado: true,
      );
    }

    final EstadoBiometria estado = _estadoDesdeCodigo(codigo);
    if (estado != EstadoBiometria.error) {
      return ResultadoBiometria(exito: false, mensaje: mensajeEstado(estado));
    }
    debugPrint('LocalAuthException: ' + codigo.name);
    return const ResultadoBiometria(
      exito: false,
      mensaje: 'No se pudo verificar la huella.',
    );
  }

  /// Abre la pantalla OFICIAL de Android para registrar una huella nueva.
  ///
  /// Android no permite que una app guarde huellas: se registran en el
  /// telefono y la app solo las verifica.
  ///
  /// [agregarOtra] = true cuando el telefono YA tiene huellas y otra persona
  /// quiere agregar la suya. En ese caso Android ignora "Registrar biometria"
  /// (se cierra al instante), por eso se abre Ajustes > Seguridad/Biometria,
  /// donde esta "Huellas digitales > Agregar huella".
  Future<bool> abrirRegistroDeHuella({bool agregarOtra = false}) async {
    const AndroidIntent registrar = AndroidIntent(
      action: 'android.settings.BIOMETRIC_ENROLL',
      arguments: <String, dynamic>{
        // BIOMETRIC_STRONG = 15 (huella de clase 3)
        'android.provider.extra.BIOMETRIC_AUTHENTICATORS_ALLOWED': 15,
      },
    );
    const AndroidIntent registrarAndroid10 = AndroidIntent(action: 'android.settings.FINGERPRINT_ENROLL');
    const AndroidIntent seguridad = AndroidIntent(action: 'android.settings.SECURITY_SETTINGS');
    const AndroidIntent ajustes = AndroidIntent(action: 'android.settings.SETTINGS');

    final List<AndroidIntent> opciones = agregarOtra
        ? <AndroidIntent>[seguridad, ajustes]
        : <AndroidIntent>[registrar, registrarAndroid10, seguridad, ajustes];

    for (final AndroidIntent intento in opciones) {
      try {
        if (await intento.canResolveActivity() ?? false) {
          await intento.launch();
          return true;
        }
      } catch (error) {
        debugPrint('No se pudo abrir ' + (intento.action ?? '') + ': ' + error.toString());
      }
    }
    return false;
  }
}
