import 'package:material_ui/material_ui.dart';

import 'package:fitness_app/utils/tema_app.dart';

/// Valores fijos usados en toda la aplicacion.
/// Tenerlos en un solo lugar evita "numeros magicos" repetidos
/// y facilita ajustar umbrales de sensores sin buscar en cada archivo.
class Constantes {
  Constantes._();

  // ================= APLICACION =================
  static const String nombreApp = 'Daily Effort';
  static const String eslogan = 'Cada día, un paso más arriba.';
  static const String versionApp = '2.0.0';

  /// Logo de la app (declarado en pubspec.yaml > flutter > assets).
  static const String rutaLogo = 'assets/imagenes/logo_daily_effort.png';

  // ================= SHARED PREFERENCES (claves) =================
  /// Id del usuario con sesion iniciada (null = nadie ha iniciado sesion).
  static const String prefUsuarioActivo = 'usuario_activo_id';

  // ================= BASE DE DATOS SQLITE =================
  /// Se conserva el nombre original del archivo para no perder datos.
  static const String nombreBaseDatos = 'fitpulse.db';

  /// Version 2: se agregan los datos del cuestionario de registro
  /// (fecha de nacimiento, genero, condicion, actividades y finalidades).
  /// Version 3: tabla "canjes" de la Tienda de monedas.
  static const int versionBaseDatos = 3;
  static const String tablaUsuarios = 'usuarios';
  static const String tablaEntrenamientos = 'entrenamientos';
  static const String tablaCanjes = 'canjes';

  // ================= PERFIL / METAS POR DEFECTO =================
  /// Longitud de zancada en metros (configurable en Configuracion).
  static const double zancadaPorDefecto = 0.70;
  static const double zancadaMinima = 0.40;
  static const double zancadaMaxima = 1.20;

  static const double pesoPorDefectoKg = 70.0;
  static const double estaturaPorDefectoCm = 170.0;

  static const int metaPasosDiaria = 8000;
  static const double metaDistanciaDiariaKm = 5.0;
  static const int metaMinutosDiaria = 30;

  /// Meta semanal de actividades (tarjeta "Metas" de la pestana Tu).
  static const int metaActividadesSemana = 4;

  /// Edad minima para registrarse.
  static const int edadMinima = 13;

  // ================= ACELEROMETRO (RF-03) =================
  /// Cada cuanto se lee el acelerometro (100 ms = 10 lecturas por segundo).
  static const Duration muestreoAcelerometro = Duration(milliseconds: 100);

  /// Cantidad de lecturas que se promedian antes de clasificar
  /// (20 lecturas x 100 ms = ventana de 2 segundos).
  /// Evita clasificaciones erroneas por movimientos aislados.
  static const int ventanaMuestrasAcelerometro = 20;

  /// Intensidad = |magnitud del vector - gravedad| promediada (m/s2).
  /// Por debajo de este valor se considera DESCANSO.
  static const double umbralCaminata = 1.2;

  /// A partir de este valor se considera TROTE.
  static const double umbralTrote = 4.0;

  /// Intensidad considerada como 100% en las barras visuales.
  static const double intensidadMaximaVisual = 10.0;

  /// Gravedad terrestre estandar (m/s2).
  static const double gravedad = 9.80665;

  // ================= GIROSCOPIO (RF-04) =================
  static const Duration muestreoGiroscopio = Duration(milliseconds: 100);

  /// Velocidad angular (rad/s) a partir de la cual se considera un giro.
  static const double umbralGiro = 1.0;

  /// Velocidad angular considerada como 100% en los indicadores visuales.
  static const double velocidadAngularMaximaVisual = 6.0;

  // ================= GPS (RF-05) =================
  /// Distancia minima en metros entre actualizaciones (filtro de distancia).
  static const int filtroDistanciaGpsMetros = 5;

  /// Intervalo de actualizacion del GPS.
  static const Duration intervaloGps = Duration(seconds: 2);

  /// Puntos con precision peor que este valor (metros) se descartan.
  static const double precisionMaximaGpsMetros = 25.0;

  /// Velocidad maxima creible en m/s (~54 km/h). Saltos mayores se descartan.
  static const double velocidadMaximaCreibleMs = 15.0;

  // ================= MAPA =================
  static const String urlMosaicosMapa = 'https://tile.openstreetmap.org/{z}/{x}/{y}.png';

  /// OpenStreetMap exige identificar la app que descarga los mosaicos.
  static const String agenteUsuarioMapa = 'com.example.fitness_app';
  static const double zoomMapa = 17.0;

