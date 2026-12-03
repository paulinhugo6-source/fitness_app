// ignore_for_file: prefer_interpolation_to_compose_strings

import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:fitness_app/datos/usuario.dart';
import 'package:fitness_app/datos/base_datos_service.dart';
import 'package:fitness_app/datos/nube_service.dart';
import 'package:fitness_app/utils/constantes.dart';

/// Resultado de registrar o iniciar sesion.
class ResultadoAuth {
  const ResultadoAuth({required this.exito, required this.mensaje, this.usuario});

  final bool exito;
  final String mensaje;
  final Usuario? usuario;
}

/// Un requisito de contrasena segura y si se cumple.
class ReglaContrasena {
  const ReglaContrasena(this.descripcion, this.cumple);

  final String descripcion;
  final bool cumple;
}

/// Maneja las cuentas locales: registro, inicio de sesion, sesion recordada
/// y edicion del perfil.
///
/// Es un ChangeNotifier: cuando cambia el usuario (inicia sesion, edita
/// el perfil o cierra sesion) las pantallas que lo escuchan se actualizan.
class AuthService extends ChangeNotifier {
  AuthService({BaseDatosService? baseDatos, NubeService? nube})
      : _baseDatos = baseDatos ?? BaseDatosService.instancia,
        _nube = nube ?? NubeService.instancia;

  final BaseDatosService _baseDatos;

  /// Base de datos en la nube (Firebase) para administrar usuarios.
  final NubeService _nube;

  Usuario? _usuarioActual;

  /// Usuario autenticado en esta ejecucion (null = nadie ha entrado).
  Usuario? get usuarioActual => _usuarioActual;

  bool get haySesion => _usuarioActual != null;

  // =====================================================================
  // REGISTRO
  // =====================================================================

  /// Crea la cuenta con TODAS las respuestas del cuestionario de registro.
  Future<ResultadoAuth> registrar({
    required String nombre,
    required String correo,
    required String contrasena,
    required double pesoKg,
    required double estaturaCm,
    DateTime? fechaNacimiento,
    String? genero,
    String? condicionFisica,
    List<String> actividadesFavoritas = const <String>[],
    List<String> finalidades = const <String>[],
  }) async {
    final String correoLimpio = correo.trim().toLowerCase();
    final String nombreLimpio = nombre.trim();

    // Validaciones (tambien se hacen en el formulario, aqui por seguridad).
    if (nombreLimpio.length < 3) {
      return const ResultadoAuth(exito: false, mensaje: 'Escribe tu nombre completo.');
    }
    if (!esCorreoValido(correoLimpio)) {
      return const ResultadoAuth(exito: false, mensaje: 'El correo no es válido.');
    }
    // Contrasena segura obligatoria (se revisa aqui aunque la pantalla ya lo valide).
    if (!esContrasenaSegura(contrasena, correo: correoLimpio)) {
      return const ResultadoAuth(
        exito: false,
        mensaje: 'La contraseña no es segura. Revisa los requisitos.',
      );
    }
    if (fechaNacimiento != null &&
        Usuario.calcularEdad(fechaNacimiento, DateTime.now()) < Constantes.edadMinima) {
      return const ResultadoAuth(
        exito: false,
        mensaje: 'Debes tener al menos 13 años para registrarte.',
      );
    }

    try {
      final Usuario? existente = await _baseDatos.buscarUsuarioPorCorreo(correoLimpio);
      if (existente != null) {
        return const ResultadoAuth(
          exito: false,
          mensaje: 'Ya existe una cuenta con ese correo.',
        );
      }

      final String sal = _generarSal();
      final Usuario nuevo = Usuario(
        nombre: nombreLimpio,
        correo: correoLimpio,
        hashContrasena: _hash(sal, contrasena),
        sal: sal,
        pesoKg: pesoKg,
        estaturaCm: estaturaCm,
        longitudZancada: Usuario.zancadaSugerida(estaturaCm),
        metaPasos: Constantes.metaPasosDiaria,
        huellaActivada: false,
        fechaRegistro: DateTime.now(),
        fechaNacimiento: fechaNacimiento,
        genero: genero,
        condicionFisica: condicionFisica,
        actividadesFavoritas: actividadesFavoritas,
        finalidades: finalidades,
      );
      // 1) Nube: la cuenta se crea primero en Firebase (si esta configurado).
      final ResultadoNube nube = await _nube.registrar(nuevo, contrasena);
      switch (nube) {
        case ResultadoNube.correoEnUso:
          return const ResultadoAuth(
            exito: false,
            mensaje: 'Ese correo ya tiene una cuenta. Inicia sesión con él.',
          );
        case ResultadoNube.sinConexion:
          return const ResultadoAuth(
            exito: false,
            mensaje: 'Necesitas internet para crear tu cuenta.',
          );
        case ResultadoNube.error:
        case ResultadoNube.credencialesInvalidas:
        case ResultadoNube.cuentaDesactivada:
        case ResultadoNube.cuentaEliminada:
        case ResultadoNube.sinSesionNube:
          return const ResultadoAuth(
            exito: false,
            mensaje: 'No se pudo crear la cuenta en la nube. Intenta de nuevo.',
          );
        case ResultadoNube.exito:
          await _marcarEnNube(correoLimpio);
        case ResultadoNube.noConfigurado:
          break;
      }

      // 2) Telefono: copia local para entrenar sin internet.
      final int id = await _baseDatos.insertarUsuario(nuevo);
      final Usuario guardado = nuevo.copiarCon(id: id);

      await _abrirSesion(guardado);
      return ResultadoAuth(
        exito: true,
        mensaje: 'Cuenta creada. ¡Bienvenido, ' + guardado.primerNombre + '!',
        usuario: guardado,
      );
    } catch (error) {
      debugPrint('Error al registrar: ' + error.toString());
      return const ResultadoAuth(
        exito: false,
        mensaje: 'No se pudo crear la cuenta. Intenta de nuevo.',
      );
    }
  }

