// ignore_for_file: prefer_interpolation_to_compose_strings

import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:fitness_app/datos/auth_service.dart';
import 'package:fitness_app/datos/base_datos_service.dart';
import 'package:fitness_app/datos/entrenamiento.dart';
import 'package:fitness_app/datos/gps_service.dart';
import 'package:fitness_app/datos/punto_ruta.dart';
import 'package:fitness_app/datos/sesion_entrenamiento_service.dart';
import 'package:fitness_app/utils/constantes.dart';
import 'package:fitness_app/utils/formato.dart';
import 'package:fitness_app/utils/permisos.dart';
import 'package:fitness_app/utils/tema_app.dart';
import 'package:fitness_app/vistas/gestor_permisos.dart';
import 'package:fitness_app/vistas/vista_mapa.dart';

/// Mapa interactivo con la ubicacion actual y las rutas (criterio #5, RF-05).
/// Usa OpenStreetMap (sin API key).
///
/// Se usa de dos formas:
/// - Pestana "Mapas" ([comoPestana] = true): pantalla completa, sin barra superior.
/// - Pantalla aparte (desde Entrenamiento): con flecha para regresar.
///
/// Bateria (RNF-01): como la pestana vive dentro de un IndexedStack, el GPS
/// solo se enciende cuando la pestana esta [visible] y se apaga al salir de ella
/// (si no hay un entrenamiento en curso).
class PantallaMapaGps extends StatefulWidget {
  const PantallaMapaGps({super.key, this.comoPestana = false, this.visible = true});

  final bool comoPestana;
  final bool visible;

  @override
  State<PantallaMapaGps> createState() => _PantallaMapaGpsState();
}

class _PantallaMapaGpsState extends State<PantallaMapaGps> with WidgetsBindingObserver {
  final MapController _controladorMapa = MapController();
  late final GpsService _gps;
  late final SesionEntrenamientoService _sesion;

  bool _mapaListo = false;
  bool _seguir = true;
  bool _controlaGps = false;
  bool _sinPermiso = false;

  // Capas que se pueden activar con los chips.
  bool _verRutaActual = true;
  bool _verMisRutas = false;
  bool _verPrecision = true;

  /// Vista del mapa (arquitectura de 3 vistas).
  TipoMapa _tipoMapa = TipoMapa.predeterminada;
  List<List<LatLng>> _misRutas = <List<LatLng>>[];

  static const LatLng _centroPorDefecto = LatLng(19.4326, -99.1332);

