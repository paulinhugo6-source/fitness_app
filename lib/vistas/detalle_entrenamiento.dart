// ignore_for_file: prefer_interpolation_to_compose_strings

import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

import 'package:fitness_app/datos/base_datos_service.dart';
import 'package:fitness_app/datos/entrenamiento.dart';
import 'package:fitness_app/datos/punto_ruta.dart';
import 'package:fitness_app/utils/constantes.dart';
import 'package:fitness_app/utils/formato.dart';
import 'package:fitness_app/utils/tema_app.dart';
import 'package:fitness_app/vistas/dialogo_permiso.dart';
import 'package:fitness_app/vistas/grafica_pasos.dart';
import 'package:fitness_app/vistas/tarjeta_estadistica.dart';
import 'package:fitness_app/vistas/vista_mapa.dart';

/// Detalle de un entrenamiento guardado: estadisticas, ruta en el mapa
/// y graficas (RF-06: "acceder a los detalles de cada sesion").
class PantallaDetalleEntrenamiento extends StatefulWidget {
  const PantallaDetalleEntrenamiento({super.key, required this.entrenamientoId});

  final int entrenamientoId;

  @override
  State<PantallaDetalleEntrenamiento> createState() => _PantallaDetalleEntrenamientoState();
}

class _PantallaDetalleEntrenamientoState extends State<PantallaDetalleEntrenamiento> {
  Entrenamiento? _entrenamiento;
  bool _cargando = true;

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  Future<void> _cargar() async {
    try {
      final Entrenamiento? encontrado =
      await BaseDatosService.instancia.obtenerEntrenamiento(widget.entrenamientoId);
      if (!mounted) {
        return;
      }
      setState(() {
        _entrenamiento = encontrado;
        _cargando = false;
      });
    } catch (error) {
      debugPrint('Error al cargar detalle: ' + error.toString());
      if (mounted) {
        setState(() => _cargando = false);
      }
    }
  }

