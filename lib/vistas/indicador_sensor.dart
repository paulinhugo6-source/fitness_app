// ignore_for_file: prefer_interpolation_to_compose_strings

import 'package:material_ui/material_ui.dart';

import 'package:fitness_app/utils/constantes.dart';
import 'package:fitness_app/utils/formato.dart';
import 'package:fitness_app/utils/tema_app.dart';

/// Tarjeta que muestra en tiempo real los tres ejes (X, Y, Z) de un sensor
/// (acelerometro o giroscopio) con barras que crecen desde el centro:
/// hacia la derecha si el valor es positivo y hacia la izquierda si es negativo.
///
/// Si [disponible] es false muestra automaticamente la tarjeta
/// "Sensor no disponible" en lugar de las barras (RNF-04).
class IndicadorSensor extends StatelessWidget {
  const IndicadorSensor({
    super.key,
    required this.titulo,
    required this.icono,
    required this.color,
    required this.unidad,
    required this.x,
    required this.y,
    required this.z,
    required this.maximo,
    this.magnitud,
    this.disponible = true,
    this.mensajeNoDisponible,
    this.textoAccion,
    this.alPresionarAccion,
    this.pie,
  });

  /// Nombre del sensor, por ejemplo "Acelerómetro".
  final String titulo;
  final IconData icono;
  final Color color;

  /// Unidad de medida, por ejemplo "m/s²" o "rad/s".
  final String unidad;

  /// Valores actuales de cada eje.
  final double x;
  final double y;
  final double z;

  /// Valor que llena por completo media barra (escala visual).
  final double maximo;

  /// Magnitud del vector (opcional), se muestra arriba a la derecha.
  final double? magnitud;

  /// false = el telefono no tiene el sensor o no hay permiso.
  final bool disponible;

  /// Texto a mostrar cuando no esta disponible.
  final String? mensajeNoDisponible;

  /// Boton opcional en la tarjeta de no disponible (ej. "Conceder permiso").
  final String? textoAccion;
  final VoidCallback? alPresionarAccion;

  /// Widget extra debajo de las barras (clasificacion, inclinacion, etc.).
  final Widget? pie;

  @override
  Widget build(BuildContext context) {
    if (!disponible) {
      return TarjetaSensorNoDisponible(
        titulo: titulo,
        icono: icono,
        mensaje: mensajeNoDisponible ?? Constantes.textoSensorNoDisponible,
        textoAccion: textoAccion,
        alPresionarAccion: alPresionarAccion,
      );
    }

    final TextTheme textos = Theme.of(context).textTheme;

    // RepaintBoundary: cuando cambian los valores del sensor (10 veces por
    // segundo) solo se redibuja esta tarjeta y no toda la pantalla.
    return RepaintBoundary(
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: TemaApp.decoracionTarjeta(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            // ---------- Encabezado ----------
            Row(
              children: <Widget>[
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.15),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(icono, color: color, size: 22),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(titulo, style: textos.titleMedium),
                      Text('Unidad: ' + unidad, style: textos.bodySmall),
                    ],
                  ),
                ),
                if (magnitud != null)
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: <Widget>[
                      Text(
                        Formato.decimal(magnitud!, decimales: 2),
                        style: textos.titleLarge?.copyWith(color: color),
                      ),
                      Text('magnitud', style: textos.labelSmall),
                    ],
                  ),
              ],
            ),
            const SizedBox(height: 18),

            // ---------- Barras X, Y, Z ----------
            BarraEje(etiqueta: 'X', valor: x, maximo: maximo, color: TemaApp.ejeX),
            const SizedBox(height: 12),
            BarraEje(etiqueta: 'Y', valor: y, maximo: maximo, color: TemaApp.ejeY),
            const SizedBox(height: 12),
            BarraEje(etiqueta: 'Z', valor: z, maximo: maximo, color: TemaApp.ejeZ),

            if (pie != null) ...<Widget>[
              const SizedBox(height: 18),
              pie!,
            ],
          ],
        ),
      ),
    );
  }
}

/// Una barra horizontal centrada para un eje.
/// El centro representa 0; crece a la derecha (positivo) o izquierda (negativo).
class BarraEje extends StatelessWidget {
  const BarraEje({
    super.key,
    required this.etiqueta,
    required this.valor,
    required this.maximo,
    required this.color,
  });

