// ignore_for_file: prefer_interpolation_to_compose_strings

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:fitness_app/datos/acelerometro_service.dart';
import 'package:fitness_app/datos/auth_service.dart';
import 'package:fitness_app/datos/entrenamiento.dart';
import 'package:fitness_app/datos/gps_service.dart';
import 'package:fitness_app/datos/podometro_service.dart';
import 'package:fitness_app/datos/sesion_entrenamiento_service.dart';
import 'package:fitness_app/datos/usuario.dart';
import 'package:fitness_app/utils/constantes.dart';
import 'package:fitness_app/utils/formato.dart';
import 'package:fitness_app/utils/permisos.dart';
import 'package:fitness_app/utils/rutas.dart';
import 'package:fitness_app/utils/tema_app.dart';
import 'package:fitness_app/vistas/dialogo_permiso.dart';
import 'package:fitness_app/vistas/gestor_permisos.dart';
import 'package:fitness_app/vistas/indicador_sensor.dart';
import 'package:fitness_app/vistas/tarjeta_estadistica.dart';
import 'package:fitness_app/vistas/tarjeta_tipo_entrenamiento.dart';

/// Pestana "Entrenar": elegir el tipo de entrenamiento y controlar la sesion
/// (iniciar, pausar, reanudar, finalizar) con metricas en vivo.
class PantallaEntrenamiento extends StatefulWidget {
  const PantallaEntrenamiento({super.key});

  @override
  State<PantallaEntrenamiento> createState() => _PantallaEntrenamientoState();
}

class _PantallaEntrenamientoState extends State<PantallaEntrenamiento> {
  bool _preparando = false;

  // =====================================================================
  // ACCIONES
  // =====================================================================

  Future<void> _iniciar(TipoEntrenamiento tipo) async {
    if (_preparando) {
      return;
    }
    final Usuario? usuario = context.read<AuthService>().usuarioActual;
    if (usuario == null) {
      return;
    }
    setState(() => _preparando = true);

    // 1. Permisos con el dialogo oficial de Android (criterio #6).
    //    Deportes sin GPS (pesas, yoga, eliptica) solo piden Actividad fisica.
    final Map<PermisoApp, ResultadoPermiso> permisos = tipo.usaGps
        ? await GestorPermisos.asegurarParaEntrenar(context)
        : <PermisoApp, ResultadoPermiso>{
      PermisoApp.actividadFisica:
      await GestorPermisos.asegurar(context, PermisoApp.actividadFisica),
    };
    if (!mounted) {
      return;
    }
    final bool pasosOk = permisos[PermisoApp.actividadFisica] == ResultadoPermiso.concedido;
    final bool gpsOk = tipo.usaGps && permisos[PermisoApp.ubicacion] == ResultadoPermiso.concedido;

    if (!pasosOk && !gpsOk && tipo.usaGps) {
      setState(() => _preparando = false);
      mostrarAviso(
        context,
        'Se necesita al menos el permiso de Actividad física o de Ubicación para entrenar.',
        tipo: TipoAviso.error,
      );
      return;
    }

    // 2. Inicia la sesion.
    final SesionEntrenamientoService sesion = context.read<SesionEntrenamientoService>();
    await sesion.iniciar(tipo: tipo, usuario: usuario);
    if (!mounted) {
      return;
    }
    setState(() => _preparando = false);

    if (!pasosOk) {
      mostrarAviso(context, 'Sin permiso de Actividad física: no se contarán pasos.',
          tipo: TipoAviso.advertencia);
    } else if (tipo.usaGps && !gpsOk) {
      mostrarAviso(context, 'Sin permiso de ubicación: no se registrará la ruta.',
          tipo: TipoAviso.advertencia);
    } else {
      mostrarAviso(context, tipo.nombreCorto + ' iniciada. ¡A moverse!', tipo: TipoAviso.exito);
    }
  }