  // ================= CUESTIONARIO DE REGISTRO =================
  static const List<String> generos = <String>[
    'Hombre',
    'Mujer',
    'No binario',
    'Prefiero no decirlo',
  ];

  static const List<OpcionTexto> condicionesFisicas = <OpcionTexto>[
    OpcionTexto('Principiante', 'Estoy dando mis primeros pasos en el mundo del fitness o volviendo a ejercitarme.'),
    OpcionTexto('Intermedio', 'Puedo hacer actividades fáciles o moderadas.'),
    OpcionTexto('Avanzado', 'Me gusta exigirme con actividades difíciles.'),
    OpcionTexto('Atleta profesional', 'Soy atleta profesional.'),
  ];

  static const List<String> finalidades = <String>[
    'Descubrir nuevos lugares',
    'Cuidar la salud',
    'Entrenar para un evento o meta personal',
    'Adquirir el hábito de hacer ejercicio',
    'Mejorar mi condición física',
    'Medir mi progreso con los sensores',
  ];

  // ================= TEXTOS =================
  static const String textoSensorNoDisponible = 'Sensor no disponible en este dispositivo';
}

/// Opcion con titulo y descripcion (para las listas del cuestionario).
class OpcionTexto {
  const OpcionTexto(this.titulo, this.descripcion);

  final String titulo;
  final String descripcion;
}

/// Deportes que el usuario puede registrar.
/// [met] = equivalente metabolico, usado para estimar calorias:
/// kcal = MET x peso(kg) x horas.
/// [usaGps] = false para deportes en un solo lugar (no se enciende el GPS).
/// [principal] = aparece como tarjeta grande en la pestana Entrenamiento.
///
/// IMPORTANTE: los nombres internos caminata, carrera y bicicleta se conservan
/// para que los entrenamientos ya guardados se sigan leyendo correctamente.
enum TipoEntrenamiento {
  carrera('Carrera', 'Carrera', Icons.directions_run, 8.0, usaGps: true, principal: true),
  bicicleta('Vuelta ciclística', 'Ciclismo', Icons.directions_bike, 6.8, usaGps: true, principal: true),
  caminata('Caminata', 'Caminata', Icons.directions_walk, 3.5, usaGps: true, principal: true),
  senderismo('Senderismo', 'Senderismo', Icons.hiking, 6.0, usaGps: true, principal: false),
  patinaje('Patinaje', 'Patinaje', Icons.roller_skating, 7.0, usaGps: true, principal: false),
  pesas('Entrenamiento con pesas', 'Pesas', Icons.fitness_center, 5.0, usaGps: false, principal: false),
  eliptica('Elíptica', 'Elíptica', Icons.directions_run_outlined, 5.0, usaGps: false, principal: false),
  yoga('Yoga', 'Yoga', Icons.self_improvement, 2.5, usaGps: false, principal: false);

  const TipoEntrenamiento(
      this.nombre,
      this.nombreCorto,
      this.icono,
      this.met, {
        required this.usaGps,
        required this.principal,
      });

  final String nombre;
  final String nombreCorto;
  final IconData icono;
  final double met;
  final bool usaGps;
  final bool principal;

  /// Deportes que se muestran como tarjeta grande.
  static List<TipoEntrenamiento> get principales =>
      TipoEntrenamiento.values.where((TipoEntrenamiento t) => t.principal).toList();

  /// Deportes del boton "Mas deportes".
  static List<TipoEntrenamiento> get secundarios =>
      TipoEntrenamiento.values.where((TipoEntrenamiento t) => !t.principal).toList();

  /// Convierte el texto guardado en la base de datos de vuelta al enum.
  static TipoEntrenamiento desdeTexto(String valor) {
    return TipoEntrenamiento.values.firstWhere(
          (TipoEntrenamiento tipo) => tipo.name == valor,
      orElse: () => TipoEntrenamiento.caminata,
    );
  }
}

/// Clasificacion de la actividad fisica detectada por el acelerometro.
enum NivelActividad {
  descanso('Descanso', Icons.self_improvement, TemaApp.descanso),
  caminata('Caminata', Icons.directions_walk, TemaApp.caminata),
  trote('Trote', Icons.directions_run, TemaApp.trote);

  const NivelActividad(this.etiqueta, this.icono, this.color);

  final String etiqueta;
  final IconData icono;
  final Color color;

  /// Convierte el texto guardado en la base de datos de vuelta al enum.
  static NivelActividad desdeTexto(String valor) {
    return NivelActividad.values.firstWhere(
          (NivelActividad nivel) => nivel.name == valor,
      orElse: () => NivelActividad.descanso,
    );
  }
}
