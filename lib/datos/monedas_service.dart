// ignore_for_file: prefer_interpolation_to_compose_strings

import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'package:fitness_app/datos/base_datos_service.dart';
import 'package:fitness_app/datos/entrenamiento.dart';
import 'package:fitness_app/datos/premio.dart';
import 'package:fitness_app/utils/tema_app.dart';

/// Saldo de monedas de un usuario.
class SaldoMonedas {
  const SaldoMonedas({required this.ganadas, required this.gastadas});

  /// Monedas obtenidas por todos sus entrenamientos.
  final int ganadas;

  /// Monedas usadas en canjes.
  final int gastadas;

  /// Lo que puede gastar ahora.
  int get disponibles => math.max(0, ganadas - gastadas);

  static const SaldoMonedas vacio = SaldoMonedas(ganadas: 0, gastadas: 0);
}

/// Error cuando el usuario no tiene monedas suficientes.
class SaldoInsuficienteException implements Exception {
  const SaldoInsuficienteException(this.faltan);

  final int faltan;

  @override
  String toString() => 'Te faltan ' + faltan.toString() + ' monedas.';
}

/// Sistema de recompensas: "tu actividad se convierte en monedas".
///
/// Reglas (se calculan con los datos REALES de SQLite):
///   - 1 moneda por cada 100 pasos   (podometro)
///   - 10 monedas por cada kilometro (GPS o pasos)
///   - 1 moneda por cada minuto activo
///
/// Las monedas ganadas NO se guardan: se recalculan con el historial, asi
/// no se pueden "inflar". Solo se guardan los canjes (tabla canjes).
class MonedasService {
  static const int pasosPorMoneda = 100;
  static const int monedasPorKm = 10;
  static const int monedasPorMinuto = 1;

  /// Catalogo de ejemplo (premios simulados para el proyecto escolar).
  static const List<Premio> catalogo = <Premio>[
    Premio(
      id: 'agua',
      nombre: 'Agua o bebida isotónica',
      descripcion: 'Una bebida para hidratarte después de entrenar.',
      costo: 150,
      icono: Icons.local_drink,
      color: TemaApp.distancia,
      categoria: 'Bebidas',
    ),
    Premio(
      id: 'cafe',
      nombre: 'Café chico',
      descripcion: 'Un café para empezar el día con energía.',
      costo: 300,
      icono: Icons.coffee,
      color: Color(0xFF8B5E3C),
      categoria: 'Bebidas',
    ),
    Premio(
      id: 'licuado',
      nombre: 'Licuado de proteína',
      descripcion: 'Recupera energía después de tu actividad.',
      costo: 600,
      icono: Icons.blender,
      color: TemaApp.pasos,
      categoria: 'Bebidas',
    ),
    Premio(
      id: 'descuento10',
      nombre: '10% en tienda deportiva',
      descripcion: 'Cupón de descuento en ropa y calzado deportivo.',
      costo: 800,
      icono: Icons.local_offer,
      color: TemaApp.calorias,
      categoria: 'Descuentos',
    ),
    Premio(
      id: 'botella',
      nombre: 'Botella Daily Effort',
      descripcion: 'Botella reutilizable de 750 ml con el logo de Daily Effort.',
      costo: 1200,
      icono: Icons.water_drop,
      color: TemaApp.acento,
      categoria: 'Equipo',
    ),
    Premio(
      id: 'toalla',
      nombre: 'Toalla deportiva',
      descripcion: 'Toalla de microfibra de secado rápido.',
      costo: 1500,
      icono: Icons.dry,
      color: TemaApp.velocidad,
      categoria: 'Equipo',
    ),
    Premio(
      id: 'playera',
      nombre: 'Playera Daily Effort',
      descripcion: 'Playera deportiva de tela transpirable.',
      costo: 2500,
      icono: Icons.checkroom,
      color: TemaApp.rojoProfundo,
      categoria: 'Equipo',
    ),
    Premio(
      id: 'audifonos',
      nombre: 'Audífonos deportivos',
      descripcion: 'Audífonos inalámbricos resistentes al sudor.',
      costo: 6000,
      icono: Icons.headphones,
      color: TemaApp.textoPrincipal,
      categoria: 'Equipo',
    ),
  ];

  /// Busca un premio por id (null si ya no existe en el catalogo).
  static Premio? premioPorId(String id) {
    for (final Premio premio in catalogo) {
      if (premio.id == id) {
        return premio;
      }
    }
    return null;
  }

  /// Formula de monedas a partir de totales.
  static int calcular({required int pasos, required double metros, required Duration duracion}) {
    final int porPasos = pasos ~/ pasosPorMoneda;
    final int porKm = (metros / 1000 * monedasPorKm).floor();
    final int porMinutos = duracion.inMinutes * monedasPorMinuto;
    return porPasos + porKm + porMinutos;
  }

  /// Monedas que dio un solo entrenamiento (para mostrar "+35 coins").
  static int deEntrenamiento(Entrenamiento entrenamiento) {
    return calcular(
      pasos: entrenamiento.pasos,
      metros: entrenamiento.distanciaTotal,
      duracion: entrenamiento.duracion,
    );
  }

  /// Saldo actual: ganadas (historial) - gastadas (canjes).
  Future<SaldoMonedas> saldo(int usuarioId) async {
    final BaseDatosService bd = BaseDatosService.instancia;
    final EstadisticasAcumuladas total = await bd.estadisticas(usuarioId);
    final int gastadas = await bd.totalGastadoEnCanjes(usuarioId);
    final int ganadas = calcular(
      pasos: total.pasos,
      metros: total.distanciaMetros,
      duracion: total.duracion,
    );
    return SaldoMonedas(ganadas: ganadas, gastadas: gastadas);
  }

  /// Canjea un premio. Lanza SaldoInsuficienteException si no alcanza.
  Future<Canje> canjear(int usuarioId, Premio premio) async {
    final SaldoMonedas actual = await saldo(usuarioId);
    if (actual.disponibles < premio.costo) {
      throw SaldoInsuficienteException(premio.costo - actual.disponibles);
    }
    final Canje canje = Canje(
      usuarioId: usuarioId,
      premioId: premio.id,
      costo: premio.costo,
      fecha: DateTime.now(),
      codigo: _generarCodigo(),
    );
    final int id = await BaseDatosService.instancia.insertarCanje(canje);
    return Canje(
      id: id,
      usuarioId: canje.usuarioId,
      premioId: canje.premioId,
      costo: canje.costo,
      fecha: canje.fecha,
      codigo: canje.codigo,
    );
  }

  /// Historial de canjes (mas reciente primero).
  Future<List<Canje>> canjes(int usuarioId) {
    return BaseDatosService.instancia.obtenerCanjes(usuarioId);
  }

  /// Codigo tipo DE-4K7Q2 (sin letras confusas como O/0 o I/1).
  static String _generarCodigo() {
    const String letras = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    final math.Random azar = math.Random.secure();
    final StringBuffer codigo = StringBuffer('DE-');
    for (int i = 0; i < 5; i++) {
      codigo.write(letras[azar.nextInt(letras.length)]);
    }
    return codigo.toString();
  }
}
