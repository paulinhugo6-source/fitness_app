// ignore_for_file: prefer_interpolation_to_compose_strings

import 'package:material_ui/material_ui.dart';

import 'package:fitness_app/datos/datos_registro.dart';
import 'package:fitness_app/datos/usuario.dart';
import 'package:fitness_app/utils/tema_app.dart';
import 'package:fitness_app/vistas/plantilla_cuestionario.dart';
import 'package:fitness_app/vistas/registro_actividades.dart';

/// Registro - Paso 5 de 9: peso y estatura.
/// Se usan para estimar calorias (MET x peso x horas) y sugerir la
/// longitud de zancada del podometro (RF-02).
class PantallaDatosFisicos extends StatefulWidget {
  const PantallaDatosFisicos({super.key, required this.datos});

  final DatosRegistro datos;

  @override
  State<PantallaDatosFisicos> createState() => _PantallaDatosFisicosState();
}

class _PantallaDatosFisicosState extends State<PantallaDatosFisicos> {
  late double _peso;
  late double _estatura;

  @override
  void initState() {
    super.initState();
    _peso = widget.datos.pesoKg.clamp(30, 200).toDouble();
    _estatura = widget.datos.estaturaCm.clamp(120, 220).toDouble();
  }

  void _continuar() {
    widget.datos.pesoKg = _peso.roundToDouble();
    widget.datos.estaturaCm = _estatura.roundToDouble();
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => PantallaActividades(datos: widget.datos)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final TextTheme textos = Theme.of(context).textTheme;
    final double zancada = Usuario.zancadaSugerida(_estatura);

    return PlantillaCuestionario(
      paso: 5,
      titulo: 'Cuéntanos sobre ti',
      subtitulo: 'Con tu peso calculamos las calorías y con tu estatura la longitud '
          'de tu zancada para el podómetro. Podrás cambiarlos en Configuración.',
      alContinuar: _continuar,
      contenido: <Widget>[
        _TarjetaValor(
          icono: Icons.monitor_weight_outlined,
          etiqueta: 'Peso',
          valor: _peso.round().toString(),
          unidad: 'kg',
          deslizador: Slider(
            value: _peso,
            min: 30,
            max: 200,
            divisions: 170,
            label: _peso.round().toString() + ' kg',
            onChanged: (double v) => setState(() => _peso = v),
          ),
        ),
        const SizedBox(height: 14),
        _TarjetaValor(
          icono: Icons.height,
          etiqueta: 'Estatura',
          valor: _estatura.round().toString(),
          unidad: 'cm',
          deslizador: Slider(
            value: _estatura,
            min: 120,
            max: 220,
            divisions: 100,
            label: _estatura.round().toString() + ' cm',
            onChanged: (double v) => setState(() => _estatura = v),
          ),
        ),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: TemaApp.decoracionTarjeta(color: TemaApp.acentoSuave, colorBorde: TemaApp.acento),
          child: Row(
            children: <Widget>[
              const Icon(Icons.straighten, color: TemaApp.acento),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Tu zancada sugerida es de ' + zancada.toStringAsFixed(2) +
                      ' m.\nDistancia del podómetro = pasos × ' + zancada.toStringAsFixed(2) + ' m',
                  style: textos.bodyMedium,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Tarjeta con un valor grande y su deslizador.
class _TarjetaValor extends StatelessWidget {
  const _TarjetaValor({
    required this.icono,
    required this.etiqueta,
    required this.valor,
    required this.unidad,
    required this.deslizador,
  });

  final IconData icono;
  final String etiqueta;
  final String valor;
  final String unidad;
  final Widget deslizador;

  @override
  Widget build(BuildContext context) {
    final TextTheme textos = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
      decoration: TemaApp.decoracionTarjeta(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(icono, color: TemaApp.acento),
              const SizedBox(width: 10),
              Text(etiqueta, style: textos.titleMedium),
              const Spacer(),
              Text(valor, style: textos.headlineMedium?.copyWith(color: TemaApp.acento)),
              const SizedBox(width: 4),
              Text(unidad, style: textos.titleSmall),
            ],
          ),
          deslizador,
        ],
      ),
    );
  }
}
