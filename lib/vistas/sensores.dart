// ignore_for_file: prefer_interpolation_to_compose_strings

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:fitness_app/datos/acelerometro_service.dart';
import 'package:fitness_app/datos/auth_service.dart';
import 'package:fitness_app/datos/giroscopio_service.dart';
import 'package:fitness_app/datos/podometro_service.dart';
import 'package:fitness_app/datos/sesion_entrenamiento_service.dart';
import 'package:fitness_app/datos/usuario.dart';
import 'package:fitness_app/utils/constantes.dart';
import 'package:fitness_app/utils/formato.dart';
import 'package:fitness_app/utils/permisos.dart';
import 'package:fitness_app/utils/tema_app.dart';
import 'package:fitness_app/vistas/gestor_permisos.dart';
import 'package:fitness_app/vistas/indicador_sensor.dart';

/// Pantalla de sensores en tiempo real: podometro, acelerometro, giroscopio
/// y orientacion (criterios #2, #3 y #4).
///
/// Gestion de bateria (RNF-01):
/// - Si NO hay entrenamiento en curso, esta pantalla enciende los sensores
///   al abrirse y los APAGA al salir (dispose) o al minimizar la app.
/// - Si hay un entrenamiento en curso, solo muestra los datos: los sensores
///   pertenecen a la sesion y no se apagan al salir.
class PantallaSensores extends StatefulWidget {
  const PantallaSensores({super.key});

  @override
  State<PantallaSensores> createState() => _PantallaSensoresState();
}

class _PantallaSensoresState extends State<PantallaSensores> with WidgetsBindingObserver {
  late final PodometroService _podometro;
  late final AcelerometroService _acelerometro;
  late final GiroscopioService _giroscopio;
  late final SesionEntrenamientoService _sesion;

  /// true si esta pantalla encendio los sensores (y por tanto debe apagarlos).
  bool _controlaSensores = false;