  /// true si ya hay una cuenta con ese correo (se revisa en el primer paso
  /// del registro para no llenar todo el cuestionario y fallar al final).
  Future<bool> existeCorreo(String correo) async {
    try {
      final Usuario? usuario =
      await _baseDatos.buscarUsuarioPorCorreo(correo.trim().toLowerCase());
      return usuario != null;
    } catch (error) {
      debugPrint('Error al revisar correo: ' + error.toString());
      return false;
    }
  }

  // =====================================================================
  // INICIO DE SESION
  // =====================================================================

  /// Inicio de sesion con correo y contrasena.
  ///
  /// Con internet manda la NUBE (Firebase): si el administrador desactivo la
  /// cuenta, no se puede entrar. Sin internet se revisa la copia local.
  Future<ResultadoAuth> iniciarSesionConContrasena(String correo, String contrasena) async {
    final String correoLimpio = correo.trim().toLowerCase();
    const ResultadoAuth incorrectos =
        ResultadoAuth(exito: false, mensaje: 'Correo o contraseña incorrectos.');
    try {
      Usuario? usuario = await _baseDatos.buscarUsuarioPorCorreo(correoLimpio);
      final bool localCorrecta = usuario != null &&
          _compararSeguro(_hash(usuario.sal, contrasena), usuario.hashContrasena);

      final ResultadoNube nube = await _nube.iniciarSesion(correoLimpio, contrasena);
      switch (nube) {
        case ResultadoNube.cuentaDesactivada:
          return const ResultadoAuth(
            exito: false,
            mensaje: 'Tu cuenta fue desactivada por el administrador.',
          );
        case ResultadoNube.cuentaEliminada:
          await _eliminarLocal(usuario);
          return _cuentaEliminada;
        case ResultadoNube.exito:
          await _marcarEnNube(correoLimpio);
          if (usuario == null) {
            // La cuenta se creo en otro telefono: se descarga el perfil.
            usuario = await _crearLocalDesdeNube(correoLimpio, contrasena);
          } else if (!localCorrecta) {
            // La contrasena cambio en la nube: se actualiza la copia local.
            usuario = _conContrasena(usuario, contrasena);
            await _baseDatos.actualizarUsuario(usuario);
          }
        case ResultadoNube.credencialesInvalidas:
          if (usuario == null || !localCorrecta) {
            return incorrectos;
          }
          // La contrasena del telefono es correcta, pero Firebase no reconoce
          // la cuenta: el administrador la BORRO. Nunca se vuelve a crear.
          await _eliminarLocal(usuario);
          return _cuentaEliminada;
        case ResultadoNube.sinSesionNube:
        case ResultadoNube.correoEnUso:
        case ResultadoNube.sinConexion:
        case ResultadoNube.noConfigurado:
        case ResultadoNube.error:
          // Sin nube: solo la copia del telefono.
          // Mismo mensaje si no existe o si la contrasena esta mal:
          // asi no se revela que correos estan registrados.
          if (usuario == null || !localCorrecta) {
            return incorrectos;
          }
      }
      if (usuario == null) {
        return incorrectos;
      }
      await _abrirSesion(usuario);
      return ResultadoAuth(
        exito: true,
        mensaje: 'Bienvenido, ' + usuario.primerNombre + '.',
        usuario: usuario,
      );
    } catch (error) {
      debugPrint('Error al iniciar sesion: ' + error.toString());
      return const ResultadoAuth(exito: false, mensaje: 'No se pudo iniciar sesión.');
    }
  }

