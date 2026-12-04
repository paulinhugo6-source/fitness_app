// ignore_for_file: prefer_interpolation_to_compose_strings

import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'package:fitness_app/datos/acelerometro_service.dart';
import 'package:fitness_app/datos/base_datos_service.dart';
import 'package:fitness_app/datos/entrenamiento.dart';
import 'package:fitness_app/datos/giroscopio_service.dart';
import 'package:fitness_app/datos/gps_service.dart';
import 'package:fitness_app/datos/podometro_service.dart';
import 'package:fitness_app/datos/punto_ruta.dart';
import 'package:fitness_app/datos/usuario.dart';
import 'package:fitness_app/utils/constantes.dart';

/// Estados posibles de una sesion de entrenamiento.
enum EstadoSesion { inactiva, activa, pausada, guardando }

/// CONTROLADOR CENTRAL del entrenamiento (patron Fachada + Observador).
///
/// Coordina podometro, acelerometro, giroscopio, GPS y cronometro para que
/// las pantallas solo llamen a: iniciar(), pausar(), reanudar(), finalizar().
///
/// Optimizacion de bateria (RNF-01):
/// - En PAUSA se apagan TODOS los sensores y el GPS.
/// - Si la app pasa a segundo plano durante el entrenamiento, se apagan el
///   acelerometro y el giroscopio (solo sirven para la pantalla) y se
///   mantienen el podometro y el GPS (necesarios para los datos).
/// - Al volver a la app se encienden de nuevo.
class SesionEntrenamientoService extends ChangeNotifier with WidgetsBindingObserver {
  SesionEntrenamientoService({
    required this.podometro,
    required this.acelerometro,
    required this.giroscopio,
    required this.gps,
    BaseDatosService? baseDatos,
  }) : _baseDatos = baseDatos ?? BaseDatosService.instancia {
    WidgetsBinding.instance.addObserver(this);
  }

  final PodometroService podometro;
  final AcelerometroService acelerometro;
  final GiroscopioService giroscopio;
  final GpsService gps;
  final BaseDatosService _baseDatos;

  EstadoSesion _estado = EstadoSesion.inactiva;
  TipoEntrenamiento _tipo = TipoEntrenamiento.caminata;
  Usuario? _usuario;
  DateTime? _fechaInicio;
  final Stopwatch _cronometro = Stopwatch();
  Timer? _temporizador;
  bool _enSegundoPlano = false;
  bool _desechado = false;

  // ---------- Estadisticas acumuladas cada segundo ----------
  double _sumaIntensidad = 0;
  int _muestrasContadas = 0;
  double _intensidadMaxima = 0;
  final Map<NivelActividad, int> _segundosPorNivel = <NivelActividad, int>{};
  final List<double> _muestrasIntensidad = <double>[];
  int _segundosDesdeUltimaMuestra = 0;

  /// Cada cuantos segundos se guarda una muestra para la grafica del detalle.
  static const int _intervaloMuestraSegundos = 5;

  // =====================================================================
  // GETTERS PARA LAS PANTALLAS
  // =====================================================================

  EstadoSesion get estado => _estado;
  bool get enCurso => _estado == EstadoSesion.activa || _estado == EstadoSesion.pausada;
  bool get activa => _estado == EstadoSesion.activa;
  bool get pausada => _estado == EstadoSesion.pausada;
  TipoEntrenamiento get tipo => _tipo;
  DateTime? get fechaInicio => _fechaInicio;

  /// Tiempo activo (sin pausas).
  Duration get duracion => _cronometro.elapsed;

  int get pasos => podometro.pasosSesion;

  double get zancada => _usuario?.longitudZancada ?? Constantes.zancadaPorDefecto;

  /// Distancia estimada por pasos (m).
  double get distanciaPasos => podometro.distanciaMetros(zancada);

  /// Distancia por GPS (m).
  double get distanciaGps => gps.distanciaMetros;

  /// true si este deporte registra ruta GPS.
  bool get usaGps => _tipo.usaGps;

  /// Distancia mostrada: GPS si registro 50 m o mas; si no, por pasos.
  double get distancia => distanciaGps >= 50 ? distanciaGps : distanciaPasos;

