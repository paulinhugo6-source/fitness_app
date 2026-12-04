// ignore_for_file: prefer_interpolation_to_compose_strings

import 'package:material_ui/material_ui.dart';

import 'package:fitness_app/datos/datos_registro.dart';
import 'package:fitness_app/utils/tema_app.dart';

/// Molde comun de las pantallas del registro:
///
///   <-                                Paso 3 de 9
///   ▬▬▬▬▬▬▬▬▬▬▬▬░░░░░░░░░░░░░░░░░░░░░░░░░░░░░░   (barra de progreso)
///   ¿Cuando es tu cumpleanos?                    (titulo grande)
///   Texto explicativo gris                       (subtitulo)
///   [ contenido de cada pantalla ]
///   [              Continuar               ]     (boton rojo fijo abajo)
///
/// Asi todas las pantallas del cuestionario se ven iguales (criterio #8)
/// y no se repite el mismo codigo 8 veces (criterio #9).
class PlantillaCuestionario extends StatelessWidget {
  const PlantillaCuestionario({
    super.key,
    required this.paso,
    required this.titulo,
    required this.contenido,
    required this.alContinuar,
    this.subtitulo,
    this.textoBoton = 'Continuar',
    this.habilitado = true,
    this.procesando = false,
    this.textoOmitir,
    this.alOmitir,
  });

  /// Numero de paso actual (1 a DatosRegistro.totalPasos).
  final int paso;
  final String titulo;
  final String? subtitulo;

  /// Widgets propios de cada pantalla (campos, opciones, cuadricula...).
  final List<Widget> contenido;

  final String textoBoton;
  final VoidCallback alContinuar;

  /// false = boton apagado hasta que el usuario responda.
  final bool habilitado;

  /// true = muestra un circulo de carga en el boton.
  final bool procesando;

  /// Boton de texto opcional debajo de Continuar (ej. "Omitir").
  final String? textoOmitir;
  final VoidCallback? alOmitir;

  @override
  Widget build(BuildContext context) {
    final TextTheme textos = Theme.of(context).textTheme;
    final double progreso = paso / DatosRegistro.totalPasos;

    return Scaffold(
      appBar: AppBar(
        actions: <Widget>[
          Padding(
            padding: const EdgeInsets.only(right: 20),
            child: Center(
              child: Text(
                'Paso ' + paso.toString() + ' de ' + DatosRegistro.totalPasos.toString(),
                style: textos.labelMedium,
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: <Widget>[
            // ---------- Barra de progreso ----------
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: TweenAnimationBuilder<double>(
                  tween: Tween<double>(begin: (paso - 1) / DatosRegistro.totalPasos, end: progreso),
                  duration: const Duration(milliseconds: 400),
                  builder: (BuildContext context, double valor, Widget? _) {
                    return LinearProgressIndicator(
                      value: valor,
                      minHeight: 5,
                      backgroundColor: TemaApp.tarjetaElevada,
                      color: TemaApp.acento,
                    );
                  },
                ),
              ),
            ),

            // ---------- Contenido desplazable ----------
            Expanded(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 520),
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(24, 24, 24, 16),
                    children: <Widget>[
                      Text(titulo, style: textos.headlineLarge),
                      if (subtitulo != null) ...<Widget>[
                        const SizedBox(height: 10),
                        Text(
                          subtitulo!,
                          style: textos.bodyMedium?.copyWith(color: TemaApp.textoSecundario),
                        ),
                      ],
                      const SizedBox(height: 24),
                      ...contenido,
                    ],
                  ),
                ),
              ),
            ),

            // ---------- Botones fijos abajo ----------
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 520),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    ElevatedButton(
                      onPressed: (habilitado && !procesando) ? alContinuar : null,
                      child: procesando
                          ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(strokeWidth: 2.5),
                      )
                          : Text(textoBoton),
                    ),
                    if (textoOmitir != null && alOmitir != null)
                      TextButton(
                        onPressed: procesando ? null : alOmitir,
                        child: Text(textoOmitir!),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
