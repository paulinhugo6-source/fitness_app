// ignore_for_file: prefer_interpolation_to_compose_strings

import 'dart:async';
import 'dart:collection';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:sensors_plus/sensors_plus.dart';

import 'package:fitness_app/utils/constantes.dart';

/// Acelerometro (RF-03): mide la aceleracion en X, Y, Z (m/s2).
///
/// Procesamiento:
/// 1. Magnitud del vector: raiz(x2 + y2 + z2). En reposo vale ~9.81 (gravedad).
/// 2. Aceleracion dinamica: |magnitud - gravedad| = cuanto se mueve el usuario.
/// 3. Promedio movil de las ultimas 20 lecturas (2 s) = INTENSIDAD.
///    Asi un golpe o sacudida aislada no cambia la clasificacion.
/// 4. Clasificacion: Descanso (< 1.2), Caminata (1.2 a 4.0), Trote (>= 4.0).
/// 5. Picos de aceleracion = zancadas -> ritmo de zancada (zancadas/min).
/// 6. Filtro paso bajo para separar la gravedad -> inclinacion del telefono.
class AcelerometroService extends ChangeNotifier {
  StreamSubscription<AccelerometerEvent>? _suscripcion;
  Timer? _vigilante;
  bool _desechado = false;
  bool _recibioDatos = false;

  // ---------- Lecturas crudas ----------
  double _x = 0;
  double _y = 0;
  double _z = 0;
  double _magnitud = 0;

  // ---------- Procesamiento ----------
  final ListQueue<double> _ventana = ListQueue<double>();
  double _sumaVentana = 0;
  double _intensidad = 0;
  NivelActividad _nivel = NivelActividad.descanso;

  // Gravedad filtrada (para la inclinacion).
  double _gx = 0;
  double _gy = 0;
  double _gz = Constantes.gravedad;

  // Deteccion de zancadas.
  static const double _umbralPicoAlto = 1.8;
  static const double _umbralPicoBajo = 0.8;
  static const Duration _separacionMinimaPicos = Duration(milliseconds: 280);
  static const Duration _ventanaRitmo = Duration(seconds: 10);
  bool _sobreUmbral = false;
  DateTime? _ultimoPico;
  final ListQueue<DateTime> _picos = ListQueue<DateTime>();

  // ---------- Estado ----------
  bool _activo = false;
  bool? _disponible;
  String? _mensajeError;

  // =====================================================================
  // GETTERS PUBLICOS
  // =====================================================================
  double get x => _x;
  double get y => _y;
  double get z => _z;

  /// Magnitud total del vector (incluye gravedad), m/s2.
  double get magnitud => _magnitud;

  /// Intensidad promediada (sin gravedad), m/s2.
  double get intensidad => _intensidad;

  /// Descanso, Caminata o Trote.
  NivelActividad get nivel => _nivel;

  /// true si la clasificacion ya tiene una ventana completa de datos.
  bool get clasificacionEstable => _ventana.length >= Constantes.ventanaMuestrasAcelerometro;

  /// Zancadas por minuto detectadas por los picos de aceleracion.
  double get ritmoZancada {
    _limpiarPicosViejos(DateTime.now());
    final double segundos = _ventanaRitmo.inMilliseconds / 1000;
    return _picos.length * (60 / segundos);
  }

  /// Inclinacion adelante/atras en grados (0 = telefono plano).
  double get cabeceoGrados => _aGrados(math.atan2(_gy, _gz));

  /// Inclinacion hacia los lados en grados (0 = telefono plano).
  double get alabeoGrados => _aGrados(math.atan2(_gx, math.sqrt(_gy * _gy + _gz * _gz)));

  bool get activo => _activo;
  bool? get disponible => _disponible;
  String? get mensajeError => _mensajeError;

  // =====================================================================
  // CONTROL
  // =====================================================================

