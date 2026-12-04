// ignore_for_file: prefer_interpolation_to_compose_strings

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:fitness_app/datos/auth_service.dart';
import 'package:fitness_app/datos/base_datos_service.dart';
import 'package:fitness_app/datos/reto.dart';
import 'package:fitness_app/datos/retos_service.dart';
import 'package:fitness_app/datos/sesion_entrenamiento_service.dart';
import 'package:fitness_app/utils/formato.dart';
import 'package:fitness_app/utils/tema_app.dart';
import 'package:fitness_app/vistas/imagen_segura.dart';
import 'package:fitness_app/vistas/tienda.dart';

/// Pestana "Grupos": Retos del mes, Vitrina de trofeos y Tienda de coins.
/// Todo se calcula con los entrenamientos reales guardados en SQLite.
class PantallaGrupos extends StatefulWidget {
  const PantallaGrupos({super.key});

  @override
  State<PantallaGrupos> createState() => _PantallaGruposState();
}

class _PantallaGruposState extends State<PantallaGrupos> {
  final RetosService _retosService = RetosService();
  List<Reto> _retos = <Reto>[];
  List<Trofeo> _trofeos = <Trofeo>[];
  Marcas _marcas = Marcas.vacias;
  bool _cargando = true;

  late final SesionEntrenamientoService _sesion;
  EstadoSesion _estadoAnterior = EstadoSesion.inactiva;

  @override
  void initState() {
    super.initState();
    _sesion = context.read<SesionEntrenamientoService>();
    _estadoAnterior = _sesion.estado;
    _sesion.addListener(_alCambiarSesion);
    _cargar();
  }

  @override
  void dispose() {
    _sesion.removeListener(_alCambiarSesion);
    super.dispose();
  }

  /// Recalcula retos y trofeos cuando se guarda un entrenamiento.
  void _alCambiarSesion() {
    final EstadoSesion actual = _sesion.estado;
    if (_estadoAnterior == EstadoSesion.guardando && actual == EstadoSesion.inactiva) {
      _cargar();
    }
    _estadoAnterior = actual;
  }

