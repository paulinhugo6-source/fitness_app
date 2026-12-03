// ignore_for_file: prefer_interpolation_to_compose_strings

import 'package:material_ui/material_ui.dart';

/// Recompensa que se puede canjear con monedas (coins) en la Tienda.
/// El catalogo es de ejemplo y vive en MonedasService.
class Premio {
  const Premio({
    required this.id,
    required this.nombre,
    required this.descripcion,
    required this.costo,
    required this.icono,
    required this.color,
    required this.categoria,
  });

  /// Identificador fijo (se guarda en la tabla canjes).
  final String id;
  final String nombre;
  final String descripcion;

  /// Precio en monedas.
  final int costo;
  final IconData icono;
  final Color color;

  /// "Bebidas", "Equipo", "Descuentos"...
  final String categoria;
}

/// Registro de un canje hecho por el usuario (tabla SQLite "canjes").
class Canje {
  const Canje({
    this.id,
    required this.usuarioId,
    required this.premioId,
    required this.costo,
    required this.fecha,
    required this.codigo,
  });

  final int? id;
  final int usuarioId;
  final String premioId;
  final int costo;
  final DateTime fecha;

  /// Codigo de canje que se muestra al usuario (ej. SPM-4K7Q2).
  final String codigo;

  Map<String, Object?> aMapa() {
    return <String, Object?>{
      if (id != null) 'id': id,
      'usuario_id': usuarioId,
      'premio_id': premioId,
      'costo': costo,
      'fecha': fecha.millisecondsSinceEpoch,
      'codigo': codigo,
    };
  }

  factory Canje.desdeMapa(Map<String, Object?> mapa) {
    return Canje(
      id: mapa['id'] as int?,
      usuarioId: (mapa['usuario_id'] as num).toInt(),
      premioId: mapa['premio_id'] as String,
      costo: (mapa['costo'] as num).toInt(),
      fecha: DateTime.fromMillisecondsSinceEpoch((mapa['fecha'] as num).toInt()),
      codigo: mapa['codigo'] as String,
    );
  }

  /// Sentencia SQL para crear la tabla (la usa base_datos_service.dart).
  static String sqlCrearTabla(String nombreTabla, String tablaUsuarios) {
    return 'CREATE TABLE IF NOT EXISTS ' + nombreTabla + ' ('
        'id INTEGER PRIMARY KEY AUTOINCREMENT, '
        'usuario_id INTEGER NOT NULL, '
        'premio_id TEXT NOT NULL, '
        'costo INTEGER NOT NULL, '
        'fecha INTEGER NOT NULL, '
        'codigo TEXT NOT NULL, '
        'FOREIGN KEY (usuario_id) REFERENCES ' + tablaUsuarios + '(id) ON DELETE CASCADE'
        ')';
  }
}