  Future<void> _finalizar() async {
    final SesionEntrenamientoService sesion = context.read<SesionEntrenamientoService>();
    final String? decision = await showDialog<String>(
      context: context,
      builder: (BuildContext contextoDialogo) {
        return AlertDialog(
          title: const Text('¿Finalizar entrenamiento?'),
          content: Text(
            'Duración: ' + Formato.cronometro(sesion.duracion) + '\n'
                'Pasos: ' + Formato.pasos(sesion.pasos) + '\n'
                'Distancia: ' + Formato.distancia(sesion.distancia),
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(contextoDialogo).pop('descartar'),
              child: const Text('Descartar', style: TextStyle(color: TemaApp.error)),
            ),
            TextButton(
              onPressed: () => Navigator.of(contextoDialogo).pop(),
              child: const Text('Continuar', style: TextStyle(color: TemaApp.textoSecundario)),
            ),
            TextButton(
              onPressed: () => Navigator.of(contextoDialogo).pop('guardar'),
              child: const Text('Guardar'),
            ),
          ],
        );
      },
    );
    if (!mounted || decision == null) {
      return;
    }

    if (decision == 'descartar') {
      await sesion.descartar();
      if (mounted) {
        mostrarAviso(context, 'Entrenamiento descartado.', tipo: TipoAviso.informacion);
      }
      return;
    }

