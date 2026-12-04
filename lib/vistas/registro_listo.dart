// ignore_for_file: prefer_interpolation_to_compose_strings

import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'package:fitness_app/utils/constantes.dart';
import 'package:fitness_app/utils/rutas.dart';
import 'package:fitness_app/utils/tema_app.dart';

/// Final del registro: "¡Te damos la bienvenida, Edson!"
/// El boton "Listo" abre la app (pestanas principales).
class PantallaListo extends StatefulWidget {
  const PantallaListo({super.key, required this.nombre});

  /// Primer nombre del usuario.
  final String nombre;

  @override
  State<PantallaListo> createState() => _PantallaListoState();
}

class _PantallaListoState extends State<PantallaListo> with SingleTickerProviderStateMixin {
  late final AnimationController _animacion;

  @override
  void initState() {
    super.initState();
    _animacion = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..forward();
  }

  @override
  void dispose() {
    _animacion.dispose(); // Libera la animacion (RNF-01).
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final TextTheme textos = Theme.of(context).textTheme;
    final double lado = math.min(MediaQuery.sizeOf(context).width * 0.55, 240);

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: <Color>[TemaApp.acentoSuave, TemaApp.fondo],
          ),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                const Spacer(),
                // Logo con animacion de entrada (crece y aparece)
                Center(
                  child: ScaleTransition(
                    scale: CurvedAnimation(parent: _animacion, curve: Curves.elasticOut),
                    child: Container(
                      width: lado,
                      height: lado,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(lado * 0.22),
                        boxShadow: <BoxShadow>[
                          BoxShadow(color: TemaApp.acento.withValues(alpha: 0.4), blurRadius: 50),
                        ],
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(lado * 0.22),
                        child: Image.asset(
                          Constantes.rutaLogo,
                          fit: BoxFit.cover,
                          semanticLabel: 'Logo de Daily Effort',
                        ),
                      ),
                    ),
                  ),
                ),
                const Spacer(),
                Text(
                  '¡Te damos la bienvenida, ' + widget.nombre + '!',
                  style: textos.headlineLarge,
                ),
                const SizedBox(height: 12),
                Text(
                  'Tienes todo listo. Registra tus entrenamientos con los sensores de tu '
                      'teléfono, completa retos, gana trofeos y, sobre todo, ¡diviértete!',
                  style: textos.bodyLarge?.copyWith(color: TemaApp.textoSecundario),
                ),
                const SizedBox(height: 32),
                ElevatedButton(
                  onPressed: () => Navigator.of(context).pushNamedAndRemoveUntil(
                    Rutas.principal,
                        (Route<dynamic> ruta) => false,
                  ),
                  child: const Text('Listo'),
                ),
                const SizedBox(height: 8),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
