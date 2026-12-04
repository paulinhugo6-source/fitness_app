// ignore_for_file: prefer_interpolation_to_compose_strings

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:fitness_app/datos/auth_service.dart';
import 'package:fitness_app/datos/monedas_service.dart';
import 'package:fitness_app/datos/premio.dart';
import 'package:fitness_app/utils/formato.dart';
import 'package:fitness_app/utils/tema_app.dart';

/// Tienda como pantalla completa (se abre desde la moneda de Inicio).
class PantallaTienda extends StatelessWidget {
  const PantallaTienda({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Tienda de coins')),
      body: const VistaTienda(),
    );
  }
}

/// "Tu actividad se convierte en monedas": saldo, catalogo y mis canjes.
/// Se usa como pestana dentro de Grupos y dentro de PantallaTienda.
class VistaTienda extends StatefulWidget {
  const VistaTienda({super.key});

  @override
  State<VistaTienda> createState() => _VistaTiendaState();
}

class _VistaTiendaState extends State<VistaTienda> {
  final MonedasService _monedas = MonedasService();
  SaldoMonedas _saldo = SaldoMonedas.vacio;
  List<Canje> _canjes = <Canje>[];
  bool _cargando = true;
  bool _canjeando = false;

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  int? get _usuarioId => context.read<AuthService>().usuarioActual?.id;

  Future<void> _cargar() async {
    final int? id = _usuarioId;
    if (id == null) {
      return;
    }
    try {
      final SaldoMonedas saldo = await _monedas.saldo(id);
      final List<Canje> canjes = await _monedas.canjes(id);
      if (!mounted) {
        return;
      }
      setState(() {
        _saldo = saldo;
        _canjes = canjes;
        _cargando = false;
      });
    } catch (error) {
      debugPrint('Error al cargar la tienda: ' + error.toString());
      if (mounted) {
        setState(() => _cargando = false);
      }
    }
  }

  Future<void> _canjear(Premio premio) async {
    final int? id = _usuarioId;
    if (id == null || _canjeando) {
      return;
    }

    // 0) Validacion: si no alcanza, solo se avisa cuanto falta.
    if (_saldo.disponibles < premio.costo) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Te faltan ' + Formato.pasos(premio.costo - _saldo.disponibles) +
                ' coins. ¡Sigue entrenando!',
          ),
        ),
      );
      return;
    }

    // 1) Confirmacion
    final bool? confirmar = await showDialog<bool>(
      context: context,
      builder: (BuildContext contexto) => AlertDialog(
        icon: _IconoPremio(premio: premio, tamano: 64),
        title: Text(premio.nombre, textAlign: TextAlign.center),
        content: Text(
          '¿Canjear por ' + Formato.pasos(premio.costo) + ' coins?\n'
              'Te quedarán ' + Formato.pasos(_saldo.disponibles - premio.costo) + ' coins.',
          textAlign: TextAlign.center,
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(contexto).pop(false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.of(contexto).pop(true),
            child: const Text('Canjear'),
          ),
        ],
      ),
    );
    if (confirmar != true || !mounted) {
      return;
    }

    // 2) Canje en SQLite
    setState(() => _canjeando = true);
    try {
      final Canje canje = await _monedas.canjear(id, premio);
      await _cargar();
      if (!mounted) {
        return;
      }
      await showDialog<void>(
        context: context,
        builder: (BuildContext contexto) => AlertDialog(
          icon: const Icon(Icons.celebration, color: TemaApp.acentoClaro, size: 48),
          title: const Text('¡Canje exitoso!', textAlign: TextAlign.center),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Text(premio.nombre, textAlign: TextAlign.center),
              const SizedBox(height: 16),
              _CodigoCanje(codigo: canje.codigo),
              const SizedBox(height: 8),
              const Text(
                'Lo encuentras en "Mis canjes".',
                style: TextStyle(color: TemaApp.textoSecundario, fontSize: 13),
              ),
            ],
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(contexto).pop(),
              child: const Text('Listo'),
            ),
          ],
        ),
      );
    } on SaldoInsuficienteException catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error.toString())));
      }
    } catch (error) {
      debugPrint('Error al canjear: ' + error.toString());
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No se pudo completar el canje. Intenta de nuevo.')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _canjeando = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_cargando) {
      return const Center(child: CircularProgressIndicator());
    }
    final TextTheme textos = Theme.of(context).textTheme;
    final int columnas = MediaQuery.sizeOf(context).width > 600 ? 3 : 2;

    return RefreshIndicator(
      color: TemaApp.acento,
      onRefresh: _cargar,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 120),
        children: <Widget>[
          _BannerSaldo(saldo: _saldo),
          const SizedBox(height: 22),
          Text('Canjea tus coins', style: textos.titleLarge),
          const SizedBox(height: 4),
          Text('Premios de ejemplo para el proyecto.', style: textos.bodySmall),
          const SizedBox(height: 12),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: MonedasService.catalogo.length,
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: columnas,
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 0.70,
            ),
            itemBuilder: (BuildContext context, int i) {
              final Premio premio = MonedasService.catalogo[i];
              return _TarjetaPremio(
                premio: premio,
                disponibles: _saldo.disponibles,
                alTocar: () => _canjear(premio),
              );
            },
          ),
          const SizedBox(height: 24),
          Text('Mis canjes', style: textos.titleLarge),
          const SizedBox(height: 10),
          if (_canjes.isEmpty)
            Container(
              padding: const EdgeInsets.all(18),
              decoration: TemaApp.decoracionTarjeta(),
              child: Text(
                'Aún no canjeas premios. ¡Entrena y junta coins!',
                style: textos.bodyMedium?.copyWith(color: TemaApp.textoSecundario),
              ),
            )
          else
            ..._canjes.map((Canje canje) => _FilaCanje(canje: canje)),
        ],
      ),
    );
  }
}

