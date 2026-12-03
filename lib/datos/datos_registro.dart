// ignore_for_file: prefer_interpolation_to_compose_strings

import 'package:fitness_app/utils/constantes.dart';

/// Respuestas que el usuario va dando en las pantallas del registro.
///
/// Cada pantalla del cuestionario recibe este mismo objeto, guarda su
/// respuesta y lo pasa a la siguiente. Al final, la ultima pantalla crea
/// la cuenta con todos los datos juntos (AuthService.registrar).
/// Asi no se guarda nada en la base de datos hasta terminar el registro.
class DatosRegistro {
  DatosRegistro({required this.correo, required this.contrasena});

  /// Numero total de pasos del cuestionario (para la barra de progreso).
  static const int totalPasos = 9; // el paso 9 es registrar la huella

  // Paso 1: Crea una cuenta
  final String correo;
  final String contrasena;

  // Paso 2: ¿Como te llamas?
  String nombre = '';
  String apellido = '';

  // Paso 3: ¿Cuando es tu cumpleanos?
  DateTime? fechaNacimiento;

  // Paso 4: ¿Cual es tu genero?
  String? genero;

  // Paso 5: Datos fisicos (para calorias y zancada)
  double pesoKg = Constantes.pesoPorDefectoKg;
  double estaturaCm = Constantes.estaturaPorDefectoCm;

  // Paso 6: ¿Que tipo de actividades te gustan?
  final Set<String> actividades = <String>{};

  // Paso 7: ¿Cual es tu condicion fisica?
  String? condicionFisica;

  // Paso 8: ¿Con que finalidad?
  final Set<String> finalidades = <String>{};

  /// "Edson Hernandez".
  String get nombreCompleto {
    final String completo = (nombre.trim() + ' ' + apellido.trim()).trim();
    return completo;
  }
}
