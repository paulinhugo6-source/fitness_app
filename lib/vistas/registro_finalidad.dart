// ignore_for_file: prefer_interpolation_to_compose_strings

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:fitness_app/datos/auth_service.dart';
import 'package:fitness_app/datos/datos_registro.dart';
import 'package:fitness_app/datos/usuario.dart';
import 'package:fitness_app/utils/constantes.dart';
import 'package:fitness_app/vistas/dialogo_permiso.dart';
import 'package:fitness_app/vistas/opcion_seleccion.dart';
import 'package:fitness_app/vistas/plantilla_cuestionario.dart';
import 'package:fitness_app/vistas/registro_huella.dart';

/// Registro - Paso 8 de 9: "¿Con que finalidad tienes previsto usar Daily Effort?"
///
/// Al tocar "Crear cuenta":
/// 1. Crea la cuenta con TODAS las respuestas (AuthService.registrar).
/// 2. Abre el paso 9 OBLIGATORIO: registrar la huella (criterio #1).
class PantallaFinalidad extends StatefulWidget {
  const PantallaFinalidad({super.key, required this.datos});

  final DatosRegistro datos;

  @override
  State<PantallaFinalidad> createState() => _PantallaFinalidadState();
}

class _PantallaFinalidadState extends State<PantallaFinalidad> {
  bool _procesando = false;

  void _alternar(String finalidad) {
    setState(() {
      final Set<String> elegidas = widget.datos.finalidades;
      if (elegidas.contains(finalidad)) {
        elegidas.remove(finalidad);
      } else {
        elegidas.add(finalidad);
      }
    });
  }

  Future<void> _crearCuenta() async {
    if (_procesando) {
      return;
    }
    setState(() => _procesando = true);

    final DatosRegistro datos = widget.datos;
    final ResultadoAuth resultado = await context.read<AuthService>().registrar(
      nombre: datos.nombreCompleto,
      correo: datos.correo,
      contrasena: datos.contrasena,
      pesoKg: datos.pesoKg,
      estaturaCm: datos.estaturaCm,
      fechaNacimiento: datos.fechaNacimiento,
      genero: datos.genero,
      condicionFisica: datos.condicionFisica,
      actividadesFavoritas: datos.actividades.toList(),
      finalidades: datos.finalidades.toList(),
    );
    if (!mounted) {
      return;
    }
    final Usuario? usuario = resultado.usuario;
    if (!resultado.exito || usuario == null) {
      setState(() => _procesando = false);
      mostrarAviso(context, resultado.mensaje, tipo: TipoAviso.error);
      return;
    }

    mostrarAviso(context, 'Cuenta creada correctamente.', tipo: TipoAviso.exito);

    // Paso 9 (obligatorio): registrar la huella de ESTA persona.
    // Se borra el historial del registro: "atras" ya no regresa al cuestionario.
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute<void>(builder: (_) => PantallaRegistroHuella(usuario: usuario)),
      (Route<dynamic> ruta) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final Set<String> elegidas = widget.datos.finalidades;

    return PlantillaCuestionario(
      paso: 8,
      titulo: '¿Con qué finalidad tienes previsto usar Daily Effort?',
      subtitulo: 'Elige las opciones con las que te identifiques.',
      textoBoton: 'Crear cuenta',
      habilitado: elegidas.isNotEmpty,
      procesando: _procesando,
      alContinuar: _crearCuenta,
      contenido: Constantes.finalidades.map((String finalidad) {
        return OpcionSeleccion(
          titulo: finalidad,
          multiple: true,
          seleccionado: elegidas.contains(finalidad),
          alTocar: () => _alternar(finalidad),
        );
      }).toList(),
    );
  }
}
