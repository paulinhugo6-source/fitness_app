// ignore_for_file: prefer_interpolation_to_compose_strings

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:material_ui/material_ui.dart';

import 'package:fitness_app/datos/usuario.dart';
import 'package:fitness_app/firebase_options.dart';

/// Resultado de una operacion con la nube.
enum ResultadoNube {
  /// Todo salio bien.
  exito,

  /// Correo o contrasena incorrectos.
  credencialesInvalidas,

  /// Ya existe una cuenta con ese correo en Firebase.
  correoEnUso,

  /// El administrador desactivo la cuenta (consola de Firebase).
  cuentaDesactivada,

  /// El administrador BORRO la cuenta (Authentication o Firestore).
  cuentaEliminada,

  /// No hay sesion de Firebase de esta cuenta en el telefono: no se puede
  /// comprobar con la huella, hay que entrar con la contrasena.
  sinSesionNube,

  /// No hay internet: se trabaja solo con los datos del telefono.
  sinConexion,

  /// Firebase aun no esta configurado (falta "flutterfire configure").
  noConfigurado,

  /// Cualquier otro problema.
  error,
}

/// Base de datos en la NUBE (Firebase) para administrar usuarios.
///
/// - Firebase Authentication guarda las cuentas (correo y contrasena cifrada).
/// - Cloud Firestore guarda el perfil en la coleccion "usuarios/{uid}".
///
/// El administrador gestiona a los usuarios desde la consola web de Firebase:
///   * Authentication > Usuarios: ver, deshabilitar o borrar cuentas.
///   * Firestore > usuarios: ver/editar perfiles. Si cambia el campo
///     "activo" a false, la cuenta ya no puede entrar a la app.
///
/// Los entrenamientos siguen en SQLite (funcionan sin internet).
class NubeService {
  NubeService._();

  static final NubeService instancia = NubeService._();

  static const String coleccionUsuarios = 'usuarios';

  bool _configurado = false;

  /// true si Firebase se inicio correctamente.
  bool get configurado => _configurado;

  FirebaseAuth get _auth => FirebaseAuth.instance;
  CollectionReference<Map<String, dynamic>> get _usuarios =>
      FirebaseFirestore.instance.collection(coleccionUsuarios);

  /// Se llama una vez al abrir la app (vistas/app.dart).
  Future<void> inicializar() async {
    try {
      await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
      _configurado = true;
    } catch (error) {
      _configurado = false;
      debugPrint('Firebase sin configurar, se usa modo local: ' + error.toString());
    }
  }

  // =====================================================================
  // CUENTAS
  // =====================================================================

  /// Crea la cuenta en Firebase Authentication y su perfil en Firestore.
  Future<ResultadoNube> registrar(Usuario usuario, String contrasena) async {
    if (!_configurado) {
      return ResultadoNube.noConfigurado;
    }
    try {
      final UserCredential credencial = await _auth.createUserWithEmailAndPassword(
        email: usuario.correo,
        password: contrasena,
      );
      final User? cuenta = credencial.user;
      if (cuenta == null) {
        return ResultadoNube.error;
      }
      await cuenta.updateDisplayName(usuario.nombre);
      await _usuarios.doc(cuenta.uid).set(<String, dynamic>{
        ..._perfil(usuario),
        'activo': true,
        'fechaRegistro': FieldValue.serverTimestamp(),
        'ultimoAcceso': FieldValue.serverTimestamp(),
      });
      return ResultadoNube.exito;
    } on FirebaseAuthException catch (error) {
      return _desdeCodigo(error.code);
    } catch (error) {
      debugPrint('Error al registrar en la nube: ' + error.toString());
      return ResultadoNube.error;
    }
  }

  /// Inicia sesion en Firebase y revisa que el administrador no haya
  /// desactivado la cuenta.
  Future<ResultadoNube> iniciarSesion(String correo, String contrasena) async {
    if (!_configurado) {
      return ResultadoNube.noConfigurado;
    }
    try {
      final UserCredential credencial = await _auth.signInWithEmailAndPassword(
        email: correo,
        password: contrasena,
      );
      final User? cuenta = credencial.user;
      if (cuenta == null) {
        return ResultadoNube.error;
      }
      return await _revisarActivo(cuenta);
    } on FirebaseAuthException catch (error) {
      return _desdeCodigo(error.code);
    } catch (error) {
      debugPrint('Error al iniciar sesion en la nube: ' + error.toString());
      return ResultadoNube.sinConexion;
    }
  }

