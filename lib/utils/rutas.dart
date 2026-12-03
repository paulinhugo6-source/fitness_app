/// Nombres de las rutas de navegacion de la app.
/// Las pantallas navegan con Navigator.pushNamed(context, Rutas.login)
/// y main.dart relaciona cada nombre con su pantalla.
/// Asi ninguna pantalla depende directamente de otra (bajo acoplamiento).
class Rutas {
  Rutas._();

  static const String bienvenida = '/';
  static const String login = '/login';
  static const String registro = '/registro';

  /// Contenedor con la barra inferior (Resumen, Entrenar, Historial, Perfil).
  static const String principal = '/principal';

  static const String sensores = '/sensores';
  static const String mapaGps = '/mapa-gps';

  /// Recibe como argumento el id (int) del entrenamiento.
  static const String detalleEntrenamiento = '/detalle-entrenamiento';
}
