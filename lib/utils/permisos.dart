// ignore_for_file: prefer_interpolation_to_compose_strings

import 'package:material_ui/material_ui.dart';
import 'package:permission_handler/permission_handler.dart';

import 'package:fitness_app/utils/tema_app.dart';
import 'package:fitness_app/vistas/dialogo_permiso.dart';

/// Permisos que usa la aplicacion, con su explicacion para el usuario.
enum PermisoApp {
  ubicacion(
    titulo: 'Permiso de ubicación',
    mensaje: 'Daily Effort usa el GPS solo mientras entrenas, para registrar tu recorrido.',
    detalles: <String>[
      'Mostrar tu posición en el mapa',
      'Trazar la ruta del entrenamiento',
      'Calcular distancia y velocidad',
    ],
    icono: Icons.location_on,
    color: TemaApp.distancia,
  ),
  actividadFisica(
    titulo: 'Actividad física',
    mensaje: 'Android pide este permiso para que la app pueda leer el podómetro del teléfono.',
    detalles: <String>[
      'Contar tus pasos durante el entrenamiento',
      'Estimar la distancia con tu zancada',
    ],
    icono: Icons.directions_walk,
    color: TemaApp.pasos,
  ),
  notificaciones(
    titulo: 'Notificaciones',
    mensaje: 'Mientras entrenas se muestra una notificación para que el GPS siga '
        'funcionando aunque apagues la pantalla.',
    detalles: <String>[
      'Aviso de "Entrenamiento en curso"',
      'Seguir registrando la ruta con la pantalla apagada',
    ],
    icono: Icons.notifications_active,
    color: TemaApp.advertencia,
  ),
  biometria(
    titulo: 'Autenticación con huella',
    mensaje: 'Usarás la huella registrada en tu teléfono para entrar a tu perfil. '
        'Tu huella nunca se guarda en la app: Android la verifica y solo nos '
        'indica si fue correcta.',
    detalles: <String>[
      'Acceso rápido y seguro a tu cuenta',
      'Sin guardar datos biométricos',
    ],
    icono: Icons.fingerprint,
    color: TemaApp.lima,
  );

  const PermisoApp({
    required this.titulo,
    required this.mensaje,
    required this.detalles,
    required this.icono,
    required this.color,
  });

  final String titulo;
  final String mensaje;
  final List<String> detalles;
  final IconData icono;
  final Color color;

  /// Permiso real de Android que corresponde.
  /// La biometria (USE_BIOMETRIC) es un permiso "normal": Android lo concede
  /// al instalar, por eso no tiene dialogo del sistema (devuelve null).
  Permission? get permisoSistema {
    switch (this) {
      case PermisoApp.ubicacion:
        return Permission.locationWhenInUse;
      case PermisoApp.actividadFisica:
        return Permission.activityRecognition;
      case PermisoApp.notificaciones:
        return Permission.notification;
      case PermisoApp.biometria:
        return null;
    }
  }
}

/// Resultado simplificado de un permiso.
enum ResultadoPermiso {
  /// Concedido: se puede usar la funcion.
  concedido,

  /// Denegado una vez: se puede volver a pedir.
  denegado,

  /// Denegado permanentemente ("No volver a preguntar"):
  /// solo se puede activar desde Ajustes.
  denegadoPermanente,

  /// Restringido por el sistema (control parental, politicas de empresa).
  restringido,
}

/// Logica centralizada de permisos en tiempo de ejecucion (criterio #6, RNF-02).
///
/// RNF-02: antes de cada permiso se muestra un DIALOGO INFORMATIVO corto
/// (para que sirve) y despues el dialogo oficial de Android
/// ("Permitir / No permitir").
///
/// Flujo de [asegurar]:
/// 1. Revisa el estado actual. Si ya esta concedido, termina.
/// 2. Si esta restringido, informa y termina.
/// 3. Si fue denegado para siempre, Android ya no muestra su dialogo:
///    se abren los Ajustes de la app en el telefono para activarlo.
/// 4. Dialogo informativo de la app y luego el dialogo del sistema Android.
class GestorPermisos {
  GestorPermisos._();

  /// Permisos que Android pide al entrar por primera vez a la app.
  static const List<PermisoApp> _alInicio = <PermisoApp>[
    PermisoApp.actividadFisica,
    PermisoApp.ubicacion,
    PermisoApp.notificaciones,
  ];

  /// Convierte el estado de permission_handler a nuestro enum.
  static ResultadoPermiso _convertir(PermissionStatus estado) {
    if (estado.isGranted || estado.isLimited || estado.isProvisional) {
      return ResultadoPermiso.concedido;
    }
    if (estado.isPermanentlyDenied) {
      return ResultadoPermiso.denegadoPermanente;
    }
    if (estado.isRestricted) {
      return ResultadoPermiso.restringido;
    }
    return ResultadoPermiso.denegado;
  }

  /// Consulta el estado SIN mostrar dialogos.
  /// Sirve para detectar permisos revocados al volver a la app.
  static Future<ResultadoPermiso> estado(PermisoApp permiso) async {
    final Permission? sistema = permiso.permisoSistema;
    if (sistema == null) {
      return ResultadoPermiso.concedido;
    }
    try {
      return _convertir(await sistema.status);
    } catch (_) {
      return ResultadoPermiso.denegado;
    }
  }

  /// true si el permiso esta concedido.
  static Future<bool> estaConcedido(PermisoApp permiso) async {
    return await estado(permiso) == ResultadoPermiso.concedido;
  }