  /// Para el acceso con huella: si la sesion de Firebase guardada en el
  /// telefono es de este correo, revisa que la cuenta siga activa.
  Future<ResultadoNube> revisarCuenta(String correo) async {
    if (!_configurado) {
      return ResultadoNube.noConfigurado;
    }
    final User? cuenta = _auth.currentUser;
    if (cuenta == null || cuenta.email?.toLowerCase() != correo.toLowerCase()) {
      return ResultadoNube.sinSesionNube;
    }
    try {
      // Falla con "user-disabled" o "user-not-found" si el admin la
      // deshabilito o la borro desde la consola.
      await cuenta.reload();
      return await _revisarActivo(_auth.currentUser ?? cuenta);
    } on FirebaseAuthException catch (error) {
      return _desdeCodigo(error.code);
    } catch (_) {
      return ResultadoNube.sinConexion;
    }
  }

  /// Perfil guardado en la nube (para entrar desde otro telefono).
  Future<Map<String, dynamic>?> perfilActual() async {
    final User? cuenta = _configurado ? _auth.currentUser : null;
    if (cuenta == null) {
      return null;
    }
    try {
      final DocumentSnapshot<Map<String, dynamic>> doc = await _usuarios.doc(cuenta.uid).get();
      final Map<String, dynamic>? datos = doc.data();
      final Object? nacimiento = datos?['fechaNacimiento'];
      if (datos != null && nacimiento is Timestamp) {
        datos['fechaNacimiento'] = nacimiento.toDate(); // Timestamp -> DateTime
      }
      return datos;
    } catch (_) {
      return null;
    }
  }

  /// Sube los cambios del perfil (peso, huella, metas...). No bloquea la app
  /// si no hay internet: Firestore los envia cuando vuelve la conexion.
  Future<void> actualizarPerfil(Usuario usuario) async {
    final User? cuenta = _configurado ? _auth.currentUser : null;
    if (cuenta == null || cuenta.email?.toLowerCase() != usuario.correo) {
      return;
    }
    try {
      await _usuarios.doc(cuenta.uid).set(_perfil(usuario), SetOptions(merge: true));
    } catch (error) {
      debugPrint('No se pudo subir el perfil: ' + error.toString());
    }
  }

  Future<void> cerrarSesion() async {
    if (!_configurado) {
      return;
    }
    try {
      await _auth.signOut();
    } catch (_) {}
  }

  // =====================================================================
  // UTILIDADES
  // =====================================================================

  Future<ResultadoNube> _revisarActivo(User cuenta) async {
    try {
      final DocumentSnapshot<Map<String, dynamic>> doc = await _usuarios.doc(cuenta.uid).get();
      final Map<String, dynamic>? datos = doc.data();
      if (!doc.exists && !doc.metadata.isFromCache) {
        // El perfil fue borrado en Firestore: la cuenta ya no existe.
        await _auth.signOut();
        return ResultadoNube.cuentaEliminada;
      }
      if (datos != null && datos['activo'] == false) {
        await _auth.signOut();
        return ResultadoNube.cuentaDesactivada;
      }
      await _usuarios.doc(cuenta.uid).set(
        <String, dynamic>{'ultimoAcceso': FieldValue.serverTimestamp()},
        SetOptions(merge: true),
      );
      return ResultadoNube.exito;
    } catch (error) {
      // Firestore sin conexion: la cuenta de Authentication ya fue valida.
      debugPrint('No se pudo revisar el perfil: ' + error.toString());
      return ResultadoNube.exito;
    }
  }

  /// Datos del perfil que se guardan en Firestore (nunca la contrasena).
  Map<String, dynamic> _perfil(Usuario u) {
    final DateTime? nacimiento = u.fechaNacimiento;
    return <String, dynamic>{
      'nombre': u.nombre,
      'correo': u.correo,
      'pesoKg': u.pesoKg,
      'estaturaCm': u.estaturaCm,
      'longitudZancada': u.longitudZancada,
      'metaPasos': u.metaPasos,
      'huellaActivada': u.huellaActivada,
      'fechaNacimiento': nacimiento == null ? null : Timestamp.fromDate(nacimiento),
      'genero': u.genero,
      'condicionFisica': u.condicionFisica,
      'actividadesFavoritas': u.actividadesFavoritas,
      'finalidades': u.finalidades,
    };
  }

  static ResultadoNube _desdeCodigo(String codigo) {
    switch (codigo) {
      case 'user-not-found':
      case 'user-token-expired':
      case 'invalid-user-token':
        return ResultadoNube.cuentaEliminada;
      case 'invalid-credential':
      case 'wrong-password':
      case 'invalid-email':
        return ResultadoNube.credencialesInvalidas;
      case 'email-already-in-use':
        return ResultadoNube.correoEnUso;
      case 'user-disabled':
        return ResultadoNube.cuentaDesactivada;
      case 'network-request-failed':
      case 'too-many-requests':
        return ResultadoNube.sinConexion;
      default:
        debugPrint('Firebase devolvio: ' + codigo);
        return ResultadoNube.error;
    }
  }
}
