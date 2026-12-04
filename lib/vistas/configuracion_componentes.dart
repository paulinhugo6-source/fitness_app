// ignore_for_file: prefer_interpolation_to_compose_strings
// Widgets de Configuracion: filas, secciones, deslizadores, permisos y sensores.
// Es parte de configuracion.dart (comparten imports y clases privadas).

part of 'configuracion.dart';

/// Fila "etiqueta ....... valor" (solo lectura).
class _FilaDato extends StatelessWidget {
  const _FilaDato({required this.etiqueta, required this.valor});

  final String etiqueta;
  final String valor;

  @override
  Widget build(BuildContext context) {
    final TextTheme textos = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Expanded(flex: 2, child: Text(etiqueta, style: textos.bodyMedium)),
          const SizedBox(width: 10),
          Expanded(
            flex: 3,
            child: Text(
              valor,
              textAlign: TextAlign.right,
              style: textos.titleSmall?.copyWith(color: TemaApp.acento),
            ),
          ),
        ],
      ),
    );
  }
}

/// Tarjeta de seccion con titulo e icono.
class _Seccion extends StatelessWidget {
  const _Seccion({required this.titulo, required this.icono, required this.hijos});

  final String titulo;
  final IconData icono;
  final List<Widget> hijos;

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
              Icon(icono, color: TemaApp.acento, size: 22),
              const SizedBox(width: 8),
              Text(titulo, style: textos.titleMedium),
            ],
          ),
          const SizedBox(height: 12),
          ...hijos,
        ],
      ),
    );
  }
}

/// Deslizador con etiqueta y valor. Guarda al soltar (onChangeEnd).
class _Deslizador extends StatelessWidget {
  const _Deslizador({
    required this.etiqueta,
    required this.valorTexto,
    required this.valor,
    required this.minimo,
    required this.maximo,
    required this.divisiones,
    required this.alCambiar,
    required this.alTerminar,
  });

  final String etiqueta;
  final String valorTexto;
  final double valor;
  final double minimo;
  final double maximo;
  final int divisiones;
  final ValueChanged<double> alCambiar;
  final ValueChanged<double> alTerminar;

  @override
  Widget build(BuildContext context) {
    final TextTheme textos = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          children: <Widget>[
            Expanded(child: Text(etiqueta, style: textos.bodyMedium)),
            Text(valorTexto, style: textos.titleSmall?.copyWith(color: TemaApp.acento)),
          ],
        ),
        Slider(
          value: valor.clamp(minimo, maximo).toDouble(),
          min: minimo,
          max: maximo,
          divisions: divisiones,
          label: valorTexto,
          onChanged: alCambiar,
          onChangeEnd: alTerminar,
        ),
      ],
    );
  }
}

/// Estado de un permiso con boton para solicitarlo o abrir ajustes.
class _FilaPermiso extends StatelessWidget {
  const _FilaPermiso({
    required this.permiso,
    required this.resultado,
    required this.alSolicitar,
  });

  final PermisoApp permiso;
  final ResultadoPermiso? resultado;
  final VoidCallback alSolicitar;

  @override
  Widget build(BuildContext context) {
    final TextTheme textos = Theme.of(context).textTheme;
    String texto = 'Revisando...';
    Color color = TemaApp.textoSecundario;
    switch (resultado) {
      case ResultadoPermiso.concedido:
        texto = 'Concedido';
        color = TemaApp.exito;
      case ResultadoPermiso.denegado:
        texto = 'Denegado';
        color = TemaApp.advertencia;
      case ResultadoPermiso.denegadoPermanente:
        texto = 'Denegado permanentemente';
        color = TemaApp.error;
      case ResultadoPermiso.restringido:
        texto = 'Restringido';
        color = TemaApp.error;
      case null:
        break;
    }
    final bool concedido = resultado == ResultadoPermiso.concedido;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: <Widget>[
          Icon(permiso.icono, color: permiso.color, size: 22),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(permiso.titulo, style: textos.bodyMedium),
                Text(texto, style: textos.labelSmall?.copyWith(color: color)),
              ],
            ),
          ),
          if (!concedido && resultado != null)
            TextButton(
              onPressed: () {
                if (resultado == ResultadoPermiso.denegadoPermanente) {
                  openAppSettings();
                } else {
                  alSolicitar();
                }
              },
              child: Text(
                resultado == ResultadoPermiso.denegadoPermanente ? 'Ajustes' : 'Solicitar',
              ),
            )
          else if (concedido)
            const Icon(Icons.check_circle, color: TemaApp.exito, size: 20),
        ],
      ),
    );
  }
}

/// Muestra que sensores tiene el telefono (segun la ultima prueba).
class _SeccionSensores extends StatelessWidget {
  const _SeccionSensores();

  @override
  Widget build(BuildContext context) {
    final bool? pasos = context.select<PodometroService, bool?>((PodometroService s) => s.disponible);
    final bool? acel = context.select<AcelerometroService, bool?>((AcelerometroService s) => s.disponible);
    final bool? giro = context.select<GiroscopioService, bool?>((GiroscopioService s) => s.disponible);
    final TextTheme textos = Theme.of(context).textTheme;

    return _Seccion(
      titulo: 'Sensores del dispositivo',
      icono: Icons.memory,
      hijos: <Widget>[
        _FilaSensor(nombre: 'Podómetro (STEP_COUNTER)', disponible: pasos),
        _FilaSensor(nombre: 'Acelerómetro', disponible: acel),
        _FilaSensor(nombre: 'Giroscopio', disponible: giro),
        const SizedBox(height: 4),
        Text(
          'Abre la pantalla Sensores para detectarlos. Si falta alguno la app sigue funcionando.',
          style: textos.labelSmall,
        ),
        const SizedBox(height: 4),
        Align(
          alignment: Alignment.centerRight,
          child: TextButton.icon(
            onPressed: () => Navigator.pushNamed(context, Rutas.sensores),
            icon: const Icon(Icons.sensors),
            label: const Text('Probar sensores'),
          ),
        ),
      ],
    );
  }
}

class _FilaSensor extends StatelessWidget {
  const _FilaSensor({required this.nombre, required this.disponible});

  final String nombre;
  final bool? disponible;

  @override
  Widget build(BuildContext context) {
    final TextTheme textos = Theme.of(context).textTheme;
    IconData icono = Icons.help_outline;
    Color color = TemaApp.textoSecundario;
    String texto = 'Sin probar';
    if (disponible == true) {
      icono = Icons.check_circle;
      color = TemaApp.exito;
      texto = 'Disponible';
    } else if (disponible == false) {
      icono = Icons.cancel;
      color = TemaApp.error;
      texto = 'No disponible';
    }
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: <Widget>[
          Icon(icono, color: color, size: 20),
          const SizedBox(width: 12),
          Expanded(child: Text(nombre, style: textos.bodyMedium)),
          Text(texto, style: textos.labelMedium?.copyWith(color: color)),
        ],
      ),
    );
  }
}
