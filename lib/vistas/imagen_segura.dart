// ignore_for_file: prefer_interpolation_to_compose_strings

import 'package:material_ui/material_ui.dart';

import 'package:fitness_app/utils/constantes.dart';
import 'package:fitness_app/utils/tema_app.dart';

/// Rutas de las fotos de la app (carpeta assets/imagenes/).
class Imagenes {
  Imagenes._();

  static const String carpeta = 'assets/imagenes/';

  /// Foto de cada deporte: deporte_carrera.jpg, deporte_bicicleta.jpg...
  static String deporte(TipoEntrenamiento tipo) => carpeta + 'deporte_' + tipo.name + '.jpg';

  /// Banner de la pestana Grupos.
  static const String bannerReto = carpeta + 'reto_banner.jpg';
}

/// Muestra una imagen de assets. Si el archivo NO existe o esta danado,
/// en lugar de un error muestra un respaldo: fondo rojo oscuro con un icono.
/// Asi la app nunca se cierra por una imagen faltante (RNF-04).
///
/// [oscurecer] agrega una capa negra encima para que el texto blanco
/// se lea bien sobre la foto.
class ImagenSegura extends StatelessWidget {
  const ImagenSegura({
    super.key,
    required this.ruta,
    required this.iconoRespaldo,
    this.ancho,
    this.alto,
    this.radio = 0,
    this.oscurecer = 0,
    this.descripcion,
  });

  final String ruta;
  final IconData iconoRespaldo;
  final double? ancho;
  final double? alto;
  final double radio;

  /// De 0.0 (sin capa) a 1.0 (negro total).
  final double oscurecer;

  /// Texto para lectores de pantalla.
  final String? descripcion;

  @override
  Widget build(BuildContext context) {
    final Widget imagen = Image.asset(
      ruta,
      width: ancho,
      height: alto,
      fit: BoxFit.cover,
      semanticLabel: descripcion,
      // Reduce memoria: decodifica la foto al tamano en pantalla.
      cacheWidth: ancho == null ? 900 : (ancho! * MediaQuery.devicePixelRatioOf(context)).round(),
      errorBuilder: (BuildContext context, Object error, StackTrace? pila) {
        return _Respaldo(icono: iconoRespaldo, ancho: ancho, alto: alto);
      },
    );

    return ClipRRect(
      borderRadius: BorderRadius.circular(radio),
      child: SizedBox(
        width: ancho,
        height: alto,
        child: Stack(
          fit: StackFit.expand,
          children: <Widget>[
            imagen,
            if (oscurecer > 0)
              DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: <Color>[
                      const Color(0xFF000000).withValues(alpha: oscurecer * 0.3),
                      const Color(0xFF000000).withValues(alpha: oscurecer),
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

/// Fondo rojo oscuro con icono rojo (cuando falta la foto).
class _Respaldo extends StatelessWidget {
  const _Respaldo({required this.icono, this.ancho, this.alto});

  final IconData icono;
  final double? ancho;
  final double? alto;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: ancho,
      height: alto,
      color: TemaApp.acentoSuave,
      alignment: Alignment.center,
      child: Icon(icono, color: TemaApp.acento, size: 44),
    );
  }
}