  /// Crea en el telefono la copia de una cuenta que ya existia en la nube.
  Future<Usuario?> _crearLocalDesdeNube(String correo, String contrasena) async {
    final Map<String, dynamic> perfil =
        await _nube.perfilActual() ?? <String, dynamic>{};
    final double estatura = (perfil['estaturaCm'] as num?)?.toDouble() ??
        Constantes.estaturaPorDefectoCm;
    final Object? nacimiento = perfil['fechaNacimiento'];
    final String sal = _generarSal();
    final Usuario nuevo = Usuario(
      nombre: (perfil['nombre'] as String?) ?? correo.split('@').first,
      correo: correo,
      hashContrasena: _hash(sal, contrasena),
      sal: sal,
      pesoKg: (perfil['pesoKg'] as num?)?.toDouble() ?? Constantes.pesoPorDefectoKg,
      estaturaCm: estatura,
      longitudZancada: (perfil['longitudZancada'] as num?)?.toDouble() ??
          Usuario.zancadaSugerida(estatura),
      metaPasos: (perfil['metaPasos'] as num?)?.toInt() ?? Constantes.metaPasosDiaria,
      // En un telefono nuevo la huella se vuelve a activar en Configuracion.
      huellaActivada: false,
      fechaRegistro: DateTime.now(),
      fechaNacimiento: nacimiento is DateTime ? nacimiento : null,
      genero: perfil['genero'] as String?,
      condicionFisica: perfil['condicionFisica'] as String?,
      actividadesFavoritas: List<String>.from(
        (perfil['actividadesFavoritas'] as List<dynamic>?) ?? <dynamic>[],
      ),
      finalidades: List<String>.from(
        (perfil['finalidades'] as List<dynamic>?) ?? <dynamic>[],
      ),
    );
    final int id = await _baseDatos.insertarUsuario(nuevo);
    return nuevo.copiarCon(id: id);
  }

  /// Copia del usuario con una contrasena nueva (nueva sal y nuevo hash).
  Usuario _conContrasena(Usuario u, String contrasena) {
    final String sal = _generarSal();
    return Usuario(
      id: u.id,
      nombre: u.nombre,
      correo: u.correo,
      hashContrasena: _hash(sal, contrasena),
      sal: sal,
      pesoKg: u.pesoKg,
      estaturaCm: u.estaturaCm,
      longitudZancada: u.longitudZancada,
      metaPasos: u.metaPasos,
      huellaActivada: u.huellaActivada,
      fechaRegistro: u.fechaRegistro,
      fechaNacimiento: u.fechaNacimiento,
      genero: u.genero,
      condicionFisica: u.condicionFisica,
      actividadesFavoritas: u.actividadesFavoritas,
      finalidades: u.finalidades,
    );
  }

  /// Se llama SOLO despues de que Android confirmo la huella (biometria_service).
  Future<ResultadoAuth> iniciarSesionConHuella(Usuario usuario) async {
    if (!usuario.huellaActivada) {
      return const ResultadoAuth(
        exito: false,
        mensaje: 'Esta cuenta no tiene la huella activada.',
      );
    }
    // Si hay internet, se revisa en la nube que la cuenta siga existiendo
    // y que el administrador no la haya desactivado.
    switch (await _nube.revisarCuenta(usuario.correo)) {
      case ResultadoNube.cuentaDesactivada:
        return const ResultadoAuth(
          exito: false,
          mensaje: 'Tu cuenta fue desactivada por el administrador.',
        );
      case ResultadoNube.cuentaEliminada:
        await _eliminarLocal(usuario);
        return _cuentaEliminada;
      case ResultadoNube.sinSesionNube:
        // La cuenta estaba en la nube pero no hay sesion guardada:
        // por seguridad se pide la contrasena una vez.
        if (await _estabaEnNube(usuario.correo)) {
          return const ResultadoAuth(
            exito: false,
            mensaje: 'Por seguridad, entra con tu correo y contraseña.',
          );
        }
      case ResultadoNube.exito:
        await _marcarEnNube(usuario.correo);
      case ResultadoNube.credencialesInvalidas:
      case ResultadoNube.correoEnUso:
      case ResultadoNube.sinConexion:
      case ResultadoNube.noConfigurado:
      case ResultadoNube.error:
        break;
    }
    await _abrirSesion(usuario);
    return ResultadoAuth(
      exito: true,
      mensaje: 'Huella verificada. ¡Bienvenido, ' + usuario.primerNombre + '!',
      usuario: usuario,
    );
  }