// =====================================================================
// WIDGETS
// =====================================================================

/// Moneda dorada de Daily Effort (reutilizable en otras pantallas).
class IconoMoneda extends StatelessWidget {
  const IconoMoneda({super.key, this.tamano = 22});

  final double tamano;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: tamano,
      height: tamano,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[Color(0xFFFFE08A), TemaApp.oroMoneda, Color(0xFFE0A100)],
        ),
        border: Border.all(color: const Color(0xFFC98F00), width: tamano * 0.06),
      ),
      alignment: Alignment.center,
      // Montana: simboliza el esfuerzo diario (como el logo).
      child: Icon(Icons.landscape, color: const Color(0xFF7A5300), size: tamano * 0.62),
    );
  }
}

/// Banner azul con el saldo en dorado.
class _BannerSaldo extends StatelessWidget {
  const _BannerSaldo({required this.saldo});

  final SaldoMonedas saldo;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: TemaApp.degradadoPrincipal,
        borderRadius: BorderRadius.circular(TemaApp.radioTarjeta),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: TemaApp.acento.withValues(alpha: 0.35),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const Text(
            'Tus coins disponibles',
            style: TextStyle(color: Color(0xCCFFFFFF), fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 8),
          Row(
            children: <Widget>[
              const IconoMoneda(tamano: 40),
              const SizedBox(width: 12),
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    Formato.pasos(saldo.disponibles),
                    style: const TextStyle(
                      color: TemaApp.oroMoneda,
                      fontSize: 44,
                      fontWeight: FontWeight.w900,
                      height: 1,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Ganadas: ' + Formato.pasos(saldo.ganadas) + '   ·   Canjeadas: ' + Formato.pasos(saldo.gastadas),
            style: const TextStyle(color: Color(0xCCFFFFFF), fontSize: 13),
          ),
          const SizedBox(height: 16),
          const Text(
            'Cómo ganar',
            style: TextStyle(color: TemaApp.destacado, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          const Wrap(
            spacing: 8,
            runSpacing: 8,
            children: <Widget>[
              _Regla(icono: Icons.directions_walk, texto: '100 pasos = 1'),
              _Regla(icono: Icons.route, texto: '1 km = 10'),
              _Regla(icono: Icons.timer_outlined, texto: '1 min = 1'),
            ],
          ),
        ],
      ),
    );
  }
}

class _Regla extends StatelessWidget {
  const _Regla({required this.icono, required this.texto});

