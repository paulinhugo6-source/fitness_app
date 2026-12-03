import 'dart:convert';

import 'package:latlong2/latlong.dart';

/// Un punto de la ruta GPS registrado durante un entrenamiento.
class PuntoRuta {
  const PuntoRuta({
    required this.latitud,
    required this.longitud,
    required this.fecha,
    this.precision = 0,
    this.velocidad = 0,
    this.altitud = 0,
  });

  /// Latitud en grados decimales.
  final double latitud;

  /// Longitud en grados decimales.
  final double longitud;

  /// Momento en que se tomo la lectura.
  final DateTime fecha;

  /// Precision horizontal estimada en metros (menor = mejor).
  final double precision;

  /// Velocidad reportada por el GPS en m/s.
  final double velocidad;

  /// Altitud en metros sobre el nivel del mar.
  final double altitud;

  /// Conversion al tipo que usa flutter_map para dibujar el mapa.
  LatLng get latLng => LatLng(latitud, longitud);

  /// Convierte el punto a un mapa con claves cortas (ocupa menos espacio en SQLite).
  Map<String, dynamic> aMapa() {
    return <String, dynamic>{
      'la': latitud,
      'lo': longitud,
      't': fecha.millisecondsSinceEpoch,
      'p': precision,
      'v': velocidad,
      'a': altitud,
    };
  }

  /// Crea un punto a partir del mapa guardado.
  factory PuntoRuta.desdeMapa(Map<String, dynamic> mapa) {
    return PuntoRuta(
      latitud: (mapa['la'] as num).toDouble(),
      longitud: (mapa['lo'] as num).toDouble(),
      fecha: DateTime.fromMillisecondsSinceEpoch((mapa['t'] as num).toInt()),
      precision: ((mapa['p'] ?? 0) as num).toDouble(),
      velocidad: ((mapa['v'] ?? 0) as num).toDouble(),
      altitud: ((mapa['a'] ?? 0) as num).toDouble(),
    );
  }

  /// Convierte una lista de puntos a texto JSON para guardarla en una columna TEXT.
  static String listaAJson(List<PuntoRuta> puntos) {
    final List<Map<String, dynamic>> mapas =
    puntos.map((PuntoRuta punto) => punto.aMapa()).toList();
    return jsonEncode(mapas);
  }

  /// Reconstruye la lista de puntos desde el texto JSON guardado.
  /// Si el texto esta vacio o danado devuelve una lista vacia (no se cierra la app).
  static List<PuntoRuta> listaDesdeJson(String? json) {
    if (json == null || json.isEmpty) {
      return <PuntoRuta>[];
    }
    try {
      final List<dynamic> lista = jsonDecode(json) as List<dynamic>;
      return lista
          .map((dynamic elemento) => PuntoRuta.desdeMapa(elemento as Map<String, dynamic>))
          .toList();
    } on FormatException {
      return <PuntoRuta>[];
    } on TypeError {
      return <PuntoRuta>[];
    }
  }
}
