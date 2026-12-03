import 'package:material_ui/material_ui.dart';

import 'package:fitness_app/vistas/app.dart';

/// Punto de entrada de Daily Effort.
/// Solo arranca Flutter y abre la app; la configuracion esta en vistas/app.dart.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(await InicioApp.preparar());
}
