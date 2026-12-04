// ignore_for_file: prefer_interpolation_to_compose_strings
// Widgets del Inicio (dashboard): tarjetas, tareas, encabezado y metricas.
// Es parte de dashboard.dart (comparten imports y clases privadas).

part of 'dashboard.dart';

/// "Tu serie": semanas seguidas + dias activos de esta semana.
class _TarjetaSerie extends StatelessWidget {
  const _TarjetaSerie({
    required this.semanas,
    required this.diasActivos,
    required this.alRegistrar,
  });

  final int semanas;
  final Set<int> diasActivos;
  final VoidCallback alRegistrar;

  static const List<String> _dias = <String>['L', 'M', 'M', 'J', 'V', 'S', 'D'];

  @override
  Widget build(BuildContext context) {
    final TextTheme textos = Theme.of(context).textTheme;
    final int hoy = DateTime.now().weekday;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: TemaApp.decoracionTarjeta(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Text('Tu serie', style: textos.titleMedium),
              const Spacer(),
              const Icon(Icons.local_fire_department, color: TemaApp.calorias, size: 20),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: <Widget>[
              Column(
                children: <Widget>[
                  Text(
                    semanas.toString(),
                    style: textos.displaySmall?.copyWith(color: TemaApp.acento),
                  ),
                  Text(semanas == 1 ? 'Semana' : 'Semanas', style: textos.labelMedium),
                ],
              ),
              const SizedBox(width: 18),
              Expanded(
                child: Text(
                  semanas == 0
                      ? 'Empieza tu serie registrando una actividad esta semana.'
                      : '¡Sigue así! Entrena esta semana para no perder tu serie.',
                  style: textos.bodyMedium,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: List<Widget>.generate(7, (int i) {
              final int dia = i + 1;
              final bool activo = diasActivos.contains(dia);
              final bool esHoy = dia == hoy;
              return Column(
                children: <Widget>[
                  Text(
                    _dias[i],
                    style: TextStyle(
                      color: esHoy ? TemaApp.textoPrincipal : TemaApp.textoSecundario,
                      fontWeight: esHoy ? FontWeight.w800 : FontWeight.w500,
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Container(
                    width: 30,
                    height: 30,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: activo ? TemaApp.acento : TemaApp.tarjetaElevada,
                      border: esHoy ? Border.all(color: TemaApp.acento, width: 1.5) : null,
                    ),
                    child: activo
                        ? const Icon(Icons.check, size: 18, color: TemaApp.sobreAcento)
                        : null,
                  ),
                ],
              );
            }),
          ),
          if (!diasActivos.contains(hoy)) ...<Widget>[
            const SizedBox(height: 14),
            ElevatedButton(
              onPressed: alRegistrar,
              style: ElevatedButton.styleFrom(minimumSize: const Size.fromHeight(46)),
              child: const Text('Registrar ahora'),
            ),
          ],
        ],
      ),
    );
  }
}

/// Datos de una tarea del checklist.
class _Tarea {
  const _Tarea({
    required this.icono,
    required this.titulo,
    required this.texto,
    required this.hecha,
    required this.alTocar,
  });

  final IconData icono;
  final String titulo;
  final String texto;
  final bool hecha;
  final VoidCallback alTocar;
}

class _FilaTarea extends StatelessWidget {
  const _FilaTarea({required this.tarea});

  final _Tarea tarea;

