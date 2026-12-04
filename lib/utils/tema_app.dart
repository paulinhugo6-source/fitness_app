import 'package:material_ui/material_ui.dart';

/// Paleta de colores, medidas y tema visual de Daily Effort.
/// Diseno: tema OSCURO, negro con ROJO intenso como acento,
/// tarjetas gris carbon y un color distinto para cada metrica.
class TemaApp {
  TemaApp._(); // Evita que se creen instancias: solo se usan sus valores estaticos.

  // ---------------- FONDOS Y SUPERFICIES (oscuro) ----------------
  static const Color fondo = Color(0xFF0B0B0D);
  static const Color tarjeta = Color(0xFF17171B);
  static const Color tarjetaElevada = Color(0xFF232329);
  static const Color borde = Color(0xFF2E2E36);

  // ---------------- ACENTO PRINCIPAL (rojo intenso) ----------------
  /// Botones, iconos activos, barras de progreso.
  static const Color acento = Color(0xFFE50914);

  /// Fondo suave del acento (tarjetas destacadas, elementos seleccionados).
  static const Color acentoSuave = Color(0xFF3A0A0E);

  /// Rojo claro, legible como texto sobre fondo negro.
  static const Color acentoClaro = Color(0xFFFF4D57);

  /// Rojo oscuro (final de los degradados).
  static const Color rojoProfundo = Color(0xFF7A0006);

  /// Texto e iconos encima del acento.
  static const Color sobreAcento = Color(0xFFFFFFFF);

  /// Titulos destacados sobre el degradado rojo.
  static const Color destacado = Color(0xFFFFFFFF);

  /// Oro de las monedas (coins) de la Tienda.
  static const Color oroMoneda = Color(0xFFFFC83D);

