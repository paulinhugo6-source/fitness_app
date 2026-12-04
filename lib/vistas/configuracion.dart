// ignore_for_file: prefer_interpolation_to_compose_strings

import 'package:material_ui/material_ui.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:provider/provider.dart';

import 'package:fitness_app/datos/acelerometro_service.dart';
import 'package:fitness_app/datos/auth_service.dart';
import 'package:fitness_app/datos/biometria_service.dart';
import 'package:fitness_app/datos/giroscopio_service.dart';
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

part 'configuracion_componentes.dart';

/// Configuracion: datos del usuario, zancada configurable (RF-02),
/// activar/desactivar huella (RF-01), estado de permisos (criterio #6),
/// sensores del dispositivo (RNF-04) y cerrar sesion.
/// Se abre con el engrane desde Inicio o desde la pestana Tu.
class PantallaConfiguracion extends StatefulWidget {
  const PantallaConfiguracion({super.key});

  @override
  State<PantallaConfiguracion> createState() => _PantallaConfiguracionState();
}

class _PantallaConfiguracionState extends State<PantallaConfiguracion> with WidgetsBindingObserver {
  // Valores mientras se mueven los deslizadores.
  double _peso = Constantes.pesoPorDefectoKg;
  double _estatura = Constantes.estaturaPorDefectoCm;
  double _zancada = Constantes.zancadaPorDefecto;
  double _meta = Constantes.metaPasosDiaria.toDouble();

  EstadoBiometria _estadoBiometria = EstadoBiometria.error;
  Map<PermisoApp, ResultadoPermiso> _permisos = <PermisoApp, ResultadoPermiso>{};
  bool _procesandoHuella = false;