  @override
  Widget build(BuildContext context) {
    final TextTheme textos = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: <Widget>[
          Icon(
            tarea.hecha ? Icons.check_circle : Icons.radio_button_unchecked,
            color: tarea.hecha ? TemaApp.acento : TemaApp.textoSecundario,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Material(
              color: TemaApp.tarjeta,
              borderRadius: BorderRadius.circular(16),
              child: InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: tarea.hecha ? null : tarea.alTocar,
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    children: <Widget>[
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: TemaApp.acento.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Icon(tarea.icono, color: TemaApp.acento),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              tarea.titulo,
                              style: textos.titleSmall?.copyWith(
                                decoration: tarea.hecha ? TextDecoration.lineThrough : null,
                              ),
                            ),
                            Text(tarea.texto, style: textos.bodySmall),
                          ],
                        ),
                      ),
                      if (!tarea.hecha)
                        const Icon(Icons.chevron_right, color: TemaApp.textoSecundario),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Tarjeta del entrenamiento en curso, con borde rojo.
class _TarjetaSesionEnCurso extends StatelessWidget {
  const _TarjetaSesionEnCurso({required this.sesion, required this.alVer});

  final SesionEntrenamientoService sesion;
  final VoidCallback alVer;

  @override
  Widget build(BuildContext context) {
    final TextTheme textos = Theme.of(context).textTheme;
    final bool pausada = sesion.pausada;
    final Color color = pausada ? TemaApp.advertencia : TemaApp.acento;

    return Material(
      color: TemaApp.acentoSuave,
      borderRadius: BorderRadius.circular(TemaApp.radioTarjeta),
      child: InkWell(
        borderRadius: BorderRadius.circular(TemaApp.radioTarjeta),
        onTap: alVer,
        child: Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(TemaApp.radioTarjeta),
            border: Border.all(color: color, width: 1.2),
          ),
          child: Row(
            children: <Widget>[
              Icon(sesion.tipo.icono, color: color, size: 40),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      pausada ? 'Entrenamiento en pausa' : 'Entrenamiento en curso',
                      style: textos.labelMedium?.copyWith(color: color),
                    ),
                    Text(sesion.tipo.nombreCorto, style: textos.titleLarge),
                    const SizedBox(height: 4),
                    Text(
                      Formato.pasos(sesion.pasos) + ' pasos  ·  ' + Formato.distancia(sesion.distancia),
                      style: textos.bodySmall,
                    ),
                  ],
                ),
              ),
              Text(
                Formato.cronometro(sesion.duracion),
                style: textos.titleLarge?.copyWith(
                  color: color,
                  fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Actividad reciente: toca para ver el detalle.
class _TarjetaActividad extends StatelessWidget {
  const _TarjetaActividad({required this.entrenamiento});

  final Entrenamiento entrenamiento;

  @override
  Widget build(BuildContext context) {
    final TextTheme textos = Theme.of(context).textTheme;
    final Entrenamiento e = entrenamiento;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: TemaApp.tarjeta,
        borderRadius: BorderRadius.circular(TemaApp.radioTarjeta),
        child: InkWell(
          borderRadius: BorderRadius.circular(TemaApp.radioTarjeta),
          onTap: () {
            final int? id = e.id;
            if (id != null) {
              Navigator.pushNamed(context, Rutas.detalleEntrenamiento, arguments: id);
            }
          },
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Icon(e.tipo.icono, color: TemaApp.acento),
                    const SizedBox(width: 10),
                    Expanded(child: Text(e.tipo.nombre, style: textos.titleMedium)),
                    Text(Formato.fechaHora(e.fechaInicio), style: textos.labelSmall),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: <Widget>[
                    Expanded(child: _Mini(etiqueta: 'Distancia', valor: Formato.distancia(e.distanciaTotal))),
                    Expanded(child: _Mini(etiqueta: 'Tiempo', valor: Formato.duracionCorta(e.duracion))),
                    Expanded(child: _Mini(etiqueta: 'Pasos', valor: Formato.pasos(e.pasos))),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Mini extends StatelessWidget {
  const _Mini({required this.etiqueta, required this.valor});

  final String etiqueta;
  final String valor;

  @override
  Widget build(BuildContext context) {
    final TextTheme textos = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(etiqueta, style: textos.labelSmall),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(valor, style: textos.titleSmall),
        ),
      ],
    );
  }
}

/// Encabezado de Inicio: degradado azul, nombre en dorado y saldo de coins.
class _EncabezadoInicio extends StatelessWidget {
  const _EncabezadoInicio({
    required this.saludo,
    required this.fecha,
    required this.monedas,
    required this.alAbrirTienda,
    required this.alNuevo,
    required this.alSensores,
    required this.alConfiguracion,
  });

  final String saludo;
  final String fecha;
  final int monedas;
  final VoidCallback alAbrirTienda;
  final VoidCallback alNuevo;
  final VoidCallback alSensores;
  final VoidCallback alConfiguracion;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 12, 8, 18),
      decoration: BoxDecoration(
        gradient: TemaApp.degradadoPrincipal,
        borderRadius: BorderRadius.circular(24),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: TemaApp.acento.withValues(alpha: 0.30),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          // Fila superior: logo + nombre + botones
          Row(
            children: <Widget>[
              ClipRRect(
                borderRadius: BorderRadius.circular(9),
                child: Image.asset(Constantes.rutaLogo, width: 30, height: 30, fit: BoxFit.cover),
              ),
              const SizedBox(width: 8),
              // El nombre se encoge si no cabe junto a los botones.
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    Constantes.nombreApp.toUpperCase(),
                    style: const TextStyle(
                      color: TemaApp.destacado,
                      fontSize: 18,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 2,
                    ),
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Nuevo entrenamiento',
                color: const Color(0xFFFFFFFF),
                icon: const Icon(Icons.add),
                onPressed: alNuevo,
              ),
              IconButton(
                tooltip: 'Sensores',
                color: const Color(0xFFFFFFFF),
                icon: const Icon(Icons.sensors),
                onPressed: alSensores,
              ),
              IconButton(
                tooltip: 'Configuración',
                color: const Color(0xFFFFFFFF),
                icon: const Icon(Icons.settings_outlined),
                onPressed: alConfiguracion,
              ),
            ],
          ),
          const SizedBox(height: 10),
          Padding(
            padding: const EdgeInsets.only(right: 10),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: <Widget>[
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        saludo,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Color(0xFFFFFFFF),
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(fecha, style: const TextStyle(color: Color(0xCCFFFFFF), fontSize: 13)),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                // Saldo de coins (abre la Tienda)
                Material(
                  color: const Color(0x33FFFFFF),
                  borderRadius: BorderRadius.circular(30),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(30),
                    onTap: alAbrirTienda,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(6, 6, 12, 6),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          const IconoMoneda(tamano: 26),
                          const SizedBox(width: 6),
                          Text(
                            Formato.pasos(monedas),
                            style: const TextStyle(
                              color: TemaApp.oroMoneda,
                              fontSize: 17,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