  @override
  void initState() {
    super.initState();
    _gps = context.read<GpsService>();
    _sesion = context.read<SesionEntrenamientoService>();
    WidgetsBinding.instance.addObserver(this);
    _gps.addListener(_alMoverse);
    if (widget.visible) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _alMostrarse();
        }
      });
    }
  }

  @override
  void didUpdateWidget(covariant PantallaMapaGps anterior) {
    super.didUpdateWidget(anterior);
    // La pestana se mostro u oculto.
    if (widget.visible && !anterior.visible) {
      _alMostrarse();
    } else if (!widget.visible && anterior.visible) {
      _alOcultarse();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _gps.removeListener(_alMoverse);
    _alOcultarse();
    _controladorMapa.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState estado) {
    if (!widget.visible) {
      return;
    }
    if (estado == AppLifecycleState.paused || estado == AppLifecycleState.hidden) {
      _alOcultarse();
    } else if (estado == AppLifecycleState.resumed) {
      _alMostrarse();
    }
  }

  /// Enciende el GPS si nadie lo esta usando (no hay entrenamiento).
  void _alMostrarse() {
    if (!_sesion.enCurso) {
      _controlaGps = true;
      _encenderGps(pedirPermiso: !widget.comoPestana);
    }
    if (_verMisRutas) {
      _cargarMisRutas();
    }
  }

  /// Apaga el GPS solo si esta pantalla lo encendio.
  void _alOcultarse() {
    if (_controlaGps && !_sesion.enCurso) {
      _gps.detener();
    }
    _controlaGps = false;
  }

  Future<void> _encenderGps({required bool pedirPermiso}) async {
    ResultadoPermiso permiso = await GestorPermisos.estado(PermisoApp.ubicacion);
    if (permiso != ResultadoPermiso.concedido && pedirPermiso && mounted) {
      permiso = await GestorPermisos.asegurar(context, PermisoApp.ubicacion);
    }
    if (!mounted) {
      return;
    }
    setState(() => _sinPermiso = permiso != ResultadoPermiso.concedido);
    if (permiso == ResultadoPermiso.concedido && (_controlaGps || !widget.comoPestana)) {
      await _gps.iniciar(grabarRuta: false);
    }
  }

  /// Carga las rutas de los ultimos 90 dias desde SQLite.
  Future<void> _cargarMisRutas() async {
    final int? id = context.read<AuthService>().usuarioActual?.id;
    if (id == null) {
      return;
    }
    try {
      final DateTime hasta = DateTime.now().add(const Duration(days: 1));
      final DateTime desde = hasta.subtract(const Duration(days: 90));
      final List<Entrenamiento> lista = await BaseDatosService.instancia
          .obtenerEntrenamientosEntre(id, desde, hasta, conRuta: true);
      final List<List<LatLng>> rutas = lista
          .where((Entrenamiento e) => e.ruta.length >= 2)
          .map((Entrenamiento e) => e.ruta.map((PuntoRuta p) => p.latLng).toList())
          .toList();
      if (mounted) {
        setState(() => _misRutas = rutas);
      }
    } catch (error) {
      debugPrint('Error al cargar rutas: ' + error.toString());
    }
  }

  void _alMoverse() {
    final Position? posicion = _gps.posicionActual;
    if (!_mapaListo || !_seguir || posicion == null || !widget.visible) {
      return;
    }
    _controladorMapa.move(LatLng(posicion.latitude, posicion.longitude), _controladorMapa.camera.zoom);
  }

  void _centrar() {
    final Position? posicion = _gps.posicionActual;
    setState(() => _seguir = true);
    if (posicion != null && _mapaListo) {
      _controladorMapa.move(LatLng(posicion.latitude, posicion.longitude), Constantes.zoomMapa);
    }
  }

  void _zoom(double cambio) {
    if (!_mapaListo) {
      return;
    }
    final MapCamera camara = _controladorMapa.camera;
    _controladorMapa.move(camara.center, (camara.zoom + cambio).clamp(3, 19).toDouble());
  }

  @override
  Widget build(BuildContext context) {
    final GpsService gps = context.watch<GpsService>();
    final SesionEntrenamientoService sesion = context.watch<SesionEntrenamientoService>();
    final Position? posicion = gps.posicionActual;
    final LatLng? actual = posicion == null ? null : LatLng(posicion.latitude, posicion.longitude);
    final List<LatLng> rutaActual = (sesion.enCurso && _verRutaActual)
        ? gps.ruta.map((PuntoRuta punto) => punto.latLng).toList()
        : <LatLng>[];
    final double espacioInferior = widget.comoPestana ? 100 : 12;

    final Widget contenido = Stack(
      children: <Widget>[
        // ================= MAPA =================
        FlutterMap(
          mapController: _controladorMapa,
          options: MapOptions(
            initialCenter: actual ?? _centroPorDefecto,
            initialZoom: actual == null ? 12 : Constantes.zoomMapa,
            minZoom: 3,
            maxZoom: 19,
            interactionOptions: const InteractionOptions(
              flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
            ),
            onMapReady: () {
              _mapaListo = true;
              _alMoverse();
            },
            onPositionChanged: (MapCamera camara, bool porGesto) {
              if (porGesto && _seguir) {
                setState(() => _seguir = false);
              }
            },
          ),
          children: <Widget>[
            // Vista elegida: predeterminada, satelite o relieve.
            _tipoMapa.capa(),
            if (_verPrecision && actual != null && posicion != null)
              CircleLayer(
                circles: <CircleMarker>[
                  CircleMarker(
                    point: actual,
                    radius: posicion.accuracy,
                    useRadiusInMeter: true,
                    color: TemaApp.distancia.withValues(alpha: 0.15),
                    borderColor: TemaApp.distancia.withValues(alpha: 0.5),
                    borderStrokeWidth: 1,
                  ),
                ],
              ),
            if (_verMisRutas && _misRutas.isNotEmpty)
              PolylineLayer(
                polylines: _misRutas.map((List<LatLng> puntos) {
                  return Polyline(
                    points: puntos,
                    strokeWidth: 4,
                    color: TemaApp.acento.withValues(alpha: 0.45),
                  );
                }).toList(),
              ),
            if (rutaActual.length >= 2)
              PolylineLayer(
                polylines: <Polyline>[
                  Polyline(
                    points: rutaActual,
                    strokeWidth: 6,
                    color: TemaApp.acento,
                    borderStrokeWidth: 2,
                    borderColor: const Color(0xFFFFFFFF),
                  ),
                ],
              ),
            MarkerLayer(
              markers: <Marker>[
                if (rutaActual.isNotEmpty)
                  Marker(point: rutaActual.first, width: 34, height: 34, child: const _MarcadorInicio()),
                if (actual != null)
                  Marker(point: actual, width: 30, height: 30, child: const _MarcadorActual()),
              ],
            ),
            _tipoMapa.credito(),
          ],
        ),

        // ================= BARRA SUPERIOR: estado + chips =================
        Positioned(
          top: 8,
          left: 12,
          right: 12,
          child: SafeArea(
            bottom: false,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                _EstadoGps(
                  gps: gps,
                  sinPermiso: _sinPermiso,
                  grabando: sesion.enCurso && !sesion.pausada && sesion.usaGps,
                  pausada: sesion.pausada,
                  alPedirPermiso: () => _encenderGps(pedirPermiso: true),
                ),
                const SizedBox(height: 8),
                // Las 3 vistas del mapa.
                SelectorVistaMapa(
                  actual: _tipoMapa,
                  alCambiar: (TipoMapa tipo) => setState(() => _tipoMapa = tipo),
                ),
                const SizedBox(height: 8),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: <Widget>[
                      _Chip(
                        texto: 'Ruta actual',
                        icono: Icons.route,
                        activo: _verRutaActual,
                        alTocar: () => setState(() => _verRutaActual = !_verRutaActual),
                      ),
                      _Chip(
                        texto: 'Mis rutas',
                        icono: Icons.history,
                        activo: _verMisRutas,
                        alTocar: () {
                          setState(() => _verMisRutas = !_verMisRutas);
                          if (_verMisRutas) {
                            _cargarMisRutas();
                          }
                        },
                      ),
                      _Chip(
                        texto: 'Precisión',
                        icono: Icons.gps_fixed,
                        activo: _verPrecision,
                        alTocar: () => setState(() => _verPrecision = !_verPrecision),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),

        // ================= BOTONES FLOTANTES (derecha) =================
        Positioned(
          right: 14,
          bottom: espacioInferior + 190,
          child: Column(
            children: <Widget>[
              _BotonRedondo(icono: Icons.add, ayuda: 'Acercar', alTocar: () => _zoom(1)),
              const SizedBox(height: 10),
              _BotonRedondo(icono: Icons.remove, ayuda: 'Alejar', alTocar: () => _zoom(-1)),
              const SizedBox(height: 10),
              _BotonRedondo(
                icono: _seguir ? Icons.my_location : Icons.location_searching,
                ayuda: 'Centrar en mi ubicación',
                resaltado: _seguir,
                alTocar: _centrar,
              ),
            ],
          ),
        ),

        // ================= PANEL DE DATOS =================
        Positioned(
          left: 12,
          right: 12,
          bottom: espacioInferior,
          child: _PanelDatos(
            gps: gps,
            distancia: sesion.enCurso ? gps.distanciaMetros : 0,
            mostrarRuta: sesion.enCurso && sesion.usaGps,
            velocidadPromedio: sesion.enCurso ? sesion.velocidadPromedio : null,
            rutasGuardadas: _verMisRutas ? _misRutas.length : null,
          ),
        ),
      ],
    );

    if (widget.comoPestana) {
      return contenido;
    }
    return Scaffold(
      appBar: AppBar(
        title: const Text('Mapa GPS'),
        actions: <Widget>[
          if (sesion.enCurso)
            Padding(
              padding: const EdgeInsets.only(right: 16),
              child: Center(
                child: Text(
                  Formato.cronometro(sesion.duracion),
                  style: const TextStyle(color: TemaApp.acento, fontWeight: FontWeight.w700),
                ),
              ),
            ),
        ],
      ),
      body: SafeArea(top: false, child: contenido),
    );
  }
}

// =====================================================================
// COMPONENTES DEL MAPA
// =====================================================================

class _MarcadorActual extends StatelessWidget {
  const _MarcadorActual();

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: TemaApp.acento,
        border: Border.all(color: const Color(0xFFFFFFFF), width: 3),
        boxShadow: <BoxShadow>[
          BoxShadow(color: TemaApp.acento.withValues(alpha: 0.6), blurRadius: 12),
        ],
      ),
    );
  }
}