  static const List<PermisoApp> _permisosMostrados = <PermisoApp>[
    PermisoApp.ubicacion,
    PermisoApp.actividadFisica,
    PermisoApp.notificaciones,
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final Usuario? usuario = context.read<AuthService>().usuarioActual;
    if (usuario != null) {
      _cargarValores(usuario);
    }
    _revisarEstados();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// Al volver de Ajustes se revisan de nuevo (detecta permisos revocados).
  @override
  void didChangeAppLifecycleState(AppLifecycleState estado) {
    if (estado == AppLifecycleState.resumed) {
      _revisarEstados();
    }
  }

  void _cargarValores(Usuario usuario) {
    _peso = usuario.pesoKg.clamp(30, 200).toDouble();
    _estatura = usuario.estaturaCm.clamp(120, 220).toDouble();
    _zancada = usuario.longitudZancada
        .clamp(Constantes.zancadaMinima, Constantes.zancadaMaxima)
        .toDouble();
    _meta = usuario.metaPasos.clamp(2000, 20000).toDouble();
  }

  Future<void> _revisarEstados() async {
    if (!mounted) {
      return;
    }
    final BiometriaService biometria = context.read<BiometriaService>();
    final EstadoBiometria estado = await biometria.verificarDisponibilidad();
    final Map<PermisoApp, ResultadoPermiso> permisos = <PermisoApp, ResultadoPermiso>{};
    for (final PermisoApp permiso in _permisosMostrados) {
      permisos[permiso] = await GestorPermisos.estado(permiso);
    }
    if (!mounted) {
      return;
    }
    setState(() {
      _estadoBiometria = estado;
      _permisos = permisos;
    });
  }

  // =====================================================================
  // GUARDAR CAMBIOS
  // =====================================================================

  Future<void> _guardar(Usuario Function(Usuario actual) cambio, String mensaje) async {
    final AuthService auth = context.read<AuthService>();
    final Usuario? actual = auth.usuarioActual;
    if (actual == null) {
      return;
    }
    final bool ok = await auth.actualizarPerfil(cambio(actual));
    if (!mounted) {
      return;
    }
    mostrarAviso(
      context,
      ok ? mensaje : 'No se pudo guardar el cambio.',
      tipo: ok ? TipoAviso.exito : TipoAviso.error,
    );
  }

  Future<void> _cambiarHuella(bool activar) async {
    if (_procesandoHuella) {
      return;
    }
    if (!activar) {
      await _guardar(
            (Usuario u) => u.copiarCon(huellaActivada: false),
        'Acceso con huella desactivado.',
      );
      return;
    }

    setState(() => _procesandoHuella = true);
    final BiometriaService biometria = context.read<BiometriaService>();

    // 1. Compatibilidad.
    final EstadoBiometria estado = await biometria.verificarDisponibilidad();
    if (!mounted) {
      return;
    }
    if (estado != EstadoBiometria.disponible) {
      setState(() => _procesandoHuella = false);
      mostrarAviso(context, BiometriaService.mensajeEstado(estado), tipo: TipoAviso.advertencia);
      // Sin huellas en el telefono: se abre la pantalla de Android para registrarla.
      if (estado == EstadoBiometria.sinHuellasRegistradas) {
        await biometria.abrirRegistroDeHuella();
      }
      return;
    }

    // 2. Permiso (la biometria no tiene dialogo: Android la concede al instalar).
    final ResultadoPermiso acepta = await GestorPermisos.asegurar(context, PermisoApp.biometria);
    if (!mounted) {
      return;
    }
    if (acepta != ResultadoPermiso.concedido) {
      setState(() => _procesandoHuella = false);
      return;
    }

    // 3. Verificacion real con la huella.
    final ResultadoBiometria resultado = await biometria.autenticar(
      motivo: 'Coloca tu dedo para activar el acceso con huella',
    );
    if (!mounted) {
      return;
    }
    setState(() => _procesandoHuella = false);
    if (resultado.exito) {
      await _guardar(
            (Usuario u) => u.copiarCon(huellaActivada: true),
        'Huella activada. Se pedirá al iniciar sesión.',
      );
    } else {
      mostrarAviso(
        context,
        resultado.mensaje,
        tipo: resultado.cancelado ? TipoAviso.informacion : TipoAviso.error,
      );
    }
  }

  Future<void> _cerrarSesion({required bool olvidar}) async {
    final SesionEntrenamientoService sesion = context.read<SesionEntrenamientoService>();
    if (sesion.enCurso) {
      mostrarAviso(
        context,
        'Finaliza o descarta el entrenamiento en curso antes de salir.',
        tipo: TipoAviso.advertencia,
      );
      return;
    }
    final AuthService auth = context.read<AuthService>();
    if (olvidar) {
      await auth.cambiarDeCuenta();
    } else {
      auth.cerrarSesion();
    }
    if (!mounted) {
      return;
    }
    Navigator.of(context).pushNamedAndRemoveUntil(Rutas.login, (Route<dynamic> r) => false);
  }

  // =====================================================================
  // INTERFAZ
  // =====================================================================

  @override
  Widget build(BuildContext context) {
    final Usuario? usuario = context.watch<AuthService>().usuarioActual;
    final TextTheme textos = Theme.of(context).textTheme;

    if (usuario == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    final double zancadaSugerida = Usuario.zancadaSugerida(_estatura);

    return Scaffold(
      appBar: AppBar(title: const Text('Configuración')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 40),
        children: <Widget>[

          // ---------- Encabezado ----------
          Container(
            padding: const EdgeInsets.all(20),
            decoration: TemaApp.decoracionTarjeta(),
            child: Row(
              children: <Widget>[
                CircleAvatar(
                  radius: 34,
                  backgroundColor: TemaApp.acento,
                  child: Text(
                    usuario.iniciales,
                    style: textos.headlineSmall?.copyWith(color: TemaApp.sobreAcento),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(usuario.nombre, style: textos.titleLarge),
                      Text(usuario.correo, style: textos.bodySmall),
                      const SizedBox(height: 4),
                      Text(
                        'Miembro desde el ' + Formato.fechaLarga(usuario.fechaRegistro),
                        style: textos.labelSmall,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),

          // ---------- Respuestas del registro ----------
          _Seccion(
            titulo: 'Tu perfil',
            icono: Icons.badge_outlined,
            hijos: <Widget>[
              _FilaDato(
                etiqueta: 'Edad',
                valor: usuario.edad == null ? 'Sin dato' : usuario.edad.toString() + ' años',
              ),
              _FilaDato(etiqueta: 'Género', valor: usuario.genero ?? 'Sin dato'),
              _FilaDato(etiqueta: 'Condición física', valor: usuario.condicionFisica ?? 'Sin dato'),
              _FilaDato(
                etiqueta: 'Deportes favoritos',
                valor: usuario.actividadesFavoritas.isEmpty
                    ? 'Sin dato'
                    : usuario.actividadesFavoritas
                    .map((String n) => TipoEntrenamiento.desdeTexto(n).nombreCorto)
                    .join(', '),
              ),
              _FilaDato(
                etiqueta: 'Finalidades',
                valor: usuario.finalidades.isEmpty ? 'Sin dato' : usuario.finalidades.join(', '),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // ---------- Datos fisicos ----------
          _Seccion(
            titulo: 'Datos físicos',
            icono: Icons.accessibility_new,
            hijos: <Widget>[
              _Deslizador(
                etiqueta: 'Peso',
                valorTexto: _peso.round().toString() + ' kg',
                valor: _peso,
                minimo: 30,
                maximo: 200,
                divisiones: 170,
                alCambiar: (double v) => setState(() => _peso = v),
                alTerminar: (double v) => _guardar(
                      (Usuario u) => u.copiarCon(pesoKg: v.roundToDouble()),
                  'Peso actualizado.',
                ),
              ),
              _Deslizador(
                etiqueta: 'Estatura',
                valorTexto: _estatura.round().toString() + ' cm',
                valor: _estatura,
                minimo: 120,
                maximo: 220,
                divisiones: 100,
                alCambiar: (double v) => setState(() => _estatura = v),
                alTerminar: (double v) => _guardar(
                      (Usuario u) => u.copiarCon(estaturaCm: v.roundToDouble()),
                  'Estatura actualizada.',
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // ---------- Zancada y meta ----------
          _Seccion(
            titulo: 'Podómetro y metas',
            icono: Icons.straighten,
            hijos: <Widget>[
              _Deslizador(
                etiqueta: 'Longitud de zancada',
                valorTexto: _zancada.toStringAsFixed(2) + ' m',
                valor: _zancada,
                minimo: Constantes.zancadaMinima,
                maximo: Constantes.zancadaMaxima,
                divisiones: 80,
                alCambiar: (double v) => setState(() => _zancada = v),
                alTerminar: (double v) => _guardar(
                      (Usuario u) => u.copiarCon(longitudZancada: double.parse(v.toStringAsFixed(2))),
                  'Zancada actualizada. Distancia = pasos x ' + v.toStringAsFixed(2) + ' m',
                ),
              ),
              Row(
                children: <Widget>[
                  Expanded(
                    child: Text(
                      'Sugerida por tu estatura: ' + zancadaSugerida.toStringAsFixed(2) + ' m',
                      style: textos.bodySmall,
                    ),
                  ),
                  TextButton(
                    onPressed: () {
                      setState(() => _zancada = zancadaSugerida);
                      _guardar(
                            (Usuario u) => u.copiarCon(longitudZancada: zancadaSugerida),
                        'Zancada sugerida aplicada.',
                      );
                    },
                    child: const Text('Usar sugerida'),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              _Deslizador(
                etiqueta: 'Meta diaria de pasos',
                valorTexto: Formato.pasos(_meta.round()),
                valor: _meta,
                minimo: 2000,
                maximo: 20000,
                divisiones: 36,
                alCambiar: (double v) => setState(() => _meta = v),
                alTerminar: (double v) => _guardar(
                      (Usuario u) => u.copiarCon(metaPasos: v.round()),
                  'Meta actualizada.',
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // ---------- Seguridad / huella ----------
          _Seccion(
            titulo: 'Seguridad',
            icono: Icons.fingerprint,
            hijos: <Widget>[
              Row(
                children: <Widget>[
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text('Entrar con huella', style: textos.titleSmall),
                        Text(
                          BiometriaService.mensajeEstado(_estadoBiometria),
                          style: textos.bodySmall?.copyWith(
                            color: _estadoBiometria == EstadoBiometria.disponible
                                ? TemaApp.exito
                                : TemaApp.advertencia,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (_procesandoHuella)
                    const SizedBox(
                      width: 24,
                      height: 24,
                      child: CircularProgressIndicator(strokeWidth: 2.5),
                    )
                  else
                    Switch(
                      value: usuario.huellaActivada,
                      onChanged: _cambiarHuella,
                    ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                'Tu huella no se guarda en la app: Android la verifica y solo informa si fue correcta.',
                style: textos.labelSmall,
              ),
            ],
          ),
          const SizedBox(height: 14),

          // ---------- Permisos ----------
          _Seccion(
            titulo: 'Permisos',
            icono: Icons.verified_user_outlined,
            hijos: <Widget>[
              for (final PermisoApp permiso in _permisosMostrados)
                _FilaPermiso(
                  permiso: permiso,
                  resultado: _permisos[permiso],
                  alSolicitar: () async {
                    await GestorPermisos.asegurar(context, permiso);
                    if (mounted) {
                      await _revisarEstados();
                    }
                  },
                ),
              const SizedBox(height: 4),
              Text(
                'Biometría: permiso USE_BIOMETRIC concedido automáticamente por Android.',
                style: textos.labelSmall,
              ),
            ],
          ),
          const SizedBox(height: 14),

          // ---------- Sensores del dispositivo ----------
          const _SeccionSensores(),
          const SizedBox(height: 22),

          // ---------- Sesion ----------
          OutlinedButton.icon(
            onPressed: () => _cerrarSesion(olvidar: false),
            style: OutlinedButton.styleFrom(
              foregroundColor: TemaApp.error,
              side: const BorderSide(color: TemaApp.error, width: 1.5),
            ),
            icon: const Icon(Icons.logout),
            label: const Text('Cerrar sesión'),
          ),
          TextButton(
            onPressed: () => _cerrarSesion(olvidar: true),
            child: const Text(
              'Cambiar de cuenta',
              style: TextStyle(color: TemaApp.textoSecundario),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            Constantes.nombreApp + ' v' + Constantes.versionApp + ' · UPFIM 4TIG1',
            style: textos.labelSmall,
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
