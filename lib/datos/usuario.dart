// ignore_for_file: prefer_interpolation_to_compose_strings

import 'dart:convert';

/// Usuario registrado localmente en el telefono.
/// La contrasena NUNCA se guarda en texto plano: solo su hash SHA-256 con sal.
/// La huella tampoco se guarda: solo un indicador de si el usuario
/// quiere usarla (el sistema Android hace la verificacion).
class Usuario {
  const Usuario({
    this.id,
    required this.nombre,
    required this.correo,
    required this.hashContrasena,
    required this.sal,
    required this.pesoKg,
    required this.estaturaCm,
    required this.longitudZancada,
    required this.metaPasos,
    required this.huellaActivada,
    required this.fechaRegistro,
    this.fechaNacimiento,
    this.genero,
    this.condicionFisica,
    this.actividadesFavoritas = const <String>[],
    this.finalidades = const <String>[],
  });

  /// Identificador (null antes de guardarse).
  final int? id;

  /// Nombre completo (nombre + apellido).
  final String nombre;

  /// Se guarda en minusculas y sin espacios; es unico.
  final String correo;

  /// Hash SHA-256 de (sal + contrasena).
  final String hashContrasena;

  /// Texto aleatorio unico por usuario que se mezcla con la contrasena.
  final String sal;

  /// Peso en kg (para estimar calorias).
  final double pesoKg;

  /// Estatura en cm (para sugerir la zancada).
  final double estaturaCm;

  /// Longitud de zancada en metros (distancia = pasos x zancada).
  final double longitudZancada;

  /// Meta diaria de pasos.
  final int metaPasos;

  /// true = se pide huella al iniciar sesion.
  final bool huellaActivada;

  final DateTime fechaRegistro;

  // ---------- Datos del cuestionario de registro ----------

  /// Fecha de nacimiento (no se muestra en el perfil).
  final DateTime? fechaNacimiento;

  /// "Hombre", "Mujer", "No binario" o "Prefiero no decirlo".
  final String? genero;

  /// "Principiante", "Intermedio", "Avanzado" o "Atleta profesional".
  final String? condicionFisica;

  /// Nombres internos de TipoEntrenamiento que le gustan (ej. "carrera").
  final List<String> actividadesFavoritas;

  /// Para que quiere usar la app (ej. "Cuidar la salud").
  final List<String> finalidades;

  // ================= DATOS CALCULADOS =================

  /// Iniciales para el avatar: "Edson Hernandez" -> "EH".
  String get iniciales {
    final List<String> partes = nombre
        .trim()
        .split(' ')
        .where((String parte) => parte.isNotEmpty)
        .toList();
    if (partes.isEmpty) {
      return '?';
    }
    if (partes.length == 1) {
      return partes.first.substring(0, 1).toUpperCase();
    }
    return (partes[0].substring(0, 1) + partes[1].substring(0, 1)).toUpperCase();
  }

  /// Primer nombre para los saludos.
  String get primerNombre {
    final String limpio = nombre.trim();
    if (limpio.isEmpty) {
      return '';
    }
    return limpio.split(' ').first;
  }

  /// Edad en anos (null si no se conoce la fecha de nacimiento).
  int? get edad {
    final DateTime? nacimiento = fechaNacimiento;
    if (nacimiento == null) {
      return null;
    }
    return calcularEdad(nacimiento, DateTime.now());
  }

  /// Calcula la edad cumplida a una fecha dada.
  static int calcularEdad(DateTime nacimiento, DateTime hoy) {
    int anios = hoy.year - nacimiento.year;
    final bool yaCumplio = hoy.month > nacimiento.month ||
        (hoy.month == nacimiento.month && hoy.day >= nacimiento.day);
    if (!yaCumplio) {
      anios--;
    }
    return anios;
  }

  /// Zancada sugerida segun la estatura (aprox. 41.5% de la estatura).
  static double zancadaSugerida(double estaturaCm) {
    return double.parse((estaturaCm * 0.415 / 100).toStringAsFixed(2));
  }

  // ================= COPIA CON CAMBIOS =================

  /// Devuelve una copia cambiando solo los campos indicados.
  Usuario copiarCon({
    int? id,
    String? nombre,
    double? pesoKg,
    double? estaturaCm,
    double? longitudZancada,
    int? metaPasos,
    bool? huellaActivada,
    DateTime? fechaNacimiento,
    String? genero,
    String? condicionFisica,
    List<String>? actividadesFavoritas,
    List<String>? finalidades,
  }) {
    return Usuario(
      id: id ?? this.id,
      nombre: nombre ?? this.nombre,
      correo: correo,
      hashContrasena: hashContrasena,
      sal: sal,
      pesoKg: pesoKg ?? this.pesoKg,
      estaturaCm: estaturaCm ?? this.estaturaCm,
      longitudZancada: longitudZancada ?? this.longitudZancada,
      metaPasos: metaPasos ?? this.metaPasos,
      huellaActivada: huellaActivada ?? this.huellaActivada,
      fechaRegistro: fechaRegistro,
      fechaNacimiento: fechaNacimiento ?? this.fechaNacimiento,
      genero: genero ?? this.genero,
      condicionFisica: condicionFisica ?? this.condicionFisica,
      actividadesFavoritas: actividadesFavoritas ?? this.actividadesFavoritas,
      finalidades: finalidades ?? this.finalidades,
    );
  }

