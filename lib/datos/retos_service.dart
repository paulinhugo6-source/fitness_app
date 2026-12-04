// ignore_for_file: prefer_interpolation_to_compose_strings

import 'package:material_ui/material_ui.dart';

import 'package:fitness_app/datos/base_datos_service.dart';
import 'package:fitness_app/datos/entrenamiento.dart';
import 'package:fitness_app/datos/reto.dart';
import 'package:fitness_app/utils/constantes.dart';
import 'package:fitness_app/utils/tema_app.dart';

/// Calcula los retos del mes y los trofeos con los entrenamientos
/// REALES guardados en SQLite (no hay datos inventados ni servidor).
class RetosService {
  RetosService({BaseDatosService? baseDatos})
      : _baseDatos = baseDatos ?? BaseDatosService.instancia;

  final BaseDatosService _baseDatos;

  static const List<String> _meses = <String>[
    'enero', 'febrero', 'marzo', 'abril', 'mayo', 'junio',
    'julio', 'agosto', 'septiembre', 'octubre', 'noviembre', 'diciembre',
  ];

  /// Nombre del mes en espanol: "noviembre".
  static String nombreMes(DateTime fecha) => _meses[fecha.month - 1];

  // =====================================================================
  // RETOS DEL MES
  // =====================================================================

  Future<List<Reto>> retosDelMes(int usuarioId) async {
    final DateTime ahora = DateTime.now();
    final DateTime inicio = DateTime(ahora.year, ahora.month, 1);
    final DateTime fin = DateTime(ahora.year, ahora.month + 1, 1);
    final String mes = nombreMes(ahora);

    final List<Entrenamiento> lista =
    await _baseDatos.obtenerEntrenamientosEntre(usuarioId, inicio, fin);

    double minutos = 0;
    double kilometros = 0;
    double pasos = 0;
    double kmCorriendo = 0;
    final Set<int> diasActivos = <int>{};
    for (final Entrenamiento e in lista) {
      minutos += e.duracion.inSeconds / 60;
      kilometros += e.distanciaTotal / 1000;
      pasos += e.pasos;
      diasActivos.add(e.fechaInicio.day);
      if (e.tipo == TipoEntrenamiento.carrera) {
        kmCorriendo += e.distanciaTotal / 1000;
      }
    }

    return <Reto>[
      Reto(
        id: 'minutos_mes',
        titulo: 'Reto de ' + mes + ': 400 minutos',
        descripcion: 'Registra 400 minutos de actividad este mes.',
        icono: Icons.timer_outlined,
        color: TemaApp.acento,
        meta: 400,
        valorActual: minutos,
        unidad: 'min',
        fechaInicio: inicio,
        fechaFin: fin,
      ),
      Reto(
        id: 'dias_activos',
        titulo: 'Diez días de actividad',
        descripcion: 'Entrena al menos 10 días distintos en ' + mes + '.',
        icono: Icons.calendar_month,
        color: TemaApp.distancia,
        meta: 10,
        valorActual: diasActivos.length.toDouble(),
        unidad: 'días',
        fechaInicio: inicio,
        fechaFin: fin,
      ),
      Reto(
        id: 'km_mes',
        titulo: 'Reto de distancia: 50 km',
        descripcion: 'Suma 50 km caminando, corriendo o en bici este mes.',
        icono: Icons.route,
        color: TemaApp.distancia,
        meta: 50,
        valorActual: kilometros,
        unidad: 'km',
        fechaInicio: inicio,
        fechaFin: fin,
      ),
      Reto(
        id: 'pasos_mes',
        titulo: '100,000 pasos',
        descripcion: 'Acumula 100,000 pasos con el podómetro en ' + mes + '.',
        icono: Icons.directions_walk,
        color: TemaApp.pasos,
        meta: 100000,
        valorActual: pasos,
        unidad: 'pasos',
        fechaInicio: inicio,
        fechaFin: fin,
      ),
      Reto(
        id: 'carrera_mes',
        titulo: 'Corre 20 km',
        descripcion: 'Completa 20 km en actividades de Carrera.',
        icono: Icons.directions_run,
        color: TemaApp.calorias,
        meta: 20,
        valorActual: kmCorriendo,
        unidad: 'km',
        fechaInicio: inicio,
        fechaFin: fin,
      ),
    ];
  }

  // =====================================================================
  // VITRINA DE TROFEOS
  // =====================================================================

  Future<List<Trofeo>> trofeos(int usuarioId) async {
    final EstadisticasAcumuladas totales = await _baseDatos.estadisticas(usuarioId);
    final Marcas marcas = await _baseDatos.marcas(usuarioId);
    final int serie = await _baseDatos.semanasSeguidas(usuarioId);
    final int actividades = totales.totalEntrenamientos;

    return <Trofeo>[
      Trofeo(
        titulo: 'Primera actividad',
        descripcion: 'Guarda tu primer entrenamiento.',
        icono: Icons.flag,
        desbloqueado: actividades >= 1,
      ),
      Trofeo(
        titulo: 'Tercera actividad',
        descripcion: 'Completa 3 entrenamientos.',
        icono: Icons.looks_3,
        desbloqueado: actividades >= 3,
      ),
      Trofeo(
        titulo: 'Quinta actividad',
        descripcion: 'Completa 5 entrenamientos.',
        icono: Icons.looks_5,
        desbloqueado: actividades >= 5,
      ),
      Trofeo(
        titulo: 'Actividad número 10',
        descripcion: 'Completa 10 entrenamientos.',
        icono: Icons.emoji_events,
        desbloqueado: actividades >= 10,
      ),
      Trofeo(
        titulo: '5 km en una sesión',
        descripcion: 'Recorre 5 km en un solo entrenamiento.',
        icono: Icons.route,
        desbloqueado: marcas.distanciaMaximaMetros >= 5000,
      ),
      Trofeo(
        titulo: '10 km en una sesión',
        descripcion: 'Recorre 10 km en un solo entrenamiento.',
        icono: Icons.military_tech,
        desbloqueado: marcas.distanciaMaximaMetros >= 10000,
      ),
      Trofeo(
        titulo: 'Una hora activa',
        descripcion: 'Entrena 60 minutos seguidos.',
        icono: Icons.timer,
        desbloqueado: marcas.duracionMaxima.inMinutes >= 60,
      ),
      Trofeo(
        titulo: '10,000 pasos',
        descripcion: 'Da 10,000 pasos en un solo entrenamiento.',
        icono: Icons.directions_walk,
        desbloqueado: marcas.pasosMaximos >= 10000,
      ),
      Trofeo(
        titulo: 'Serie de 4 semanas',
        descripcion: 'Entrena al menos una vez por semana durante 4 semanas.',
        icono: Icons.local_fire_department,
        desbloqueado: serie >= 4,
      ),
      Trofeo(
        titulo: '100 km acumulados',
        descripcion: 'Suma 100 km entre todos tus entrenamientos.',
        icono: Icons.public,
        desbloqueado: totales.distanciaMetros >= 100000,
      ),
    ];
  }
}