  final String etiqueta;
  final double valor;
  final double maximo;
  final Color color;

  @override
  Widget build(BuildContext context) {
    double fraccion = 0;
    if (maximo > 0) {
      fraccion = (valor / maximo).clamp(-1.0, 1.0).toDouble();
    }

    return Row(
      children: <Widget>[
        SizedBox(
          width: 22,
          child: Text(
            etiqueta,
            style: TextStyle(color: color, fontWeight: FontWeight.w800, fontSize: 16),
          ),
        ),
        Expanded(
          child: LayoutBuilder(
            builder: (BuildContext context, BoxConstraints restricciones) {
              final double ancho = restricciones.maxWidth;
              final double mitad = ancho / 2;
              final double anchoRelleno = fraccion.abs() * mitad;
              final double inicio = fraccion >= 0 ? mitad : mitad - anchoRelleno;

              return SizedBox(
                height: 12,
                child: Stack(
                  children: <Widget>[
                    // Fondo
                    Container(
                      decoration: BoxDecoration(
                        color: TemaApp.tarjetaElevada,
                        borderRadius: BorderRadius.circular(6),
                      ),
                    ),
                    // Relleno
                    Positioned(
                      left: inicio,
                      top: 0,
                      bottom: 0,
                      width: anchoRelleno,
                      child: Container(
                        decoration: BoxDecoration(
                          color: color,
                          borderRadius: BorderRadius.circular(6),
                        ),
                      ),
                    ),
                    // Linea del cero
                    Positioned(
                      left: mitad - 1,
                      top: 0,
                      bottom: 0,
                      width: 2,
                      child: Container(color: TemaApp.textoSecundario),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
        SizedBox(
          width: 70,
          child: Text(
            Formato.eje(valor),
            textAlign: TextAlign.right,
            style: const TextStyle(
              color: TemaApp.textoPrincipal,
              fontWeight: FontWeight.w600,
              fontSize: 15,
              fontFeatures: <FontFeature>[FontFeature.tabularFigures()],
            ),
          ),
        ),
      ],
    );
  }
}

/// Medidor de intensidad del movimiento con la clasificacion
/// Descanso / Caminata / Trote (RF-03).
class MedidorIntensidad extends StatelessWidget {
  const MedidorIntensidad({
    super.key,
    required this.intensidad,
    required this.nivel,
    this.maximo = Constantes.intensidadMaximaVisual,
  });

  /// Intensidad promediada en m/s².
  final double intensidad;
  final NivelActividad nivel;
  final double maximo;

  @override
  Widget build(BuildContext context) {
    final TextTheme textos = Theme.of(context).textTheme;
    double fraccion = 0;
    if (maximo > 0) {
      fraccion = (intensidad / maximo).clamp(0.0, 1.0).toDouble();
    }
    final String textoIntensidad = Formato.decimal(intensidad, decimales: 2) + ' m/s²';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          children: <Widget>[
            Icon(nivel.icono, color: nivel.color, size: 26),
            const SizedBox(width: 8),
            Text(
              nivel.etiqueta,
              style: textos.titleLarge?.copyWith(color: nivel.color),
            ),
            const Spacer(),
            Text(textoIntensidad, style: textos.titleSmall),
          ],
        ),
        const SizedBox(height: 10),
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: SizedBox(
            height: 14,
            child: Stack(
              children: <Widget>[
                Container(color: TemaApp.tarjetaElevada),
                FractionallySizedBox(
                  widthFactor: fraccion,
                  child: Container(
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        colors: <Color>[
                          TemaApp.descanso,
                          TemaApp.caminata,
                          TemaApp.trote,
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 6),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: <Widget>[
            Text(NivelActividad.descanso.etiqueta, style: textos.labelSmall),
            Text(NivelActividad.caminata.etiqueta, style: textos.labelSmall),
            Text(NivelActividad.trote.etiqueta, style: textos.labelSmall),
          ],
        ),
      ],
    );
  }
}

/// "Nivel de burbuja": muestra la inclinacion del telefono.
/// La burbuja se mueve segun el cabeceo (adelante/atras) y el alabeo (lados).
class IndicadorInclinacion extends StatelessWidget {
  const IndicadorInclinacion({
    super.key,
    required this.cabeceoGrados,
    required this.alabeoGrados,
    this.tamano = 130,
  });

  /// Inclinacion adelante/atras en grados.
  final double cabeceoGrados;

  /// Inclinacion hacia los lados en grados.
  final double alabeoGrados;
  final double tamano;

  static const double _gradosMaximos = 45;

  @override
  Widget build(BuildContext context) {
    final TextTheme textos = Theme.of(context).textTheme;
    final double dx = (alabeoGrados / _gradosMaximos).clamp(-1.0, 1.0).toDouble();
    final double dy = (cabeceoGrados / _gradosMaximos).clamp(-1.0, 1.0).toDouble();
    final bool nivelado = cabeceoGrados.abs() < 5 && alabeoGrados.abs() < 5;
    final Color colorBurbuja = nivelado ? TemaApp.acento : TemaApp.advertencia;
    final String textoCabeceo = Formato.decimal(cabeceoGrados) + '°';
    final String textoAlabeo = Formato.decimal(alabeoGrados) + '°';

    return Row(
      children: <Widget>[
        SizedBox(
          width: tamano,
          height: tamano,
          child: Stack(
            children: <Widget>[
              // Circulo exterior
              Container(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: TemaApp.tarjetaElevada,
                  border: Border.all(color: TemaApp.borde, width: 2),
                ),
              ),
              // Circulo interior (zona nivelada)
              Center(
                child: Container(
                  width: tamano * 0.3,
                  height: tamano * 0.3,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: TemaApp.acento.withValues(alpha: 0.5), width: 1.5),
                  ),
                ),
              ),
              // Cruz central
              Center(child: Container(width: tamano, height: 1, color: TemaApp.borde)),
              Center(child: Container(width: 1, height: tamano, color: TemaApp.borde)),
              // Burbuja
              Align(
                alignment: Alignment(dx * 0.8, dy * 0.8),
                child: Container(
                  width: tamano * 0.18,
                  height: tamano * 0.18,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: colorBurbuja,
                    boxShadow: <BoxShadow>[
                      BoxShadow(color: colorBurbuja.withValues(alpha: 0.5), blurRadius: 12),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 18),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text('Orientación', style: textos.titleSmall),
              const SizedBox(height: 8),
              Text('Adelante / atrás', style: textos.bodySmall),
              Text(
                textoCabeceo,
                style: textos.titleLarge?.copyWith(color: TemaApp.distancia),
              ),
              const SizedBox(height: 6),
              Text('Lados', style: textos.bodySmall),
              Text(
                textoAlabeo,
                style: textos.titleLarge?.copyWith(color: TemaApp.pasos),
              ),
              const SizedBox(height: 6),
              Text(
                nivelado ? 'Teléfono nivelado' : 'Teléfono inclinado',
                style: textos.labelMedium?.copyWith(color: colorBurbuja),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Tarjeta que se muestra cuando el telefono no tiene un sensor
/// o cuando falta un permiso (RNF-04: la app no se cierra, informa).
class TarjetaSensorNoDisponible extends StatelessWidget {
  const TarjetaSensorNoDisponible({
    super.key,
    required this.titulo,
    required this.icono,
    required this.mensaje,
    this.textoAccion,
    this.alPresionarAccion,
  });

  final String titulo;
  final IconData icono;
  final String mensaje;
  final String? textoAccion;
  final VoidCallback? alPresionarAccion;

  @override
  Widget build(BuildContext context) {
    final TextTheme textos = Theme.of(context).textTheme;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: TemaApp.decoracionTarjeta(colorBorde: TemaApp.borde),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: TemaApp.error.withValues(alpha: 0.15),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.sensors_off, color: TemaApp.error, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        Icon(icono, size: 16, color: TemaApp.textoSecundario),
                        const SizedBox(width: 6),
                        Flexible(child: Text(titulo, style: textos.titleMedium)),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(mensaje, style: textos.bodySmall),
                  ],
                ),
              ),
            ],
          ),
          if (textoAccion != null && alPresionarAccion != null) ...<Widget>[
            const SizedBox(height: 14),
            OutlinedButton(
              onPressed: alPresionarAccion,
              child: Text(textoAccion!),
            ),
          ],
        ],
      ),
    );
  }
}
