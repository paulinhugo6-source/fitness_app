// ignore_for_file: prefer_interpolation_to_compose_strings

import 'package:material_ui/material_ui.dart';

import 'package:fitness_app/utils/tema_app.dart';

/// Informacion de una pestana de la barra inferior.
class ElementoNavegacion {
  const ElementoNavegacion({
    required this.etiqueta,
    required this.icono,
    required this.iconoActivo,
  });

  final String etiqueta;
  final IconData icono;
  final IconData iconoActivo;
}

/// Barra inferior flotante de 5 pestanas:
/// Inicio · Mapas · Entrenamiento · Grupos · Tu.
///
/// La pestana central (Entrenamiento) tiene un boton circular destacado.
/// Si hay un entrenamiento en curso, ese boton muestra un punto que parpadea.
class NavegacionInferior extends StatelessWidget {
  const NavegacionInferior({
    super.key,
    required this.indiceActual,
    required this.alCambiar,
    this.entrenamientoActivo = false,
  });

  /// Pestana seleccionada (0 a 4).
  final int indiceActual;

  /// Se llama con el indice de la pestana tocada.
  final ValueChanged<int> alCambiar;

  /// true = hay un entrenamiento en curso (indicador en el boton central).
  final bool entrenamientoActivo;

  /// Indice de la pestana central.
  static const int indiceEntrenamiento = 2;

  /// Las 5 pestanas (el orden importa).
  static const List<ElementoNavegacion> elementos = <ElementoNavegacion>[
    ElementoNavegacion(etiqueta: 'Inicio', icono: Icons.home_outlined, iconoActivo: Icons.home),
    ElementoNavegacion(etiqueta: 'Mapas', icono: Icons.map_outlined, iconoActivo: Icons.map),
    ElementoNavegacion(
      etiqueta: 'Entrenamiento',
      icono: Icons.radio_button_checked,
      iconoActivo: Icons.radio_button_checked,
    ),
    ElementoNavegacion(etiqueta: 'Grupos', icono: Icons.groups_outlined, iconoActivo: Icons.groups),
    ElementoNavegacion(etiqueta: 'Tú', icono: Icons.person_outline, iconoActivo: Icons.person),
  ];

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      minimum: const EdgeInsets.only(bottom: 6),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 0, 12, 6),
        child: Container(
          height: 74,
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
          decoration: BoxDecoration(
            color: TemaApp.tarjeta.withValues(alpha: 0.97),
            borderRadius: BorderRadius.circular(40),
            border: Border.all(color: TemaApp.borde, width: 0.8),
            boxShadow: const <BoxShadow>[
              BoxShadow(color: Color(0x99000000), blurRadius: 24, offset: Offset(0, 8)),
            ],
          ),
          child: Row(
            children: List<Widget>.generate(elementos.length, (int indice) {
              final bool seleccionado = indice == indiceActual;
              void tocar() {
                if (!seleccionado) {
                  alCambiar(indice);
                }
              }

              return Expanded(
                child: indice == indiceEntrenamiento
                    ? _BotonCentral(
                  etiqueta: elementos[indice].etiqueta,
                  seleccionado: seleccionado,
                  activo: entrenamientoActivo,
                  alTocar: tocar,
                )
                    : _BotonPestana(
                  elemento: elementos[indice],
                  seleccionado: seleccionado,
                  alTocar: tocar,
                ),
              );
            }),
          ),
        ),
      ),
    );
  }
}

/// Pestana normal: icono arriba y texto abajo.
class _BotonPestana extends StatelessWidget {
  const _BotonPestana({
    required this.elemento,
    required this.seleccionado,
    required this.alTocar,
  });

  final ElementoNavegacion elemento;
  final bool seleccionado;
  final VoidCallback alTocar;

  @override
  Widget build(BuildContext context) {
    final Color color = seleccionado ? TemaApp.acento : TemaApp.textoSecundario;
    return Semantics(
      button: true,
      selected: seleccionado,
      label: elemento.etiqueta,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: alTocar,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
          margin: const EdgeInsets.symmetric(horizontal: 2),
          decoration: BoxDecoration(
            color: seleccionado ? TemaApp.acentoSuave : const Color(0x00000000),
            borderRadius: BorderRadius.circular(30),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              Icon(seleccionado ? elemento.iconoActivo : elemento.icono, color: color, size: 25),
              const SizedBox(height: 3),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  elemento.etiqueta,
                  style: TextStyle(
                    color: color,
                    fontSize: 11,
                    fontWeight: seleccionado ? FontWeight.w700 : FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Boton central "Entrenamiento": circulo destacado.
class _BotonCentral extends StatelessWidget {
  const _BotonCentral({
    required this.etiqueta,
    required this.seleccionado,
    required this.activo,
    required this.alTocar,
  });

  final String etiqueta;
  final bool seleccionado;
  final bool activo;
  final VoidCallback alTocar;

  @override
  Widget build(BuildContext context) {
    final Color color = seleccionado ? TemaApp.acento : TemaApp.textoSecundario;
    return Semantics(
      button: true,
      selected: seleccionado,
      label: activo ? etiqueta + ' en curso' : etiqueta,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: alTocar,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            Stack(
              clipBehavior: Clip.none,
              children: <Widget>[
                AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: seleccionado ? TemaApp.acento : const Color(0x00000000),
                    border: Border.all(color: TemaApp.acento, width: 2.5),
                  ),
                  child: Icon(
                    Icons.circle,
                    size: 16,
                    color: seleccionado ? TemaApp.sobreAcento : TemaApp.acento,
                  ),
                ),
                if (activo)
                  const Positioned(
                    right: -2,
                    top: -2,
                    child: _PuntoActivo(),
                  ),
              ],
            ),
            const SizedBox(height: 3),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                etiqueta,
                style: TextStyle(
                  color: color,
                  fontSize: 11,
                  fontWeight: seleccionado ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Punto rojo que parpadea cuando hay un entrenamiento en curso.
class _PuntoActivo extends StatefulWidget {
  const _PuntoActivo();

  @override
  State<_PuntoActivo> createState() => _PuntoActivoState();
}

class _PuntoActivoState extends State<_PuntoActivo> with SingleTickerProviderStateMixin {
  late final AnimationController _animacion;

  @override
  void initState() {
    super.initState();
    _animacion = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _animacion.dispose(); // Libera la animacion (RNF-01).
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: Tween<double>(begin: 0.3, end: 1).animate(_animacion),
      child: Container(
        width: 12,
        height: 12,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: TemaApp.calorias,
          border: Border.all(color: TemaApp.tarjeta, width: 2),
        ),
      ),
    );
  }
}