  /// Degradado rojo de encabezados y bienvenida.
  static const LinearGradient degradadoPrincipal = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: <Color>[Color(0xFFFF1A25), rojoProfundo],
  );

  // ---------------- COLOR POR METRICA (brillantes sobre negro) ----------------
  static const Color pasos = Color(0xFF22C55E);
  static const Color distancia = Color(0xFF38BDF8);
  static const Color calorias = Color(0xFFFB923C);
  static const Color tiempo = Color(0xFFFACC15);
  static const Color velocidad = Color(0xFFA78BFA);

  // ---------------- ESTADOS ----------------
  static const Color exito = Color(0xFF22C55E);
  static const Color error = Color(0xFFFF4D57);
  static const Color advertencia = Color(0xFFFBBF24);

  // ---------------- TEXTO ----------------
  static const Color textoPrincipal = Color(0xFFF5F5F7);
  static const Color textoSecundario = Color(0xFF9A9AA6);

  // ---------------- INTENSIDAD (acelerometro) ----------------
  static const Color descanso = Color(0xFF9A9AA6);
  static const Color caminata = Color(0xFF38BDF8);
  static const Color trote = Color(0xFFFB923C);

  // ---------------- EJES DE SENSORES ----------------
  static const Color ejeX = Color(0xFFFF4D57);
  static const Color ejeY = Color(0xFF22C55E);
  static const Color ejeZ = Color(0xFF38BDF8);

  // ---------------- MEDIDAS ----------------
  static const double radioTarjeta = 24;
  static const double radioBoton = 30;
  static const double radioCampo = 16;
  static const double espaciado = 16;

  /// Decoracion estandar de tarjeta reutilizable en cualquier pantalla.
  static BoxDecoration decoracionTarjeta({Color? color, Color? colorBorde}) {
    return BoxDecoration(
      color: color ?? tarjeta,
      borderRadius: BorderRadius.circular(radioTarjeta),
      border: Border.all(color: colorBorde ?? borde, width: colorBorde != null ? 1.4 : 1),
      boxShadow: const <BoxShadow>[
        BoxShadow(color: Color(0x66000000), blurRadius: 16, offset: Offset(0, 6)),
      ],
    );
  }

  /// Tema global de la aplicacion (oscuro: negro y rojo intenso).
  static ThemeData get tema {
    final ThemeData base = ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
    );

    return base.copyWith(
      scaffoldBackgroundColor: fondo,
      colorScheme: const ColorScheme.dark(
        primary: acento,
        onPrimary: sobreAcento,
        secondary: acentoClaro,
        onSecondary: sobreAcento,
        surface: tarjeta,
        onSurface: textoPrincipal,
        error: error,
        onError: Color(0xFFFFFFFF),
      ),

      // Barra superior
      appBarTheme: const AppBarTheme(
        backgroundColor: fondo,
        foregroundColor: textoPrincipal,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        surfaceTintColor: Color(0x00000000),
        titleTextStyle: TextStyle(
          color: textoPrincipal,
          fontSize: 20,
          fontWeight: FontWeight.w700,
        ),
      ),

      // Tarjetas
      cardTheme: CardThemeData(
        color: tarjeta,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radioTarjeta),
        ),
      ),

      // Tipografia: numeros grandes y titulos gruesos
      textTheme: const TextTheme(
        displayLarge: TextStyle(fontSize: 48, fontWeight: FontWeight.w800, color: textoPrincipal, letterSpacing: -1),
        displayMedium: TextStyle(fontSize: 36, fontWeight: FontWeight.w800, color: textoPrincipal, letterSpacing: -0.5),
        displaySmall: TextStyle(fontSize: 30, fontWeight: FontWeight.w800, color: textoPrincipal),
        headlineLarge: TextStyle(fontSize: 32, fontWeight: FontWeight.w800, color: textoPrincipal),
        headlineMedium: TextStyle(fontSize: 26, fontWeight: FontWeight.w700, color: textoPrincipal),
        headlineSmall: TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: textoPrincipal),
        titleLarge: TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: textoPrincipal),
        titleMedium: TextStyle(fontSize: 17, fontWeight: FontWeight.w600, color: textoPrincipal),
        titleSmall: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: textoPrincipal),
        bodyLarge: TextStyle(fontSize: 16, color: textoPrincipal, height: 1.4),
        bodyMedium: TextStyle(fontSize: 15, color: textoPrincipal, height: 1.4),
        bodySmall: TextStyle(fontSize: 13, color: textoSecundario, height: 1.3),
        labelLarge: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: textoPrincipal),
        labelMedium: TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: textoSecundario),
        labelSmall: TextStyle(fontSize: 11, fontWeight: FontWeight.w500, color: textoSecundario),
      ),

      // Boton principal: pildora roja con texto blanco
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: acento,
          foregroundColor: sobreAcento,
          disabledBackgroundColor: tarjetaElevada,
          disabledForegroundColor: textoSecundario,
          minimumSize: const Size.fromHeight(56),
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(radioBoton),
          ),
          textStyle: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
        ),
      ),

      // Boton secundario: contorno rojo
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: acento,
          side: const BorderSide(color: acento, width: 1.5),
          minimumSize: const Size.fromHeight(56),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(radioBoton),
          ),
          textStyle: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
        ),
      ),

      // Boton de texto
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: acento,
          textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
        ),
      ),

      // Campos de texto (login, registro, perfil)
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: tarjeta,
        labelStyle: const TextStyle(color: textoSecundario),
        floatingLabelStyle: const TextStyle(color: acento),
        hintStyle: const TextStyle(color: textoSecundario),
        prefixIconColor: textoSecundario,
        suffixIconColor: textoSecundario,
        contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radioCampo),
          borderSide: const BorderSide(color: borde),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radioCampo),
          borderSide: const BorderSide(color: borde),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radioCampo),
          borderSide: const BorderSide(color: acento, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radioCampo),
          borderSide: const BorderSide(color: error, width: 1.2),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radioCampo),
          borderSide: const BorderSide(color: error, width: 1.5),
        ),
      ),

      // Alertas inferiores (exito / fallo de huella, guardado, etc.)
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: tarjetaElevada,
        contentTextStyle: const TextStyle(color: textoPrincipal, fontSize: 15),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radioCampo),
        ),
      ),

      // Dialogos (explicacion de permisos, confirmaciones)
      dialogTheme: DialogThemeData(
        backgroundColor: tarjeta,
        surfaceTintColor: const Color(0x00000000),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radioTarjeta),
        ),
        titleTextStyle: const TextStyle(
          color: textoPrincipal,
          fontSize: 20,
          fontWeight: FontWeight.w700,
        ),
        contentTextStyle: const TextStyle(
          color: textoSecundario,
          fontSize: 15,
          height: 1.4,
        ),
      ),

      // Interruptores (activar huella en Perfil)
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith<Color>((Set<WidgetState> estados) {
          return estados.contains(WidgetState.selected)
              ? sobreAcento
              : textoSecundario;
        }),
        trackColor: WidgetStateProperty.resolveWith<Color>((Set<WidgetState> estados) {
          return estados.contains(WidgetState.selected) ? acento : tarjetaElevada;
        }),
        trackOutlineColor: WidgetStateProperty.all<Color>(const Color(0x00000000)),
      ),

      // Deslizador (longitud de zancada en Perfil)
      sliderTheme: SliderThemeData(
        activeTrackColor: acento,
        inactiveTrackColor: tarjetaElevada,
        thumbColor: acento,
        overlayColor: acento.withValues(alpha: 0.2),
        valueIndicatorColor: acento,
        valueIndicatorTextStyle: const TextStyle(color: sobreAcento, fontWeight: FontWeight.w700),
      ),

      progressIndicatorTheme: const ProgressIndicatorThemeData(color: acento),
      dividerTheme: const DividerThemeData(color: borde, thickness: 0.5),
      iconTheme: const IconThemeData(color: textoPrincipal),
    );
  }
}