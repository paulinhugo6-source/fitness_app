// ignore_for_file: prefer_interpolation_to_compose_strings

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:fitness_app/datos/auth_service.dart';
import 'package:fitness_app/datos/base_datos_service.dart';
import 'package:fitness_app/datos/sesion_entrenamiento_service.dart';
import 'package:fitness_app/datos/usuario.dart';
import 'package:fitness_app/utils/constantes.dart';
import 'package:fitness_app/utils/formato.dart';
import 'package:fitness_app/utils/rutas.dart';
import 'package:fitness_app/utils/tema_app.dart';
import 'package:fitness_app/vistas/configuracion.dart';
import 'package:fitness_app/vistas/dialogo_permiso.dart';
import 'package:fitness_app/vistas/grafica_semanas.dart';
import 'package:fitness_app/vistas/historial.dart';

/// Pestana "Tu": perfil del usuario con tres sub-pestanas:
/// - Progreso: grafica de 12 semanas, meta semanal y registro de la semana.
/// - Actividades: historial de entrenamientos (RF-06).
/// - Mas: estadisticas, sensores, retos, configuracion.
class PantallaPerfil extends StatefulWidget {
  const PantallaPerfil({
    super.key,
    required this.alIrAEntrenar,
    required this.alIrAGrupos,
  });

  final VoidCallback alIrAEntrenar;
  final VoidCallback alIrAGrupos;

  @override
  State<PantallaPerfil> createState() => _PantallaPerfilState();
}

