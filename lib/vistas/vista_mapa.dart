// ignore_for_file: prefer_interpolation_to_compose_strings

import 'package:flutter_map/flutter_map.dart';
import 'package:material_ui/material_ui.dart';

import 'package:fitness_app/utils/constantes.dart';
import 'package:fitness_app/utils/tema_app.dart';

/// Las 3 vistas del mapa GPS: predeterminada, satelite y relieve.
/// Todas son gratuitas y no necesitan API key.
enum TipoMapa {
  predeterminada(
    nombre: 'Mapa',
    icono: Icons.map_outlined,
    url: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
    atribucion: 'OpenStreetMap contributors',
    zoomNativo: 19,
  ),
  satelite(
    nombre: 'Satélite',
    icono: Icons.satellite_alt,
    url: 'https://server.arcgisonline.com/ArcGIS/rest/services/World_Imagery/MapServer/tile/{z}/{y}/{x}',
    atribucion: 'Esri, Maxar, Earthstar Geographics',
    zoomNativo: 19,
  ),
  relieve(
    nombre: 'Relieve',
    icono: Icons.terrain,
    url: 'https://{s}.tile.opentopomap.org/{z}/{x}/{y}.png',
    atribucion: 'OpenTopoMap (CC-BY-SA), OpenStreetMap contributors',
    zoomNativo: 17,
    subdominios: <String>['a', 'b', 'c'],
  );

  const TipoMapa({
    required this.nombre,
    required this.icono,
    required this.url,
    required this.atribucion,
    required this.zoomNativo,
    this.subdominios = const <String>[],
  });

  final String nombre;
  final IconData icono;

  /// Direccion de los mosaicos ({z} zoom, {x}/{y} posicion).
  final String url;

  /// Credito obligatorio del proveedor de mosaicos.
  final String atribucion;

  /// Zoom maximo real del proveedor (mas cerca se amplian los mosaicos).
  final int zoomNativo;
  final List<String> subdominios;

  /// Capa de mosaicos para FlutterMap.
  TileLayer capa() {
    return TileLayer(
      urlTemplate: url,
      subdomains: subdominios,
      userAgentPackageName: Constantes.agenteUsuarioMapa,
      maxNativeZoom: zoomNativo,
      maxZoom: 19,
    );
  }

  /// Texto de creditos que va en la esquina del mapa.
  Widget credito() => SimpleAttributionWidget(source: Text(atribucion));
}

/// Selector de 3 botones: Mapa | Satelite | Relieve.
class SelectorVistaMapa extends StatelessWidget {
  const SelectorVistaMapa({
    super.key,
    required this.actual,
    required this.alCambiar,
    this.compacto = false,
  });

  final TipoMapa actual;
  final ValueChanged<TipoMapa> alCambiar;

  /// true = solo iconos (para mapas pequenos).
  final bool compacto;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: TemaApp.tarjeta.withValues(alpha: 0.96),
      elevation: 3,
      borderRadius: BorderRadius.circular(22),
      child: Padding(
        padding: const EdgeInsets.all(3),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: TipoMapa.values.map((TipoMapa tipo) {
            final bool activo = tipo == actual;
            return Semantics(
              button: true,
              selected: activo,
              label: 'Vista ' + tipo.nombre,
              child: InkWell(
                borderRadius: BorderRadius.circular(20),
                onTap: () => alCambiar(tipo),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding: EdgeInsets.symmetric(horizontal: compacto ? 9 : 12, vertical: 7),
                  decoration: BoxDecoration(
                    color: activo ? TemaApp.acento : const Color(0x00000000),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Icon(
                        tipo.icono,
                        size: 18,
                        color: activo ? TemaApp.sobreAcento : TemaApp.textoPrincipal,
                      ),
                      if (!compacto) ...<Widget>[
                        const SizedBox(width: 6),
                        Text(
                          tipo.nombre,
                          style: TextStyle(
                            color: activo ? TemaApp.sobreAcento : TemaApp.textoPrincipal,
                            fontWeight: FontWeight.w700,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ),
    );
  }
}
