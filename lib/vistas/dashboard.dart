// ignore_for_file: prefer_interpolation_to_compose_strings

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:fitness_app/datos/entrenamiento.dart';
import 'package:fitness_app/datos/usuario.dart';
import 'package:fitness_app/vistas/configuracion.dart';
import 'package:fitness_app/vistas/tienda.dart';
import 'package:fitness_app/datos/acelerometro_service.dart';
import 'package:fitness_app/datos/auth_service.dart';
import 'package:fitness_app/datos/base_datos_service.dart';
import 'package:fitness_app/datos/monedas_service.dart';
import 'package:fitness_app/datos/sesion_entrenamiento_service.dart';
import 'package:fitness_app/utils/constantes.dart';
import 'package:fitness_app/utils/formato.dart';
import 'package:fitness_app/utils/permisos.dart';
import 'package:fitness_app/utils/rutas.dart';
import 'package:fitness_app/utils/tema_app.dart';
import 'package:fitness_app/vistas/anillo_actividad.dart';
import 'package:fitness_app/vistas/grafica_pasos.dart';
import 'package:fitness_app/vistas/tarjeta_estadistica.dart';

/// Pestana "Inicio" (dashboard principal, criterio #8):
/// - Tu serie (semanas seguidas entrenando) y dias activos de la semana.
/// - Entrenamiento en curso EN VIVO.
/// - Anillos y metricas de hoy (SQLite + sesion en curso, cada segundo).
/// - Checklist "¡No pierdas el ritmo!" con tareas reales.
/// - Grafica de pasos de la semana y ultimas actividades.
class PantallaDashboard extends StatefulWidget {
  const PantallaDashboard({super.key, required this.alIrAEntrenar});

  /// Cambia a la pestana "Entrenamiento" (lo da principal.dart).
  final VoidCallback alIrAEntrenar;

  @override
  State<PantallaDashboard> createState() => _PantallaDashboardState();
}

class _PantallaDashboardState extends State<PantallaDashboard> with WidgetsBindingObserver {
  EstadisticasAcumuladas _hoy = EstadisticasAcumuladas.vacias;
  Map<DateTime, int> _semanaPasos = <DateTime, int>{};
  Set<int> _diasActivos = <int>{};
  List<Entrenamiento> _ultimas = <Entrenamiento>[];
  int _serie = 0;
  int _totalActividades = 0;
  int _monedas = 0;
  bool _ubicacionConcedida = false;
  bool _cargando = true;