  /// Ultimo usuario que entro en este telefono (para "Entrar con huella"
  /// sin escribir el correo). null si no hay ninguno.
  Future<Usuario?> usuarioRecordado() async {
    try {
      final SharedPreferences preferencias = await SharedPreferences.getInstance();
      final int? id = preferencias.getInt(Constantes.prefUsuarioActivo);
      if (id == null) {
        return null;
      }
      return await _baseDatos.buscarUsuarioPorId(id);
    } catch (error) {
      debugPrint('Error al leer la sesion: ' + error.toString());
      return null;
    }
  }

  // =====================================================================
  // PERFIL Y CIERRE DE SESION
  // =====================================================================

  /// Guarda los cambios del perfil (peso, zancada, meta, huella...).
  Future<bool> actualizarPerfil(Usuario usuarioEditado) async {
    try {
      await _baseDatos.actualizarUsuario(usuarioEditado);
      _usuarioActual = usuarioEditado;
      notifyListeners();
      await _nube.actualizarPerfil(usuarioEditado); // copia en la nube
      return true;
    } catch (error) {
      debugPrint('Error al actualizar perfil: ' + error.toString());
      return false;
    }
  }

  /// Cierra la sesion. El usuario queda "recordado" para entrar con huella.
  void cerrarSesion() {
    _usuarioActual = null;
    notifyListeners();
  }

  /// Cierra la sesion y olvida al usuario (para entrar con otra cuenta).
  Future<void> cambiarDeCuenta() async {
    _usuarioActual = null;
    await _nube.cerrarSesion();
    try {
      final SharedPreferences preferencias = await SharedPreferences.getInstance();
      await preferencias.remove(Constantes.prefUsuarioActivo);
    } catch (error) {
      debugPrint('Error al olvidar usuario: ' + error.toString());
    }
    notifyListeners();
  }

  // =====================================================================
  // UTILIDADES
  // =====================================================================

  // =====================================================================
  // CONTRASENA SEGURA
  // =====================================================================

  static const int longitudMinimaContrasena = 8;

  /// Revisa cada requisito de seguridad y devuelve, en orden,
  /// la descripcion de la regla y si se cumple.
  /// La pantalla de registro usa esta lista para mostrar los ✓ en vivo.
  static List<ReglaContrasena> revisarContrasena(String contrasena, {String correo = ''}) {
    final String usuarioCorreo = correo.trim().toLowerCase().split('@').first;
    final bool contieneCorreo = usuarioCorreo.length >= 3 &&
        contrasena.toLowerCase().contains(usuarioCorreo);

    return <ReglaContrasena>[
      ReglaContrasena(
        'Al menos ' + longitudMinimaContrasena.toString() + ' caracteres',
        contrasena.length >= longitudMinimaContrasena,
      ),
      ReglaContrasena('Una letra mayúscula (A-Z)', RegExp(r'[A-ZÁÉÍÓÚÑ]').hasMatch(contrasena)),
      ReglaContrasena('Una letra minúscula (a-z)', RegExp(r'[a-záéíóúñ]').hasMatch(contrasena)),
      ReglaContrasena('Un número (0-9)', RegExp(r'[0-9]').hasMatch(contrasena)),
      ReglaContrasena(
        'Un carácter especial (! @ # % & * ? . - _)',
        RegExp(r'[^A-Za-z0-9ÁÉÍÓÚÑáéíóúñ\s]').hasMatch(contrasena),
      ),
      ReglaContrasena('Sin espacios', contrasena.isNotEmpty && !contrasena.contains(' ')),
      ReglaContrasena('No contiene tu correo', contrasena.isNotEmpty && !contieneCorreo),
    ];
  }

