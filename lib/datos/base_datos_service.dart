// ignore_for_file: prefer_interpolation_to_compose_strings

import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import 'package:fitness_app/datos/entrenamiento.dart';
import 'package:fitness_app/datos/premio.dart';
import 'package:fitness_app/datos/usuario.dart';
import 'package:fitness_app/utils/constantes.dart';
import 'package:fitness_app/utils/formato.dart';

/// Estadisticas sumadas de varios entrenamientos.
class EstadisticasAcumuladas {
  const EstadisticasAcumuladas({
    required this.totalEntrenamientos,
    required this.pasos,
    required this.distanciaMetros,
    required this.duracion,
    required this.calorias,
  });

  static const EstadisticasAcumuladas vacias = EstadisticasAcumuladas(
    totalEntrenamientos: 0,
    pasos: 0,
    distanciaMetros: 0,
    duracion: Duration.zero,
    calorias: 0,
  );

  final int totalEntrenamientos;
  final int pasos;
  final double distanciaMetros;
  final Duration duracion;
  final double calorias;
}

/// Resumen de una semana (lunes a domingo) para la grafica de 12 semanas.
class ResumenSemana {
  const ResumenSemana({
    required this.inicio,
    required this.distanciaMetros,
    required this.duracion,
    required this.actividades,
    required this.diasActivos,
  });

  /// Lunes de la semana.
  final DateTime inicio;
  final double distanciaMetros;
  final Duration duracion;
  final int actividades;

  /// Dias con actividad (1 = lunes ... 7 = domingo).
  final Set<int> diasActivos;
}

/// Mejores marcas personales.
class Marcas {
  const Marcas({
    required this.distanciaMaximaMetros,
    required this.duracionMaxima,
    required this.pasosMaximos,
    required this.velocidadMaxima,
  });

  static const Marcas vacias = Marcas(
    distanciaMaximaMetros: 0,
    duracionMaxima: Duration.zero,
    pasosMaximos: 0,
    velocidadMaxima: 0,
  );

  final double distanciaMaximaMetros;
  final Duration duracionMaxima;
  final int pasosMaximos;

  /// m/s
  final double velocidadMaxima;
}

/// Acceso a la base de datos local SQLite (RF-06).
///
/// Patron Singleton: existe una sola conexion abierta para toda la app,
/// asi se evita abrir la base de datos varias veces.
class BaseDatosService {
  BaseDatosService._();

  /// Unica instancia del servicio.
  static final BaseDatosService instancia = BaseDatosService._();

  Database? _baseDatos;

  /// Columnas "ligeras" para listas (sin la ruta GPS ni las muestras,
  /// que pueden ser muy grandes). Hace mas rapido el Historial.
  static const List<String> _columnasResumen = <String>[
    'id',
    'usuario_id',
    'tipo',
    'fecha_inicio',
    'duracion_segundos',
    'pasos',
    'distancia_pasos',
    'distancia_gps',
    'velocidad_promedio',
    'velocidad_maxima',
    'intensidad_promedio',
    'intensidad_maxima',
    'nivel_predominante',
    'calorias',
    'giros',
  ];

  /// Expresion SQL de la distancia mostrada (igual que Entrenamiento.distanciaTotal).
  static const String _sqlDistancia =
      'CASE WHEN distancia_gps >= 50 THEN distancia_gps ELSE distancia_pasos END';

