// ignore_for_file: prefer_interpolation_to_compose_strings

import 'package:material_ui/material_ui.dart';
import 'package:permission_handler/permission_handler.dart';

import 'package:fitness_app/utils/tema_app.dart';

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
    color: TemaApp.acento,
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

/// Consulta del ESTADO de los permisos, sin mostrar nada en pantalla.
/// La usan los servicios de datos (GPS, podometro) y las vistas.
/// Los dialogos para PEDIR permisos estan en vistas/gestor_permisos.dart,
/// asi esta capa no depende de la interfaz.
class EstadoPermisos {
  EstadoPermisos._();

  /// Permisos que Android pide al entrar por primera vez a la app.
  static const List<PermisoApp> alInicio = <PermisoApp>[
    PermisoApp.actividadFisica,
    PermisoApp.ubicacion,
    PermisoApp.notificaciones,
  ];

  /// Convierte el estado de permission_handler a nuestro enum.
  static ResultadoPermiso convertir(PermissionStatus estado) {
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
      return convertir(await sistema.status);
    } catch (_) {
      return ResultadoPermiso.denegado;
    }
  }

  /// true si el permiso esta concedido.
  static Future<bool> estaConcedido(PermisoApp permiso) async {
    return await estado(permiso) == ResultadoPermiso.concedido;
  }
}
