// ignore_for_file: prefer_interpolation_to_compose_strings

import 'package:intl/intl.dart';

/// Funciones para mostrar datos de forma legible en la interfaz:
/// tiempos, distancias, velocidades, pasos, calorias y fechas en espanol.
class Formato {
  Formato._();

  static const List<String> _diasSemana = <String>[
    'Lunes', 'Martes', 'Miércoles', 'Jueves', 'Viernes', 'Sábado', 'Domingo',
  ];

  static const List<String> _diasSemanaInicial = <String>[
    'L', 'M', 'M', 'J', 'V', 'S', 'D',
  ];

  static const List<String> _mesesCortos = <String>[
    'ene', 'feb', 'mar', 'abr', 'may', 'jun',
    'jul', 'ago', 'sep', 'oct', 'nov', 'dic',
  ];

  static const List<String> _mesesLargos = <String>[
    'enero', 'febrero', 'marzo', 'abril', 'mayo', 'junio',
    'julio', 'agosto', 'septiembre', 'octubre', 'noviembre', 'diciembre',
  ];

  static final NumberFormat _enteros = NumberFormat.decimalPattern('es_MX');

  /// Agrega un cero a la izquierda: 5 -> "05".
  static String _dosDigitos(int valor) {
    return valor.toString().padLeft(2, '0');
  }

  // ================= TIEMPO =================

  /// Cronometro: 00:25:13 (siempre horas, minutos y segundos).
  static String cronometro(Duration duracion) {
    final String horas = _dosDigitos(duracion.inHours);
    final String minutos = _dosDigitos(duracion.inMinutes.remainder(60));
    final String segundos = _dosDigitos(duracion.inSeconds.remainder(60));
    return horas + ':' + minutos + ':' + segundos;
  }

  /// Texto corto: "45 s", "25 min" o "1 h 05 min".
  static String duracionCorta(Duration duracion) {
    if (duracion.inMinutes < 1) {
      return duracion.inSeconds.toString() + ' s';
    }
    if (duracion.inHours < 1) {
      return duracion.inMinutes.toString() + ' min';
    }
    final String minutos = _dosDigitos(duracion.inMinutes.remainder(60));
    return duracion.inHours.toString() + ' h ' + minutos + ' min';
  }

  // ================= DISTANCIA =================

  /// "850 m" si es menor a 1 km; "2.45 km" si es mayor.
  static String distancia(double metros) {
    if (metros < 1000) {
      return metros.round().toString() + ' m';
    }
    return (metros / 1000).toStringAsFixed(2) + ' km';
  }

  /// Solo el numero en kilometros: "2.45".
  static String kilometros(double metros) {
    return (metros / 1000).toStringAsFixed(2);
  }

  // ================= VELOCIDAD Y RITMO =================

  /// Convierte m/s a texto en km/h: "8.5 km/h".
  static String velocidad(double metrosPorSegundo) {
    double kmh = 0;
    if (metrosPorSegundo.isFinite && metrosPorSegundo > 0) {
      kmh = metrosPorSegundo * 3.6;
    }
    return kmh.toStringAsFixed(1) + ' km/h';
  }

  /// Ritmo (cuanto tardas en recorrer 1 km): "6:12 /km".
  static String ritmo(Duration duracion, double metros) {
    const String sinDato = '--:-- /km';
    if (metros < 10 || duracion.inSeconds == 0) {
      return sinDato;
    }
    final double segundosPorKm = duracion.inSeconds / (metros / 1000);
    if (!segundosPorKm.isFinite) {
      return sinDato;
    }
    final int total = segundosPorKm.round();
    final int minutos = total ~/ 60;
    return minutos.toString() + ':' + _dosDigitos(total % 60) + ' /km';
  }

  // ================= PASOS Y CALORIAS =================

  /// Separador de miles: 8,432.
  static String pasos(int cantidad) {
    return _enteros.format(cantidad);
  }

  /// "261 kcal".
  static String calorias(double kcal) {
    return kcal.round().toString() + ' kcal';
  }

  // ================= NUMEROS DE SENSORES =================

  /// Numero con signo y decimales fijos para ejes X/Y/Z: "+1.23" o "-0.45".
  static String eje(double valor, {int decimales = 2}) {
    final String texto = valor.abs().toStringAsFixed(decimales);
    if (valor < 0) {
      return '-' + texto;
    }
    return '+' + texto;
  }

  /// Coordenada GPS con 6 decimales (precision aproximada de 10 cm).
  static String coordenada(double valor) {
    return valor.toStringAsFixed(6);
  }

  /// Numero con decimales fijos.
  static String decimal(double valor, {int decimales = 1}) {
    return valor.toStringAsFixed(decimales);
  }

  // ================= FECHAS =================

  /// "Martes 24 de nov" (como el encabezado del Resumen).
  static String fechaEncabezado(DateTime fecha) {
    final String dia = _diasSemana[fecha.weekday - 1];
    final String mes = _mesesCortos[fecha.month - 1];
    return dia + ' ' + fecha.day.toString() + ' de ' + mes;
  }

  /// "24 de noviembre de 2026".
  static String fechaLarga(DateTime fecha) {
    final String mes = _mesesLargos[fecha.month - 1];
    return fecha.day.toString() + ' de ' + mes + ' de ' + fecha.year.toString();
  }

  /// "24/11/26".
  static String fechaCorta(DateTime fecha) {
    final String dia = _dosDigitos(fecha.day);
    final String mes = _dosDigitos(fecha.month);
    final String anio = _dosDigitos(fecha.year % 100);
    return dia + '/' + mes + '/' + anio;
  }

  /// "18:14".
  static String hora(DateTime fecha) {
    return _dosDigitos(fecha.hour) + ':' + _dosDigitos(fecha.minute);
  }

  /// "24/11/26 - 18:14".
  static String fechaHora(DateTime fecha) {
    return fechaCorta(fecha) + ' - ' + hora(fecha);
  }

  /// Inicial del dia de la semana para las graficas: L, M, M, J, V, S, D.
  static String inicialDia(DateTime fecha) {
    return _diasSemanaInicial[fecha.weekday - 1];
  }

  /// Fecha sin hora (00:00:00), util para agrupar entrenamientos por dia.
  static DateTime soloFecha(DateTime fecha) {
    return DateTime(fecha.year, fecha.month, fecha.day);
  }

  /// Saludo segun la hora del dia.
  static String saludo(DateTime fecha) {
    if (fecha.hour < 12) {
      return 'Buenos días';
    }
    if (fecha.hour < 19) {
      return 'Buenas tardes';
    }
    return 'Buenas noches';
  }
}