class _PantallaPerfilState extends State<PantallaPerfil> {
  List<ResumenSemana> _semanas = <ResumenSemana>[];
  EstadisticasAcumuladas _totales = EstadisticasAcumuladas.vacias;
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
      final BaseDatosService bd = BaseDatosService.instancia;
      final List<ResumenSemana> semanas = await bd.resumenPorSemana(id, semanas: 12);
      final EstadisticasAcumuladas totales = await bd.estadisticas(id);
      if (!mounted) {
        return;
      }
      setState(() {
        _semanas = semanas;
        _totales = totales;
        _cargando = false;
      });
    } catch (error) {
      debugPrint('Error al cargar perfil: ' + error.toString());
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

  /// Copia un resumen del perfil al portapapeles para pegarlo donde quieras.
  Future<void> _compartir(Usuario usuario) async {
    final String texto = 'Mi progreso en ' + Constantes.nombreApp + ' 💪\n' +
        usuario.nombre + '\n' +
        _totales.totalEntrenamientos.toString() + ' entrenamientos · ' +
        Formato.kilometros(_totales.distanciaMetros) + ' km · ' +
        Formato.pasos(_totales.pasos) + ' pasos · ' +
        Formato.duracionCorta(_totales.duracion) + ' activo';
    await Clipboard.setData(ClipboardData(text: texto));
    if (mounted) {
      mostrarAviso(context, 'Resumen copiado. Pégalo en WhatsApp o donde quieras.',
          tipo: TipoAviso.exito);
    }
  }

  @override
  Widget build(BuildContext context) {
    final Usuario? usuario = context.watch<AuthService>().usuarioActual;
    final TextTheme textos = Theme.of(context).textTheme;

    if (usuario == null) {
      return const Center(child: CircularProgressIndicator());
    }

    return DefaultTabController(
      length: 3,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          // ---------- Encabezado ----------
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 4, 0),
            child: Row(
              children: <Widget>[
                const Spacer(),
                IconButton(
                  tooltip: 'Nuevo entrenamiento',
                  icon: const Icon(Icons.add),
                  onPressed: widget.alIrAEntrenar,
                ),
                IconButton(
                  tooltip: 'Configuración',
                  icon: const Icon(Icons.settings_outlined),
                  onPressed: _abrirConfiguracion,
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: <Widget>[
                CircleAvatar(
                  radius: 32,
                  backgroundColor: TemaApp.acento,
                  child: Text(
                    usuario.iniciales,
                    style: textos.headlineSmall?.copyWith(color: TemaApp.sobreAcento),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(usuario.nombre, style: textos.titleLarge),
                      Text(
                        (usuario.condicionFisica ?? 'Atleta') + ' · Miembro desde ' +
                            Formato.fechaCorta(usuario.fechaRegistro),
                        style: textos.bodySmall,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Text(
              _totales.totalEntrenamientos.toString() + ' entrenamientos  ·  ' +
                  Formato.kilometros(_totales.distanciaMetros) + ' km  ·  ' +
                  Formato.duracionCorta(_totales.duracion),
              style: textos.bodyMedium,
            ),
          ),
          const SizedBox(height: 12),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: <Widget>[
                Expanded(
                  child: _BotonPerfil(texto: 'Editar perfil', alTocar: _abrirConfiguracion),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _BotonPerfil(texto: 'Compartir perfil', alTocar: () => _compartir(usuario)),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),

          // ---------- Sub-pestanas ----------
          const TabBar(
            indicatorColor: TemaApp.acento,
            indicatorWeight: 3,
            labelColor: TemaApp.textoPrincipal,
            unselectedLabelColor: TemaApp.textoSecundario,
            dividerColor: TemaApp.borde,
            labelStyle: TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
            tabs: <Widget>[
              Tab(icon: Icon(Icons.calendar_month), text: 'Progreso'),
              Tab(icon: Icon(Icons.show_chart), text: 'Actividades'),
              Tab(icon: Icon(Icons.menu), text: 'Más'),
            ],
          ),
          Expanded(
            child: TabBarView(
              children: <Widget>[
                _cargando
                    ? const Center(child: CircularProgressIndicator())
                    : _VistaProgreso(semanas: _semanas, alRecargar: _cargar),
                const PantallaHistorial(incrustado: true),
                _VistaMas(
                  totales: _totales,
                  alIrAGrupos: widget.alIrAGrupos,
                  alAbrirConfiguracion: _abrirConfiguracion,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _BotonPerfil extends StatelessWidget {
  const _BotonPerfil({required this.texto, required this.alTocar});

  final String texto;
  final VoidCallback alTocar;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton(
      onPressed: alTocar,
      style: OutlinedButton.styleFrom(
        minimumSize: const Size.fromHeight(42),
        foregroundColor: TemaApp.textoPrincipal,
        side: const BorderSide(color: TemaApp.borde),
        textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
      ),
      child: Text(texto),
    );
  }
}

// =====================================================================
// PROGRESO
// =====================================================================

class _VistaProgreso extends StatelessWidget {
  const _VistaProgreso({required this.semanas, required this.alRecargar});

  final List<ResumenSemana> semanas;
  final Future<void> Function() alRecargar;

  static const List<String> _dias = <String>['l', 'm', 'm', 'j', 'v', 's', 'd'];

  @override
  Widget build(BuildContext context) {
    final TextTheme textos = Theme.of(context).textTheme;
    final ResumenSemana? actual = semanas.isEmpty ? null : semanas.last;
    final int actividades = actual?.actividades ?? 0;
    const int meta = Constantes.metaActividadesSemana;
    final int hoy = DateTime.now().weekday;

    return RefreshIndicator(
      color: TemaApp.acento,
      onRefresh: alRecargar,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 120),
        children: <Widget>[
          GraficaSemanas(semanas: semanas),
          const SizedBox(height: 14),

          // ---------- Meta semanal + Dias activos ----------
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: TemaApp.decoracionTarjeta(),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text('Metas', style: textos.titleMedium),
                      const SizedBox(height: 12),
                      SizedBox(
                        width: 54,
                        height: 54,
                        child: Stack(
                          alignment: Alignment.center,
                          children: <Widget>[
                            CircularProgressIndicator(
                              value: (actividades / meta).clamp(0.0, 1.0).toDouble(),
                              strokeWidth: 5,
                              color: TemaApp.acento,
                              backgroundColor: TemaApp.tarjetaElevada,
                            ),
                            const Icon(Icons.flag, color: TemaApp.acento, size: 22),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text('Meta semanal', style: textos.bodyMedium),
                      Text(
                        actividades.toString() + '/' + meta.toString() + ' actividades',
                        style: textos.bodySmall,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: TemaApp.decoracionTarjeta(),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text('Esta semana', style: textos.titleMedium),
                      const SizedBox(height: 12),
                      Text(
                        actual == null ? '0' : Formato.duracionCorta(actual.duracion),
                        style: textos.headlineSmall?.copyWith(color: TemaApp.acento),
                      ),
                      Text('tiempo activo', style: textos.bodySmall),
                      const SizedBox(height: 10),
                      Text(
                        actual == null ? '0' : actual.diasActivos.length.toString() + ' de 7',
                        style: textos.titleMedium,
                      ),
                      Text('días activos', style: textos.bodySmall),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // ---------- Registro de entrenamiento (semana) ----------
          Container(
            padding: const EdgeInsets.all(16),
            decoration: TemaApp.decoracionTarjeta(),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text('Registro de entrenamiento', style: textos.titleMedium),
                if (actual != null)
                  Text(
                    Formato.fechaCorta(actual.inicio) + ' - ' +
                        Formato.fechaCorta(actual.inicio.add(const Duration(days: 6))),
                    style: textos.bodySmall,
                  ),
                const SizedBox(height: 14),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: List<Widget>.generate(7, (int i) {
                    final int dia = i + 1;
                    final bool activo = actual?.diasActivos.contains(dia) ?? false;
                    return Column(
                      children: <Widget>[
                        Text(
                          _dias[i],
                          style: TextStyle(
                            color: dia == hoy ? TemaApp.textoPrincipal : TemaApp.textoSecundario,
                            fontWeight: dia == hoy ? FontWeight.w800 : FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Container(
                          width: activo ? 26 : 8,
                          height: activo ? 26 : 8,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: activo ? TemaApp.acento.withValues(alpha: 0.8) : TemaApp.borde,
                          ),
                        ),
                      ],
                    );
                  }),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// =====================================================================
// MAS
// =====================================================================

class _VistaMas extends StatelessWidget {
  const _VistaMas({
    required this.totales,
    required this.alIrAGrupos,
    required this.alAbrirConfiguracion,
  });

  final EstadisticasAcumuladas totales;
  final VoidCallback alIrAGrupos;
  final VoidCallback alAbrirConfiguracion;

  void _verEstadisticas(BuildContext context) {
    mostrarDialogoPermiso(
      context,
      icono: Icons.bar_chart,
      titulo: 'Estadísticas',
      mensaje: 'Totales de todos tus entrenamientos guardados.',
      detalles: <String>[
        'Entrenamientos: ' + totales.totalEntrenamientos.toString(),
        'Distancia: ' + Formato.distancia(totales.distanciaMetros),
        'Pasos: ' + Formato.pasos(totales.pasos),
        'Tiempo activo: ' + Formato.duracionCorta(totales.duracion),
        'Calorías: ' + Formato.calorias(totales.calorias),
      ],
      textoAceptar: 'Cerrar',
      textoCancelar: 'Volver',
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(8, 8, 8, 120),
      children: <Widget>[
        _Opcion(
          icono: Icons.bar_chart,
          titulo: 'Estadísticas',
          subtitulo: 'Totales de todos tus entrenamientos',
          alTocar: () => _verEstadisticas(context),
        ),
        _Opcion(
          icono: Icons.sensors,
          titulo: 'Sensores',
          subtitulo: 'Acelerómetro, giroscopio, podómetro y orientación',
          alTocar: () => Navigator.pushNamed(context, Rutas.sensores),
        ),
        _Opcion(
          icono: Icons.map_outlined,
          titulo: 'Mapa GPS',
          subtitulo: 'Tu ubicación y tus rutas',
          alTocar: () => Navigator.pushNamed(context, Rutas.mapaGps),
        ),
        _Opcion(
          icono: Icons.emoji_events_outlined,
          titulo: 'Retos y trofeos',
          subtitulo: 'Tu avance del mes y tu vitrina',
          alTocar: alIrAGrupos,
        ),
        _Opcion(
          icono: Icons.settings_outlined,
          titulo: 'Configuración',
          subtitulo: 'Datos físicos, zancada, huella, permisos y sesión',
          alTocar: alAbrirConfiguracion,
        ),
        _Opcion(
          icono: Icons.info_outline,
          titulo: 'Acerca de',
          subtitulo: Constantes.nombreApp + ' v' + Constantes.versionApp + ' · UPFIM 4TIG1',
          alTocar: () => mostrarAviso(
            context,
            Constantes.nombreApp + ': app de fitness con sensores y GPS.',
            tipo: TipoAviso.informacion,
          ),
        ),
      ],
    );
  }
}

class _Opcion extends StatelessWidget {
  const _Opcion({
    required this.icono,
    required this.titulo,
    required this.subtitulo,
    required this.alTocar,
  });

  final IconData icono;
  final String titulo;
  final String subtitulo;
  final VoidCallback alTocar;

  @override
  Widget build(BuildContext context) {
    final TextTheme textos = Theme.of(context).textTheme;
    return ListTile(
      leading: Icon(icono, color: TemaApp.acento),
      title: Text(titulo, style: textos.titleSmall),
      subtitle: Text(subtitulo, style: textos.bodySmall),
      trailing: const Icon(Icons.chevron_right, color: TemaApp.textoSecundario),
      onTap: alTocar,
    );
  }
}
