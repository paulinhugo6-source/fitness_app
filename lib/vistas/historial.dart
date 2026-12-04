// ignore_for_file: prefer_interpolation_to_compose_strings

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:fitness_app/datos/auth_service.dart';
import 'package:fitness_app/datos/base_datos_service.dart';
import 'package:fitness_app/datos/entrenamiento.dart';
import 'package:fitness_app/datos/sesion_entrenamiento_service.dart';
import 'package:fitness_app/utils/constantes.dart';
import 'package:fitness_app/utils/formato.dart';
import 'package:fitness_app/utils/rutas.dart';
import 'package:fitness_app/utils/tema_app.dart';

/// Historial: entrenamientos guardados en SQLite y estadisticas
/// acumuladas (criterio #7, RF-06).
///
/// Se muestra dentro de la pestana "Tu -> Actividades" ([incrustado] = true,
/// sin titulo propio).
class PantallaHistorial extends StatefulWidget {
  const PantallaHistorial({super.key, this.incrustado = false});

  /// true = sin titulo grande (va dentro de otra pantalla).
  final bool incrustado;

  @override
  State<PantallaHistorial> createState() => _PantallaHistorialState();
}

class _PantallaHistorialState extends State<PantallaHistorial> {
  List<Entrenamiento> _entrenamientos = <Entrenamiento>[];
  EstadisticasAcumuladas _totales = EstadisticasAcumuladas.vacias;
  bool _cargando = true;
  String? _error;

  /// null = todos los tipos.
  TipoEntrenamiento? _filtro;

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

  /// Recarga cuando se guarda un entrenamiento nuevo.
  void _alCambiarSesion() {
    final EstadoSesion actual = _sesion.estado;
    if (_estadoAnterior == EstadoSesion.guardando && actual == EstadoSesion.inactiva) {
      _cargar();
    }
    _estadoAnterior = actual;
  }

  Future<void> _cargar() async {
    final int? id = context.read<AuthService>().usuarioActual?.id;
    if (id == null) {
      return;
    }
    try {
      final BaseDatosService bd = BaseDatosService.instancia;
      final List<Entrenamiento> lista = await bd.obtenerEntrenamientos(id);
      final EstadisticasAcumuladas totales = await bd.estadisticas(id);
      if (!mounted) {
        return;
      }
      setState(() {
        _entrenamientos = lista;
        _totales = totales;
        _cargando = false;
        _error = null;
      });
    } catch (error) {
      debugPrint('Error al cargar historial: ' + error.toString());
      if (mounted) {
        setState(() {
          _cargando = false;
          _error = 'No se pudo cargar el historial.';
        });
      }
    }
  }

  Future<void> _abrirDetalle(Entrenamiento entrenamiento) async {
    final int? id = entrenamiento.id;
    if (id == null) {
      return;
    }
    await Navigator.pushNamed(context, Rutas.detalleEntrenamiento, arguments: id);
    // Al volver se recarga por si se elimino el entrenamiento.
    if (mounted) {
      _cargar();
    }
  }

  /// "Hoy", "Ayer" o la fecha larga.
  String _encabezadoDia(DateTime fecha) {
    final DateTime hoy = Formato.soloFecha(DateTime.now());
    final DateTime dia = Formato.soloFecha(fecha);
    if (dia == hoy) {
      return 'Hoy';
    }
    if (dia == hoy.subtract(const Duration(days: 1))) {
      return 'Ayer';
    }
    return Formato.fechaEncabezado(fecha);
  }

  @override
  Widget build(BuildContext context) {
    final TextTheme textos = Theme.of(context).textTheme;

    if (_cargando) {
      return const Center(child: CircularProgressIndicator());
    }

    final List<Entrenamiento> visibles = _filtro == null
        ? _entrenamientos
        : _entrenamientos.where((Entrenamiento e) => e.tipo == _filtro).toList();

    // Construye la lista con encabezados por dia.
    final List<Widget> elementos = <Widget>[];
    DateTime? diaActual;
    for (final Entrenamiento entrenamiento in visibles) {
      final DateTime dia = Formato.soloFecha(entrenamiento.fechaInicio);
      if (diaActual == null || dia != diaActual) {
        diaActual = dia;
        elementos.add(Padding(
          padding: const EdgeInsets.fromLTRB(4, 18, 4, 8),
          child: Text(_encabezadoDia(entrenamiento.fechaInicio), style: textos.titleSmall),
        ));
      }
      elementos.add(Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: _TarjetaHistorial(
          entrenamiento: entrenamiento,
          alTocar: () => _abrirDetalle(entrenamiento),
        ),
      ));
    }

    return RefreshIndicator(
      color: TemaApp.acento,
      onRefresh: _cargar,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(16, widget.incrustado ? 16 : 8, 16, 120),
        children: <Widget>[
          if (!widget.incrustado) ...<Widget>[
            Text('Historial', style: textos.displaySmall),
            const SizedBox(height: 16),
          ],

          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Text(_error!, style: textos.bodyMedium?.copyWith(color: TemaApp.error)),
            ),

          // ---------- Estadisticas acumuladas ----------
          _TarjetaTotales(totales: _totales),
          const SizedBox(height: 16),

          // ---------- Filtros ----------
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: <Widget>[
                _ChipFiltro(
                  etiqueta: 'Todos',
                  icono: Icons.all_inclusive,
                  seleccionado: _filtro == null,
                  alTocar: () => setState(() => _filtro = null),
                ),
                for (final TipoEntrenamiento tipo in TipoEntrenamiento.values)
                  _ChipFiltro(
                    etiqueta: tipo.nombreCorto,
                    icono: tipo.icono,
                    seleccionado: _filtro == tipo,
                    alTocar: () => setState(() => _filtro = tipo),
                  ),
              ],
            ),
          ),

          // ---------- Lista ----------
          if (visibles.isEmpty)
            _EstadoVacio(hayFiltro: _filtro != null)
          else
            ...elementos,
        ],
      ),
    );
  }
}