class _MarcadorInicio extends StatelessWidget {
  const _MarcadorInicio();

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: TemaApp.exito,
        border: Border.all(color: const Color(0xFFFFFFFF), width: 2),
      ),
      child: const Icon(Icons.flag, size: 18, color: Color(0xFFFFFFFF)),
    );
  }
}

/// Chip de capa del mapa (activo = rojo).
class _Chip extends StatelessWidget {
  const _Chip({
    required this.texto,
    required this.icono,
    required this.activo,
    required this.alTocar,
  });

  final String texto;
  final IconData icono;
  final bool activo;
  final VoidCallback alTocar;

  @override
  Widget build(BuildContext context) {
    final Color colorTexto = activo ? TemaApp.sobreAcento : TemaApp.textoPrincipal;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: Material(
        color: activo ? TemaApp.acento : TemaApp.tarjeta.withValues(alpha: 0.95),
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: alTocar,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Icon(icono, size: 16, color: colorTexto),
                const SizedBox(width: 6),
                Text(texto, style: TextStyle(color: colorTexto, fontWeight: FontWeight.w600, fontSize: 13)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Boton redondo flotante (zoom, centrar).
class _BotonRedondo extends StatelessWidget {
  const _BotonRedondo({
    required this.icono,
    required this.ayuda,
    required this.alTocar,
    this.resaltado = false,
  });

  final IconData icono;
  final String ayuda;
  final VoidCallback alTocar;
  final bool resaltado;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: ayuda,
      child: Material(
        color: resaltado ? TemaApp.acento : TemaApp.tarjeta,
        shape: const CircleBorder(side: BorderSide(color: TemaApp.borde)),
        elevation: 4,
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: alTocar,
          child: SizedBox(
            width: 46,
            height: 46,
            child: Icon(icono, color: resaltado ? TemaApp.sobreAcento : TemaApp.textoPrincipal),
          ),
        ),
      ),
    );
  }
}

/// Estado del GPS (buscando, grabando, sin permiso...).
class _EstadoGps extends StatelessWidget {
  const _EstadoGps({
    required this.gps,
    required this.sinPermiso,
    required this.grabando,
    required this.pausada,
    required this.alPedirPermiso,
  });

