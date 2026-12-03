// ignore_for_file: prefer_interpolation_to_compose_strings

import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:sensors_plus/sensors_plus.dart';

import 'package:fitness_app/utils/constantes.dart';

/// Giroscopio (RF-04): mide la VELOCIDAD ANGULAR en X, Y, Z en rad/s.
///
/// - Velocidad angular (rad/s): que tan rapido gira el telefono AHORA.
///   Si el telefono esta quieto vale 0, aunque este inclinado.
/// - Angulo girado (grados): se obtiene INTEGRANDO la velocidad en el tiempo
///   (angulo = suma de velocidad x tiempo). Indica cuanto ha girado en total.
///
/// Ejes del telefono (en vertical, pantalla hacia ti):
///   X = giro adelante/atras (cabeceo), Y = giro lateral (alabeo),
///   Z = giro como volante, izquierda/derecha (guinada).
class GiroscopioService extends ChangeNotifier {
  StreamSubscription<GyroscopeEvent>? _suscripcion;
  Timer? _vigilante;
  bool _desechado = false;
  bool _recibioDatos = false;

  double _x = 0;
  double _y = 0;
  double _z = 0;
  double _magnitud = 0;
  double _magnitudMaxima = 0;

  // Integracion para obtener el angulo girado.
  DateTime? _ultimaLectura;
  double _anguloX = 0;
  double _anguloY = 0;
  double _anguloZ = 0;

  // Deteccion de giros (con histeresis para no contar el mismo giro 2 veces).
  bool _girando = false;
  int _giros = 0;
  String _ultimoGiro = 'Sin giros';

  bool _activo = false;
  bool? _disponible;
  String? _mensajeError;

  // =====================================================================
  // GETTERS
  // =====================================================================
  double get x => _x;
  double get y => _y;
  double get z => _z;

  /// Velocidad angular total en rad/s.
  double get magnitud => _magnitud;

  /// Velocidad angular total en grados por segundo.
  double get magnitudGradosPorSegundo => _magnitud * 180 / math.pi;

  /// Mayor velocidad angular registrada desde el ultimo reinicio.
  double get magnitudMaxima => _magnitudMaxima;

  /// Angulos girados (grados) desde el ultimo reinicio.
  double get anguloX => _anguloX;
  double get anguloY => _anguloY;
  double get anguloZ => _anguloZ;

  /// Cantidad de giros bruscos detectados.
  int get giros => _giros;

  /// Descripcion del ultimo giro detectado.
  String get ultimoGiro => _ultimoGiro;

  /// true si en este momento gira mas rapido que el umbral.
  bool get girando => _girando;

  bool get activo => _activo;
  bool? get disponible => _disponible;
  String? get mensajeError => _mensajeError;

  // =====================================================================
  // CONTROL
  // =====================================================================

  void iniciar() {
    if (_suscripcion != null) {
      return; // Evita suscripciones duplicadas.
    }
    _recibioDatos = false;
    _ultimaLectura = null;
    _activo = true;
    _mensajeError = null;
    _notificar();

    try {
      _suscripcion = gyroscopeEventStream(
        samplingPeriod: Constantes.muestreoGiroscopio,
      ).listen(
        _alRecibir,
        onError: _alFallar,
        cancelOnError: true,
      );
    } catch (error) {
      _alFallar(error);
      return;
    }

    // Muchos telefonos economicos NO tienen giroscopio: si en 3 s no hay
    // lecturas, se informa en lugar de esperar para siempre.
    _vigilante?.cancel();
    _vigilante = Timer(const Duration(seconds: 3), () {
      if (!_recibioDatos) {
        _alFallar('Sin lecturas del giroscopio');
      }
    });
  }

  Future<void> detener() async {
    _vigilante?.cancel();
    _vigilante = null;
    await _suscripcion?.cancel();
    _suscripcion = null;
    _activo = false;
    _ultimaLectura = null;
    _notificar();
  }

  /// Pone en cero los angulos, los giros y el maximo.
  void reiniciarProcesamiento() {
    _anguloX = 0;
    _anguloY = 0;
    _anguloZ = 0;
    _giros = 0;
    _magnitudMaxima = 0;
    _girando = false;
    _ultimoGiro = 'Sin giros';
    _notificar();
  }

  // =====================================================================
  // PROCESAMIENTO
  // =====================================================================

  void _alRecibir(GyroscopeEvent evento) {
    _recibioDatos = true;
    _disponible = true;

    _x = evento.x;
    _y = evento.y;
    _z = evento.z;
    _magnitud = math.sqrt(_x * _x + _y * _y + _z * _z);
    if (_magnitud > _magnitudMaxima) {
      _magnitudMaxima = _magnitud;
    }

    // Integracion: angulo += velocidad x tiempo transcurrido.
    final DateTime ahora = DateTime.now();
    final DateTime? anterior = _ultimaLectura;
    if (anterior != null) {
      final double segundos = ahora.difference(anterior).inMicroseconds / 1000000;
      // Se ignoran huecos grandes (por ejemplo despues de una pausa).
      if (segundos > 0 && segundos < 0.5) {
        _anguloX += _aGrados(_x * segundos);
        _anguloY += _aGrados(_y * segundos);
        _anguloZ += _aGrados(_z * segundos);
      }
    }
    _ultimaLectura = ahora;

    // Deteccion de giros con histeresis.
    if (!_girando && _magnitud > Constantes.umbralGiro) {
      _girando = true;
      _giros++;
      _ultimoGiro = _describirGiro();
    } else if (_girando && _magnitud < Constantes.umbralGiro * 0.5) {
      _girando = false;
    }

    _notificar();
  }

  /// Describe el giro segun el eje que gira mas rapido.
  String _describirGiro() {
    final double ax = _x.abs();
    final double ay = _y.abs();
    final double az = _z.abs();
    if (az >= ax && az >= ay) {
      return _z > 0 ? 'Giro a la izquierda' : 'Giro a la derecha';
    }
    if (ax >= ay) {
      return _x > 0 ? 'Inclinación hacia atrás' : 'Inclinación hacia adelante';
    }
    return _y > 0 ? 'Giro lateral a la derecha' : 'Giro lateral a la izquierda';
  }

  void _alFallar(Object error) {
    debugPrint('Giroscopio no disponible: ' + error.toString());
    _vigilante?.cancel();
    _vigilante = null;
    _suscripcion?.cancel();
    _suscripcion = null;
    _disponible = false;
    _activo = false;
    _mensajeError = Constantes.textoSensorNoDisponible +
        ' (giroscopio). La orientación se calcula con el acelerómetro.';
    _notificar();
  }

  static double _aGrados(double radianes) => radianes * 180 / math.pi;

  void _notificar() {
    if (!_desechado) {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    // Libera el sensor (RNF-01).
    _desechado = true;
    _vigilante?.cancel();
    _suscripcion?.cancel();
    super.dispose();
  }
}
