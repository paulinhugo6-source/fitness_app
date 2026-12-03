// ignore_for_file: prefer_interpolation_to_compose_strings

import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:pedometer/pedometer.dart';

import 'package:fitness_app/utils/constantes.dart';
import 'package:fitness_app/utils/permisos.dart';

/// Podometro con el sensor STEP_COUNTER de Android (RF-02).
///
/// El sensor entrega los pasos ACUMULADOS desde que se encendio el telefono
/// (por ejemplo 15,230). Para obtener los pasos de la sesion se guarda el
/// primer valor como "base" y se resta:  pasos sesion = valor actual - base.
///
/// Pausa/reanudacion: al pausar se cancela la suscripcion (ahorra bateria)
/// y se guardan los pasos acumulados. Al reanudar se toma una base nueva,
/// asi los pasos dados durante la pausa NO se cuentan.
class PodometroService extends ChangeNotifier {
  StreamSubscription<StepCount>? _suscripcionPasos;
  StreamSubscription<PedestrianStatus>? _suscripcionEstado;

  /// Valor del sensor al iniciar o reanudar.
  int? _base;

  /// Pasos acumulados antes de la ultima pausa.
  int _pasosAntesDePausa = 0;

  int _pasosSesion = 0;
  bool _activo = false;
  bool? _disponible;
  String? _mensajeError;
  String _estadoPeaton = 'unknown';
  DateTime? _ultimaLectura;
  bool _desechado = false;

  /// Pasos de la sesion actual.
  int get pasosSesion => _pasosSesion;

  /// true mientras se estan escuchando los pasos.
  bool get activo => _activo;

  /// null = aun no se sabe; true = el sensor respondio; false = no existe o sin permiso.
  bool? get disponible => _disponible;

  /// Mensaje para el usuario cuando no esta disponible.
  String? get mensajeError => _mensajeError;

  /// 'walking' (caminando), 'stopped' (detenido) o 'unknown'.
  String get estadoPeaton => _estadoPeaton;

  /// Texto en espanol del estado de marcha.
  String get estadoPeatonTexto {
    if (_estadoPeaton == 'walking') {
      return 'Caminando';
    }
    if (_estadoPeaton == 'stopped') {
      return 'Detenido';
    }
    return 'Sin datos';
  }

  /// Momento de la ultima lectura del sensor.
  DateTime? get ultimaLectura => _ultimaLectura;

  /// Distancia estimada = pasos x longitud de zancada (metros).
  double distanciaMetros(double longitudZancada) => _pasosSesion * longitudZancada;

  /// Comienza a contar desde cero.
  Future<void> iniciar() async {
    _pasosAntesDePausa = 0;
    _pasosSesion = 0;
    _base = null;
    await _suscribir();
  }

  /// Vuelve a escuchar despues de una pausa (no reinicia el conteo).
  Future<void> reanudar() async {
    _base = null; // Nueva base: los pasos de la pausa no cuentan.
    await _suscribir();
  }

  /// Deja de escuchar y conserva los pasos contados.
  Future<void> pausar() async {
    _pasosAntesDePausa = _pasosSesion;
    await _cancelar();
    _activo = false;
    _notificar();
  }

  /// Termina la sesion (conserva el total para guardarlo).
  Future<void> detener() async {
    await pausar();
  }

  /// Pone el contador en cero sin escuchar el sensor.
  Future<void> reiniciar() async {
    await _cancelar();
    _activo = false;
    _pasosAntesDePausa = 0;
    _pasosSesion = 0;
    _base = null;
    _notificar();
  }

  Future<void> _suscribir() async {
    // Evita suscripciones duplicadas.
    if (_suscripcionPasos != null) {
      return;
    }

    // No se activa el sensor si el permiso no fue concedido (RNF-02).
    final bool permiso = await GestorPermisos.estaConcedido(PermisoApp.actividadFisica);
    if (!permiso) {
      _disponible = false;
      _mensajeError = 'Concede el permiso de Actividad física para contar tus pasos.';
      _activo = false;
      _notificar();
      return;
    }

    _mensajeError = null;
    _activo = true;
    _notificar();

    try {
      _suscripcionPasos = Pedometer.stepCountStream.listen(
        _alRecibirPasos,
        onError: _alFallarPasos,
        cancelOnError: true,
      );
      _suscripcionEstado = Pedometer.pedestrianStatusStream.listen(
        _alRecibirEstado,
        onError: (Object error) {
          // Algunos Samsung no tienen "estado de marcha": no es grave.
          _estadoPeaton = 'unknown';
          _notificar();
        },
        cancelOnError: true,
      );
    } catch (error) {
      _alFallarPasos(error);
    }
  }

  void _alRecibirPasos(StepCount evento) {
    final int valor = evento.steps;
    _disponible = true;
    _mensajeError = null;
    _ultimaLectura = evento.timeStamp;

    final int? base = _base;
    if (base == null || valor < base) {
      // Primera lectura (o el telefono se reinicio): se fija la base.
      _base = valor;
      _pasosAntesDePausa = _pasosSesion;
    } else {
      _pasosSesion = _pasosAntesDePausa + (valor - base);
    }
    _notificar();
  }

  void _alRecibirEstado(PedestrianStatus evento) {
    if (_estadoPeaton != evento.status) {
      _estadoPeaton = evento.status;
      _notificar();
    }
  }

  void _alFallarPasos(Object error) {
    debugPrint('Podometro no disponible: ' + error.toString());
    _disponible = false;
    _activo = false;
    _mensajeError = Constantes.textoSensorNoDisponible +
        ' (contador de pasos). La distancia se calculará solo con GPS.';
    _suscripcionPasos = null;
    _notificar();
  }

  Future<void> _cancelar() async {
    await _suscripcionPasos?.cancel();
    await _suscripcionEstado?.cancel();
    _suscripcionPasos = null;
    _suscripcionEstado = null;
  }

  /// Notifica a las pantallas solo si el servicio sigue vivo.
  void _notificar() {
    if (!_desechado) {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    // Libera el sensor al destruir el servicio (RNF-01).
    _desechado = true;
    _suscripcionPasos?.cancel();
    _suscripcionEstado?.cancel();
    super.dispose();
  }
}
