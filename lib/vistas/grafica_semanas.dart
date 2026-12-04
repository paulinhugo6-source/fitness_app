// ignore_for_file: prefer_interpolation_to_compose_strings

import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';

import 'package:fitness_app/datos/base_datos_service.dart';
import 'package:fitness_app/utils/formato.dart';
import 'package:fitness_app/utils/tema_app.dart';

/// Que dato se grafica.
enum MetricaSemana {
  distancia('Distancia'),
  duracion('Duración'),
  actividades('Actividades');

  const MetricaSemana(this.etiqueta);
  final String etiqueta;
}

/// Tarjeta "Esta semana" + grafica de las ultimas 12 semanas
/// (pestana Tu -> Progreso).
///
///   Esta semana
///   Distancia   Duracion   Actividades
///   2.45 km     1h 20m     3
///   [Distancia] [Duracion] [Actividades]     <- elegir metrica
///   o----o----o----o----o----o----●          <- linea, la semana actual en rojo
///   OCT.           NOV.
class GraficaSemanas extends StatefulWidget {
  const GraficaSemanas({super.key, required this.semanas});

  /// Semanas de la mas antigua a la actual (la ultima es "esta semana").
  final List<ResumenSemana> semanas;

  @override
  State<GraficaSemanas> createState() => _GraficaSemanasState();
}

class _GraficaSemanasState extends State<GraficaSemanas> {
  MetricaSemana _metrica = MetricaSemana.distancia;

  static const List<String> _mesesCortos = <String>[
    'ENE.', 'FEB.', 'MAR.', 'ABR.', 'MAY.', 'JUN.',
    'JUL.', 'AGO.', 'SEP.', 'OCT.', 'NOV.', 'DIC.',
  ];

  /// Valor de una semana segun la metrica elegida.
  double _valor(ResumenSemana semana) {
    switch (_metrica) {
      case MetricaSemana.distancia:
        return semana.distanciaMetros / 1000; // km
      case MetricaSemana.duracion:
        return semana.duracion.inMinutes / 60; // horas
      case MetricaSemana.actividades:
        return semana.actividades.toDouble();
    }
  }

  String _textoEje(double valor) {
    switch (_metrica) {
      case MetricaSemana.distancia:
        return valor.toStringAsFixed(valor < 10 ? 1 : 0) + ' km';
      case MetricaSemana.duracion:
        return valor.toStringAsFixed(1) + ' h';
      case MetricaSemana.actividades:
        return valor.round().toString();
    }
  }