  Future<void> _cargar() async {
    if (!mounted) {
      return;
    }
    final int? id = context.read<AuthService>().usuarioActual?.id;
    if (id == null) {
      return;
    }
    try {
      final List<Reto> retos = await _retosService.retosDelMes(id);
      final List<Trofeo> trofeos = await _retosService.trofeos(id);
      final Marcas marcas = await BaseDatosService.instancia.marcas(id);
      if (!mounted) {
        return;
      }
      setState(() {
        _retos = retos;
        _trofeos = trofeos;
        _marcas = marcas;
        _cargando = false;
      });
    } catch (error) {
      debugPrint('Error al cargar retos: ' + error.toString());
      if (mounted) {
        setState(() => _cargando = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final TextTheme textos = Theme.of(context).textTheme;

    return DefaultTabController(
      length: 3,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: Text('Grupos', style: textos.displaySmall),
          ),
          const SizedBox(height: 6),
          const TabBar(
            indicatorColor: TemaApp.acento,
            indicatorWeight: 3,
            labelColor: TemaApp.textoPrincipal,
            unselectedLabelColor: TemaApp.textoSecundario,
            dividerColor: TemaApp.borde,
            labelStyle: TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
            tabs: <Widget>[
              Tab(text: 'Retos'),
              Tab(text: 'Trofeos'),
              Tab(text: 'Tienda'),
            ],
          ),
          Expanded(
            child: _cargando
                ? const Center(child: CircularProgressIndicator())
                : TabBarView(
              children: <Widget>[
                _VistaRetos(retos: _retos, alRecargar: _cargar),
                _VistaTrofeos(trofeos: _trofeos, marcas: _marcas, alRecargar: _cargar),
                      const VistaTienda(),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// =====================================================================
// RETOS
// =====================================================================

class _VistaRetos extends StatelessWidget {
  const _VistaRetos({required this.retos, required this.alRecargar});

  final List<Reto> retos;
  final Future<void> Function() alRecargar;

  @override
  Widget build(BuildContext context) {
    final TextTheme textos = Theme.of(context).textTheme;
    final int completados = retos.where((Reto r) => r.completado).length;

    return RefreshIndicator(
      color: TemaApp.acento,
      onRefresh: alRecargar,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 120),
        children: <Widget>[
          Text(
            'Únete a los retos para encontrar motivación, crear un hábito y ganar trofeos.',
            style: textos.bodyMedium?.copyWith(color: TemaApp.textoSecundario),
          ),
          const SizedBox(height: 6),
          Text(
            'Completados este mes: ' + completados.toString() + ' de ' + retos.length.toString(),
            style: textos.labelMedium?.copyWith(color: TemaApp.acento),
          ),
          const SizedBox(height: 16),
          if (retos.isNotEmpty) _RetoDestacado(reto: retos.first),
          const SizedBox(height: 16),
          ...retos.skip(1).map((Reto reto) => _FilaReto(reto: reto)),
        ],
      ),
    );
  }
}

/// Reto principal en grande, con banner de FOTO arriba (estilo Strava).
/// Si falta reto_banner.jpg, ImagenSegura muestra un fondo con el icono.
class _RetoDestacado extends StatelessWidget {
  const _RetoDestacado({required this.reto});

  final Reto reto;

  static const double _altoBanner = 150;

  @override
  Widget build(BuildContext context) {
    final TextTheme textos = Theme.of(context).textTheme;
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: TemaApp.decoracionTarjeta(colorBorde: reto.color),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          // ---------- Banner con foto ----------
          SizedBox(
            height: _altoBanner,
            child: Stack(
              fit: StackFit.expand,
              children: <Widget>[
                ImagenSegura(
                  ruta: Imagenes.bannerReto,
                  iconoRespaldo: reto.icono,
                  alto: _altoBanner,
                  oscurecer: 0.7,
                  descripcion: 'Foto del reto del mes',
                ),
                // Etiqueta "RETO DEL MES"
                Positioned(
                  top: 12,
                  left: 12,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: TemaApp.acento,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Text(
                      'RETO DEL MES',
                      style: TextStyle(
                        color: TemaApp.sobreAcento,
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1,
                      ),
                    ),
                  ),
                ),
                // Insignia + titulo sobre la foto
                Positioned(
                  left: 16,
                  right: 16,
                  bottom: 12,
                  child: Row(
                    children: <Widget>[
                      _Insignia(icono: reto.icono, color: reto.color, tamano: 56, activa: true),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          reto.titulo,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: (textos.titleLarge ?? const TextStyle()).copyWith(
                            color: const Color(0xFFFFFFFF),
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // ---------- Descripcion y avance ----------
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(reto.descripcion, style: textos.bodySmall),
                const SizedBox(height: 14),
                _BarraReto(reto: reto, alto: 12),
                const SizedBox(height: 10),
                Row(
                  children: <Widget>[
                    Text(
                      _textoAvance(reto),
                      style: textos.titleSmall?.copyWith(color: reto.color),
                    ),
                    const Spacer(),
                    Text(
                      reto.completado
                          ? '¡Completado! 🏆'
                          : 'Faltan ' + reto.diasRestantes.toString() + ' días',
                      style: textos.labelMedium,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Reto secundario en una fila.
class _FilaReto extends StatelessWidget {
  const _FilaReto({required this.reto});

  final Reto reto;

  @override
  Widget build(BuildContext context) {
    final TextTheme textos = Theme.of(context).textTheme;
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: TemaApp.decoracionTarjeta(),
      child: Row(
        children: <Widget>[
          _Insignia(icono: reto.icono, color: reto.color, tamano: 48, activa: reto.completado),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Expanded(child: Text(reto.titulo, style: textos.titleSmall)),
                    if (reto.completado)
                      const Icon(Icons.check_circle, color: TemaApp.acento, size: 20),
                  ],
                ),
                const SizedBox(height: 2),
                Text(reto.descripcion, style: textos.bodySmall),
                const SizedBox(height: 10),
                _BarraReto(reto: reto, alto: 8),
                const SizedBox(height: 6),
                Text(_textoAvance(reto), style: textos.labelMedium?.copyWith(color: reto.color)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// "180 / 400 min" (con separador de miles para los pasos).
String _textoAvance(Reto reto) {
  final bool enteros = reto.unidad != 'km';
  final String actual = enteros
      ? Formato.pasos(reto.valorActual.floor())
      : reto.valorActual.toStringAsFixed(1);
  final String meta = enteros ? Formato.pasos(reto.meta.round()) : reto.meta.toStringAsFixed(0);
  return actual + ' / ' + meta + ' ' + reto.unidad;
}

class _BarraReto extends StatelessWidget {
  const _BarraReto({required this.reto, required this.alto});

  final Reto reto;
  final double alto;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(alto / 2),
      child: TweenAnimationBuilder<double>(
        tween: Tween<double>(begin: 0, end: reto.progreso),
        duration: const Duration(milliseconds: 800),
        curve: Curves.easeOutCubic,
        builder: (BuildContext context, double valor, Widget? _) {
          return LinearProgressIndicator(
            value: valor,
            minHeight: alto,
            color: reto.color,
            backgroundColor: TemaApp.tarjetaElevada,
          );
        },
      ),
    );
  }
}

// =====================================================================
// TROFEOS
// =====================================================================

class _VistaTrofeos extends StatelessWidget {
  const _VistaTrofeos({
    required this.trofeos,
    required this.marcas,
    required this.alRecargar,
  });

  final List<Trofeo> trofeos;
  final Marcas marcas;
  final Future<void> Function() alRecargar;

  @override
  Widget build(BuildContext context) {
    final TextTheme textos = Theme.of(context).textTheme;
    final int ganados = trofeos.where((Trofeo t) => t.desbloqueado).length;
    final int columnas = MediaQuery.sizeOf(context).width > 600 ? 5 : 3;

    return RefreshIndicator(
      color: TemaApp.acento,
      onRefresh: alRecargar,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 120),
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(child: Text('Vitrina de trofeos', style: textos.titleLarge)),
              Text(
                ganados.toString() + '/' + trofeos.length.toString(),
                style: textos.titleSmall?.copyWith(color: TemaApp.acento),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text('Toca un trofeo para ver cómo conseguirlo.', style: textos.bodySmall),
          const SizedBox(height: 16),
          GridView.count(
            crossAxisCount: columnas,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 16,
            crossAxisSpacing: 10,
            childAspectRatio: 0.78,
            children: trofeos.map((Trofeo trofeo) => _CeldaTrofeo(trofeo: trofeo)).toList(),
          ),
          const SizedBox(height: 22),

          // ---------- Marcas personales ----------
          Container(
            padding: const EdgeInsets.all(18),
            decoration: TemaApp.decoracionTarjeta(),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    const Icon(Icons.military_tech, color: TemaApp.acento),
                    const SizedBox(width: 8),
                    Text('Marcas personales', style: textos.titleMedium),
                  ],
                ),
                const SizedBox(height: 12),
                _FilaMarca(
                  icono: Icons.route,
                  etiqueta: 'Mayor distancia',
                  valor: Formato.distancia(marcas.distanciaMaximaMetros),
                ),
                _FilaMarca(
                  icono: Icons.timer_outlined,
                  etiqueta: 'Sesión más larga',
                  valor: Formato.duracionCorta(marcas.duracionMaxima),
                ),
                _FilaMarca(
                  icono: Icons.directions_walk,
                  etiqueta: 'Más pasos en una sesión',
                  valor: Formato.pasos(marcas.pasosMaximos),
                ),
                _FilaMarca(
                  icono: Icons.bolt,
                  etiqueta: 'Velocidad máxima',
                  valor: Formato.velocidad(marcas.velocidadMaxima),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CeldaTrofeo extends StatelessWidget {
  const _CeldaTrofeo({required this.trofeo});

  final Trofeo trofeo;

  @override
  Widget build(BuildContext context) {
    final TextTheme textos = Theme.of(context).textTheme;
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: () {
        showDialog<void>(
          context: context,
          builder: (BuildContext contextoDialogo) => AlertDialog(
            icon: _Insignia(
              icono: trofeo.icono,
              color: TemaApp.acento,
              tamano: 72,
              activa: trofeo.desbloqueado,
            ),
            title: Text(trofeo.titulo, textAlign: TextAlign.center),
            content: Text(
              (trofeo.desbloqueado ? '¡Trofeo conseguido! ' : 'Bloqueado. ') + trofeo.descripcion,
              textAlign: TextAlign.center,
            ),
            actions: <Widget>[
              TextButton(
                onPressed: () => Navigator.of(contextoDialogo).pop(),
                child: const Text('Cerrar'),
              ),
            ],
          ),
        );
      },
      child: Column(
        children: <Widget>[
          _Insignia(
            icono: trofeo.icono,
            color: TemaApp.acento,
            tamano: 66,
            activa: trofeo.desbloqueado,
          ),
          const SizedBox(height: 8),
          Text(
            trofeo.titulo,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: textos.labelMedium?.copyWith(
              color: trofeo.desbloqueado ? TemaApp.textoPrincipal : TemaApp.textoSecundario,
            ),
          ),
        ],
      ),
    );
  }
}

class _FilaMarca extends StatelessWidget {
  const _FilaMarca({required this.icono, required this.etiqueta, required this.valor});

  final IconData icono;
  final String etiqueta;
  final String valor;

  @override
  Widget build(BuildContext context) {
    final TextTheme textos = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: <Widget>[
          Icon(icono, size: 20, color: TemaApp.textoSecundario),
          const SizedBox(width: 12),
          Expanded(child: Text(etiqueta, style: textos.bodyMedium)),
          Text(valor, style: textos.titleSmall?.copyWith(color: TemaApp.acento)),
        ],
      ),
    );
  }
}

// =====================================================================
// INSIGNIA HEXAGONAL
// =====================================================================

/// Hexagono con icono: a color si esta activa, gris con candado si no.
class _Insignia extends StatelessWidget {
  const _Insignia({
    required this.icono,
    required this.color,
    required this.tamano,
    required this.activa,
  });

  final IconData icono;
  final Color color;
  final double tamano;
  final bool activa;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: tamano,
      height: tamano,
      child: CustomPaint(
        painter: _PintorHexagono(
          relleno: activa ? color.withValues(alpha: 0.18) : TemaApp.tarjetaElevada,
          borde: activa ? color : TemaApp.borde,
        ),
        child: Center(
          child: Icon(
            activa ? icono : Icons.lock_outline,
            color: activa ? color : TemaApp.textoSecundario,
            size: tamano * 0.42,
          ),
        ),
      ),
    );
  }
}

class _PintorHexagono extends CustomPainter {
  const _PintorHexagono({required this.relleno, required this.borde});

  final Color relleno;
  final Color borde;

  @override
  void paint(Canvas canvas, Size size) {
    final double w = size.width;
    final double h = size.height;
    final Path hexagono = Path()
      ..moveTo(w * 0.5, 0)
      ..lineTo(w, h * 0.25)
      ..lineTo(w, h * 0.75)
      ..lineTo(w * 0.5, h)
      ..lineTo(0, h * 0.75)
      ..lineTo(0, h * 0.25)
      ..close();
    canvas.drawPath(hexagono, Paint()..color = relleno);
    canvas.drawPath(
      hexagono,
      Paint()
        ..color = borde
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
  }

  @override
  bool shouldRepaint(covariant _PintorHexagono anterior) {
    return anterior.relleno != relleno || anterior.borde != borde;
  }
}