  final GpsService gps;
  final bool sinPermiso;
  final bool grabando;
  final bool pausada;
  final VoidCallback alPedirPermiso;

  @override
  Widget build(BuildContext context) {
    IconData icono = Icons.gps_fixed;
    Color color = TemaApp.acento;
    String texto = 'Tu ubicación en tiempo real';
    String? textoAccion;
    VoidCallback? accion;

    if (sinPermiso) {
      icono = Icons.location_disabled;
      color = TemaApp.error;
      texto = 'Sin permiso de ubicación.';
      textoAccion = 'Conceder';
      accion = alPedirPermiso;
    } else if (gps.servicioDesactivado) {
      icono = Icons.location_off;
      color = TemaApp.advertencia;
      texto = 'La ubicación del teléfono está apagada.';
      textoAccion = 'Activar';
      accion = gps.abrirAjustesUbicacion;
    } else if (pausada) {
      icono = Icons.pause_circle;
      color = TemaApp.advertencia;
      texto = 'Entrenamiento en pausa: no se registra la ruta.';
    } else if (gps.posicionActual == null) {
      icono = Icons.gps_not_fixed;
      color = TemaApp.distancia;
      texto = 'Buscando señal GPS...';
    } else if (grabando) {
      icono = Icons.fiber_manual_record;
      color = TemaApp.calorias;
      texto = 'Grabando ruta del entrenamiento';
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      decoration: BoxDecoration(
        color: TemaApp.tarjeta.withValues(alpha: 0.96),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: color.withValues(alpha: 0.6)),
      ),
      child: Row(
        children: <Widget>[
          Icon(icono, color: color, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(texto, style: TextStyle(color: color, fontWeight: FontWeight.w600)),
          ),
          if (textoAccion != null && accion != null)
            TextButton(onPressed: accion, child: Text(textoAccion))
          else
            const SizedBox(height: 36),
        ],
      ),
    );
  }
}