  late final SesionEntrenamientoService _sesion;
  EstadoSesion _estadoAnterior = EstadoSesion.inactiva;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _sesion = context.read<SesionEntrenamientoService>();
    _estadoAnterior = _sesion.estado;
    _sesion.addListener(_alCambiarSesion);
    _cargarDatos();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _sesion.removeListener(_alCambiarSesion);
    super.dispose();
  }

  /// Al volver a la app se revisan permisos (pudieron cambiar en Ajustes).
  @override
  void didChangeAppLifecycleState(AppLifecycleState estado) {
    if (estado == AppLifecycleState.resumed) {
      _cargarDatos();
    }
  }

  /// Cuando un entrenamiento termina de guardarse, se recargan los datos.
  void _alCambiarSesion() {
    final EstadoSesion actual = _sesion.estado;
    if (_estadoAnterior == EstadoSesion.guardando && actual == EstadoSesion.inactiva) {
      _cargarDatos();
    }
    _estadoAnterior = actual;
  }

  Future<void> _cargarDatos() async {
    if (!mounted) {
      return;
    }
    final int? id = context.read<AuthService>().usuarioActual?.id;
    if (id == null) {
      return;
    }
    try {
      final BaseDatosService bd = BaseDatosService.instancia;
      final EstadisticasAcumuladas hoy = await bd.estadisticasDelDia(id);
      final Map<DateTime, int> semana = await bd.pasosPorDia(id);
      final List<ResumenSemana> esta = await bd.resumenPorSemana(id, semanas: 1);
      final List<Entrenamiento> ultimas = await bd.obtenerEntrenamientos(id, limite: 3);
      final EstadisticasAcumuladas total = await bd.estadisticas(id);
      final int serie = await bd.semanasSeguidas(id);
      final bool ubicacion = await GestorPermisos.estaConcedido(PermisoApp.ubicacion);
      final SaldoMonedas saldo = await MonedasService().saldo(id);
      if (!mounted) {
        return;
      }
      setState(() {
        _hoy = hoy;
        _semanaPasos = semana;
        _diasActivos = esta.isEmpty ? <int>{} : esta.first.diasActivos;
        _ultimas = ultimas;
        _totalActividades = total.totalEntrenamientos;
        _serie = serie;
        _ubicacionConcedida = ubicacion;
        _monedas = saldo.disponibles;
        _cargando = false;
      });
    } catch (error) {
      debugPrint('Error al cargar Inicio: ' + error.toString());
      if (mounted) {
        setState(() => _cargando = false);
      }
    }
  }

  void _abrirConfiguracion() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const PantallaConfiguracion()),
    );
  }

  Future<void> _abrirTienda() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const PantallaTienda()),
    );
    // Al volver se actualiza el saldo (pudo canjear algo).
    await _cargarDatos();
  }

  Future<void> _pedirUbicacion() async {
    await GestorPermisos.asegurar(context, PermisoApp.ubicacion);
    await _cargarDatos();
  }

  @override
  Widget build(BuildContext context) {
    final Usuario? usuario = context.watch<AuthService>().usuarioActual;
    final SesionEntrenamientoService sesion = context.watch<SesionEntrenamientoService>();
    final bool sensoresProbados = context.select<AcelerometroService, bool>(
          (AcelerometroService a) => a.disponible != null,
    );
    final TextTheme textos = Theme.of(context).textTheme;

    if (usuario == null || _cargando) {
      return const Center(child: CircularProgressIndicator());
    }

    // ---------- Totales de hoy en vivo ----------
    final bool enCurso = sesion.enCurso;
    final int pasosHoy = _hoy.pasos + (enCurso ? sesion.pasos : 0);
    final double distanciaHoy = _hoy.distanciaMetros + (enCurso ? sesion.distancia : 0);
    final Duration tiempoHoy = _hoy.duracion + (enCurso ? sesion.duracion : Duration.zero);
    final double caloriasHoy = _hoy.calorias + (enCurso ? sesion.calorias : 0);
    final int metaPasos = usuario.metaPasos;
    const double metaKm = Constantes.metaDistanciaDiariaKm;
    const int metaMinutos = Constantes.metaMinutosDiaria;

    final DateTime hoy = Formato.soloFecha(DateTime.now());
    final List<DatoDiario> datosSemana = _semanaPasos.entries.map((MapEntry<DateTime, int> dia) {
      final int extra = (dia.key == hoy && enCurso) ? sesion.pasos : 0;
      return DatoDiario(fecha: dia.key, pasos: dia.value + extra);
    }).toList();

    // ---------- Checklist ----------
    final List<_Tarea> tareas = <_Tarea>[
      _Tarea(
        icono: Icons.fitness_center,
        titulo: 'Carga tu primera actividad',
        texto: 'Inicia un entrenamiento con los sensores.',
        hecha: _totalActividades > 0,
        alTocar: widget.alIrAEntrenar,
      ),
      _Tarea(
        icono: Icons.fingerprint,
        titulo: 'Activa el acceso con huella',
        texto: 'Entra a Daily Effort de forma rápida y segura.',
        hecha: usuario.huellaActivada,
        alTocar: _abrirConfiguracion,
      ),
      _Tarea(
        icono: Icons.location_on_outlined,
        titulo: 'Permite tu ubicación',
        texto: 'Necesaria para trazar tus rutas con GPS.',
        hecha: _ubicacionConcedida,
        alTocar: _pedirUbicacion,
      ),
      _Tarea(
        icono: Icons.sensors,
        titulo: 'Prueba tus sensores',
        texto: 'Revisa el acelerómetro, el giroscopio y el podómetro.',
        hecha: sensoresProbados,
        alTocar: () => Navigator.pushNamed(context, Rutas.sensores),
      ),
    ];
    final int hechas = tareas.where((_Tarea t) => t.hecha).length;

    return RefreshIndicator(
      color: TemaApp.lima,
      onRefresh: _cargarDatos,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 120),
        children: <Widget>[
          // ---------- Encabezado azul con coins ----------
          _EncabezadoInicio(
            saludo: Formato.saludo(DateTime.now()) + ', ' + usuario.primerNombre,
            fecha: Formato.fechaEncabezado(DateTime.now()),
            monedas: _monedas,
            alAbrirTienda: _abrirTienda,
            alNuevo: widget.alIrAEntrenar,
            alSensores: () => Navigator.pushNamed(context, Rutas.sensores),
            alConfiguracion: _abrirConfiguracion,
          ),
          const SizedBox(height: 16),

          // ---------- Entrenamiento en curso ----------
          if (enCurso) ...<Widget>[
            _TarjetaSesionEnCurso(sesion: sesion, alVer: widget.alIrAEntrenar),
            const SizedBox(height: 14),
          ],

          // ---------- Tu serie ----------
          _TarjetaSerie(
            semanas: _serie,
            diasActivos: _diasActivos,
            alRegistrar: widget.alIrAEntrenar,
          ),
          const SizedBox(height: 14),

          // ---------- Anillos de hoy ----------
          TarjetaAnillosActividad(
            titulo: 'Hoy',
            anillos: <DatoAnillo>[
              DatoAnillo(
                etiqueta: 'Pasos',
                progreso: pasosHoy / metaPasos,
                color: TemaApp.pasos,
                textoValor: Formato.pasos(pasosHoy) + ' / ' + Formato.pasos(metaPasos),
              ),
              DatoAnillo(
                etiqueta: 'Distancia',
                progreso: (distanciaHoy / 1000) / metaKm,
                color: TemaApp.distancia,
                textoValor: Formato.kilometros(distanciaHoy) + ' / ' + metaKm.toStringAsFixed(1) + ' km',
              ),
              DatoAnillo(
                etiqueta: 'Minutos activos',
                progreso: tiempoHoy.inMinutes / metaMinutos,
                color: TemaApp.lima,
                textoValor: tiempoHoy.inMinutes.toString() + ' / ' + metaMinutos.toString() + ' min',
              ),
            ],
          ),
          const SizedBox(height: 12),

          // ---------- Metricas de hoy ----------
          Row(
            children: <Widget>[
              Expanded(
                child: TarjetaEstadistica(
                  titulo: 'Pasos',
                  subtitulo: 'Hoy',
                  icono: Icons.directions_walk,
                  valor: Formato.pasos(pasosHoy),
                  color: TemaApp.pasos,
                  progreso: pasosHoy / metaPasos,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TarjetaEstadistica(
                  titulo: 'Calorías',
                  subtitulo: 'Hoy',
                  icono: Icons.local_fire_department,
                  valor: caloriasHoy.round().toString(),
                  unidad: 'kcal',
                  color: TemaApp.calorias,
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),

          // ---------- ¡No pierdas el ritmo! ----------
          if (hechas < tareas.length) ...<Widget>[
            Row(
              children: <Widget>[
                Expanded(child: Text('¡No pierdas el ritmo!', style: textos.titleLarge)),
                Text(
                  hechas.toString() + '/' + tareas.length.toString(),
                  style: textos.titleSmall?.copyWith(color: TemaApp.lima),
                ),
              ],
            ),
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: hechas / tareas.length,
                minHeight: 5,
                color: TemaApp.lima,
                backgroundColor: TemaApp.tarjetaElevada,
              ),
            ),
            const SizedBox(height: 12),
            ...tareas.map((_Tarea tarea) => _FilaTarea(tarea: tarea)),
            const SizedBox(height: 8),
          ],

          // ---------- Grafica semanal ----------
          GraficaPasosSemana(datos: datosSemana, metaPasos: metaPasos),
          const SizedBox(height: 18),

          // ---------- Ultimas actividades ----------
          Text('Tus últimas actividades', style: textos.titleLarge),
          const SizedBox(height: 10),
          if (_ultimas.isEmpty)
            Container(
              padding: const EdgeInsets.all(18),
              decoration: TemaApp.decoracionTarjeta(),
              child: Row(
                children: <Widget>[
                  const Icon(Icons.directions_run, color: TemaApp.textoSecundario),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Aquí aparecerán tus entrenamientos. Toca el botón central para empezar.',
                      style: textos.bodyMedium,
                    ),
                  ),
                ],
              ),
            )
          else
            ..._ultimas.map((Entrenamiento e) => _TarjetaActividad(entrenamiento: e)),
        ],
      ),
    );
  }
}