  /// true si cumple TODOS los requisitos.
  static bool esContrasenaSegura(String contrasena, {String correo = ''}) {
    return revisarContrasena(contrasena, correo: correo).every((ReglaContrasena r) => r.cumple);
  }

  /// Nivel de seguridad de 0 a 1 (porcentaje de reglas cumplidas).
  static double fuerzaContrasena(String contrasena, {String correo = ''}) {
    if (contrasena.isEmpty) {
      return 0;
    }
    final List<ReglaContrasena> reglas = revisarContrasena(contrasena, correo: correo);
    final int cumplidas = reglas.where((ReglaContrasena r) => r.cumple).length;
    return cumplidas / reglas.length;
  }

  /// Validacion basica de correo: texto@texto.dominio
  static bool esCorreoValido(String correo) {
    return RegExp(r'^[\w.+-]+@[\w-]+\.[\w.-]+$').hasMatch(correo.trim());
  }

  static const ResultadoAuth _cuentaEliminada = ResultadoAuth(
    exito: false,
    mensaje: 'Esta cuenta fue eliminada por el administrador.',
  );

  /// Correos que ya se guardaron en la nube desde este telefono.
  static const String _prefCorreosEnNube = 'correos_en_nube';

  Future<void> _marcarEnNube(String correo) async {
    try {
      final SharedPreferences preferencias = await SharedPreferences.getInstance();
      final List<String> lista =
          preferencias.getStringList(_prefCorreosEnNube) ?? <String>[];
      if (!lista.contains(correo)) {
        await preferencias.setStringList(_prefCorreosEnNube, <String>[...lista, correo]);
      }
    } catch (_) {}
  }

  Future<bool> _estabaEnNube(String correo) async {
    try {
      final SharedPreferences preferencias = await SharedPreferences.getInstance();
      return (preferencias.getStringList(_prefCorreosEnNube) ?? <String>[])
          .contains(correo.toLowerCase());
    } catch (_) {
      return false;
    }
  }

  /// El administrador borro la cuenta: tambien se borra del telefono
  /// (con sus entrenamientos) y se olvida para el acceso con huella.
  Future<void> _eliminarLocal(Usuario? usuario) async {
    final int? id = usuario?.id;
    try {
      if (id != null) {
        await _baseDatos.eliminarUsuario(id);
      }
      final SharedPreferences preferencias = await SharedPreferences.getInstance();
      if (preferencias.getInt(Constantes.prefUsuarioActivo) == id) {
        await preferencias.remove(Constantes.prefUsuarioActivo);
      }
      final List<String> lista =
          preferencias.getStringList(_prefCorreosEnNube) ?? <String>[];
      lista.remove(usuario?.correo);
      await preferencias.setStringList(_prefCorreosEnNube, lista);
    } catch (error) {
      debugPrint('No se pudo borrar la cuenta local: ' + error.toString());
    }
    _usuarioActual = null;
    notifyListeners();
  }

  Future<void> _abrirSesion(Usuario usuario) async {
    _usuarioActual = usuario;
    final int? id = usuario.id;
    if (id != null) {
      try {
        final SharedPreferences preferencias = await SharedPreferences.getInstance();
        await preferencias.setInt(Constantes.prefUsuarioActivo, id);
      } catch (error) {
        debugPrint('Error al guardar la sesion: ' + error.toString());
      }
    }
    notifyListeners();
  }

  /// SHA-256 de (sal + contrasena) en hexadecimal.
  static String _hash(String sal, String contrasena) {
    final List<int> bytes = utf8.encode(sal + contrasena);
    return sha256.convert(bytes).toString();
  }

  /// 16 bytes aleatorios criptograficamente seguros en Base64.
  static String _generarSal() {
    final Random aleatorio = Random.secure();
    final List<int> bytes = List<int>.generate(16, (_) => aleatorio.nextInt(256));
    return base64UrlEncode(bytes);
  }

  /// Compara dos textos en tiempo constante (evita ataques de tiempo).
  static bool _compararSeguro(String a, String b) {
    if (a.length != b.length) {
      return false;
    }
    int diferencia = 0;
    for (int i = 0; i < a.length; i++) {
      diferencia |= a.codeUnitAt(i) ^ b.codeUnitAt(i);
    }
    return diferencia == 0;
  }
}
