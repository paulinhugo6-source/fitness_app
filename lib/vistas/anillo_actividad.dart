import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'package:fitness_app/utils/tema_app.dart';

/// Datos de un anillo: cuanto se ha avanzado hacia una meta.
class DatoAnillo {
  const DatoAnillo({
    required this.etiqueta,
    required this.progreso,
    required this.color,
    required this.textoValor,
  });

  /// Nombre del anillo, por ejemplo "Pasos".
  final String etiqueta;

  /// Avance de 0.0 a 1.0 (valores mayores a 1 se dibujan como anillo completo).
  final double progreso;

  /// Color del anillo.
  final Color color;

  /// Texto que se muestra en la leyenda, por ejemplo "4,210 / 8,000".
  final String textoValor;
}

/// Anillos concentricos de actividad dibujados con CustomPainter.
/// El primer elemento de [anillos] es el anillo exterior.
class AnilloActividad extends StatelessWidget {
  const AnilloActividad({
    super.key,
    required this.anillos,
    this.tamano = 150,
    this.grosor = 16,
    this.separacion = 4,
  });

  final List<DatoAnillo> anillos;
  final double tamano;
  final double grosor;
  final double separacion;

  @override
  Widget build(BuildContext context) {
    // Animacion de entrada: los anillos se "llenan" al abrir la pantalla.
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: 1),
      duration: const Duration(milliseconds: 900),
      curve: Curves.easeOutCubic,
      builder: (BuildContext context, double factor, Widget? child) {
        return SizedBox(
          width: tamano,
          height: tamano,
          child: CustomPaint(
            painter: _PintorAnillos(
              anillos: anillos,
              grosor: grosor,
              separacion: separacion,
              factor: factor,
            ),
          ),
        );
      },
    );
  }
}

/// Tarjeta completa "Círculos de actividad": anillos a la izquierda
/// y leyenda con etiqueta y valor de cada anillo a la derecha.
class TarjetaAnillosActividad extends StatelessWidget {
  const TarjetaAnillosActividad({
    super.key,
    required this.anillos,
    this.titulo = 'Círculos de actividad',
  });

  final List<DatoAnillo> anillos;
  final String titulo;

  @override
  Widget build(BuildContext context) {
    final TextTheme textos = Theme.of(context).textTheme;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: TemaApp.decoracionTarjeta(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(titulo, style: textos.titleMedium),
          const SizedBox(height: 16),
          LayoutBuilder(
            builder: (BuildContext context, BoxConstraints restricciones) {
              // Responsivo: el anillo ocupa ~42% del ancho, maximo 160 px.
              final double tamano = math.min(restricciones.maxWidth * 0.42, 160);
              final double grosor = tamano * 0.11;

              return Row(
                children: <Widget>[
                  AnilloActividad(
                    anillos: anillos,
                    tamano: tamano,
                    grosor: grosor,
                    separacion: grosor * 0.25,
                  ),
                  const SizedBox(width: 20),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: anillos.map((DatoAnillo dato) {
                        return Padding(
                          padding: const EdgeInsets.symmetric(vertical: 6),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text(dato.etiqueta, style: textos.titleSmall),
                              const SizedBox(height: 2),
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.centerLeft,
                                child: Text(
                                  dato.textoValor,
                                  style: textos.titleMedium?.copyWith(
                                    color: dato.color,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

/// Dibuja los anillos: un circulo tenue de fondo y un arco brillante
/// proporcional al progreso, empezando arriba (las 12 en punto).
class _PintorAnillos extends CustomPainter {
  _PintorAnillos({
    required this.anillos,
    required this.grosor,
    required this.separacion,
    required this.factor,
  });

  final List<DatoAnillo> anillos;
  final double grosor;
  final double separacion;
  final double factor;

  @override
  void paint(Canvas canvas, Size size) {
    final Offset centro = size.center(Offset.zero);
    double radio = (math.min(size.width, size.height) - grosor) / 2;

    for (final DatoAnillo dato in anillos) {
      if (radio <= grosor / 2) {
        break; // No hay espacio para mas anillos.
      }

      // Fondo del anillo (mismo color, transparente).
      final Paint pinturaFondo = Paint()
        ..color = dato.color.withValues(alpha: 0.22)
        ..style = PaintingStyle.stroke
        ..strokeWidth = grosor;
      canvas.drawCircle(centro, radio, pinturaFondo);

      // Arco de progreso.
      final double progreso = dato.progreso.clamp(0.0, 1.0).toDouble() * factor;
      if (progreso > 0) {
        final Paint pinturaArco = Paint()
          ..color = dato.color
          ..style = PaintingStyle.stroke
          ..strokeWidth = grosor
          ..strokeCap = StrokeCap.round;

        canvas.drawArc(
          Rect.fromCircle(center: centro, radius: radio),
          -math.pi / 2, // Inicia arriba.
          2 * math.pi * progreso,
          false,
          pinturaArco,
        );
      }

      radio -= grosor + separacion;
    }
  }

  /// Solo se vuelve a dibujar si algo cambio (ahorra trabajo a la GPU).
  @override
  bool shouldRepaint(covariant _PintorAnillos anterior) {
    if (anterior.factor != factor ||
        anterior.grosor != grosor ||
        anterior.separacion != separacion ||
        anterior.anillos.length != anillos.length) {
      return true;
    }
    for (int i = 0; i < anillos.length; i++) {
      if (anterior.anillos[i].progreso != anillos[i].progreso ||
          anterior.anillos[i].color != anillos[i].color) {
        return true;
      }
    }
    return false;
  }
}