  /// Al entrar a la app por primera vez: un dialogo informativo explica
  /// los permisos pendientes y luego Android los pide uno tras otro.
  static Future<void> pedirAlInicio(BuildContext context) async {
    final List<PermisoApp> faltan = <PermisoApp>[];
    final List<Permission> pendientes = <Permission>[];
    for (final PermisoApp permiso in _alInicio) {
      final Permission? sistema = permiso.permisoSistema;
      if (sistema != null && await estado(permiso) == ResultadoPermiso.denegado) {
        faltan.add(permiso);
        pendientes.add(sistema);
      }
    }
    if (pendientes.isEmpty || !context.mounted) {
      return;
    }
    // Dialogo informativo previo (RNF-02).
    final bool aceptar = await mostrarDialogoPermiso(
      context,
      icono: Icons.verified_user,
      titulo: 'Permisos para entrenar',
      mensaje: 'Daily Effort necesita estos permisos. Enseguida Android te los pedirá:',
      detalles: faltan
          .map((PermisoApp p) => p.titulo + ': ' + p.detalles.first.toLowerCase())
          .toList(),
      textoAceptar: 'Continuar',
      textoCancelar: 'Ahora no',
    );
    if (!aceptar) {
      return;
    }
    try {
      await pendientes.request(); // dialogos oficiales de Android
    } catch (error) {
      debugPrint('No se pudieron pedir los permisos: ' + error.toString());
    }
  }

  /// Pide un permiso con el dialogo del sistema y maneja todos los casos.
  /// Devuelve el resultado final.
  static Future<ResultadoPermiso> asegurar(
    BuildContext context,
    PermisoApp permiso,
  ) async {
    final Permission? sistema = permiso.permisoSistema;

    // Biometria: Android la concede al instalar (no tiene dialogo propio),
    // pero igual se informa al usuario como se usa su huella.
    if (sistema == null) {
      final bool aceptar = await mostrarDialogoPermiso(
        context,
        icono: permiso.icono,
        titulo: permiso.titulo,
        mensaje: permiso.mensaje,
        detalles: permiso.detalles,
        color: permiso.color,
        textoAceptar: 'Permitir',
        textoCancelar: 'Ahora no',
      );
      return aceptar ? ResultadoPermiso.concedido : ResultadoPermiso.denegado;
    }

    // ---------- 1. Estado actual ----------
    ResultadoPermiso actual = await estado(permiso);
    if (actual == ResultadoPermiso.concedido || !context.mounted) {
      return actual;
    }

    // ---------- 2. Restringido ----------
    if (actual == ResultadoPermiso.restringido) {
      mostrarAviso(
        context,
        permiso.titulo + ' está restringido por el sistema del teléfono.',
        tipo: TipoAviso.error,
      );
      return actual;
    }

    // ---------- 3. Denegado para siempre: Ajustes del telefono ----------
    if (actual == ResultadoPermiso.denegadoPermanente) {
      await _abrirAjustes(context, permiso);
      return actual;
    }

    // ---------- 4. Dialogo informativo + dialogo del sistema Android ----------
    final bool aceptar = await mostrarDialogoPermiso(
      context,
      icono: permiso.icono,
      titulo: permiso.titulo,
      mensaje: permiso.mensaje,
      detalles: permiso.detalles,
      color: permiso.color,
      textoAceptar: 'Permitir',
      textoCancelar: 'Ahora no',
    );
    if (!aceptar) {
      if (context.mounted) {
        mostrarAviso(
          context,
          'Sin el permiso de ' + permiso.titulo.toLowerCase() + ' esta función no estará disponible.',
          tipo: TipoAviso.advertencia,
        );
      }
      return ResultadoPermiso.denegado;
    }
    try {
      actual = _convertir(await sistema.request());
    } catch (_) {
      actual = ResultadoPermiso.denegado;
    }
    if (!context.mounted) {
      return actual;
    }
    switch (actual) {
      case ResultadoPermiso.concedido:
        break;
      case ResultadoPermiso.denegado:
        mostrarAviso(
          context,
          'Sin el permiso de ' + permiso.titulo.toLowerCase() + ' esta función no estará disponible.',
          tipo: TipoAviso.advertencia,
        );
      case ResultadoPermiso.denegadoPermanente:
        await _abrirAjustes(context, permiso);
      case ResultadoPermiso.restringido:
        mostrarAviso(
          context,
          permiso.titulo + ' está restringido por el sistema del teléfono.',
          tipo: TipoAviso.error,
        );
    }
    return actual;
  }

  /// Pide en orden los permisos necesarios para entrenar.
  /// Devuelve el resultado de cada uno.
  static Future<Map<PermisoApp, ResultadoPermiso>> asegurarParaEntrenar(
    BuildContext context,
  ) async {
    final Map<PermisoApp, ResultadoPermiso> resultados = <PermisoApp, ResultadoPermiso>{};
    for (final PermisoApp permiso in _alInicio) {
      if (!context.mounted) {
        resultados[permiso] = await estado(permiso);
        continue;
      }
      resultados[permiso] = await asegurar(context, permiso);
    }
    return resultados;
  }

  /// Permiso negado para siempre: se abren los Ajustes de la app en Android
  /// (Ajustes > Apps > Daily Effort > Permisos).
  static Future<void> _abrirAjustes(BuildContext context, PermisoApp permiso) async {
    mostrarAviso(
      context,
      'Activa "' + permiso.titulo + '" en Permisos y vuelve a la app.',
      tipo: TipoAviso.advertencia,
    );
    await openAppSettings();
  }
}
