// ignore_for_file: prefer_interpolation_to_compose_strings

import 'package:material_ui/material_ui.dart';

import 'package:fitness_app/datos/datos_registro.dart';
import 'package:fitness_app/datos/usuario.dart';
import 'package:fitness_app/utils/constantes.dart';
import 'package:fitness_app/utils/tema_app.dart';
import 'package:fitness_app/vistas/plantilla_cuestionario.dart';
import 'package:fitness_app/vistas/registro_genero.dart';

/// Registro - Paso 3 de 9: "¡Hola, Edson! ¿Cuando es tu cumpleanos?"
///
/// Se usan tres listas (dia, mes, ano) en espanol en lugar del calendario
/// del sistema, para que todo el texto aparezca en espanol.
class PantallaCumpleanos extends StatefulWidget {
  const PantallaCumpleanos({super.key, required this.datos});

  final DatosRegistro datos;

  @override
  State<PantallaCumpleanos> createState() => _PantallaCumpleanosState();
}

class _PantallaCumpleanosState extends State<PantallaCumpleanos> {
  int? _dia;
  int? _mes;
  int? _anio;

  static const List<String> _meses = <String>[
    'Enero', 'Febrero', 'Marzo', 'Abril', 'Mayo', 'Junio',
    'Julio', 'Agosto', 'Septiembre', 'Octubre', 'Noviembre', 'Diciembre',
  ];

  @override
  void initState() {
    super.initState();
    final DateTime? guardada = widget.datos.fechaNacimiento;
    if (guardada != null) {
      _dia = guardada.day;
      _mes = guardada.month;
      _anio = guardada.year;
    }
  }

  /// Dias que tiene el mes elegido (considera anos bisiestos).
  int get _diasDelMes {
    final int mes = _mes ?? 1;
    final int anio = _anio ?? 2000;
    return DateTime(anio, mes + 1, 0).day;
  }

  /// Fecha elegida o null si falta algun dato.
  DateTime? get _fecha {
    final int? dia = _dia;
    final int? mes = _mes;
    final int? anio = _anio;
    if (dia == null || mes == null || anio == null) {
      return null;
    }
    return DateTime(anio, mes, dia);
  }

  /// Mensaje de error o null si la fecha es valida.
  String? get _error {
    final DateTime? fecha = _fecha;
    if (fecha == null) {
      return null;
    }
    final int edad = Usuario.calcularEdad(fecha, DateTime.now());
    if (edad < Constantes.edadMinima) {
      return 'Debes tener al menos ' + Constantes.edadMinima.toString() + ' años para usar Daily Effort.';
    }
    if (edad > 100) {
      return 'Revisa el año de nacimiento.';
    }
    return null;
  }

  void _continuar() {
    widget.datos.fechaNacimiento = _fecha;
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => PantallaGenero(datos: widget.datos)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final TextTheme textos = Theme.of(context).textTheme;
    final int anioActual = DateTime.now().year;
    final String? error = _error;
    final DateTime? fecha = _fecha;

    return PlantillaCuestionario(
      paso: 3,
      titulo: '¡Hola, ' + widget.datos.nombre + '! ¿Cuándo es tu cumpleaños?',
      subtitulo: 'Usaremos esta información para analizar tu rendimiento y estimar '
          'mejor tus calorías. Tu fecha de nacimiento no aparecerá en tu perfil.',
      habilitado: fecha != null && error == null,
      alContinuar: _continuar,
      contenido: <Widget>[
        Text('Fecha de nacimiento', style: textos.labelMedium),
        const SizedBox(height: 8),
        Row(
          children: <Widget>[
            // Dia
            Expanded(
              flex: 3,
              child: _Lista<int>(
                // La clave cambia si cambia el numero de dias del mes:
                // asi la lista se reconstruye y nunca muestra un dia invalido (31 de abril).
                key: ValueKey<String>(
                  'dia-' + _diasDelMes.toString() + '-' + (_dia ?? 0).toString(),
                ),
                etiqueta: 'Día',
                valor: (_dia != null && _dia! <= _diasDelMes) ? _dia : null,
                opciones: List<int>.generate(_diasDelMes, (int i) => i + 1),
                texto: (int d) => d.toString(),
                alCambiar: (int? d) => setState(() => _dia = d),
              ),
            ),
            const SizedBox(width: 8),
            // Mes
            Expanded(
              flex: 4,
              child: _Lista<int>(
                etiqueta: 'Mes',
                valor: _mes,
                opciones: List<int>.generate(12, (int i) => i + 1),
                texto: (int m) => _meses[m - 1],
                alCambiar: (int? m) => setState(() {
                  _mes = m;
                  if (_dia != null && _dia! > _diasDelMes) {
                    _dia = _diasDelMes;
                  }
                }),
              ),
            ),
            const SizedBox(width: 8),
            // Ano
            Expanded(
              flex: 3,
              child: _Lista<int>(
                etiqueta: 'Año',
                valor: _anio,
                opciones: List<int>.generate(100, (int i) => anioActual - i),
                texto: (int a) => a.toString(),
                alCambiar: (int? a) => setState(() {
                  _anio = a;
                  if (_dia != null && _dia! > _diasDelMes) {
                    _dia = _diasDelMes;
                  }
                }),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        if (error != null)
          Row(
            children: <Widget>[
              const Icon(Icons.error_outline, color: TemaApp.error, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(error, style: textos.bodyMedium?.copyWith(color: TemaApp.error)),
              ),
            ],
          )
        else if (fecha != null)
          Text(
            'Tienes ' + Usuario.calcularEdad(fecha, DateTime.now()).toString() + ' años.',
            style: textos.bodyMedium?.copyWith(color: TemaApp.acento),
          ),
      ],
    );
  }
}

/// Lista desplegable con el estilo de los campos de texto.
class _Lista<T> extends StatelessWidget {
  const _Lista({
    super.key,
    required this.etiqueta,
    required this.valor,
    required this.opciones,
    required this.texto,
    required this.alCambiar,
  });

  final String etiqueta;
  final T? valor;
  final List<T> opciones;
  final String Function(T) texto;
  final ValueChanged<T?> alCambiar;

  @override
  Widget build(BuildContext context) {
    return DropdownButtonFormField<T>(
      initialValue: valor,
      isExpanded: true,
      // Numero centrado y flecha pequena: asi "28" o "2006" se ven completos.
      alignment: AlignmentDirectional.center,
      iconSize: 20,
      dropdownColor: TemaApp.tarjetaElevada,
      menuMaxHeight: 320,
      decoration: InputDecoration(
        labelText: etiqueta,
        contentPadding: const EdgeInsets.fromLTRB(12, 16, 4, 16),
      ),
      items: opciones.map((T opcion) {
        return DropdownMenuItem<T>(
          value: opcion,
          alignment: AlignmentDirectional.center,
          child: Text(
            texto(opcion),
            maxLines: 1,
            softWrap: false,
            overflow: TextOverflow.visible,
          ),
        );
      }).toList(),
      onChanged: alCambiar,
    );
  }
}
