import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:fitness_app/datos/usuario.dart';
import 'package:fitness_app/datos/nube_service.dart';
import 'package:fitness_app/vistas/bienvenida.dart';
import 'package:fitness_app/vistas/detalle_entrenamiento.dart';
import 'package:fitness_app/vistas/login.dart';
import 'package:fitness_app/vistas/mapa_gps.dart';
import 'package:fitness_app/vistas/principal.dart';
import 'package:fitness_app/vistas/registro.dart';
import 'package:fitness_app/vistas/sensores.dart';
import 'package:fitness_app/datos/acelerometro_service.dart';
import 'package:fitness_app/datos/auth_service.dart';
import 'package:fitness_app/datos/biometria_service.dart';
import 'package:fitness_app/datos/giroscopio_service.dart';
import 'package:fitness_app/datos/gps_service.dart';
import 'package:fitness_app/datos/podometro_service.dart';
import 'package:fitness_app/datos/sesion_entrenamiento_service.dart';
import 'package:fitness_app/utils/constantes.dart';
import 'package:fitness_app/utils/rutas.dart';
import 'package:fitness_app/utils/tema_app.dart';

/// Prepara todo lo necesario ANTES de mostrar la primera pantalla
/// (se llama desde main.dart para que main quede corto).
class InicioApp {
  InicioApp._();

  /// 1. Conecta Firebase (si no esta configurado, la app sigue sin nube).
  /// 2. Si el telefono ya tiene una cuenta, abre el Login; si no, la Bienvenida.
  static Future<DailyEffortApp> preparar() async {
    await NubeService.instancia.inicializar();
    final AuthService auth = AuthService();
    final Usuario? recordado = await auth.usuarioRecordado();
    final String rutaInicial = recordado != null ? Rutas.login : Rutas.bienvenida;
    return DailyEffortApp(auth: auth, rutaInicial: rutaInicial);
  }
}

/// Raiz visual de la app: servicios (Provider), tema y rutas.
class DailyEffortApp extends StatelessWidget {
  const DailyEffortApp({super.key, required this.auth, required this.rutaInicial});

  final AuthService auth;
  final String rutaInicial;

  @override
  Widget build(BuildContext context) {
    // Inyeccion de dependencias: una sola instancia de cada servicio para
    // toda la app. ChangeNotifierProvider llama a dispose() de cada servicio
    // al cerrarse la app (libera sensores y GPS).
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<AuthService>.value(value: auth),
        Provider<BiometriaService>(create: (_) => BiometriaService()),
        ChangeNotifierProvider<PodometroService>(create: (_) => PodometroService()),
        ChangeNotifierProvider<AcelerometroService>(create: (_) => AcelerometroService()),
        ChangeNotifierProvider<GiroscopioService>(create: (_) => GiroscopioService()),
        ChangeNotifierProvider<GpsService>(create: (_) => GpsService()),
        ChangeNotifierProvider<SesionEntrenamientoService>(
          create: (BuildContext contexto) => SesionEntrenamientoService(
            podometro: contexto.read<PodometroService>(),
            acelerometro: contexto.read<AcelerometroService>(),
            giroscopio: contexto.read<GiroscopioService>(),
            gps: contexto.read<GpsService>(),
          ),
        ),
      ],
      child: MaterialApp(
        title: Constantes.nombreApp,
        debugShowCheckedModeBanner: false,
        theme: TemaApp.temaClaro,
        themeMode: ThemeMode.light,
        initialRoute: rutaInicial,
        routes: <String, WidgetBuilder>{
          Rutas.bienvenida: (BuildContext context) => const PantallaBienvenida(),
          Rutas.login: (BuildContext context) => const PantallaLogin(),
          Rutas.registro: (BuildContext context) => const PantallaRegistro(),
          Rutas.principal: (BuildContext context) => const PantallaPrincipal(),
          Rutas.sensores: (BuildContext context) => const PantallaSensores(),
          Rutas.mapaGps: (BuildContext context) => const PantallaMapaGps(),
          Rutas.detalleEntrenamiento: (BuildContext context) {
            // El id del entrenamiento llega como argumento de la ruta.
            final Object? argumento = ModalRoute.of(context)?.settings.arguments;
            return PantallaDetalleEntrenamiento(
              entrenamientoId: argumento is int ? argumento : -1,
            );
          },
        },
        builder: (BuildContext context, Widget? child) {
          // Iconos claros en la barra de estado (fondo oscuro) y puente de
          // compatibilidad para paquetes que aun usan flutter/material.dart
          // (fl_chart y flutter_map).
          return AnnotatedRegion<SystemUiOverlayStyle>(
            value: SystemUiOverlayStyle.light.copyWith(
              statusBarColor: const Color(0x00000000),
              systemNavigationBarColor: TemaApp.fondo,
            ),
            // ignore: deprecated_member_use
            child: MaterialUiCompatibilityBridge(
              child: child ?? const SizedBox.shrink(),
            ),
          );
        },
      ),
    );
  }
}