  Future<void> _eliminar() async {
    final bool? confirmar = await showDialog<bool>(
      context: context,
      builder: (BuildContext contextoDialogo) {
        return AlertDialog(
          title: const Text('¿Eliminar entrenamiento?'),
          content: const Text('Se borrará de tu historial y no se puede deshacer.'),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(contextoDialogo).pop(false),
              child: const Text('Cancelar', style: TextStyle(color: TemaApp.textoSecundario)),
            ),
            TextButton(
              onPressed: () => Navigator.of(contextoDialogo).pop(true),
              child: const Text('Eliminar', style: TextStyle(color: TemaApp.error)),
            ),
          ],
        );
      },
    );
    if (confirmar != true || !mounted) {
      return;
    }
    final bool borrado =
    await BaseDatosService.instancia.eliminarEntrenamiento(widget.entrenamientoId);
    if (!mounted) {
      return;
    }
    if (borrado) {
      mostrarAviso(context, 'Entrenamiento eliminado.', tipo: TipoAviso.informacion);
      Navigator.of(context).pop(true);
    } else {
      mostrarAviso(context, 'No se pudo eliminar.', tipo: TipoAviso.error);
    }
  }

  @override
  Widget build(BuildContext context) {
    final Entrenamiento? entrenamiento = _entrenamiento;

    return Scaffold(
      appBar: AppBar(
        title: Text(entrenamiento?.tipo.nombreCorto ?? 'Detalle'),
        actions: <Widget>[
          if (entrenamiento != null)
            IconButton(
              tooltip: 'Eliminar',
              icon: const Icon(Icons.delete_outline, color: TemaApp.error),
              onPressed: _eliminar,
            ),
        ],
      ),
      body: SafeArea(
        child: _cargando
            ? const Center(child: CircularProgressIndicator())
            : entrenamiento == null
            ? const Center(child: Text('No se encontró el entrenamiento.'))
            : _contenido(context, entrenamiento),
      ),
    );
  }

  Widget _contenido(BuildContext context, Entrenamiento e) {
    final TextTheme textos = Theme.of(context).textTheme;
    final List<double> velocidadesKmh =
    e.ruta.map((PuntoRuta punto) => punto.velocidad * 3.6).toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
      children: <Widget>[
        // ---------- Encabezado ----------
        Container(
          padding: const EdgeInsets.all(18),
          decoration: TemaApp.decoracionTarjeta(color: TemaApp.acentoSuave),
          child: Row(
            children: <Widget>[
              Icon(e.tipo.icono, color: TemaApp.acento, size: 44),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(e.tipo.nombre, style: textos.titleLarge),
                    const SizedBox(height: 2),
                    Text(Formato.fechaLarga(e.fechaInicio), style: textos.bodyMedium),
                    Text(
                      Formato.hora(e.fechaInicio) + ' a ' + Formato.hora(e.fechaFin) +
                          '  ·  ID #' + (e.id ?? 0).toString(),
                      style: textos.bodySmall,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // ---------- Mapa de la ruta ----------
        _MapaRuta(ruta: e.ruta),
        const SizedBox(height: 14),

        // ---------- Metricas principales ----------
        Row(
          children: <Widget>[
            Expanded(
              child: TarjetaEstadistica(
                titulo: 'Duración',
                icono: Icons.timer_outlined,
                valor: Formato.cronometro(e.duracion),
                color: TemaApp.tiempo,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: TarjetaEstadistica(
                titulo: 'Distancia',
                subtitulo: e.fuenteDistancia,
                icono: Icons.route,
                valor: Formato.kilometros(e.distanciaTotal),
                unidad: 'km',
                color: TemaApp.distancia,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: <Widget>[
            Expanded(
              child: TarjetaEstadistica(
                titulo: 'Pasos',
                icono: Icons.directions_walk,
                valor: Formato.pasos(e.pasos),
                color: TemaApp.pasos,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: TarjetaEstadistica(
                titulo: 'Calorías',
                icono: Icons.local_fire_department,
                valor: e.calorias.round().toString(),
                unidad: 'kcal',
                color: TemaApp.calorias,
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),

        // ---------- Mas estadisticas ----------
        Container(
          padding: const EdgeInsets.all(18),
          decoration: TemaApp.decoracionTarjeta(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text('Estadísticas de la sesión', style: textos.titleMedium),
              const SizedBox(height: 10),
              _Fila(
                icono: e.nivelPredominante.icono,
                color: e.nivelPredominante.color,
                etiqueta: 'Actividad predominante',
                valor: e.nivelPredominante.etiqueta,
              ),
              _Fila(
                icono: Icons.speed,
                color: TemaApp.velocidad,
                etiqueta: 'Velocidad promedio',
                valor: Formato.velocidad(e.velocidadPromedio),
              ),
              _Fila(
                icono: Icons.bolt,
                color: TemaApp.velocidad,
                etiqueta: 'Velocidad máxima',
                valor: Formato.velocidad(e.velocidadMaxima),
              ),
              _Fila(
                icono: Icons.av_timer,
                color: TemaApp.acento,
                etiqueta: 'Ritmo',
                valor: Formato.ritmo(e.duracion, e.distanciaTotal),
              ),
              _Fila(
                icono: Icons.directions_walk,
                color: TemaApp.pasos,
                etiqueta: 'Cadencia',
                valor: e.cadencia.round().toString() + ' pasos/min',
              ),
              _Fila(
                icono: Icons.vibration,
                color: TemaApp.calorias,
                etiqueta: 'Intensidad promedio / máxima',
                valor: Formato.decimal(e.intensidadPromedio, decimales: 2) + ' / ' +
                    Formato.decimal(e.intensidadMaxima, decimales: 2) + ' m/s²',
              ),
              _Fila(
                icono: Icons.threesixty,
                color: TemaApp.distancia,
                etiqueta: 'Giros detectados (giroscopio)',
                valor: e.giros.toString(),
              ),
              const Divider(height: 22),
              _Fila(
                icono: Icons.straighten,
                color: TemaApp.pasos,
                etiqueta: 'Distancia por podómetro',
                valor: Formato.distancia(e.distanciaPasos),
              ),
              _Fila(
                icono: Icons.satellite_alt,
                color: TemaApp.distancia,
                etiqueta: 'Distancia por GPS',
                valor: Formato.distancia(e.distanciaGps) + ' (' + e.ruta.length.toString() + ' puntos)',
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // ---------- Graficas ----------
        GraficaLinea(
          titulo: 'Intensidad durante la sesión',
          valores: e.muestrasIntensidad,
          color: TemaApp.calorias,
          unidad: 'm/s²',
          icono: Icons.vibration,
        ),
        const SizedBox(height: 14),
        GraficaLinea(
          titulo: 'Velocidad (GPS)',
          valores: velocidadesKmh,
          color: TemaApp.velocidad,
          unidad: 'km/h',
          icono: Icons.speed,
        ),
      ],
    );
  }
}

/// Mapa con la ruta completa, ajustado para que se vea todo el recorrido.
class _MapaRuta extends StatefulWidget {
  const _MapaRuta({required this.ruta});

  final List<PuntoRuta> ruta;

  @override
  State<_MapaRuta> createState() => _MapaRutaState();
}

class _MapaRutaState extends State<_MapaRuta> {
  /// Vista del mapa: predeterminada, satelite o relieve.
  TipoMapa _tipoMapa = TipoMapa.predeterminada;

  @override
  Widget build(BuildContext context) {
    final List<PuntoRuta> ruta = widget.ruta;
    final TextTheme textos = Theme.of(context).textTheme;

    if (ruta.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(18),
        decoration: TemaApp.decoracionTarjeta(colorBorde: TemaApp.borde),
        child: Row(
          children: <Widget>[
            const Icon(Icons.location_off, color: TemaApp.textoSecundario),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                'Sin ruta GPS registrada (entrenamiento en interiores o sin permiso de ubicación). '
                    'La distancia se estimó con el podómetro.',
                style: textos.bodySmall,
              ),
            ),
          ],
        ),
      );
    }

    final List<LatLng> puntos = ruta.map((PuntoRuta punto) => punto.latLng).toList();
    final bool variosPuntos = puntos.length >= 2;

    return ClipRRect(
      borderRadius: BorderRadius.circular(TemaApp.radioTarjeta),
      child: SizedBox(
        height: 260,
        child: Stack(
          children: <Widget>[
            FlutterMap(
              options: MapOptions(
                initialCenter: puntos.first,
                initialZoom: Constantes.zoomMapa,
                minZoom: 3,
                maxZoom: 19,
                initialCameraFit: variosPuntos
                    ? CameraFit.bounds(
                  bounds: LatLngBounds.fromPoints(puntos),
                  padding: const EdgeInsets.all(36),
                )
                    : null,
                interactionOptions: const InteractionOptions(
                  flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
                ),
              ),
              children: <Widget>[
                _tipoMapa.capa(),
                if (variosPuntos)
                  PolylineLayer(
                    polylines: <Polyline>[
                      Polyline(
                        points: puntos,
                        strokeWidth: 5,
                        color: TemaApp.acento,
                        borderStrokeWidth: 2,
                        borderColor: const Color(0xFFFFFFFF),
                      ),
                    ],
                  ),
                MarkerLayer(
                  markers: <Marker>[
                    Marker(
                      point: puntos.first,
                      width: 30,
                      height: 30,
                      child: const _Punto(color: TemaApp.exito, icono: Icons.flag),
                    ),
                    if (variosPuntos)
                      Marker(
                        point: puntos.last,
                        width: 30,
                        height: 30,
                        child: const _Punto(color: TemaApp.error, icono: Icons.sports_score),
                      ),
                  ],
                ),
                _tipoMapa.credito(),
              ],
            ),
            // Selector de las 3 vistas (esquina superior derecha).
            Positioned(
              top: 10,
              right: 10,
              child: SelectorVistaMapa(
                actual: _tipoMapa,
                compacto: true,
                alCambiar: (TipoMapa tipo) => setState(() => _tipoMapa = tipo),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Marcador redondo de inicio / fin.
class _Punto extends StatelessWidget {
  const _Punto({required this.color, required this.icono});

  final Color color;
  final IconData icono;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: color,
        border: Border.all(color: const Color(0xFFFFFFFF), width: 2),
      ),
      child: Icon(icono, size: 16, color: const Color(0xFFFFFFFF)),
    );
  }
}

/// Fila "icono - etiqueta ........ valor".
class _Fila extends StatelessWidget {
  const _Fila({
    required this.icono,
    required this.color,
    required this.etiqueta,
    required this.valor,
  });

  final IconData icono;
  final Color color;
  final String etiqueta;
  final String valor;

  @override
  Widget build(BuildContext context) {
    final TextTheme textos = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: <Widget>[
          Icon(icono, size: 20, color: color),
          const SizedBox(width: 12),
          Expanded(child: Text(etiqueta, style: textos.bodyMedium)),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              valor,
              textAlign: TextAlign.right,
              style: textos.titleSmall?.copyWith(color: color),
            ),
          ),
        ],
      ),
    );
  }
}