  /// Abre la base de datos la primera vez que se necesita (carga perezosa).
  Future<Database> get _db async {
    final Database? existente = _baseDatos;
    if (existente != null && existente.isOpen) {
      return existente;
    }
    final String carpeta = await getDatabasesPath();
    final String ruta = p.join(carpeta, Constantes.nombreBaseDatos);

    final Database abierta = await openDatabase(
      ruta,
      version: Constantes.versionBaseDatos,
      onConfigure: (Database db) async {
        // Activa las llaves foraneas (ON DELETE CASCADE).
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: (Database db, int version) async {
        // Instalacion nueva: se crean las tablas ya en la version actual.
        await db.execute(Usuario.sqlCrearTabla(Constantes.tablaUsuarios));
        await db.execute(
          Entrenamiento.sqlCrearTabla(Constantes.tablaEntrenamientos, Constantes.tablaUsuarios),
        );
        // Indice para consultar rapido los entrenamientos de un usuario por fecha.
        await db.execute(
          'CREATE INDEX idx_entrenamientos_usuario_fecha ON ' +
              Constantes.tablaEntrenamientos +
              ' (usuario_id, fecha_inicio)',
        );
        await db.execute(Canje.sqlCrearTabla(Constantes.tablaCanjes, Constantes.tablaUsuarios));
      },
      onUpgrade: (Database db, int versionAnterior, int versionNueva) async {
        // Migracion: la app ya estaba instalada con una version anterior.
        // Se agregan columnas SIN borrar usuarios ni entrenamientos.
        if (versionAnterior < 2) {
          for (final String sentencia in Usuario.sqlMigracionV2(Constantes.tablaUsuarios)) {
            await db.execute(sentencia);
          }
        }
        if (versionAnterior < 3) {
          // Tienda de monedas: solo se agrega la tabla de canjes.
          await db.execute(Canje.sqlCrearTabla(Constantes.tablaCanjes, Constantes.tablaUsuarios));
        }
      },
    );
    _baseDatos = abierta;
    return abierta;
  }

  // =====================================================================
  // USUARIOS
  // =====================================================================

  /// Inserta un usuario y devuelve su id.
  Future<int> insertarUsuario(Usuario usuario) async {
    final Database db = await _db;
    return db.insert(
      Constantes.tablaUsuarios,
      usuario.aMapa(),
      conflictAlgorithm: ConflictAlgorithm.abort,
    );
  }

  /// Busca un usuario por correo (null si no existe).
  Future<Usuario?> buscarUsuarioPorCorreo(String correo) async {
    final Database db = await _db;
    final List<Map<String, Object?>> filas = await db.query(
      Constantes.tablaUsuarios,
      where: 'correo = ?',
      whereArgs: <Object>[correo.trim().toLowerCase()],
      limit: 1,
    );
    if (filas.isEmpty) {
      return null;
    }
    return Usuario.desdeMapa(filas.first);
  }

  /// Busca un usuario por id (null si no existe).
  Future<Usuario?> buscarUsuarioPorId(int id) async {
    final Database db = await _db;
    final List<Map<String, Object?>> filas = await db.query(
      Constantes.tablaUsuarios,
      where: 'id = ?',
      whereArgs: <Object>[id],
      limit: 1,
    );
    if (filas.isEmpty) {
      return null;
    }
    return Usuario.desdeMapa(filas.first);
  }

  /// Actualiza los datos editables del perfil.
  Future<void> actualizarUsuario(Usuario usuario) async {
    final int? id = usuario.id;
    if (id == null) {
      return;
    }
    final Database db = await _db;
    await db.update(
      Constantes.tablaUsuarios,
      usuario.aMapa(),
      where: 'id = ?',
      whereArgs: <Object>[id],
    );
  }

  /// Borra la cuenta del telefono. Sus entrenamientos y canjes se borran
  /// solos (ON DELETE CASCADE). Se usa cuando el admin borra la cuenta.
  Future<void> eliminarUsuario(int id) async {
    final Database db = await _db;
    await db.delete(Constantes.tablaUsuarios, where: 'id = ?', whereArgs: <Object>[id]);
  }

  // =====================================================================
  // ENTRENAMIENTOS
  // =====================================================================

  /// Guarda un entrenamiento y lo devuelve con su id asignado.
  Future<Entrenamiento> insertarEntrenamiento(Entrenamiento entrenamiento) async {
    final Database db = await _db;
    final int id = await db.insert(Constantes.tablaEntrenamientos, entrenamiento.aMapa());
    return entrenamiento.conId(id);
  }

  /// Lista de entrenamientos de un usuario, del mas reciente al mas antiguo.
  /// Por rendimiento NO incluye la ruta GPS (usar [obtenerEntrenamiento] para el detalle).
  Future<List<Entrenamiento>> obtenerEntrenamientos(int usuarioId, {int? limite}) async {
    final Database db = await _db;
    final List<Map<String, Object?>> filas = await db.query(
      Constantes.tablaEntrenamientos,
      columns: _columnasResumen,
      where: 'usuario_id = ?',
      whereArgs: <Object>[usuarioId],
      orderBy: 'fecha_inicio DESC',
      limit: limite,
    );
    return filas.map(Entrenamiento.desdeMapa).toList();
  }

  /// Un entrenamiento completo (con ruta y muestras) para la pantalla de detalle.
  Future<Entrenamiento?> obtenerEntrenamiento(int id) async {
    final Database db = await _db;
    final List<Map<String, Object?>> filas = await db.query(
      Constantes.tablaEntrenamientos,
      where: 'id = ?',
      whereArgs: <Object>[id],
      limit: 1,
    );
    if (filas.isEmpty) {
      return null;
    }
    return Entrenamiento.desdeMapa(filas.first);
  }

  /// Elimina un entrenamiento. Devuelve true si se borro.
  Future<bool> eliminarEntrenamiento(int id) async {
    final Database db = await _db;
    final int borrados = await db.delete(
      Constantes.tablaEntrenamientos,
      where: 'id = ?',
      whereArgs: <Object>[id],
    );
    return borrados > 0;
  }

  /// Suma de pasos, distancia, tiempo y calorias.
  /// Sin fechas = todo el historial; con [desde]/[hasta] = solo ese periodo.
  Future<EstadisticasAcumuladas> estadisticas(
      int usuarioId, {
        DateTime? desde,
        DateTime? hasta,
      }) async {
    final Database db = await _db;

    String condicion = 'usuario_id = ?';
    final List<Object> argumentos = <Object>[usuarioId];
    if (desde != null) {
      condicion = condicion + ' AND fecha_inicio >= ?';
      argumentos.add(desde.millisecondsSinceEpoch);
    }
    if (hasta != null) {
      condicion = condicion + ' AND fecha_inicio < ?';
      argumentos.add(hasta.millisecondsSinceEpoch);
    }

    final List<Map<String, Object?>> filas = await db.rawQuery(
      'SELECT COUNT(*) AS total, '
          'COALESCE(SUM(pasos), 0) AS pasos, '
          'COALESCE(SUM(' +
          _sqlDistancia +
          '), 0) AS distancia, '
              'COALESCE(SUM(duracion_segundos), 0) AS segundos, '
              'COALESCE(SUM(calorias), 0) AS calorias '
              'FROM ' +
          Constantes.tablaEntrenamientos +
          ' WHERE ' +
          condicion,
      argumentos,
    );
    if (filas.isEmpty) {
      return EstadisticasAcumuladas.vacias;
    }
    final Map<String, Object?> fila = filas.first;
    return EstadisticasAcumuladas(
      totalEntrenamientos: ((fila['total'] ?? 0) as num).toInt(),
      pasos: ((fila['pasos'] ?? 0) as num).toInt(),
      distanciaMetros: ((fila['distancia'] ?? 0) as num).toDouble(),
      duracion: Duration(seconds: ((fila['segundos'] ?? 0) as num).toInt()),
      calorias: ((fila['calorias'] ?? 0) as num).toDouble(),
    );
  }

  /// Estadisticas solo del dia indicado (por defecto, hoy).
  Future<EstadisticasAcumuladas> estadisticasDelDia(int usuarioId, {DateTime? dia}) {
    final DateTime inicio = Formato.soloFecha(dia ?? DateTime.now());
    final DateTime fin = inicio.add(const Duration(days: 1));
    return estadisticas(usuarioId, desde: inicio, hasta: fin);
  }

  /// Pasos de cada uno de los ultimos [dias] dias (incluye hoy),
  /// del mas antiguo al mas reciente. Los dias sin entrenamientos valen 0.
  Future<Map<DateTime, int>> pasosPorDia(int usuarioId, {int dias = 7}) async {
    final Database db = await _db;
    final DateTime hoy = Formato.soloFecha(DateTime.now());
    final DateTime inicio = hoy.subtract(Duration(days: dias - 1));

    // Se preparan todos los dias en 0.
    final Map<DateTime, int> resultado = <DateTime, int>{};
    for (int i = 0; i < dias; i++) {
      resultado[inicio.add(Duration(days: i))] = 0;
    }

    final List<Map<String, Object?>> filas = await db.query(
      Constantes.tablaEntrenamientos,
      columns: <String>['fecha_inicio', 'pasos'],
      where: 'usuario_id = ? AND fecha_inicio >= ?',
      whereArgs: <Object>[usuarioId, inicio.millisecondsSinceEpoch],
    );
    for (final Map<String, Object?> fila in filas) {
      final DateTime fecha = Formato.soloFecha(
        DateTime.fromMillisecondsSinceEpoch((fila['fecha_inicio'] as num).toInt()),
      );
      final int pasos = ((fila['pasos'] ?? 0) as num).toInt();
      resultado[fecha] = (resultado[fecha] ?? 0) + pasos;
    }
    return resultado;
  }

  /// Entrenamientos de un usuario entre dos fechas [desde, hasta),
  /// del mas antiguo al mas reciente.
  /// [conRuta] = true carga tambien la ruta GPS (mas pesado).
  Future<List<Entrenamiento>> obtenerEntrenamientosEntre(
      int usuarioId,
      DateTime desde,
      DateTime hasta, {
        bool conRuta = false,
      }) async {
    final Database db = await _db;
    final List<Map<String, Object?>> filas = await db.query(
      Constantes.tablaEntrenamientos,
      columns: conRuta ? null : _columnasResumen,
      where: 'usuario_id = ? AND fecha_inicio >= ? AND fecha_inicio < ?',
      whereArgs: <Object>[
        usuarioId,
        desde.millisecondsSinceEpoch,
        hasta.millisecondsSinceEpoch,
      ],
      orderBy: 'fecha_inicio ASC',
    );
    return filas.map(Entrenamiento.desdeMapa).toList();
  }

  /// Resumen de cada una de las ultimas [semanas] semanas (lunes a domingo),
  /// de la mas antigua a la actual. Las semanas sin actividad valen 0.
  Future<List<ResumenSemana>> resumenPorSemana(int usuarioId, {int semanas = 12}) async {
    final DateTime inicioActual = inicioSemana(DateTime.now());
    final DateTime desde = _sumarDias(inicioActual, -7 * (semanas - 1));
    final DateTime hasta = _sumarDias(inicioActual, 7);

    final List<Entrenamiento> lista = await obtenerEntrenamientosEntre(usuarioId, desde, hasta);

    final List<ResumenSemana> resultado = <ResumenSemana>[];
    for (int i = 0; i < semanas; i++) {
      final DateTime inicio = _sumarDias(desde, 7 * i);
      final DateTime fin = _sumarDias(inicio, 7);
      double distancia = 0;
      Duration duracion = Duration.zero;
      int actividades = 0;
      final Set<int> dias = <int>{};
      for (final Entrenamiento e in lista) {
        if (!e.fechaInicio.isBefore(inicio) && e.fechaInicio.isBefore(fin)) {
          distancia += e.distanciaTotal;
          duracion += e.duracion;
          actividades++;
          dias.add(e.fechaInicio.weekday);
        }
      }
      resultado.add(ResumenSemana(
        inicio: inicio,
        distanciaMetros: distancia,
        duracion: duracion,
        actividades: actividades,
        diasActivos: dias,
      ));
    }
    return resultado;
  }

  /// Serie: cuantas semanas seguidas (hasta la actual o la anterior)
  /// tienen al menos un entrenamiento.
  Future<int> semanasSeguidas(int usuarioId) async {
    final Database db = await _db;
    final List<Map<String, Object?>> filas = await db.query(
      Constantes.tablaEntrenamientos,
      columns: <String>['fecha_inicio'],
      where: 'usuario_id = ?',
      whereArgs: <Object>[usuarioId],
      orderBy: 'fecha_inicio DESC',
    );
    final Set<DateTime> semanasActivas = filas.map((Map<String, Object?> fila) {
      final DateTime fecha =
      DateTime.fromMillisecondsSinceEpoch((fila['fecha_inicio'] as num).toInt());
      return inicioSemana(fecha);
    }).toSet();

    DateTime semana = inicioSemana(DateTime.now());
    // Si esta semana aun no hay actividad, la serie puede seguir viva desde la anterior.
    if (!semanasActivas.contains(semana)) {
      semana = _sumarDias(semana, -7);
    }
    int serie = 0;
    while (semanasActivas.contains(semana)) {
      serie++;
      semana = _sumarDias(semana, -7);
    }
    return serie;
  }

  /// Mejores marcas del usuario (para la vitrina de trofeos).
  Future<Marcas> marcas(int usuarioId) async {
    final Database db = await _db;
    final List<Map<String, Object?>> filas = await db.rawQuery(
      'SELECT COALESCE(MAX(' + _sqlDistancia + '), 0) AS distancia, '
          'COALESCE(MAX(duracion_segundos), 0) AS segundos, '
          'COALESCE(MAX(pasos), 0) AS pasos, '
          'COALESCE(MAX(velocidad_maxima), 0) AS velocidad '
          'FROM ' +
          Constantes.tablaEntrenamientos +
          ' WHERE usuario_id = ?',
      <Object>[usuarioId],
    );
    if (filas.isEmpty) {
      return Marcas.vacias;
    }
    final Map<String, Object?> fila = filas.first;
    return Marcas(
      distanciaMaximaMetros: ((fila['distancia'] ?? 0) as num).toDouble(),
      duracionMaxima: Duration(seconds: ((fila['segundos'] ?? 0) as num).toInt()),
      pasosMaximos: ((fila['pasos'] ?? 0) as num).toInt(),
      velocidadMaxima: ((fila['velocidad'] ?? 0) as num).toDouble(),
    );
  }

  // =====================================================================
  // TIENDA DE MONEDAS (canjes)
  // =====================================================================

  /// Guarda un canje y devuelve su id.
  Future<int> insertarCanje(Canje canje) async {
    final Database db = await _db;
    return db.insert(Constantes.tablaCanjes, canje.aMapa());
  }

  /// Canjes del usuario, del mas reciente al mas antiguo.
  Future<List<Canje>> obtenerCanjes(int usuarioId) async {
    final Database db = await _db;
    final List<Map<String, Object?>> filas = await db.query(
      Constantes.tablaCanjes,
      where: 'usuario_id = ?',
      whereArgs: <Object>[usuarioId],
      orderBy: 'fecha DESC',
    );
    return filas.map(Canje.desdeMapa).toList();
  }

  /// Total de monedas gastadas por el usuario.
  Future<int> totalGastadoEnCanjes(int usuarioId) async {
    final Database db = await _db;
    final List<Map<String, Object?>> filas = await db.rawQuery(
      'SELECT COALESCE(SUM(costo), 0) AS total FROM ' +
          Constantes.tablaCanjes +
          ' WHERE usuario_id = ?',
      <Object>[usuarioId],
    );
    if (filas.isEmpty) {
      return 0;
    }
    return ((filas.first['total'] ?? 0) as num).toInt();
  }

  /// Lunes 00:00 de la semana de [fecha].
  static DateTime inicioSemana(DateTime fecha) {
    final DateTime dia = Formato.soloFecha(fecha);
    return _sumarDias(dia, -(dia.weekday - 1));
  }

  /// Suma dias de calendario (seguro aunque haya cambio de horario).
  static DateTime _sumarDias(DateTime fecha, int dias) {
    return DateTime(fecha.year, fecha.month, fecha.day + dias);
  }

  /// Cierra la conexion (por ejemplo, al cerrar la app).
  Future<void> cerrar() async {
    final Database? db = _baseDatos;
    if (db != null && db.isOpen) {
      await db.close();
    }
    _baseDatos = null;
  }
}