// =====================================================================
// COMPONENTES DE LA PESTANA INICIO
// =====================================================================

/// "Tu serie": semanas seguidas + dias activos de esta semana.
class _TarjetaSerie extends StatelessWidget {
  const _TarjetaSerie({
    required this.semanas,
    required this.diasActivos,
    required this.alRegistrar,
  });

  final int semanas;
  final Set<int> diasActivos;
  final VoidCallback alRegistrar;

  static const List<String> _dias = <String>['L', 'M', 'M', 'J', 'V', 'S', 'D'];

  @override
  Widget build(BuildContext context) {
    final TextTheme textos = Theme.of(context).textTheme;
    final int hoy = DateTime.now().weekday;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: TemaApp.decoracionTarjeta(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Text('Tu serie', style: textos.titleMedium),
              const Spacer(),
              const Icon(Icons.local_fire_department, color: TemaApp.calorias, size: 20),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: <Widget>[
              Column(
                children: <Widget>[
                  Text(
                    semanas.toString(),
                    style: textos.displaySmall?.copyWith(color: TemaApp.lima),
                  ),
                  Text(semanas == 1 ? 'Semana' : 'Semanas', style: textos.labelMedium),
                ],
              ),
              const SizedBox(width: 18),
              Expanded(
                child: Text(
                  semanas == 0
                      ? 'Empieza tu serie registrando una actividad esta semana.'
                      : '¡Sigue así! Entrena esta semana para no perder tu serie.',
                  style: textos.bodyMedium,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: List<Widget>.generate(7, (int i) {
              final int dia = i + 1;
              final bool activo = diasActivos.contains(dia);
              final bool esHoy = dia == hoy;
              return Column(
                children: <Widget>[
                  Text(
                    _dias[i],
                    style: TextStyle(
                      color: esHoy ? TemaApp.textoPrincipal : TemaApp.textoSecundario,
                      fontWeight: esHoy ? FontWeight.w800 : FontWeight.w500,
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Container(
                    width: 30,
                    height: 30,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: activo ? TemaApp.lima : TemaApp.tarjetaElevada,
                      border: esHoy ? Border.all(color: TemaApp.lima, width: 1.5) : null,
                    ),
                    child: activo
                        ? const Icon(Icons.check, size: 18, color: TemaApp.sobreAcento)
                        : null,
                  ),
                ],
              );
            }),
          ),
          if (!diasActivos.contains(hoy)) ...<Widget>[
            const SizedBox(height: 14),
            ElevatedButton(
              onPressed: alRegistrar,
              style: ElevatedButton.styleFrom(minimumSize: const Size.fromHeight(46)),
              child: const Text('Registrar ahora'),
            ),
          ],
        ],
      ),
    );
  }
}

/// Datos de una tarea del checklist.
class _Tarea {
  const _Tarea({
    required this.icono,
    required this.titulo,
    required this.texto,
    required this.hecha,
    required this.alTocar,
  });

