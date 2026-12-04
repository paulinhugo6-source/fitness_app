// ignore_for_file: prefer_interpolation_to_compose_strings

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:fitness_app/datos/acelerometro_service.dart';
import 'package:fitness_app/datos/auth_service.dart';
import 'package:fitness_app/datos/base_datos_service.dart';
import 'package:fitness_app/datos/entrenamiento.dart';
import 'package:fitness_app/datos/monedas_service.dart';
import 'package:fitness_app/datos/sesion_entrenamiento_service.dart';
import 'package:fitness_app/datos/usuario.dart';
import 'package:fitness_app/utils/constantes.dart';
import 'package:fitness_app/utils/formato.dart';
import 'package:fitness_app/utils/permisos.dart';
import 'package:fitness_app/utils/rutas.dart';
import 'package:fitness_app/utils/tema_app.dart';
import 'package:fitness_app/vistas/anillo_actividad.dart';
import 'package:fitness_app/vistas/configuracion.dart';
import 'package:fitness_app/vistas/gestor_permisos.dart';
import 'package:fitness_app/vistas/grafica_pasos.dart';
import 'package:fitness_app/vistas/tarjeta_estadistica.dart';
import 'package:fitness_app/vistas/tienda.dart';

part 'dashboard_componentes.dart';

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
      color: TemaApp.acento,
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
                color: TemaApp.acento,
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
                  style: textos.titleSmall?.copyWith(color: TemaApp.acento),
                ),
              ],
            ),
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: hechas / tareas.length,
                minHeight: 5,
                color: TemaApp.acento,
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