  String get fuenteDistancia => distanciaGps >= 50 ? 'GPS' : 'Podómetro';

  /// Velocidad promedio (m/s) = distancia / tiempo activo.
  double get velocidadPromedio {
    final double segundos = duracion.inMilliseconds / 1000;
    if (segundos < 1) {
      return 0;
    }
    return distancia / segundos;
  }

  /// Calorias = MET x peso(kg) x horas.
  double get calorias {
    final double peso = _usuario?.pesoKg ?? Constantes.pesoPorDefectoKg;
    final double horas = duracion.inSeconds / 3600;
    return _tipo.met * peso * horas;
  }

  double get intensidadPromedio =>
      _muestrasContadas == 0 ? 0 : _sumaIntensidad / _muestrasContadas;

  double get intensidadMaxima => _intensidadMaxima;

  List<PuntoRuta> get ruta => gps.ruta;

  List<double> get muestrasIntensidad => List<double>.unmodifiable(_muestrasIntensidad);

  /// Nivel en el que el usuario paso mas tiempo.
  NivelActividad get nivelPredominante {
    NivelActividad mejor = NivelActividad.descanso;
    int maximo = -1;
    _segundosPorNivel.forEach((NivelActividad nivel, int segundos) {
      if (segundos > maximo) {
        maximo = segundos;
        mejor = nivel;
      }
    });
    return mejor;
  }

  // =====================================================================
  // CONTROL DE LA SESION
  // =====================================================================

  /// Inicia un entrenamiento. Los permisos deben pedirse ANTES desde la pantalla.
  Future<void> iniciar({required TipoEntrenamiento tipo, required Usuario usuario}) async {
    if (enCurso || _estado == EstadoSesion.guardando) {
      return; // Evita dos sesiones a la vez.
    }
    _tipo = tipo;
    _usuario = usuario;
    _fechaInicio = DateTime.now();
    _reiniciarEstadisticas();

    _cronometro
      ..reset()
      ..start();
    _estado = EstadoSesion.activa;
    _iniciarTemporizador();
    _notificar();

    acelerometro.reiniciarProcesamiento();
    giroscopio.reiniciarProcesamiento();
    gps.reiniciarRuta();

    await podometro.iniciar();
    acelerometro.iniciar();
    giroscopio.iniciar();
    // Deportes en un solo lugar (pesas, yoga, eliptica) no usan GPS:
    // no se enciende para ahorrar bateria.
    if (tipo.usaGps) {
      await gps.iniciar(grabarRuta: true, segundoPlano: true);
    }
  }

  /// Pausa: detiene el cronometro y APAGA todos los sensores.
  Future<void> pausar() async {
    if (_estado != EstadoSesion.activa) {
      return;
    }
    _cronometro.stop();
    _temporizador?.cancel();
    _temporizador = null;
    _estado = EstadoSesion.pausada;
    _notificar();

    await podometro.pausar();
    await acelerometro.detener();
    await giroscopio.detener();
    await gps.pausarGrabacion();
  }

  /// Reanuda: vuelve a encender sensores y cronometro.
  Future<void> reanudar() async {
    if (_estado != EstadoSesion.pausada) {
      return;
    }
    _cronometro.start();
    _estado = EstadoSesion.activa;
    _iniciarTemporizador();
    _notificar();

    await podometro.reanudar();
    if (!_enSegundoPlano) {
      acelerometro.iniciar();
      giroscopio.iniciar();
    }
    if (_tipo.usaGps) {
      await gps.reanudarGrabacion();
    }
  }