  @override
  void initState() {
    super.initState();
    _podometro = context.read<PodometroService>();
    _acelerometro = context.read<AcelerometroService>();
    _giroscopio = context.read<GiroscopioService>();
    _sesion = context.read<SesionEntrenamientoService>();
    WidgetsBinding.instance.addObserver(this);

    if (!_sesion.enCurso) {
      _controlaSensores = true;
      // Se enciende despues del primer cuadro para no notificar durante la construccion.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _encender(reiniciar: true);
        }
      });
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    if (_controlaSensores && !_sesion.enCurso) {
      _apagar();
    }
    super.dispose();
  }

  /// Equivalente a onPause / onResume de Android.
  @override
  void didChangeAppLifecycleState(AppLifecycleState estado) {
    if (!_controlaSensores || _sesion.enCurso) {
      return;
    }
    if (estado == AppLifecycleState.paused || estado == AppLifecycleState.hidden) {
      _apagar();
    } else if (estado == AppLifecycleState.resumed) {
      // Al volver se revisa de nuevo el permiso (pudo ser revocado en Ajustes).
      _encender(reiniciar: false);
    }
  }

  Future<void> _encender({required bool reiniciar}) async {
    if (reiniciar) {
      _acelerometro.reiniciarProcesamiento();
      _giroscopio.reiniciarProcesamiento();
    }
    _acelerometro.iniciar();
    _giroscopio.iniciar();
    if (reiniciar) {
      await _podometro.iniciar();
    } else {
      await _podometro.reanudar();
    }
  }

  void _apagar() {
    _acelerometro.detener();
    _giroscopio.detener();
    _podometro.pausar();
  }

  Future<void> _pedirPermisoPasos() async {
    final ResultadoPermiso resultado =
    await GestorPermisos.asegurar(context, PermisoApp.actividadFisica);
    if (resultado == ResultadoPermiso.concedido) {
      await _podometro.iniciar();
    }
  }

  @override
  Widget build(BuildContext context) {
    final TextTheme textos = Theme.of(context).textTheme;
    final Usuario? usuario = context.read<AuthService>().usuarioActual;
    final double zancada = usuario?.longitudZancada ?? Constantes.zancadaPorDefecto;
    final bool enSesion = context.select<SesionEntrenamientoService, bool>(
          (SesionEntrenamientoService s) => s.enCurso,
    );

    return Scaffold(
      appBar: AppBar(title: const Text('Sensores')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          children: <Widget>[
            Text(
              enSesion
                  ? 'Mostrando los sensores del entrenamiento en curso.'
                  : 'Los sensores se encienden al abrir esta pantalla y se apagan al salir.',
              style: textos.bodySmall,
            ),
            const SizedBox(height: 14),

            // ================= PODOMETRO =================
            Consumer<PodometroService>(
              builder: (BuildContext context, PodometroService podometro, Widget? _) {
                if (podometro.disponible == false) {
                  final bool faltaPermiso = (podometro.mensajeError ?? '').contains('permiso');
                  return TarjetaSensorNoDisponible(
                    titulo: 'Podómetro',
                    icono: Icons.directions_walk,
                    mensaje: podometro.mensajeError ?? Constantes.textoSensorNoDisponible,
                    textoAccion: faltaPermiso ? 'Conceder permiso' : null,
                    alPresionarAccion: faltaPermiso ? _pedirPermisoPasos : null,
                  );
                }
                return _TarjetaPodometro(
                  pasos: podometro.pasosSesion,
                  estado: podometro.estadoPeatonTexto,
                  distancia: podometro.distanciaMetros(zancada),
                  zancada: zancada,
                  esperando: podometro.disponible == null,
                  enSesion: enSesion,
                );
              },
            ),
            const SizedBox(height: 14),

            // ================= ACELEROMETRO =================
            Consumer<AcelerometroService>(
              builder: (BuildContext context, AcelerometroService acel, Widget? _) {
                return IndicadorSensor(
                  titulo: 'Acelerómetro',
                  icono: Icons.vibration,
                  color: TemaApp.calorias,
                  unidad: 'm/s² (metros por segundo al cuadrado)',
                  x: acel.x,
                  y: acel.y,
                  z: acel.z,
                  maximo: 15,
                  magnitud: acel.magnitud,
                  disponible: acel.disponible != false,
                  mensajeNoDisponible: acel.mensajeError,
                  pie: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      MedidorIntensidad(intensidad: acel.intensidad, nivel: acel.nivel),
                      const SizedBox(height: 10),
                      Text(
                        'Ritmo de zancada: ' + acel.ritmoZancada.round().toString() + ' zancadas/min',
                        style: textos.bodyMedium,
                      ),
                      Text(
                        acel.clasificacionEstable
                            ? 'Clasificación con promedio de 2 s (20 lecturas).'
                            : 'Reuniendo lecturas para clasificar...',
                        style: textos.bodySmall,
                      ),
                    ],
                  ),
                );
              },
            ),
            const SizedBox(height: 14),

            // ================= ORIENTACION (gravedad del acelerometro) =================
            Consumer<AcelerometroService>(
              builder: (BuildContext context, AcelerometroService acel, Widget? _) {
                if (acel.disponible == false) {
                  return const SizedBox.shrink();
                }
                return RepaintBoundary(
                  child: Container(
                    padding: const EdgeInsets.all(18),
                    decoration: TemaApp.decoracionTarjeta(),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text('Orientación e inclinación', style: textos.titleMedium),
                        Text('Unidad: grados (°)', style: textos.bodySmall),
                        const SizedBox(height: 14),
                        IndicadorInclinacion(
                          cabeceoGrados: acel.cabeceoGrados,
                          alabeoGrados: acel.alabeoGrados,
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 14),

            // ================= GIROSCOPIO =================
            Consumer<GiroscopioService>(
              builder: (BuildContext context, GiroscopioService giro, Widget? _) {
                return IndicadorSensor(
                  titulo: 'Giroscopio',
                  icono: Icons.threesixty,
                  color: TemaApp.distancia,
                  unidad: 'rad/s (radianes por segundo)',
                  x: giro.x,
                  y: giro.y,
                  z: giro.z,
                  maximo: Constantes.velocidadAngularMaximaVisual,
                  magnitud: giro.magnitud,
                  disponible: giro.disponible != false,
                  mensajeNoDisponible: giro.mensajeError,
                  pie: _PieGiroscopio(giro: giro),
                );
              },
            ),
            const SizedBox(height: 14),

            // ================= EXPLICACION (RF-04) =================
            const _TarjetaExplicacion(),
          ],
        ),
      ),
    );
  }
}

/// Tarjeta del podometro con los pasos en grande.
class _TarjetaPodometro extends StatelessWidget {
  const _TarjetaPodometro({
    required this.pasos,
    required this.estado,
    required this.distancia,
    required this.zancada,
    required this.esperando,
    required this.enSesion,
  });

