// Pruebas automaticas de la logica de Daily Effort (sin celular ni sensores).
// Ejecutar en la Terminal:  flutter test

import 'package:flutter_test/flutter_test.dart';

import 'package:fitness_app/datos/auth_service.dart';
import 'package:fitness_app/datos/monedas_service.dart';
import 'package:fitness_app/datos/punto_ruta.dart';
import 'package:fitness_app/datos/usuario.dart';
import 'package:fitness_app/utils/formato.dart';

void main() {
  group('Contrasena segura', () {
    test('acepta una contrasena que cumple todas las reglas', () {
      expect(AuthService.esContrasenaSegura('Sporte#2026'), isTrue);
    });

    test('rechaza contrasenas debiles', () {
      expect(AuthService.esContrasenaSegura('12345678'), isFalse);
      expect(AuthService.esContrasenaSegura('sinmayuscula1!'), isFalse);
      expect(AuthService.esContrasenaSegura('Con espacio1!'), isFalse);
    });

    test('rechaza la contrasena que contiene el usuario del correo', () {
      expect(
        AuthService.esContrasenaSegura('Edson#2026x', correo: 'edson@gmail.com'),
        isFalse,
      );
    });

    test('la fuerza va de 0 a 1', () {
      expect(AuthService.fuerzaContrasena('Sporte#2026'), 1.0);
      expect(AuthService.fuerzaContrasena(''), lessThan(1.0));
    });
  });

  group('Correo', () {
    test('valida formato de correo', () {
      expect(AuthService.esCorreoValido('alumno@upfim.edu.mx'), isTrue);
      expect(AuthService.esCorreoValido('alumno.upfim'), isFalse);
    });
  });

  group('Monedas (coins)', () {
    test('100 pasos = 1, 1 km = 10, 1 minuto = 1', () {
      final int monedas = MonedasService.calcular(
        pasos: 1000,
        metros: 2000,
        duracion: const Duration(minutes: 15),
      );
      expect(monedas, 10 + 20 + 15);
    });

    test('sin actividad no hay monedas', () {
      expect(
        MonedasService.calcular(pasos: 0, metros: 0, duracion: Duration.zero),
        0,
      );
    });

    test('el catalogo tiene premios con id unico', () {
      final Set<String> ids = MonedasService.catalogo.map((p) => p.id).toSet();
      expect(ids.length, MonedasService.catalogo.length);
      expect(MonedasService.premioPorId('agua'), isNotNull);
      expect(MonedasService.premioPorId('no-existe'), isNull);
    });
  });

  group('Usuario', () {
    test('calcula la edad cumplida', () {
      expect(Usuario.calcularEdad(DateTime(2006, 1, 1), DateTime(2026, 12, 4)), 20);
      expect(Usuario.calcularEdad(DateTime(2006, 12, 31), DateTime(2026, 12, 4)), 19);
    });

    test('zancada sugerida segun estatura', () {
      expect(Usuario.zancadaSugerida(170), closeTo(0.71, 0.01));
    });
  });

  group('Ruta GPS (persistencia)', () {
    test('la ruta se guarda en JSON y se recupera igual', () {
      final List<PuntoRuta> ruta = <PuntoRuta>[
        PuntoRuta(latitud: 20.4, longitud: -99.3, fecha: DateTime(2026, 12, 4, 8)),
        PuntoRuta(latitud: 20.41, longitud: -99.31, fecha: DateTime(2026, 12, 4, 8, 1)),
      ];
      final List<PuntoRuta> leida = PuntoRuta.listaDesdeJson(PuntoRuta.listaAJson(ruta));
      expect(leida.length, 2);
      expect(leida.first.latitud, 20.4);
      expect(leida.last.longitud, -99.31);
    });

    test('una ruta vacia o nula no rompe la app', () {
      expect(PuntoRuta.listaDesdeJson(null), isEmpty);
      expect(PuntoRuta.listaDesdeJson(''), isEmpty);
    });
  });

  group('Formato', () {
    test('cronometro con horas, minutos y segundos', () {
      expect(Formato.cronometro(const Duration(minutes: 25, seconds: 13)), '00:25:13');
    });
  });
}