  /// Termina, guarda en SQLite y devuelve el entrenamiento guardado.
  /// Devuelve null si no habia sesion o si fallo el guardado.
  Future<Entrenamiento?> finalizar() async {
    if (!enCurso) {
      return null;
    }
    final Usuario? usuario = _usuario;
    final int? usuarioId = usuario?.id;
    final DateTime? inicio = _fechaInicio;

    _cronometro.stop();
    _temporizador?.cancel();
    _temporizador = null;
    _estado = EstadoSesion.guardando;
    _notificar();

    await _apagarTodo();

    if (usuarioId == null || inicio == null) {
      _estado = EstadoSesion.inactiva;
      _notificar();
      return null;
    }

    final Entrenamiento entrenamiento = Entrenamiento(
      usuarioId: usuarioId,
      tipo: _tipo,
      fechaInicio: inicio,
      duracion: duracion,
      pasos: pasos,
      distanciaPasos: distanciaPasos,
      distanciaGps: distanciaGps,
      velocidadPromedio: velocidadPromedio,
      velocidadMaxima: gps.velocidadMaxima,
      intensidadPromedio: intensidadPromedio,
      intensidadMaxima: _intensidadMaxima,
      nivelPredominante: nivelPredominante,
      calorias: calorias,
      giros: giroscopio.giros,
      ruta: gps.ruta,
      muestrasIntensidad: List<double>.from(_muestrasIntensidad),
    );

    try {
      final Entrenamiento guardado = await _baseDatos.insertarEntrenamiento(entrenamiento);
      _estado = EstadoSesion.inactiva;
      _notificar();
      return guardado;
    } catch (error) {
      debugPrint('Error al guardar entrenamiento: ' + error.toString());
      _estado = EstadoSesion.inactiva;
      _notificar();
      return null;
    }
  }

  /// Cancela la sesion SIN guardarla.
  Future<void> descartar() async {
    if (!enCurso) {
      return;
    }
    _cronometro
      ..stop()
      ..reset();
    _temporizador?.cancel();
    _temporizador = null;
    _estado = EstadoSesion.inactiva;
    await _apagarTodo();
    _reiniciarEstadisticas();
    gps.reiniciarRuta();
    await podometro.reiniciar();
    _notificar();
  }

  // =====================================================================
  // CICLO DE VIDA DE LA APP (equivalente a onPause / onResume)
  // =====================================================================

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused || state == AppLifecycleState.hidden) {
      _enSegundoPlano = true;
      if (enCurso) {
        // La pantalla no se ve: se apagan los sensores que solo sirven para mostrar.
        acelerometro.detener();
        giroscopio.detener();
      }
    } else if (state == AppLifecycleState.resumed) {
      _enSegundoPlano = false;
      if (_estado == EstadoSesion.activa) {
        acelerometro.iniciar();
        giroscopio.iniciar();
      }
    }
  }

  // =====================================================================
  // INTERNOS
  // =====================================================================

  /// Cada segundo: toma una muestra de intensidad y avisa a las pantallas.
  void _iniciarTemporizador() {
    _temporizador?.cancel();
    _temporizador = Timer.periodic(const Duration(seconds: 1), (_) {
      if (acelerometro.activo && acelerometro.clasificacionEstable) {
        final double intensidad = acelerometro.intensidad;
        _sumaIntensidad += intensidad;
        _muestrasContadas++;
        if (intensidad > _intensidadMaxima) {
          _intensidadMaxima = intensidad;
        }
        final NivelActividad nivel = acelerometro.nivel;
        _segundosPorNivel[nivel] = (_segundosPorNivel[nivel] ?? 0) + 1;

        _segundosDesdeUltimaMuestra++;
        if (_segundosDesdeUltimaMuestra >= _intervaloMuestraSegundos) {
          _segundosDesdeUltimaMuestra = 0;
          _muestrasIntensidad.add(double.parse(intensidad.toStringAsFixed(2)));
        }
      }
      _notificar();
    });
  }

  Future<void> _apagarTodo() async {
    await podometro.detener();
    await acelerometro.detener();
    await giroscopio.detener();
    await gps.pausarGrabacion();
  }

  void _reiniciarEstadisticas() {
    _sumaIntensidad = 0;
    _muestrasContadas = 0;
    _intensidadMaxima = 0;
    _segundosPorNivel.clear();
    _muestrasIntensidad.clear();
    _segundosDesdeUltimaMuestra = 0;
  }

  void _notificar() {
    if (!_desechado) {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _desechado = true;
    WidgetsBinding.instance.removeObserver(this);
    _temporizador?.cancel();
    super.dispose();
  }
}
