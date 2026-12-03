import 'package:material_ui/material_ui.dart';

import 'package:fitness_app/utils/tema_app.dart';

/// Tarjeta reutilizable para mostrar una metrica de fitness
/// (pasos, distancia, tiempo, calorias, velocidad...).
///
/// Estilo basado en las tarjetas "Conteo" y "Distancia" del Resumen:
/// titulo arriba, subtitulo gris, numero grande de color y, opcionalmente,
/// una barra de marcas verticales que se llena segun el progreso hacia la meta.
class TarjetaEstadistica extends StatelessWidget {
  const TarjetaEstadistica({
    super.key,
    required this.titulo,
    required this.valor,
    required this.color,
    this.unidad,
    this.subtitulo,
    this.icono,
    this.progreso,
    this.alTocar,
  });

  /// Texto superior, por ejemplo "Pasos".
  final String titulo;

  /// Numero principal ya formateado, por ejemplo "8,432".
  final String valor;

  /// Color de la metrica (TemaApp.pasos, TemaApp.distancia, etc.).
  final Color color;

  /// Unidad junto al numero, por ejemplo "km". Opcional.
  final String? unidad;

  /// Texto gris debajo del titulo, por ejemplo "Hoy". Opcional.
  final String? subtitulo;

  /// Icono junto al titulo. Opcional.
  final IconData? icono;

  /// Avance hacia la meta entre 0.0 y 1.0. Si es null no se dibujan las marcas.
  final double? progreso;

  /// Accion al tocar la tarjeta. Si no es null se muestra la flecha ">".
  final VoidCallback? alTocar;

  @override
  Widget build(BuildContext context) {
    final TextTheme textos = Theme.of(context).textTheme;

    return Material(
      color: TemaApp.tarjeta,
      borderRadius: BorderRadius.circular(TemaApp.radioTarjeta),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: alTocar,
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              // ---------- Encabezado: icono + titulo + flecha ----------
              Row(
                children: <Widget>[
                  if (icono != null) ...<Widget>[
                    Icon(icono, color: color, size: 20),
                    const SizedBox(width: 8),
                  ],
                  Expanded(
                    child: Text(
                      titulo,
                      style: textos.titleMedium,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (alTocar != null)
                    Container(
                      width: 24,
                      height: 24,
                      decoration: const BoxDecoration(
                        color: TemaApp.tarjetaElevada,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.chevron_right,
                        size: 18,
                        color: TemaApp.textoSecundario,
                      ),
                    ),
                ],
              ),

              // ---------- Subtitulo ----------
              if (subtitulo != null) ...<Widget>[
                const SizedBox(height: 6),
                Text(subtitulo!, style: textos.bodySmall),
              ],

              const SizedBox(height: 4),

              // ---------- Valor grande + unidad ----------
              // FittedBox reduce el texto si no cabe (pantallas pequenas).
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: <Widget>[
                    Text(
                      valor,
                      style: textos.displaySmall?.copyWith(color: color),
                    ),
                    if (unidad != null) ...<Widget>[
                      const SizedBox(width: 6),
                      Text(
                        unidad!.toUpperCase(),
                        style: textos.titleMedium?.copyWith(
                          color: color,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ],
                ),
              ),

              // ---------- Marcas de progreso ----------
              if (progreso != null) ...<Widget>[
                const SizedBox(height: 12),
                _MarcasProgreso(
                  progreso: progreso!.clamp(0.0, 1.0).toDouble(),
                  color: color,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Fila de lineas verticales: las de color indican el avance hacia la meta,
/// las grises lo que falta (como el grafico de barras de las tarjetas del Resumen).
class _MarcasProgreso extends StatelessWidget {
  const _MarcasProgreso({
    required this.progreso,
    required this.color,
  });

  final double progreso;
  final Color color;

  static const int _totalMarcas = 24;

  @override
  Widget build(BuildContext context) {
    final int marcasLlenas = (progreso * _totalMarcas).round();

    return SizedBox(
      height: 28,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: List<Widget>.generate(_totalMarcas, (int indice) {
          final bool llena = indice < marcasLlenas;
          return Container(
            width: 2,
            height: indice.isEven ? 28 : 18,
            decoration: BoxDecoration(
              color: llena ? color : TemaApp.borde,
              borderRadius: BorderRadius.circular(1),
            ),
          );
        }),
      ),
    );
  }
}