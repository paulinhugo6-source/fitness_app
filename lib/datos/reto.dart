import 'package:material_ui/material_ui.dart';

/// Reto mensual calculado con los entrenamientos guardados en el telefono.
/// Ejemplo: "Reto de noviembre: 400 minutos" -> valorActual = minutos del mes.
class Reto {
  const Reto({
    required this.id,
    required this.titulo,
    required this.descripcion,
    required this.icono,
    required this.color,
    required this.meta,
    required this.valorActual,
    required this.unidad,
    required this.fechaInicio,
    required this.fechaFin,
  });

  /// Identificador interno (ej. "minutos_mes").
  final String id;
  final String titulo;
  final String descripcion;
  final IconData icono;
  final Color color;

  /// Valor a alcanzar (ej. 400 minutos).
  final double meta;

  /// Avance actual calculado con SQLite.
  final double valorActual;

  /// "min", "km", "pasos", "actividades"...
  final String unidad;

  /// Periodo del reto (primer dia del mes a primer dia del siguiente).
  final DateTime fechaInicio;
  final DateTime fechaFin;

  /// Avance entre 0.0 y 1.0.
  double get progreso {
    if (meta <= 0) {
      return 0;
    }
    return (valorActual / meta).clamp(0.0, 1.0).toDouble();
  }

  bool get completado => valorActual >= meta;

  /// Dias que faltan para que termine el reto.
  int get diasRestantes {
    final int dias = fechaFin.difference(DateTime.now()).inDays;
    return dias < 0 ? 0 : dias;
  }
}

/// Trofeo de la vitrina: se desbloquea al cumplir una condicion
/// (primera actividad, 10 actividades, 5 km en una sesion, etc.).
class Trofeo {
  const Trofeo({
    required this.titulo,
    required this.descripcion,
    required this.icono,
    required this.desbloqueado,
  });

  final String titulo;

  /// Que hay que hacer para obtenerlo.
  final String descripcion;
  final IconData icono;
  final bool desbloqueado;
}