  @override
  Widget build(BuildContext context) {
    final TextTheme textos = Theme.of(context).textTheme;
    final List<ResumenSemana> semanas = widget.semanas;
    if (semanas.isEmpty) {
      return const SizedBox.shrink();
    }
    final ResumenSemana actual = semanas.last;

    final List<FlSpot> puntos = <FlSpot>[];
    double maximo = 0;
    for (int i = 0; i < semanas.length; i++) {
      final double valor = _valor(semanas[i]);
      maximo = math.max(maximo, valor);
      puntos.add(FlSpot(i.toDouble(), valor));
    }
    final double maxY = maximo <= 0 ? 1 : maximo * 1.2;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: TemaApp.decoracionTarjeta(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text('Esta semana', style: textos.titleMedium),
          const SizedBox(height: 12),

          // ---------- Resumen de la semana actual ----------
          Row(
            children: <Widget>[
              Expanded(
                child: _Dato(
                  etiqueta: 'Distancia',
                  valor: Formato.kilometros(actual.distanciaMetros) + ' km',
                ),
              ),
              Expanded(
                child: _Dato(
                  etiqueta: 'Duración',
                  valor: Formato.duracionCorta(actual.duracion),
                ),
              ),
              Expanded(
                child: _Dato(
                  etiqueta: 'Actividades',
                  valor: actual.actividades.toString(),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // ---------- Selector de metrica ----------
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: MetricaSemana.values.map((MetricaSemana metrica) {
                final bool elegida = metrica == _metrica;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(metrica.etiqueta),
                    selected: elegida,
                    onSelected: (_) => setState(() => _metrica = metrica),
                    selectedColor: TemaApp.acento,
                    backgroundColor: TemaApp.tarjetaElevada,
                    showCheckmark: false,
                    side: BorderSide.none,
                    labelStyle: TextStyle(
                      color: elegida ? TemaApp.sobreAcento : TemaApp.textoPrincipal,
                      fontWeight: FontWeight.w600,
                    ),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 8),
          Text('Últimas ' + semanas.length.toString() + ' semanas', style: textos.bodySmall),
          const SizedBox(height: 12),

          // ---------- Grafica ----------
          AspectRatio(
            aspectRatio: 1.9,
            child: LineChart(
              LineChartData(
                minX: 0,
                maxX: (semanas.length - 1).toDouble(),
                minY: 0,
                maxY: maxY,
                borderData: FlBorderData(show: false),
                gridData: FlGridData(
                  show: true,
                  drawVerticalLine: false,
                  horizontalInterval: maxY / 2,
                  getDrawingHorizontalLine: (double valor) {
                    return const FlLine(color: TemaApp.borde, strokeWidth: 0.5);
                  },
                ),
                lineTouchData: LineTouchData(
                  touchTooltipData: LineTouchTooltipData(
                    getTooltipColor: (LineBarSpot punto) => TemaApp.tarjetaElevada,
                    getTooltipItems: (List<LineBarSpot> tocados) {
                      return tocados.map((LineBarSpot punto) {
                        return LineTooltipItem(
                          _textoEje(punto.y),
                          const TextStyle(color: TemaApp.textoPrincipal, fontWeight: FontWeight.w700),
                        );
                      }).toList();
                    },
                  ),
                ),
                titlesData: FlTitlesData(
                  topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  rightTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 46,
                      interval: maxY / 2,
                      getTitlesWidget: (double valor, TitleMeta meta) {
                        return Padding(
                          padding: const EdgeInsets.only(left: 6),
                          child: Text(
                            _textoEje(valor),
                            style: const TextStyle(color: TemaApp.textoSecundario, fontSize: 11),
                          ),
                        );
                      },
                    ),
                  ),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 26,
                      interval: 1,
                      getTitlesWidget: (double valor, TitleMeta meta) {
                        final int indice = valor.round();
                        if (indice < 0 || indice >= semanas.length) {
                          return const SizedBox.shrink();
                        }
                        // Etiqueta del mes solo en la primera semana de cada mes.
                        final DateTime inicio = semanas[indice].inicio;
                        final bool primeraDelMes = indice == 0 ||
                            semanas[indice - 1].inicio.month != inicio.month;
                        if (!primeraDelMes) {
                          return const SizedBox.shrink();
                        }
                        return Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Text(
                            _mesesCortos[inicio.month - 1],
                            style: const TextStyle(color: TemaApp.textoSecundario, fontSize: 11),
                          ),
                        );
                      },
                    ),
                  ),
                ),
                lineBarsData: <LineChartBarData>[
                  LineChartBarData(
                    spots: puntos,
                    isCurved: false,
                    color: TemaApp.acento,
                    barWidth: 2.5,
                    dotData: FlDotData(
                      show: true,
                      getDotPainter: (FlSpot punto, double porcentaje, LineChartBarData barra, int indice) {
                        final bool esActual = indice == puntos.length - 1;
                        return FlDotCirclePainter(
                          radius: esActual ? 6 : 3.5,
                          color: esActual ? TemaApp.acento : TemaApp.fondo,
                          strokeWidth: 2,
                          strokeColor: TemaApp.acento,
                        );
                      },
                    ),
                    belowBarData: BarAreaData(
                      show: true,
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: <Color>[
                          TemaApp.acento.withValues(alpha: 0.25),
                          TemaApp.acento.withValues(alpha: 0.0),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Dato extends StatelessWidget {
  const _Dato({required this.etiqueta, required this.valor});

  final String etiqueta;
  final String valor;

  @override
  Widget build(BuildContext context) {
    final TextTheme textos = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(etiqueta, style: textos.labelMedium),
        const SizedBox(height: 2),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(valor, style: textos.titleLarge),
        ),
      ],
    );
  }
}
