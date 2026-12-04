// ignore_for_file: prefer_interpolation_to_compose_strings

import 'dart:async';

import 'package:geolocator/geolocator.dart';
import 'package:material_ui/material_ui.dart';

import 'package:fitness_app/datos/punto_ruta.dart';
import 'package:fitness_app/utils/constantes.dart';
import 'package:fitness_app/utils/permisos.dart';

/// GPS y registro de rutas (RF-05).
///
/// Dos modos:
/// - Solo ubicacion (grabarRuta = false): muestra donde estas en el mapa.
/// - Grabando (grabarRuta = true): ademas guarda cada punto valido en la
///   ruta y suma la distancia recorrida.
///
/// Filtros para una ruta limpia:
/// 1. Se descartan puntos con precision peor que 25 m.
/// 2. Se descartan "saltos" imposibles (mas de 54 km/h entre dos puntos).
/// 3. Movimientos menores a 2 m se consideran ruido (no suman distancia).
class GpsService extends ChangeNotifier {
  StreamSubscription<Position>? _suscripcion;
  StreamSubscription<ServiceStatus>? _suscripcionServicio;
  bool _desechado = false;

  Position? _posicionActual;
  final List<PuntoRuta> _ruta = <PuntoRuta>[];
  PuntoRuta? _ultimoPuntoValido;
  double _distanciaMetros = 0;
  double _velocidadActual = 0;
  double _velocidadMaxima = 0;
  int _puntosDescartados = 0;

  bool _activo = false;
  bool _grabando = false;
  bool? _disponible;
  String? _mensajeError;
  bool _servicioDesactivado = false;

  // =====================================================================
  // GETTERS
  // =====================================================================

  /// Ultima posicion recibida (puede ser null al inicio).
  Position? get posicionActual => _posicionActual;

  /// Ruta grabada (copia de solo lectura).
  List<PuntoRuta> get ruta => List<PuntoRuta>.unmodifiable(_ruta);

  int get cantidadPuntos => _ruta.length;

  /// Distancia acumulada con coordenadas GPS (metros).
  double get distanciaMetros => _distanciaMetros;

  /// Velocidad actual en m/s.
  double get velocidadActual => _velocidadActual;

  /// Velocidad maxima en m/s.
  double get velocidadMaxima => _velocidadMaxima;

  /// Precision de la ultima lectura en metros.
  double? get precisionActual => _posicionActual?.accuracy;

  /// Lecturas ignoradas por mala precision o saltos.
  int get puntosDescartados => _puntosDescartados;

  bool get activo => _activo;
  bool get grabando => _grabando;
  bool? get disponible => _disponible;
  String? get mensajeError => _mensajeError;

  /// true si el usuario apago la ubicacion del telefono.
  bool get servicioDesactivado => _servicioDesactivado;

  // =====================================================================
  // CONTROL
  // =====================================================================

  /// Empieza a recibir ubicaciones.
  /// [grabarRuta]: guarda puntos y suma distancia.
  /// [segundoPlano]: muestra la notificacion "Entrenamiento en curso"
  /// para seguir recibiendo ubicaciones con la pantalla apagada.
  Future<void> iniciar({bool grabarRuta = false, bool segundoPlano = false}) async {
    _grabando = grabarRuta;
    if (_suscripcion != null) {
      _notificar();
      return; // Evita suscripciones duplicadas.
    }

    // 1. Permiso (no se activa el GPS sin permiso - RNF-02).
    final bool permiso = await EstadoPermisos.estaConcedido(PermisoApp.ubicacion);
    if (!permiso) {
      _disponible = false;
      _activo = false;
      _mensajeError = 'Concede el permiso de ubicación para usar el GPS.';
      _notificar();
      return;
    }

    // 2. Servicio de ubicacion encendido.
    bool servicioEncendido = false;
    try {
      servicioEncendido = await Geolocator.isLocationServiceEnabled();
    } catch (error) {
      debugPrint('Error al revisar el GPS: ' + error.toString());
    }
    if (!servicioEncendido) {
      _servicioDesactivado = true;
      _disponible = false;
      _activo = false;
      _mensajeError = 'La ubicación del teléfono está apagada. Actívala para usar el GPS.';
      _escucharEstadoServicio();
      _notificar();
      return;
    }

    _servicioDesactivado = false;
    _mensajeError = null;
    _activo = true;
    _notificar();

    // 3. Posicion rapida para centrar el mapa mientras llega la precisa.
    try {
      final Position? ultima = await Geolocator.getLastKnownPosition();
      if (ultima != null && _posicionActual == null) {
        _posicionActual = ultima;
        _notificar();
      }
    } catch (_) {
      // No es grave: se esperara la siguiente lectura.
    }

    // 4. Flujo continuo de ubicaciones.
    final AndroidSettings ajustes = AndroidSettings(
      accuracy: LocationAccuracy.best,
      distanceFilter: Constantes.filtroDistanciaGpsMetros,
      intervalDuration: Constantes.intervaloGps,
      foregroundNotificationConfig: segundoPlano
          ? const ForegroundNotificationConfig(
        notificationTitle: 'Daily Effort',
        notificationText: 'Entrenamiento en curso: registrando tu ruta',
        notificationChannelName: 'Entrenamiento',
        enableWakeLock: true,
        setOngoing: true,
      )
          : null,
    );

    try {
      _suscripcion = Geolocator.getPositionStream(locationSettings: ajustes).listen(
        _alRecibirPosicion,
        onError: _alFallar,
      );
      _escucharEstadoServicio();
    } catch (error) {
      _alFallar(error);
    }
  }