  // ================= CONVERSION PARA SQLITE =================

  Map<String, Object?> aMapa() {
    return <String, Object?>{
      if (id != null) 'id': id,
      'nombre': nombre,
      'correo': correo,
      'hash_contrasena': hashContrasena,
      'sal': sal,
      'peso_kg': pesoKg,
      'estatura_cm': estaturaCm,
      'longitud_zancada': longitudZancada,
      'meta_pasos': metaPasos,
      'huella_activada': huellaActivada ? 1 : 0, // SQLite no tiene tipo bool
      'fecha_registro': fechaRegistro.millisecondsSinceEpoch,
      'fecha_nacimiento': fechaNacimiento?.millisecondsSinceEpoch,
      'genero': genero,
      'condicion_fisica': condicionFisica,
      'actividades_favoritas': jsonEncode(actividadesFavoritas),
      'finalidades': jsonEncode(finalidades),
    };
  }

  factory Usuario.desdeMapa(Map<String, Object?> mapa) {
    final Object? nacimiento = mapa['fecha_nacimiento'];
    return Usuario(
      id: mapa['id'] as int?,
      nombre: mapa['nombre'] as String? ?? '',
      correo: mapa['correo'] as String? ?? '',
      hashContrasena: mapa['hash_contrasena'] as String? ?? '',
      sal: mapa['sal'] as String? ?? '',
      pesoKg: ((mapa['peso_kg'] ?? 70) as num).toDouble(),
      estaturaCm: ((mapa['estatura_cm'] ?? 170) as num).toDouble(),
      longitudZancada: ((mapa['longitud_zancada'] ?? 0.7) as num).toDouble(),
      metaPasos: ((mapa['meta_pasos'] ?? 8000) as num).toInt(),
      huellaActivada: ((mapa['huella_activada'] ?? 0) as num).toInt() == 1,
      fechaRegistro: DateTime.fromMillisecondsSinceEpoch(
        ((mapa['fecha_registro'] ?? 0) as num).toInt(),
      ),
      fechaNacimiento: nacimiento is num
          ? DateTime.fromMillisecondsSinceEpoch(nacimiento.toInt())
          : null,
      genero: mapa['genero'] as String?,
      condicionFisica: mapa['condicion_fisica'] as String?,
      actividadesFavoritas: _listaDesdeJson(mapa['actividades_favoritas'] as String?),
      finalidades: _listaDesdeJson(mapa['finalidades'] as String?),
    );
  }

  /// Convierte el texto JSON guardado en una lista (vacia si falla).
  static List<String> _listaDesdeJson(String? json) {
    if (json == null || json.isEmpty) {
      return <String>[];
    }
    try {
      final List<dynamic> lista = jsonDecode(json) as List<dynamic>;
      return lista.map((dynamic valor) => valor.toString()).toList();
    } on FormatException {
      return <String>[];
    } on TypeError {
      return <String>[];
    }
  }

  /// Sentencia SQL para crear la tabla en instalaciones nuevas.
  static String sqlCrearTabla(String nombreTabla) {
    return 'CREATE TABLE ' + nombreTabla + ' ('
        'id INTEGER PRIMARY KEY AUTOINCREMENT, '
        'nombre TEXT NOT NULL, '
        'correo TEXT NOT NULL UNIQUE, '
        'hash_contrasena TEXT NOT NULL, '
        'sal TEXT NOT NULL, '
        'peso_kg REAL NOT NULL, '
        'estatura_cm REAL NOT NULL, '
        'longitud_zancada REAL NOT NULL, '
        'meta_pasos INTEGER NOT NULL, '
        'huella_activada INTEGER NOT NULL DEFAULT 0, '
        'fecha_registro INTEGER NOT NULL, '
        'fecha_nacimiento INTEGER, '
        'genero TEXT, '
        'condicion_fisica TEXT, '
        "actividades_favoritas TEXT NOT NULL DEFAULT '[]', "
        "finalidades TEXT NOT NULL DEFAULT '[]'"
        ')';
  }

  /// Sentencias para actualizar una base de datos de la version 1 a la 2
  /// (agrega las columnas nuevas sin borrar los datos existentes).
  static List<String> sqlMigracionV2(String nombreTabla) {
    final String prefijo = 'ALTER TABLE ' + nombreTabla + ' ADD COLUMN ';
    return <String>[
      prefijo + 'fecha_nacimiento INTEGER',
      prefijo + 'genero TEXT',
      prefijo + 'condicion_fisica TEXT',
      prefijo + "actividades_favoritas TEXT NOT NULL DEFAULT '[]'",
      prefijo + "finalidades TEXT NOT NULL DEFAULT '[]'",
    ];
  }
}