  final IconData icono;
  final String titulo;
  final String texto;
  final bool hecha;
  final VoidCallback alTocar;
}

class _FilaTarea extends StatelessWidget {
  const _FilaTarea({required this.tarea});

  final _Tarea tarea;

  @override
  Widget build(BuildContext context) {
    final TextTheme textos = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: <Widget>[
          Icon(
            tarea.hecha ? Icons.check_circle : Icons.radio_button_unchecked,
            color: tarea.hecha ? TemaApp.lima : TemaApp.textoSecundario,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Material(
              color: TemaApp.tarjeta,
              borderRadius: BorderRadius.circular(16),
              child: InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: tarea.hecha ? null : tarea.alTocar,
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    children: <Widget>[
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: TemaApp.lima.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Icon(tarea.icono, color: TemaApp.lima),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              tarea.titulo,
                              style: textos.titleSmall?.copyWith(
                                decoration: tarea.hecha ? TextDecoration.lineThrough : null,
                              ),
                            ),
                            Text(tarea.texto, style: textos.bodySmall),
                          ],
                        ),
                      ),
                      if (!tarea.hecha)
                        const Icon(Icons.chevron_right, color: TemaApp.textoSecundario),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Tarjeta del entrenamiento en curso, con borde lima.
class _TarjetaSesionEnCurso extends StatelessWidget {
  const _TarjetaSesionEnCurso({required this.sesion, required this.alVer});

  final SesionEntrenamientoService sesion;
  final VoidCallback alVer;

  @override
  Widget build(BuildContext context) {
    final TextTheme textos = Theme.of(context).textTheme;
    final bool pausada = sesion.pausada;
    final Color color = pausada ? TemaApp.advertencia : TemaApp.lima;

    return Material(
      color: TemaApp.limaOscuro,
      borderRadius: BorderRadius.circular(TemaApp.radioTarjeta),
      child: InkWell(
        borderRadius: BorderRadius.circular(TemaApp.radioTarjeta),
        onTap: alVer,
        child: Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(TemaApp.radioTarjeta),
            border: Border.all(color: color, width: 1.2),
          ),
          child: Row(
            children: <Widget>[
              Icon(sesion.tipo.icono, color: color, size: 40),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      pausada ? 'Entrenamiento en pausa' : 'Entrenamiento en curso',
                      style: textos.labelMedium?.copyWith(color: color),
                    ),
                    Text(sesion.tipo.nombreCorto, style: textos.titleLarge),
                    const SizedBox(height: 4),
                    Text(
                      Formato.pasos(sesion.pasos) + ' pasos  ·  ' + Formato.distancia(sesion.distancia),
                      style: textos.bodySmall,
                    ),
                  ],
                ),
              ),
              Text(
                Formato.cronometro(sesion.duracion),
                style: textos.titleLarge?.copyWith(
                  color: color,
                  fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Actividad reciente: toca para ver el detalle.
class _TarjetaActividad extends StatelessWidget {
  const _TarjetaActividad({required this.entrenamiento});

  final Entrenamiento entrenamiento;

  @override
  Widget build(BuildContext context) {
    final TextTheme textos = Theme.of(context).textTheme;
    final Entrenamiento e = entrenamiento;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: TemaApp.tarjeta,
        borderRadius: BorderRadius.circular(TemaApp.radioTarjeta),
        child: InkWell(
          borderRadius: BorderRadius.circular(TemaApp.radioTarjeta),
          onTap: () {
            final int? id = e.id;
            if (id != null) {
              Navigator.pushNamed(context, Rutas.detalleEntrenamiento, arguments: id);
            }
          },
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Icon(e.tipo.icono, color: TemaApp.lima),
                    const SizedBox(width: 10),
                    Expanded(child: Text(e.tipo.nombre, style: textos.titleMedium)),
                    Text(Formato.fechaHora(e.fechaInicio), style: textos.labelSmall),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: <Widget>[
                    Expanded(child: _Mini(etiqueta: 'Distancia', valor: Formato.distancia(e.distanciaTotal))),
                    Expanded(child: _Mini(etiqueta: 'Tiempo', valor: Formato.duracionCorta(e.duracion))),
                    Expanded(child: _Mini(etiqueta: 'Pasos', valor: Formato.pasos(e.pasos))),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Mini extends StatelessWidget {
  const _Mini({required this.etiqueta, required this.valor});

  final String etiqueta;
  final String valor;

  @override
  Widget build(BuildContext context) {
    final TextTheme textos = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(etiqueta, style: textos.labelSmall),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(valor, style: textos.titleSmall),
        ),
      ],
    );
  }
}

/// Encabezado de Inicio: degradado azul, nombre en dorado y saldo de coins.
class _EncabezadoInicio extends StatelessWidget {
  const _EncabezadoInicio({
    required this.saludo,
    required this.fecha,
    required this.monedas,
    required this.alAbrirTienda,
    required this.alNuevo,
    required this.alSensores,
    required this.alConfiguracion,
  });

  final String saludo;
  final String fecha;
  final int monedas;
  final VoidCallback alAbrirTienda;
  final VoidCallback alNuevo;
  final VoidCallback alSensores;
  final VoidCallback alConfiguracion;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 12, 8, 18),
      decoration: BoxDecoration(
        gradient: TemaApp.degradadoAzul,
        borderRadius: BorderRadius.circular(24),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: TemaApp.lima.withValues(alpha: 0.30),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          // Fila superior: logo + nombre + botones
          Row(
            children: <Widget>[
              ClipRRect(
                borderRadius: BorderRadius.circular(9),
                child: Image.asset(Constantes.rutaLogo, width: 30, height: 30, fit: BoxFit.cover),
              ),
              const SizedBox(width: 8),
              // El nombre se encoge si no cabe junto a los botones.
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    Constantes.nombreApp.toUpperCase(),
                    style: const TextStyle(
                      color: TemaApp.dorado,
                      fontSize: 18,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 2,
                    ),
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Nuevo entrenamiento',
                color: const Color(0xFFFFFFFF),
                icon: const Icon(Icons.add),
                onPressed: alNuevo,
              ),
              IconButton(
                tooltip: 'Sensores',
                color: const Color(0xFFFFFFFF),
                icon: const Icon(Icons.sensors),
                onPressed: alSensores,
              ),
              IconButton(
                tooltip: 'Configuración',
                color: const Color(0xFFFFFFFF),
                icon: const Icon(Icons.settings_outlined),
                onPressed: alConfiguracion,
              ),
            ],
          ),
          const SizedBox(height: 10),
          Padding(
            padding: const EdgeInsets.only(right: 10),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: <Widget>[
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        saludo,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Color(0xFFFFFFFF),
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(fecha, style: const TextStyle(color: Color(0xCCFFFFFF), fontSize: 13)),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                // Saldo de coins (abre la Tienda)
                Material(
                  color: const Color(0x33FFFFFF),
                  borderRadius: BorderRadius.circular(30),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(30),
                    onTap: alAbrirTienda,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(6, 6, 12, 6),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          const IconoMoneda(tamano: 26),
                          const SizedBox(width: 6),
                          Text(
                            Formato.pasos(monedas),
                            style: const TextStyle(
                              color: TemaApp.oroMoneda,
                              fontSize: 17,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