  /// Empieza a leer el sensor (no hace nada si ya esta leyendo).
  void iniciar() {
    if (_suscripcion != null) {
      return; // Evita suscripciones duplicadas.
    }
    _recibioDatos = false;
    _activo = true;
    _mensajeError = null;
    _notificar();

    try {
      _suscripcion = accelerometerEventStream(
        samplingPeriod: Constantes.muestreoAcelerometro,
      ).listen(
        _alRecibir,
        onError: _alFallar,
        cancelOnError: true,
      );
    } catch (error) {
      _alFallar(error);
      return;
    }

    // Si en 3 segundos no llega ninguna lectura, el sensor no existe.
    _vigilante?.cancel();
    _vigilante = Timer(const Duration(seconds: 3), () {
      if (!_recibioDatos) {
        _alFallar('Sin lecturas del acelerómetro');
      }
    });
  }

  /// Deja de leer el sensor (pausa o salida de la pantalla).
  Future<void> detener() async {
    _vigilante?.cancel();
    _vigilante = null;
    await _suscripcion?.cancel();
    _suscripcion = null;
    _activo = false;
    _notificar();
  }

  /// Borra la ventana de promedios y los picos (al iniciar un entrenamiento).
  void reiniciarProcesamiento() {
    _ventana.clear();
    _sumaVentana = 0;
    _intensidad = 0;
    _nivel = NivelActividad.descanso;
    _picos.clear();
    _ultimoPico = null;
    _sobreUmbral = false;
    _notificar();
  }

  // =====================================================================
  // PROCESAMIENTO
  // =====================================================================

  void _alRecibir(AccelerometerEvent evento) {
    _recibioDatos = true;
    _disponible = true;

    _x = evento.x;
    _y = evento.y;
    _z = evento.z;
    _magnitud = math.sqrt(_x * _x + _y * _y + _z * _z);

    // 1. Aceleracion dinamica (se quita la gravedad).
    final double dinamica = (_magnitud - Constantes.gravedad).abs();

    // 2. Promedio movil.
    _ventana.addLast(dinamica);
    _sumaVentana += dinamica;
    if (_ventana.length > Constantes.ventanaMuestrasAcelerometro) {
      _sumaVentana -= _ventana.removeFirst();
    }
    _intensidad = _sumaVentana / _ventana.length;

    // 3. Clasificacion (solo cuando la ventana tiene suficientes datos).
    if (clasificacionEstable) {
      _nivel = _clasificar(_intensidad);
    }

    // 4. Picos = zancadas.
    _detectarPico(dinamica, DateTime.now());

    // 5. Filtro paso bajo: la gravedad cambia lento, el movimiento rapido.
    const double alfa = 0.85;
    _gx = alfa * _gx + (1 - alfa) * _x;
    _gy = alfa * _gy + (1 - alfa) * _y;
    _gz = alfa * _gz + (1 - alfa) * _z;

    _notificar();
  }

  NivelActividad _clasificar(double valor) {
    if (valor >= Constantes.umbralTrote) {
      return NivelActividad.trote;
    }
    if (valor >= Constantes.umbralCaminata) {
      return NivelActividad.caminata;
    }
    return NivelActividad.descanso;
  }

  void _detectarPico(double dinamica, DateTime ahora) {
    if (!_sobreUmbral && dinamica > _umbralPicoAlto) {
      _sobreUmbral = true;
      final DateTime? anterior = _ultimoPico;
      if (anterior == null || ahora.difference(anterior) >= _separacionMinimaPicos) {
        _picos.addLast(ahora);
        _ultimoPico = ahora;
      }
    } else if (_sobreUmbral && dinamica < _umbralPicoBajo) {
      _sobreUmbral = false;
    }
    _limpiarPicosViejos(ahora);
  }

  void _limpiarPicosViejos(DateTime ahora) {
    while (_picos.isNotEmpty && ahora.difference(_picos.first) > _ventanaRitmo) {
      _picos.removeFirst();
    }
  }

  void _alFallar(Object error) {
    debugPrint('Acelerometro no disponible: ' + error.toString());
    _vigilante?.cancel();
    _vigilante = null;
    _suscripcion?.cancel();
    _suscripcion = null;
    _disponible = false;
    _activo = false;
    _mensajeError = Constantes.textoSensorNoDisponible + ' (acelerómetro).';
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