/// Resumen de todo el historial.
class _TarjetaTotales extends StatelessWidget {
  const _TarjetaTotales({required this.totales});

  final EstadisticasAcumuladas totales;

  @override
  Widget build(BuildContext context) {
    final TextTheme textos = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: TemaApp.decoracionTarjeta(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              const Icon(Icons.emoji_events_outlined, color: TemaApp.acento),
              const SizedBox(width: 8),
              Expanded(child: Text('Estadísticas acumuladas', style: textos.titleMedium)),
              Text(
                totales.totalEntrenamientos.toString() + ' sesiones',
                style: textos.labelMedium?.copyWith(color: TemaApp.acento),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: <Widget>[
              Expanded(
                child: _Total(
                  valor: Formato.pasos(totales.pasos),
                  etiqueta: 'pasos',
                  color: TemaApp.pasos,
                ),
              ),
              Expanded(
                child: _Total(
                  valor: Formato.kilometros(totales.distanciaMetros),
                  etiqueta: 'km',
                  color: TemaApp.distancia,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: <Widget>[
              Expanded(
                child: _Total(
                  valor: Formato.duracionCorta(totales.duracion),
                  etiqueta: 'tiempo activo',
                  color: TemaApp.tiempo,
                ),
              ),
              Expanded(
                child: _Total(
                  valor: totales.calorias.round().toString(),
                  etiqueta: 'kcal',
                  color: TemaApp.calorias,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Total extends StatelessWidget {
  const _Total({required this.valor, required this.etiqueta, required this.color});

  final String valor;
  final String etiqueta;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final TextTheme textos = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(valor, style: textos.headlineMedium?.copyWith(color: color)),
        ),
        Text(etiqueta, style: textos.bodySmall),
      ],
    );
  }
}

/// Un entrenamiento de la lista.
class _TarjetaHistorial extends StatelessWidget {
  const _TarjetaHistorial({required this.entrenamiento, required this.alTocar});

  final Entrenamiento entrenamiento;
  final VoidCallback alTocar;

  @override
  Widget build(BuildContext context) {
    final TextTheme textos = Theme.of(context).textTheme;
    final NivelActividad nivel = entrenamiento.nivelPredominante;

    return Material(
      color: TemaApp.tarjeta,
      borderRadius: BorderRadius.circular(TemaApp.radioTarjeta),
      child: InkWell(
        borderRadius: BorderRadius.circular(TemaApp.radioTarjeta),
        onTap: alTocar,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: <Widget>[
              Container(
                width: 50,
                height: 50,
                decoration: const BoxDecoration(
                  color: TemaApp.acentoSuave,
                  shape: BoxShape.circle,
                ),
                child: Icon(entrenamiento.tipo.icono, color: TemaApp.acento, size: 28),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        Flexible(
                          child: Text(
                            entrenamiento.tipo.nombreCorto,
                            style: textos.titleMedium,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Icon(nivel.icono, size: 16, color: nivel.color),
                        const SizedBox(width: 2),
                        Text(nivel.etiqueta, style: textos.labelSmall?.copyWith(color: nivel.color)),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      Formato.hora(entrenamiento.fechaInicio) + '  ·  ' +
                          Formato.duracionCorta(entrenamiento.duracion),
                      style: textos.bodySmall,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      Formato.distancia(entrenamiento.distanciaTotal) + '   ' +
                          Formato.pasos(entrenamiento.pasos) + ' pasos   ' +
                          entrenamiento.calorias.round().toString() + ' kcal',
                      style: textos.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right, color: TemaApp.textoSecundario),
            ],
          ),
        ),
      ),
    );
  }
}

class _ChipFiltro extends StatelessWidget {
  const _ChipFiltro({
    required this.etiqueta,
    required this.icono,
    required this.seleccionado,
    required this.alTocar,
  });

  final String etiqueta;
  final IconData icono;
  final bool seleccionado;
  final VoidCallback alTocar;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: Material(
        color: seleccionado ? TemaApp.acento : TemaApp.tarjeta,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: alTocar,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Icon(
                  icono,
                  size: 18,
                  color: seleccionado ? TemaApp.sobreAcento : TemaApp.textoPrincipal,
                ),
                const SizedBox(width: 6),
                Text(
                  etiqueta,
                  style: TextStyle(
                    color: seleccionado ? TemaApp.sobreAcento : TemaApp.textoPrincipal,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _EstadoVacio extends StatelessWidget {
  const _EstadoVacio({required this.hayFiltro});

  final bool hayFiltro;

  @override
  Widget build(BuildContext context) {
    final TextTheme textos = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 48),
      child: Column(
        children: <Widget>[
          const Icon(Icons.history_toggle_off, size: 64, color: TemaApp.textoSecundario),
          const SizedBox(height: 12),
          Text(
            hayFiltro ? 'No hay entrenamientos de este tipo.' : 'Aún no tienes entrenamientos.',
            style: textos.titleMedium,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 4),
          Text(
            'Ve a la pestaña Entrenar y toca ▶ para empezar.',
            style: textos.bodySmall,
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