  final IconData icono;
  final String texto;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: const Color(0x26FFFFFF),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(icono, color: const Color(0xFFFFFFFF), size: 16),
          const SizedBox(width: 6),
          Text(
            texto,
            style: const TextStyle(color: Color(0xFFFFFFFF), fontSize: 12, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}

/// Cuadro de color con el icono del premio (como una tarjeta de regalo).
class _IconoPremio extends StatelessWidget {
  const _IconoPremio({required this.premio, this.tamano});

  final Premio premio;

  /// null = ocupa todo el ancho disponible.
  final double? tamano;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: tamano,
      height: tamano,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[premio.color.withValues(alpha: 0.75), premio.color],
        ),
      ),
      alignment: Alignment.center,
      child: Icon(premio.icono, color: const Color(0xFFFFFFFF), size: (tamano ?? 80) * 0.45),
    );
  }
}

/// Tarjeta del catalogo con etiqueta "Disponible" (como Sport TI).
class _TarjetaPremio extends StatelessWidget {
  const _TarjetaPremio({
    required this.premio,
    required this.disponibles,
    required this.alTocar,
  });

  final Premio premio;
  final int disponibles;
  final VoidCallback alTocar;

  @override
  Widget build(BuildContext context) {
    final bool alcanza = disponibles >= premio.costo;
    final int faltan = premio.costo - disponibles;

    return Material(
      color: TemaApp.tarjeta,
      borderRadius: BorderRadius.circular(18),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: alTocar,
        child: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: alcanza ? TemaApp.exito : TemaApp.borde, width: 1.4),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              // Etiqueta de estado
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: alcanza ? TemaApp.exito : TemaApp.tarjetaElevada,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  alcanza ? 'Disponible' : 'Faltan ' + Formato.pasos(faltan),
                  style: TextStyle(
                    color: alcanza ? const Color(0xFFFFFFFF) : TemaApp.textoSecundario,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Expanded(child: _IconoPremio(premio: premio)),
              const SizedBox(height: 8),
              Text(
                premio.nombre,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: TemaApp.textoPrincipal,
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                  height: 1.2,
                ),
              ),
              const SizedBox(height: 6),
              Row(
                children: <Widget>[
                  const IconoMoneda(tamano: 18),
                  const SizedBox(width: 6),
                  Text(
                    Formato.pasos(premio.costo) + ' coins',
                    style: const TextStyle(
                      color: TemaApp.textoPrincipal,
                      fontWeight: FontWeight.w800,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CodigoCanje extends StatelessWidget {
  const _CodigoCanje({required this.codigo});

  final String codigo;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: TemaApp.acentoSuave,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: TemaApp.acento),
      ),
      child: Text(
        codigo,
        style: const TextStyle(
          color: TemaApp.acento,
          fontWeight: FontWeight.w900,
          letterSpacing: 2,
          fontSize: 18,
        ),
      ),
    );
  }
}

class _FilaCanje extends StatelessWidget {
  const _FilaCanje({required this.canje});

  final Canje canje;

  @override
  Widget build(BuildContext context) {
    final Premio? premio = MonedasService.premioPorId(canje.premioId);
    final TextTheme textos = Theme.of(context).textTheme;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: TemaApp.decoracionTarjeta(),
      child: Row(
        children: <Widget>[
          if (premio != null)
            _IconoPremio(premio: premio, tamano: 46)
          else
            const Icon(Icons.card_giftcard, color: TemaApp.acento, size: 40),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(premio?.nombre ?? 'Premio', style: textos.titleSmall),
                Text(
                  Formato.fechaCorta(canje.fecha) + ' · ' + Formato.pasos(canje.costo) + ' coins',
                  style: textos.bodySmall,
                ),
              ],
            ),
          ),
          Text(
            canje.codigo,
            style: const TextStyle(
              color: TemaApp.acento,
              fontWeight: FontWeight.w800,
              letterSpacing: 1,
            ),
          ),
        ],
      ),
    );
  }
}
