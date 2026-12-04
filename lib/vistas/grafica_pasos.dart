// ignore_for_file: prefer_interpolation_to_compose_strings

import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';

import 'package:fitness_app/utils/formato.dart';
import 'package:fitness_app/utils/tema_app.dart';

/// Pasos acumulados de un dia (para la grafica semanal).
class DatoDiario {
  const DatoDiario({required this.fecha, required this.pasos});

  final DateTime fecha;
  final int pasos;
}

/// Grafica de barras con los pasos de los ultimos 7 dias.
/// El dia de hoy se dibuja con color intenso y la meta como linea punteada.
class GraficaPasosSemana extends StatelessWidget {
  const GraficaPasosSemana({
    super.key,
    required this.datos,
    required this.metaPasos,
  });

  /// Lista de 7 dias, del mas antiguo al mas reciente.
  final List<DatoDiario> datos;
  final int metaPasos;

  @override
  Widget build(BuildContext context) {
    final TextTheme textos = Theme.of(context).textTheme;
    final DateTime hoy = Formato.soloFecha(DateTime.now());

    int total = 0;
    int maximo = metaPasos;
    for (final DatoDiario dato in datos) {
      total += dato.pasos;
      maximo = math.max(maximo, dato.pasos);
    }
    final int promedio = datos.isEmpty ? 0 : (total / datos.length).round();
    final double maxY = maximo * 1.2;

    final List<BarChartGroupData> grupos = <BarChartGroupData>[];
    for (int i = 0; i < datos.length; i++) {
      final bool esHoy = Formato.soloFecha(datos[i].fecha) == hoy;
      grupos.add(
        BarChartGroupData(
          x: i,
          barRods: <BarChartRodData>[
            BarChartRodData(
              toY: datos[i].pasos.toDouble(),
              width: 18,
              color: esHoy ? TemaApp.pasos : TemaApp.pasos.withValues(alpha: 0.5),
              borderRadius: const BorderRadius.vertical(top: Radius.circular(6)),
              backDrawRodData: BackgroundBarChartRodData(
                show: true,
                toY: maxY,
                color: TemaApp.tarjetaElevada,
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 12),
      decoration: TemaApp.decoracionTarjeta(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              const Icon(Icons.bar_chart_rounded, color: TemaApp.pasos),
              const SizedBox(width: 8),
              Expanded(child: Text('Pasos de la semana', style: textos.titleMedium)),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'Promedio: ' + Formato.pasos(promedio) + ' pasos al día',
            style: textos.bodySmall,
          ),
          const SizedBox(height: 18),
          AspectRatio(
            aspectRatio: 1.7,
            child: BarChart(
              BarChartData(
                maxY: maxY,
                minY: 0,
                alignment: BarChartAlignment.spaceAround,
                barGroups: grupos,
                gridData: const FlGridData(show: false),
                borderData: FlBorderData(show: false),
                extraLinesData: ExtraLinesData(
                  horizontalLines: <HorizontalLine>[
                    HorizontalLine(
                      y: metaPasos.toDouble(),
                      color: TemaApp.acento.withValues(alpha: 0.7),
                      strokeWidth: 1,
                      dashArray: <int>[6, 4],
                    ),
                  ],
                ),
                titlesData: FlTitlesData(
                  leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 28,
                      getTitlesWidget: (double valor, TitleMeta meta) {
                        final int indice = valor.toInt();
                        if (indice < 0 || indice >= datos.length) {
                          return const SizedBox.shrink();
                        }
                        final bool esHoy = Formato.soloFecha(datos[indice].fecha) == hoy;
                        return Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Text(
                            Formato.inicialDia(datos[indice].fecha),
                            style: TextStyle(
                              color: esHoy ? TemaApp.textoPrincipal : TemaApp.textoSecundario,
                              fontWeight: esHoy ? FontWeight.w800 : FontWeight.w500,
                              fontSize: 13,
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
                barTouchData: BarTouchData(
                  enabled: true,
                  touchTooltipData: BarTouchTooltipData(
                    getTooltipColor: (BarChartGroupData grupo) => TemaApp.tarjetaElevada,
                    getTooltipItem: (
                        BarChartGroupData grupo,
                        int indiceGrupo,
                        BarChartRodData barra,
                        int indiceBarra,
                        ) {
                      return BarTooltipItem(
                        Formato.pasos(barra.toY.round()) + ' pasos',
                        const TextStyle(
                          color: TemaApp.textoPrincipal,
                          fontWeight: FontWeight.w700,
                        ),
                      );
                    },
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: <Widget>[
              Container(width: 16, height: 2, color: TemaApp.acento),
              const SizedBox(width: 6),
              Text('Meta diaria: ' + Formato.pasos(metaPasos), style: textos.labelMedium),
            ],
          ),
        ],
      ),
    );
  }
}

/// Grafica de linea generica para valores en el tiempo
/// (intensidad del acelerometro, velocidad GPS, etc.).
class GraficaLinea extends StatelessWidget {
  const GraficaLinea({
    super.key,
    required this.titulo,
    required this.valores,
    required this.color,
    required this.unidad,
    this.icono = Icons.show_chart_rounded,
    this.alturaRelativa = 2.0,
  });

  final String titulo;

  /// Valores en orden cronologico.
  final List<double> valores;
  final Color color;
  final String unidad;
  final IconData icono;

  /// Ancho / alto de la grafica.
  final double alturaRelativa;

  @override
  Widget build(BuildContext context) {
    final TextTheme textos = Theme.of(context).textTheme;

    double maximo = 0;
    double suma = 0;
    for (final double valor in valores) {
      maximo = math.max(maximo, valor);
      suma += valor;
    }
    final double promedio = valores.isEmpty ? 0 : suma / valores.length;
    final double maxY = maximo <= 0 ? 1 : maximo * 1.15;

    final List<FlSpot> puntos = <FlSpot>[];
    for (int i = 0; i < valores.length; i++) {
      puntos.add(FlSpot(i.toDouble(), valores[i]));
    }

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: TemaApp.decoracionTarjeta(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(icono, color: color),
              const SizedBox(width: 8),
              Expanded(child: Text(titulo, style: textos.titleMedium)),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'Promedio: ' + Formato.decimal(promedio, decimales: 2) + ' ' + unidad +
                '   Máximo: ' + Formato.decimal(maximo, decimales: 2) + ' ' + unidad,
            style: textos.bodySmall,
          ),
          const SizedBox(height: 16),
          if (puntos.length < 2)
            SizedBox(
              height: 80,
              child: Center(
                child: Text('Aún no hay datos suficientes', style: textos.bodySmall),
              ),
            )
          else
            AspectRatio(
              aspectRatio: alturaRelativa,
              child: LineChart(
                LineChartData(
                  minY: 0,
                  maxY: maxY,
                  minX: 0,
                  maxX: (puntos.length - 1).toDouble(),
                  borderData: FlBorderData(show: false),
                  lineTouchData: const LineTouchData(enabled: false),
                  titlesData: const FlTitlesData(show: false),
                  gridData: FlGridData(
                    show: true,
                    drawVerticalLine: false,
                    horizontalInterval: maxY / 4,
                    getDrawingHorizontalLine: (double valor) {
                      return const FlLine(color: TemaApp.borde, strokeWidth: 0.5);
                    },
                  ),
                  lineBarsData: <LineChartBarData>[
                    LineChartBarData(
                      spots: puntos,
                      isCurved: true,
                      preventCurveOverShooting: true,
                      color: color,
                      barWidth: 3,
                      isStrokeCapRound: true,
                      dotData: const FlDotData(show: false),
                      belowBarData: BarAreaData(
                        show: true,
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: <Color>[
                            color.withValues(alpha: 0.35),
                            color.withValues(alpha: 0.0),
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