  final int pasos;
  final String estado;
  final double distancia;
  final double zancada;
  final bool esperando;
  final bool enSesion;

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
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: TemaApp.pasos.withValues(alpha: 0.15),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.directions_walk, color: TemaApp.pasos),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text('Podómetro', style: textos.titleMedium),
                    Text('Sensor STEP_COUNTER', style: textos.bodySmall),
                  ],
                ),
              ),
              Text(estado, style: textos.labelMedium?.copyWith(color: TemaApp.pasos)),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            Formato.pasos(pasos),
            style: textos.displayMedium?.copyWith(color: TemaApp.pasos),
          ),
          Text(
            enSesion ? 'pasos en este entrenamiento' : 'pasos desde que abriste esta pantalla',
            style: textos.bodySmall,
          ),
          const SizedBox(height: 10),
          Text(
            'Distancia estimada: ' + Formato.distancia(distancia) +
                '  (zancada ' + zancada.toStringAsFixed(2) + ' m)',
            style: textos.bodyMedium,
          ),
          if (esperando) ...<Widget>[
            const SizedBox(height: 8),
            Text(
              'Camina unos pasos: algunos teléfonos envían los pasos cada pocos segundos.',
              style: textos.bodySmall?.copyWith(color: TemaApp.advertencia),
            ),
          ],
        ],
      ),
    );
  }
}

/// Datos extra del giroscopio: giros, grados por segundo y angulo girado.
class _PieGiroscopio extends StatelessWidget {
  const _PieGiroscopio({required this.giro});

  final GiroscopioService giro;

  @override
  Widget build(BuildContext context) {
    final TextTheme textos = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          children: <Widget>[
            Icon(
              giro.girando ? Icons.rotate_right : Icons.pause_circle_outline,
              color: giro.girando ? TemaApp.acento : TemaApp.textoSecundario,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                giro.girando ? 'Girando...' : giro.ultimoGiro,
                style: textos.titleSmall,
              ),
            ),
            Text(
              'Giros: ' + giro.giros.toString(),
              style: textos.titleSmall?.copyWith(color: TemaApp.distancia),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Text(
          'Velocidad: ' + Formato.decimal(giro.magnitudGradosPorSegundo) + ' °/s   ·   Máx.: ' +
              Formato.decimal(giro.magnitudMaxima, decimales: 2) + ' rad/s',
          style: textos.bodyMedium,
        ),
        Text(
          'Ángulo girado (eje Z, integrado): ' + Formato.decimal(giro.anguloZ) + '°',
          style: textos.bodyMedium,
        ),
        const SizedBox(height: 8),
        Align(
          alignment: Alignment.centerRight,
          child: TextButton.icon(
            onPressed: giro.reiniciarProcesamiento,
            icon: const Icon(Icons.restart_alt),
            label: const Text('Reiniciar'),
          ),
        ),
      ],
    );
  }
}

/// Explicacion de unidades: velocidad angular vs orientacion (RF-04).
class _TarjetaExplicacion extends StatelessWidget {
  const _TarjetaExplicacion();

  @override
  Widget build(BuildContext context) {
    final TextTheme textos = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: TemaApp.decoracionTarjeta(colorBorde: TemaApp.borde),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              const Icon(Icons.school_outlined, color: TemaApp.acento),
              const SizedBox(width: 8),
              Text('¿Qué mide cada sensor?', style: textos.titleMedium),
            ],
          ),
          const SizedBox(height: 12),
          Text('Acelerómetro (m/s²)', style: textos.titleSmall),
          Text(
            'Mide la aceleración en X, Y, Z incluyendo la gravedad (9.81 m/s² en reposo). '
                'Restando la gravedad se obtiene la intensidad del movimiento.',
            style: textos.bodySmall,
          ),
          const SizedBox(height: 10),
          Text('Giroscopio: velocidad angular (rad/s)', style: textos.titleSmall),
          Text(
            'Indica QUÉ TAN RÁPIDO gira el teléfono. Si está quieto marca 0, aunque esté '
                'inclinado. 1 rad/s ≈ 57.3 °/s.',
            style: textos.bodySmall,
          ),
          const SizedBox(height: 10),
          Text('Orientación (grados)', style: textos.titleSmall),
          Text(
            'Indica HACIA DÓNDE está inclinado. Se calcula con la dirección de la gravedad '
                '(acelerómetro) o integrando la velocidad angular en el tiempo.',
            style: textos.bodySmall,
          ),
          const SizedBox(height: 10),
          Text(
            'Muestreo: 10 lecturas por segundo para ahorrar batería.',
            style: textos.labelMedium,
          ),
        ],
      ),
    );
  }
}
