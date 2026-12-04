// ignore_for_file: prefer_interpolation_to_compose_strings

import 'package:material_ui/material_ui.dart';

import 'package:fitness_app/utils/constantes.dart';
import 'package:fitness_app/utils/tema_app.dart';
import 'package:fitness_app/vistas/imagen_segura.dart';

/// Tarjeta para iniciar un deporte (estilo Strava):
///
///   +------------------------------------+
///   |  FOTO DEL DEPORTE                  |
///   |  [icono] Carrera               >   |   <- texto sobre la foto
///   +------------------------------------+
///   [        ▶  Comienzo                 ]
///
/// - El boton "Comienzo" inicia el entrenamiento.
/// - Tocar la foto abre la informacion del deporte.
/// - Si falta la foto, ImagenSegura muestra un fondo con el icono.
class TarjetaTipoEntrenamiento extends StatelessWidget {
  const TarjetaTipoEntrenamiento({
    super.key,
    required this.tipo,
    required this.alIniciar,
    this.alVerDetalles,
    this.habilitado = true,
  });

  final TipoEntrenamiento tipo;

  /// Accion del boton "Comienzo".
  final VoidCallback alIniciar;

  /// Accion al tocar la foto. Si es null no se muestra la flecha.
  final VoidCallback? alVerDetalles;

  /// false = boton apagado (por ejemplo, mientras se piden permisos).
  final bool habilitado;

  static const double _altoFoto = 150;

  @override
  Widget build(BuildContext context) {
    final TextTheme textos = Theme.of(context).textTheme;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: TemaApp.decoracionTarjeta(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          // ---------- Foto con el nombre encima ----------
          Material(
            color: const Color(0x00000000),
            borderRadius: BorderRadius.circular(14),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: alVerDetalles,
              child: SizedBox(
                height: _altoFoto,
                child: Stack(
                  fit: StackFit.expand,
                  children: <Widget>[
                    ImagenSegura(
                      ruta: Imagenes.deporte(tipo),
                      iconoRespaldo: tipo.icono,
                      alto: _altoFoto,
                      radio: 14,
                      oscurecer: 0.75,
                      descripcion: 'Foto de ' + tipo.nombre,
                    ),
                    Positioned(
                      left: 14,
                      right: 10,
                      bottom: 12,
                      child: Row(
                        children: <Widget>[
                          Container(
                            padding: const EdgeInsets.all(6),
                            decoration: BoxDecoration(
                              color: TemaApp.acento,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Icon(tipo.icono, color: TemaApp.sobreAcento, size: 22),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              tipo.nombre,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: (textos.headlineSmall ?? const TextStyle()).copyWith(
                                color: const Color(0xFFFFFFFF),
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          if (alVerDetalles != null)
                            const Icon(Icons.chevron_right, color: Color(0xFFFFFFFF)),
                        ],
                      ),
                    ),
                    // Etiqueta GPS en la esquina superior derecha
                    if (tipo.usaGps)
                      Positioned(
                        top: 10,
                        right: 10,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: const Color(0xAA000000),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: <Widget>[
                              Icon(Icons.location_on, color: TemaApp.acento, size: 14),
                              SizedBox(width: 4),
                              Text(
                                'GPS',
                                style: TextStyle(
                                  color: Color(0xFFFFFFFF),
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),

          // ---------- Boton Comienzo ----------
          ElevatedButton.icon(
            onPressed: habilitado ? alIniciar : null,
            style: ElevatedButton.styleFrom(minimumSize: const Size.fromHeight(50)),
            icon: const Icon(Icons.play_arrow_rounded, size: 28),
            label: const Text('Comienzo'),
          ),
        ],
      ),
    );
  }
}

/// Version pequena para la cuadricula de "Mas deportes"
/// y para el cuestionario de registro. Usa la foto como fondo.
class MosaicoDeporte extends StatelessWidget {
  const MosaicoDeporte({
    super.key,
    required this.tipo,
    required this.alTocar,
    this.seleccionado = false,
  });

  final TipoEntrenamiento tipo;
  final VoidCallback alTocar;

  /// true = borde rojo y palomita (se usa en el cuestionario de registro).
  final bool seleccionado;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: TemaApp.tarjetaElevada,
      borderRadius: BorderRadius.circular(16),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: alTocar,
        child: Stack(
          fit: StackFit.expand,
          children: <Widget>[
            // Foto de fondo (mas oscura si no esta seleccionado)
            ImagenSegura(
              ruta: Imagenes.deporte(tipo),
              iconoRespaldo: tipo.icono,
              radio: 16,
              oscurecer: seleccionado ? 0.55 : 0.8,
              descripcion: 'Foto de ' + tipo.nombre,
            ),
            // Contenido encima de la foto
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: seleccionado ? TemaApp.acento : const Color(0x00000000),
                  width: 2,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Icon(
                        tipo.icono,
                        color: seleccionado ? TemaApp.acento : const Color(0xFFFFFFFF),
                        size: 24,
                      ),
                      const Spacer(),
                      if (seleccionado)
                        const Icon(Icons.check_circle, color: TemaApp.acento, size: 20),
                    ],
                  ),
                  Text(
                    tipo.nombre,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Color(0xFFFFFFFF),
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
