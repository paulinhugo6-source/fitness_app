// ignore_for_file: prefer_interpolation_to_compose_strings

import 'dart:convert';

import 'package:fitness_app/datos/punto_ruta.dart';
import 'package:fitness_app/utils/constantes.dart';

/// Una sesion de entrenamiento terminada y guardada en SQLite (RF-06).
class Entrenamiento {
  const Entrenamiento({
    this.id,
    required this.usuarioId,
    required this.tipo,
    required this.fechaInicio,
    required this.duracion,
    required this.pasos,
    required this.distanciaPasos,
    required this.distanciaGps,
    required this.velocidadPromedio,
    required this.velocidadMaxima,
    required this.intensidadPromedio,
    required this.intensidadMaxima,
    required this.nivelPredominante,
    required this.calorias,
    required this.giros,
    required this.ruta,
    required this.muestrasIntensidad,
  });

  /// Identificador unico (null antes de guardarse en la base de datos).
  final int? id;

  /// Usuario al que pertenece el entrenamiento.
  final int usuarioId;

  /// Caminata, Carrera o Bicicleta.
  final TipoEntrenamiento tipo;

  /// Fecha y hora de inicio.
  final DateTime fechaInicio;

  /// Tiempo activo (no cuenta el tiempo en pausa).
  final Duration duracion;

  /// Pasos contados por el podometro durante la sesion.
  final int pasos;

  /// Distancia estimada con pasos x longitud de zancada (metros).
  final double distanciaPasos;

  /// Distancia calculada con las coordenadas GPS (metros).
  final double distanciaGps;

  /// Velocidad promedio en m/s.
  final double velocidadPromedio;

  /// Velocidad maxima registrada en m/s.
  final double velocidadMaxima;

  /// Intensidad promedio del acelerometro (m/s2).
  final double intensidadPromedio;

  /// Intensidad maxima del acelerometro (m/s2).
  final double intensidadMaxima;

  /// Clasificacion que mas tiempo estuvo activa (Descanso, Caminata o Trote).
  final NivelActividad nivelPredominante;

  /// Calorias estimadas (kcal).
  final double calorias;

  /// Giros bruscos detectados por el giroscopio.
  final int giros;

  /// Ruta GPS completa.
  final List<PuntoRuta> ruta;

  /// Intensidad cada pocos segundos, para la grafica del detalle.
  final List<double> muestrasIntensidad;

  // ================= DATOS CALCULADOS =================

  /// Hora en que termino (inicio + duracion activa).
  DateTime get fechaFin => fechaInicio.add(duracion);

  /// Distancia mostrada al usuario: se usa el GPS si registro un
  /// recorrido real (50 m o mas); si no (por ejemplo, en interiores),
  /// se usa la estimacion por pasos.
  double get distanciaTotal {
    if (distanciaGps >= 50) {
      return distanciaGps;
    }
    return distanciaPasos;
  }

  /// Indica de donde salio la distancia mostrada.
  String get fuenteDistancia => distanciaGps >= 50 ? 'GPS' : 'Podómetro';

  /// Cadencia: pasos por minuto.
  double get cadencia {
    final double minutos = duracion.inSeconds / 60;
    if (minutos <= 0) {
      return 0;
    }
    return pasos / minutos;
  }

  // ================= CONVERSION PARA SQLITE =================

  /// Convierte el objeto a un mapa (una fila de la tabla).
  Map<String, Object?> aMapa() {
    return <String, Object?>{
      if (id != null) 'id': id,
      'usuario_id': usuarioId,
      'tipo': tipo.name,
      'fecha_inicio': fechaInicio.millisecondsSinceEpoch,
      'duracion_segundos': duracion.inSeconds,
      'pasos': pasos,
      'distancia_pasos': distanciaPasos,
      'distancia_gps': distanciaGps,
      'velocidad_promedio': velocidadPromedio,
      'velocidad_maxima': velocidadMaxima,
      'intensidad_promedio': intensidadPromedio,
      'intensidad_maxima': intensidadMaxima,
      'nivel_predominante': nivelPredominante.name,
      'calorias': calorias,
      'giros': giros,
      'ruta': PuntoRuta.listaAJson(ruta),
      'muestras_intensidad': jsonEncode(muestrasIntensidad),
    };
  }

