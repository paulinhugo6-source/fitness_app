import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:fitness_app/datos/sesion_entrenamiento_service.dart';
import 'package:fitness_app/utils/permisos.dart';
import 'package:fitness_app/vistas/dashboard.dart';
import 'package:fitness_app/vistas/entrenamiento.dart';
import 'package:fitness_app/vistas/gestor_permisos.dart';
import 'package:fitness_app/vistas/grupos.dart';
import 'package:fitness_app/vistas/mapa_gps.dart';
import 'package:fitness_app/vistas/navegacion_inferior.dart';
import 'package:fitness_app/vistas/perfil.dart';

/// Contenedor principal despues de iniciar sesion: 5 pestanas
/// (Inicio, Mapas, Entrenamiento, Grupos, Tu) y la barra flotante.
///
/// IndexedStack conserva el estado de cada pestana al cambiar entre ellas.
/// La pestana Mapas recibe "visible" para encender el GPS solo cuando se ve.
class PantallaPrincipal extends StatefulWidget {
  const PantallaPrincipal({super.key});

  @override
  State<PantallaPrincipal> createState() => _PantallaPrincipalState();
}

class _PantallaPrincipalState extends State<PantallaPrincipal> {
  static const int _inicio = 0;
  static const int _mapas = 1;
  static const int _entrenamiento = 2;
  static const int _grupos = 3;

  int _indice = _inicio;

  @override
  void initState() {
    super.initState();
    // Al entrar por primera vez: dialogo informativo y luego Android pide los
    // permisos (actividad fisica, ubicacion y notificaciones).
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        GestorPermisos.pedirAlInicio(context);
      }
    });
  }

  void _cambiarPestana(int indice) {
    setState(() => _indice = indice);
  }

  @override
  Widget build(BuildContext context) {
    // Solo se reconstruye cuando cambia si hay entrenamiento en curso.
    final bool entrenando = context.select<SesionEntrenamientoService, bool>(
          (SesionEntrenamientoService s) => s.enCurso,
    );

    return PopScope(
      // "Atras" de Android: primero regresa a Inicio; desde Inicio sale de la app.
      canPop: _indice == _inicio,
      onPopInvokedWithResult: (bool salio, Object? resultado) {
        if (!salio && _indice != _inicio) {
          _cambiarPestana(_inicio);
        }
      },
      child: Scaffold(
        extendBody: true, // El contenido se ve detras de la barra flotante.
        body: SafeArea(
          bottom: false,
          child: IndexedStack(
            index: _indice,
            children: <Widget>[
              PantallaDashboard(alIrAEntrenar: () => _cambiarPestana(_entrenamiento)),
              PantallaMapaGps(comoPestana: true, visible: _indice == _mapas),
              const PantallaEntrenamiento(),
              const PantallaGrupos(),
              PantallaPerfil(
                alIrAEntrenar: () => _cambiarPestana(_entrenamiento),
                alIrAGrupos: () => _cambiarPestana(_grupos),
              ),
            ],
          ),
        ),
        bottomNavigationBar: NavegacionInferior(
          indiceActual: _indice,
          alCambiar: _cambiarPestana,
          entrenamientoActivo: entrenando,
        ),
      ),
    );
  }
}