  /// Deja de grabar puntos y apaga el GPS (pausa del entrenamiento).
  Future<void> pausarGrabacion() async {
    _grabando = false;
    await detener();
  }

  /// Vuelve a grabar despues de una pausa. El primer punto nuevo NO suma
  /// distancia desde el ultimo punto antes de la pausa.
  Future<void> reanudarGrabacion({bool segundoPlano = true}) async {
    _ultimoPuntoValido = null;
    await iniciar(grabarRuta: true, segundoPlano: segundoPlano);
  }

  /// Apaga el GPS y libera la suscripcion (ahorra bateria).
  Future<void> detener() async {
    await _suscripcion?.cancel();
    _suscripcion = null;
    await _suscripcionServicio?.cancel();
    _suscripcionServicio = null;
    _activo = false;
    _notificar();
  }

  /// Borra la ruta y la distancia (al iniciar un entrenamiento nuevo).
  void reiniciarRuta() {
    _ruta.clear();
    _ultimoPuntoValido = null;
    _distanciaMetros = 0;
    _velocidadActual = 0;
    _velocidadMaxima = 0;
    _puntosDescartados = 0;
    _notificar();
  }

  /// Abre los ajustes de ubicacion de Android.
  Future<void> abrirAjustesUbicacion() async {
    try {
      await Geolocator.openLocationSettings();
    } catch (error) {
      debugPrint('No se pudo abrir ajustes: ' + error.toString());
    }
  }

  // =====================================================================
  // PROCESAMIENTO
  // =====================================================================

  void _alRecibirPosicion(Position posicion) {
    _disponible = true;
    _mensajeError = null;
    _posicionActual = posicion;

    if (!_grabando) {
      _velocidadActual = posicion.speed > 0 ? posicion.speed : 0;
      _notificar();
      return;
    }

    // Filtro 1: precision.
    if (posicion.accuracy > Constantes.precisionMaximaGpsMetros) {
      _puntosDescartados++;
      _notificar();
      return;
    }

    final PuntoRuta punto = PuntoRuta(
      latitud: posicion.latitude,
      longitud: posicion.longitude,
      fecha: posicion.timestamp,
      precision: posicion.accuracy,
      velocidad: posicion.speed > 0 ? posicion.speed : 0,
      altitud: posicion.altitude,
    );

    final PuntoRuta? anterior = _ultimoPuntoValido;
    if (anterior == null) {
      // Primer punto (o primero despues de una pausa).
      _ruta.add(punto);
      _ultimoPuntoValido = punto;
      _velocidadActual = punto.velocidad;
      _notificar();
      return;
    }

    final double distancia = Geolocator.distanceBetween(
      anterior.latitud,
      anterior.longitud,
      punto.latitud,
      punto.longitud,
    );
    final double segundos = punto.fecha.difference(anterior.fecha).inMilliseconds / 1000;
    final double velocidadCalculada = segundos > 0 ? distancia / segundos : 0;

    // Filtro 2: saltos imposibles.
    if (velocidadCalculada > Constantes.velocidadMaximaCreibleMs) {
      _puntosDescartados++;
      _notificar();
      return;
    }

    // Filtro 3: ruido (el GPS "tiembla" aunque estes quieto).
    if (distancia < 2) {
      _velocidadActual = 0;
      _notificar();
      return;
    }

    _ruta.add(punto);
    _ultimoPuntoValido = punto;
    _distanciaMetros += distancia;

    // Se prefiere la velocidad del GPS; si no la da, se usa la calculada.
    _velocidadActual = posicion.speed > 0 ? posicion.speed : velocidadCalculada;
    if (_velocidadActual > _velocidadMaxima) {
      _velocidadMaxima = _velocidadActual;
    }
    _notificar();
  }

  /// Detecta si el usuario apaga o enciende la ubicacion mientras se usa.
  void _escucharEstadoServicio() {
    if (_suscripcionServicio != null) {
      return;
    }
    try {
      _suscripcionServicio = Geolocator.getServiceStatusStream().listen(
            (ServiceStatus estado) {
          _servicioDesactivado = estado == ServiceStatus.disabled;
          _mensajeError = _servicioDesactivado
              ? 'Se apagó la ubicación del teléfono. Actívala para seguir registrando tu ruta.'
              : null;
          _notificar();
        },
        onError: (Object error) {
          debugPrint('Estado del GPS: ' + error.toString());
        },
      );
    } catch (error) {
      debugPrint('No se pudo vigilar el GPS: ' + error.toString());
    }
  }

  void _alFallar(Object error) {
    debugPrint('Error de GPS: ' + error.toString());
    if (error is LocationServiceDisabledException) {
      _servicioDesactivado = true;
      _mensajeError = 'La ubicación del teléfono está apagada.';
    } else if (error is PermissionDeniedException) {
      _disponible = false;
      _mensajeError = 'Se retiró el permiso de ubicación.';
    } else {
      _mensajeError = 'No se pudo obtener la ubicación.';
    }
    _notificar();
  }

  void _notificar() {
    if (!_desechado) {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    // Libera el GPS (RNF-01).
    _desechado = true;
    _suscripcion?.cancel();
    _suscripcionServicio?.cancel();
    super.dispose();
  }
}