  /// Crea el objeto a partir de una fila de la tabla.
  factory Entrenamiento.desdeMapa(Map<String, Object?> mapa) {
    return Entrenamiento(
      id: mapa['id'] as int?,
      usuarioId: (mapa['usuario_id'] as num).toInt(),
      tipo: TipoEntrenamiento.desdeTexto(mapa['tipo'] as String? ?? ''),
      fechaInicio: DateTime.fromMillisecondsSinceEpoch((mapa['fecha_inicio'] as num).toInt()),
      duracion: Duration(seconds: ((mapa['duracion_segundos'] ?? 0) as num).toInt()),
      pasos: ((mapa['pasos'] ?? 0) as num).toInt(),
      distanciaPasos: ((mapa['distancia_pasos'] ?? 0) as num).toDouble(),
      distanciaGps: ((mapa['distancia_gps'] ?? 0) as num).toDouble(),
      velocidadPromedio: ((mapa['velocidad_promedio'] ?? 0) as num).toDouble(),
      velocidadMaxima: ((mapa['velocidad_maxima'] ?? 0) as num).toDouble(),
      intensidadPromedio: ((mapa['intensidad_promedio'] ?? 0) as num).toDouble(),
      intensidadMaxima: ((mapa['intensidad_maxima'] ?? 0) as num).toDouble(),
      nivelPredominante: NivelActividad.desdeTexto(mapa['nivel_predominante'] as String? ?? ''),
      calorias: ((mapa['calorias'] ?? 0) as num).toDouble(),
      giros: ((mapa['giros'] ?? 0) as num).toInt(),
      ruta: PuntoRuta.listaDesdeJson(mapa['ruta'] as String?),
      muestrasIntensidad: _muestrasDesdeJson(mapa['muestras_intensidad'] as String?),
    );
  }

  /// Copia el entrenamiento cambiando solo el id (despues de insertarlo).
  Entrenamiento conId(int nuevoId) {
    return Entrenamiento(
      id: nuevoId,
      usuarioId: usuarioId,
      tipo: tipo,
      fechaInicio: fechaInicio,
      duracion: duracion,
      pasos: pasos,
      distanciaPasos: distanciaPasos,
      distanciaGps: distanciaGps,
      velocidadPromedio: velocidadPromedio,
      velocidadMaxima: velocidadMaxima,
      intensidadPromedio: intensidadPromedio,
      intensidadMaxima: intensidadMaxima,
      nivelPredominante: nivelPredominante,
      calorias: calorias,
      giros: giros,
      ruta: ruta,
      muestrasIntensidad: muestrasIntensidad,
    );
  }

  static List<double> _muestrasDesdeJson(String? json) {
    if (json == null || json.isEmpty) {
      return <double>[];
    }
    try {
      final List<dynamic> lista = jsonDecode(json) as List<dynamic>;
      return lista.map((dynamic valor) => (valor as num).toDouble()).toList();
    } on FormatException {
      return <double>[];
    } on TypeError {
      return <double>[];
    }
  }

  /// Sentencia SQL para crear la tabla (la usa base_datos_service.dart).
  static String sqlCrearTabla(String nombreTabla, String tablaUsuarios) {
    return 'CREATE TABLE ' + nombreTabla + ' ('
        'id INTEGER PRIMARY KEY AUTOINCREMENT, '
        'usuario_id INTEGER NOT NULL, '
        'tipo TEXT NOT NULL, '
        'fecha_inicio INTEGER NOT NULL, '
        'duracion_segundos INTEGER NOT NULL, '
        'pasos INTEGER NOT NULL, '
        'distancia_pasos REAL NOT NULL, '
        'distancia_gps REAL NOT NULL, '
        'velocidad_promedio REAL NOT NULL, '
        'velocidad_maxima REAL NOT NULL, '
        'intensidad_promedio REAL NOT NULL, '
        'intensidad_maxima REAL NOT NULL, '
        'nivel_predominante TEXT NOT NULL, '
        'calorias REAL NOT NULL, '
        'giros INTEGER NOT NULL, '
        'ruta TEXT NOT NULL, '
        'muestras_intensidad TEXT NOT NULL, '
        'FOREIGN KEY (usuario_id) REFERENCES ' + tablaUsuarios + '(id) ON DELETE CASCADE'
        ')';
  }
}