/// Panel inferior con coordenadas, precision, distancia y velocidad.
class _PanelDatos extends StatelessWidget {
  const _PanelDatos({
    required this.gps,
    required this.distancia,
    required this.mostrarRuta,
    required this.velocidadPromedio,
    required this.rutasGuardadas,
  });

  final GpsService gps;
  final double distancia;
  final bool mostrarRuta;
  final double? velocidadPromedio;
  final int? rutasGuardadas;

  @override
  Widget build(BuildContext context) {
    final TextTheme textos = Theme.of(context).textTheme;
    final Position? posicion = gps.posicionActual;

    String pie = 'Inicia un entrenamiento para trazar tu recorrido.';
    if (mostrarRuta) {
      pie = 'Puntos de ruta: ' + gps.cantidadPuntos.toString() +
          '   ·   Descartados por baja precisión: ' + gps.puntosDescartados.toString();
    } else if (rutasGuardadas != null) {
      pie = 'Mostrando ' + rutasGuardadas.toString() + ' rutas de los últimos 90 días.';
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: TemaApp.tarjeta.withValues(alpha: 0.96),
        borderRadius: BorderRadius.circular(TemaApp.radioTarjeta),
        border: Border.all(color: TemaApp.borde),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: _Dato(
                  etiqueta: 'Latitud',
                  valor: posicion == null ? '--' : Formato.coordenada(posicion.latitude),
                  color: TemaApp.textoPrincipal,
                ),
              ),
              Expanded(
                child: _Dato(
                  etiqueta: 'Longitud',
                  valor: posicion == null ? '--' : Formato.coordenada(posicion.longitude),
                  color: TemaApp.textoPrincipal,
                ),
              ),
              Expanded(
                child: _Dato(
                  etiqueta: 'Precisión',
                  valor: posicion == null ? '--' : '± ' + posicion.accuracy.round().toString() + ' m',
                  color: (posicion?.accuracy ?? 99) <= Constantes.precisionMaximaGpsMetros
                      ? TemaApp.exito
                      : TemaApp.advertencia,
                ),
              ),
            ],
          ),
          const Divider(height: 22),
          Row(
            children: <Widget>[
              Expanded(
                child: _Dato(
                  etiqueta: 'Distancia',
                  valor: mostrarRuta ? Formato.distancia(distancia) : '--',
                  color: TemaApp.distancia,
                  grande: true,
                ),
              ),
              Expanded(
                child: _Dato(
                  etiqueta: 'Velocidad',
                  valor: Formato.velocidad(gps.velocidadActual),
                  color: TemaApp.velocidad,
                  grande: true,
                ),
              ),
              Expanded(
                child: _Dato(
                  etiqueta: 'Promedio',
                  valor: (mostrarRuta && velocidadPromedio != null)
                      ? Formato.velocidad(velocidadPromedio!)
                      : '--',
                  color: TemaApp.acento,
                  grande: true,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(pie, style: textos.labelSmall, textAlign: TextAlign.center),
        ],
      ),
    );
  }
}

class _Dato extends StatelessWidget {
  const _Dato({
    required this.etiqueta,
    required this.valor,
    required this.color,
    this.grande = false,
  });

  final String etiqueta;
  final String valor;
  final Color color;
  final bool grande;

  @override
  Widget build(BuildContext context) {
    final TextTheme textos = Theme.of(context).textTheme;
    return Column(
      children: <Widget>[
        Text(etiqueta, style: textos.labelSmall),
        const SizedBox(height: 2),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            valor,
            style: (grande ? textos.titleMedium : textos.titleSmall)?.copyWith(
              color: color,
              fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
            ),
          ),
        ),
      ],
    );
  }
}