    final Entrenamiento? guardado = await sesion.finalizar();
    if (!mounted) {
      return;
    }
    final int? id = guardado?.id;
    if (id == null) {
      mostrarAviso(context, 'No se pudo guardar el entrenamiento.', tipo: TipoAviso.error);
      return;
    }
    mostrarAviso(context, 'Entrenamiento guardado en tu historial.', tipo: TipoAviso.exito);
    Navigator.pushNamed(context, Rutas.detalleEntrenamiento, arguments: id);
  }

  // =====================================================================
  // INTERFAZ
  // =====================================================================

  @override
  Widget build(BuildContext context) {
    final SesionEntrenamientoService sesion = context.watch<SesionEntrenamientoService>();
    final TextTheme textos = Theme.of(context).textTheme;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 120),
      children: <Widget>[
        Text('Entrenamiento', style: textos.displaySmall),
        const SizedBox(height: 16),
        if (sesion.estado == EstadoSesion.guardando)
          const Padding(
            padding: EdgeInsets.all(40),
            child: Center(child: CircularProgressIndicator()),
          )
        else if (sesion.enCurso)
          ..._vistaSesion(sesion, textos)
        else
          ..._vistaSeleccion(textos),
      ],
    );
  }

  /// Deportes que se muestran como tarjeta: los 3 principales y los
  /// favoritos que el usuario eligio en el registro (sin repetir).
  List<TipoEntrenamiento> _deportesVisibles() {
    // select (y no read) porque se llama durante build.
    final List<String> favoritos = context.select<AuthService, List<String>>(
          (AuthService auth) => auth.usuarioActual?.actividadesFavoritas ?? const <String>[],
    );
    final List<TipoEntrenamiento> lista = <TipoEntrenamiento>[];
    // Primero los favoritos principales, luego los demas principales.
    for (final TipoEntrenamiento tipo in TipoEntrenamiento.principales) {
      if (favoritos.contains(tipo.name)) {
        lista.add(tipo);
      }
    }
    for (final TipoEntrenamiento tipo in TipoEntrenamiento.principales) {
      if (!lista.contains(tipo)) {
        lista.add(tipo);
      }
    }
    // Despues los favoritos de "Mas deportes".
    for (final TipoEntrenamiento tipo in TipoEntrenamiento.secundarios) {
      if (favoritos.contains(tipo.name)) {
        lista.add(tipo);
      }
    }
    return lista;
  }

  /// Hoja inferior con todos los deportes (boton "Mas deportes").
  Future<void> _mostrarMasDeportes() async {
    final TipoEntrenamiento? elegido = await showModalBottomSheet<TipoEntrenamiento>(
      context: context,
      backgroundColor: TemaApp.tarjeta,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(TemaApp.radioTarjeta)),
      ),
      builder: (BuildContext contextoHoja) {
        final TextTheme textos = Theme.of(contextoHoja).textTheme;
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: TemaApp.borde,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text('Más deportes', style: textos.headlineSmall),
                const SizedBox(height: 4),
                Text('Elige el deporte que vas a registrar.', style: textos.bodySmall),
                const SizedBox(height: 16),
                GridView.count(
                  crossAxisCount: 2,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: 10,
                  crossAxisSpacing: 10,
                  childAspectRatio: 1.6,
                  children: TipoEntrenamiento.values.map((TipoEntrenamiento tipo) {
                    return MosaicoDeporte(
                      tipo: tipo,
                      alTocar: () => Navigator.of(contextoHoja).pop(tipo),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
        );
      },
    );
    if (elegido != null && mounted) {
      await _iniciar(elegido);
    }
  }

  /// Informacion del deporte: que sensores usa.
  void _mostrarDetalles(TipoEntrenamiento tipo) {
    final List<String> sensores = <String>[
      'Podómetro: pasos y distancia estimada',
      'Acelerómetro: intensidad y ritmo de zancada',
      'Giroscopio: giros detectados',
      if (tipo.usaGps) 'GPS: ruta, distancia y velocidad en el mapa',
      if (!tipo.usaGps) 'Sin GPS: deporte en un solo lugar (ahorra batería)',
    ];
    mostrarDialogoPermiso(
      context,
      icono: tipo.icono,
      titulo: tipo.nombre,
      mensaje: 'Calorías estimadas con MET ' + tipo.met.toStringAsFixed(1) +
          ' × tu peso × horas. Sensores que usa:',
      detalles: sensores,
      textoAceptar: 'Comienzo',
      textoCancelar: 'Cerrar',
    ).then((bool iniciar) {
      if (iniciar && mounted) {
        _iniciar(tipo);
      }
    });
  }

  /// Lista de tarjetas para elegir el tipo de entrenamiento.
  List<Widget> _vistaSeleccion(TextTheme textos) {
    final List<Widget> hijos = <Widget>[];
    for (final TipoEntrenamiento tipo in _deportesVisibles()) {
      hijos.add(TarjetaTipoEntrenamiento(
        tipo: tipo,
        habilitado: !_preparando,
        alIniciar: () => _iniciar(tipo),
        alVerDetalles: () => _mostrarDetalles(tipo),
      ));
      hijos.add(const SizedBox(height: 12));
    }
    hijos.addAll(<Widget>[
      OutlinedButton(
        onPressed: _preparando ? null : _mostrarMasDeportes,
        child: const Text('Más deportes'),
      ),
      const SizedBox(height: 18),
      Material(
        color: TemaApp.tarjeta,
        borderRadius: BorderRadius.circular(TemaApp.radioTarjeta),
        child: InkWell(
          borderRadius: BorderRadius.circular(TemaApp.radioTarjeta),
          onTap: () => Navigator.pushNamed(context, Rutas.sensores),
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Row(
              children: <Widget>[
                const Icon(Icons.sensors, color: TemaApp.acento, size: 30),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text('Prueba tus sensores', style: textos.titleMedium),
                      Text(
                        'Acelerómetro, giroscopio, podómetro y orientación en tiempo real.',
                        style: textos.bodySmall,
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right, color: TemaApp.textoSecundario),
              ],
            ),
          ),
        ),
      ),
    ]);
    return hijos;
  }

  /// Panel de la sesion en curso.
  List<Widget> _vistaSesion(SesionEntrenamientoService sesion, TextTheme textos) {
    final bool pausada = sesion.pausada;
    final Color colorEstado = pausada ? TemaApp.advertencia : TemaApp.acento;

    return <Widget>[
      // ---------- Cronometro ----------
      Container(
        padding: const EdgeInsets.all(20),
        decoration: TemaApp.decoracionTarjeta(color: TemaApp.acentoSuave, colorBorde: colorEstado),
        child: Column(
          children: <Widget>[
            Row(
              children: <Widget>[
                Icon(sesion.tipo.icono, color: colorEstado, size: 30),
                const SizedBox(width: 10),
                Expanded(child: Text(sesion.tipo.nombre, style: textos.titleMedium)),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: colorEstado.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    pausada ? 'EN PAUSA' : 'EN CURSO',
                    style: TextStyle(color: colorEstado, fontWeight: FontWeight.w800, fontSize: 12),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            FittedBox(
              child: Text(
                Formato.cronometro(sesion.duracion),
                style: textos.displayLarge?.copyWith(
                  color: colorEstado,
                  fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
                ),
              ),
            ),
            Text('Tiempo activo (sin pausas)', style: textos.bodySmall),
          ],
        ),
      ),
      const SizedBox(height: 14),

      // ---------- Avisos de sensores / GPS ----------
      if (!sesion.usaGps)
        const Padding(
          padding: EdgeInsets.only(bottom: 14),
          child: _Aviso(
            texto: 'Deporte sin GPS: el mapa y la velocidad están desactivados para ahorrar batería.',
            color: TemaApp.distancia,
          ),
        ),
      if (sesion.usaGps)
        Consumer2<PodometroService, GpsService>(
          builder: (BuildContext context, PodometroService podometro, GpsService gps, Widget? _) {
            final List<Widget> avisos = <Widget>[];
            final String? errorPasos = podometro.mensajeError;
            if (podometro.disponible == false && errorPasos != null) {
              avisos.add(_Aviso(texto: errorPasos, color: TemaApp.advertencia));
            }
            final String? errorGps = gps.mensajeError;
            if (errorGps != null && !pausada) {
              avisos.add(_Aviso(
                texto: errorGps,
                color: TemaApp.advertencia,
                textoAccion: gps.servicioDesactivado ? 'Activar' : null,
                alPresionar: gps.servicioDesactivado ? gps.abrirAjustesUbicacion : null,
              ));
            } else if (!pausada && gps.activo && gps.cantidadPuntos == 0) {
              avisos.add(const _Aviso(
                texto: 'Buscando señal GPS... sal a un lugar abierto para mejor precisión.',
                color: TemaApp.distancia,
              ));
            }
            if (avisos.isEmpty) {
              return const SizedBox.shrink();
            }
            return Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: Column(children: avisos),
            );
          },
        ),

      // ---------- Metricas ----------
      Row(
        children: <Widget>[
          Expanded(
            child: TarjetaEstadistica(
              titulo: 'Pasos',
              icono: Icons.directions_walk,
              valor: Formato.pasos(sesion.pasos),
              color: TemaApp.pasos,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: TarjetaEstadistica(
              titulo: 'Distancia',
              subtitulo: sesion.fuenteDistancia,
              icono: Icons.route,
              valor: Formato.kilometros(sesion.distancia),
              unidad: 'km',
              color: TemaApp.distancia,
            ),
          ),
        ],
      ),
      const SizedBox(height: 12),
      Row(
        children: <Widget>[
          if (sesion.usaGps)
            Expanded(
              child: Consumer<GpsService>(
                builder: (BuildContext context, GpsService gps, Widget? _) {
                  return TarjetaEstadistica(
                    titulo: 'Velocidad',
                    subtitulo: 'Prom. ' + Formato.velocidad(sesion.velocidadPromedio),
                    icono: Icons.speed,
                    valor: Formato.decimal(pausada ? 0 : gps.velocidadActual * 3.6),
                    unidad: 'km/h',
                    color: TemaApp.velocidad,
                  );
                },
              ),
            ),
          if (sesion.usaGps) const SizedBox(width: 12),
          Expanded(
            child: TarjetaEstadistica(
              titulo: 'Calorías',
              subtitulo: 'Ritmo ' + Formato.ritmo(sesion.duracion, sesion.distancia),
              icono: Icons.local_fire_department,
              valor: sesion.calorias.round().toString(),
              unidad: 'kcal',
              color: TemaApp.calorias,
            ),
          ),
        ],
      ),
      const SizedBox(height: 12),

      // ---------- Intensidad (acelerometro, se actualiza 10 veces/s) ----------
      Consumer<AcelerometroService>(
        builder: (BuildContext context, AcelerometroService acelerometro, Widget? _) {
          if (acelerometro.disponible == false) {
            return TarjetaSensorNoDisponible(
              titulo: 'Intensidad',
              icono: Icons.vibration,
              mensaje: acelerometro.mensajeError ?? Constantes.textoSensorNoDisponible,
            );
          }
          return RepaintBoundary(
            child: Container(
              padding: const EdgeInsets.all(18),
              decoration: TemaApp.decoracionTarjeta(),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text('Intensidad del movimiento', style: textos.titleMedium),
                  const SizedBox(height: 12),
                  MedidorIntensidad(
                    intensidad: pausada ? 0 : acelerometro.intensidad,
                    nivel: pausada ? NivelActividad.descanso : acelerometro.nivel,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Ritmo de zancada: ' +
                        acelerometro.ritmoZancada.round().toString() +
                        ' zancadas/min   ·   Intensidad máx.: ' +
                        Formato.decimal(sesion.intensidadMaxima, decimales: 2),
                    style: textos.bodySmall,
                  ),
                ],
              ),
            ),
          );
        },
      ),
      const SizedBox(height: 14),

      // ---------- Accesos ----------
      Row(
        children: <Widget>[
          if (sesion.usaGps) ...<Widget>[
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => Navigator.pushNamed(context, Rutas.mapaGps),
                icon: const Icon(Icons.map_outlined),
                label: const Text('Mapa'),
              ),
            ),
            const SizedBox(width: 12),
          ],
          Expanded(
            child: OutlinedButton.icon(
              onPressed: () => Navigator.pushNamed(context, Rutas.sensores),
              icon: const Icon(Icons.sensors),
              label: const Text('Sensores'),
            ),
          ),
        ],
      ),
      const SizedBox(height: 14),

      // ---------- Controles ----------
      Row(
        children: <Widget>[
          Expanded(
            child: pausada
                ? ElevatedButton.icon(
              onPressed: sesion.reanudar,
              icon: const Icon(Icons.play_arrow_rounded),
              label: const Text('Reanudar'),
            )
                : ElevatedButton.icon(
              onPressed: sesion.pausar,
              style: ElevatedButton.styleFrom(
                backgroundColor: TemaApp.advertencia,
              ),
              icon: const Icon(Icons.pause_rounded),
              label: const Text('Pausar'),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: ElevatedButton.icon(
              onPressed: _finalizar,
              style: ElevatedButton.styleFrom(
                backgroundColor: TemaApp.error,
                foregroundColor: const Color(0xFFFFFFFF),
              ),
              icon: const Icon(Icons.stop_rounded),
              label: const Text('Finalizar'),
            ),
          ),
        ],
      ),
      if (pausada) ...<Widget>[
        const SizedBox(height: 10),
        Text(
          'En pausa los sensores y el GPS están apagados para ahorrar batería.',
          style: textos.bodySmall,
          textAlign: TextAlign.center,
        ),
      ],
    ];
  }
}

/// Recuadro pequeno de aviso dentro de la sesion.
class _Aviso extends StatelessWidget {
  const _Aviso({
    required this.texto,
    required this.color,
    this.textoAccion,
    this.alPresionar,
  });

  final String texto;
  final Color color;
  final String? textoAccion;
  final VoidCallback? alPresionar;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: 0.5)),
      ),
      child: Row(
        children: <Widget>[
          Icon(Icons.info_outline, color: color, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(texto, style: TextStyle(color: color, fontSize: 13)),
          ),
          if (textoAccion != null && alPresionar != null)
            TextButton(onPressed: alPresionar, child: Text(textoAccion!)),
        ],
      ),
    );
  }
}
