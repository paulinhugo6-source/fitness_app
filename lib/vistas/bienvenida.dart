import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'package:fitness_app/utils/constantes.dart';
import 'package:fitness_app/utils/rutas.dart';
import 'package:fitness_app/utils/tema_app.dart';
import 'package:fitness_app/vistas/imagen_segura.dart';

/// Bienvenida (diseno 3.0): fondo azul, titulos dorados y una foto
/// dentro de un marco de telefono, como las capturas de una tienda de apps.
/// Las paginas avanzan solas cada 5 segundos o deslizando con el dedo.
class PantallaBienvenida extends StatefulWidget {
  const PantallaBienvenida({super.key});

  @override
  State<PantallaBienvenida> createState() => _PantallaBienvenidaState();
}

class _PaginaCarrusel {
  const _PaginaCarrusel({
    required this.foto,
    required this.icono,
    required this.titulo,
    required this.texto,
  });

  final String foto;
  final IconData icono;
  final String titulo;
  final String texto;
}

class _PantallaBienvenidaState extends State<PantallaBienvenida> {
  final PageController _paginas = PageController();
  Timer? _temporizador;
  int _actual = 0;

  static final List<_PaginaCarrusel> _contenido = <_PaginaCarrusel>[
    _PaginaCarrusel(
      foto: Imagenes.deporte(TipoEntrenamiento.carrera),
      icono: Icons.monetization_on,
      titulo: 'Tu actividad se convierte en coins',
      texto: 'Cada paso, kilómetro y minuto suma monedas para canjear premios.',
    ),
    _PaginaCarrusel(
      foto: Imagenes.deporte(TipoEntrenamiento.bicicleta),
      icono: Icons.route,
      titulo: 'Traza tus rutas con GPS',
      texto: 'Mira tu recorrido en el mapa mientras entrenas.',
    ),
    _PaginaCarrusel(
      foto: Imagenes.deporte(TipoEntrenamiento.senderismo),
      icono: Icons.sensors,
      titulo: 'Sensores que te miden',
      texto: 'Pasos, intensidad y giros con el podómetro, acelerómetro y giroscopio.',
    ),
    const _PaginaCarrusel(
      foto: Imagenes.bannerReto,
      icono: Icons.emoji_events,
      titulo: 'Retos y trofeos',
      texto: 'Supera los retos del mes y llena tu vitrina de trofeos.',
    ),
  ];

  @override
  void initState() {
    super.initState();
    _temporizador = Timer.periodic(const Duration(seconds: 5), (_) {
      if (!_paginas.hasClients) {
        return;
      }
      final int siguiente = (_actual + 1) % _contenido.length;
      _paginas.animateToPage(
        siguiente,
        duration: const Duration(milliseconds: 500),
        curve: Curves.easeInOut,
      );
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Precarga las fotos para que el cambio de pagina sea fluido (RNF-01).
    for (final _PaginaCarrusel pagina in _contenido) {
      precacheImage(AssetImage(pagina.foto), context, onError: (Object e, StackTrace? s) {});
    }
  }

  @override
  void dispose() {
    // Libera el temporizador y el controlador (RNF-01).
    _temporizador?.cancel();
    _paginas.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Iconos blancos en la barra de estado (aqui el fondo es azul).
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        body: Container(
          decoration: const BoxDecoration(gradient: TemaApp.degradadoPrincipal),
          child: SafeArea(
            child: Column(
              children: <Widget>[
                // ---------- Logo y nombre ----------
                Padding(
                  padding: const EdgeInsets.only(top: 14),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: <Widget>[
                      ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: Image.asset(
                          Constantes.rutaLogo,
                          width: 36,
                          height: 36,
                          fit: BoxFit.cover,
                          semanticLabel: 'Logo de Daily Effort',
                        ),
                      ),
                      const SizedBox(width: 10),
                      Flexible(
                        child: Text(
                        Constantes.nombreApp.toUpperCase(),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Color(0xFFFFFFFF),
                          fontSize: 22,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 3,
                        ),
                      ),
                      ),
                    ],
                  ),
                ),

                // ---------- Carrusel ----------
                Expanded(
                  child: PageView.builder(
                    controller: _paginas,
                    itemCount: _contenido.length,
                    onPageChanged: (int pagina) => setState(() => _actual = pagina),
                    itemBuilder: (BuildContext context, int indice) {
                      return _Pagina(pagina: _contenido[indice]);
                    },
                  ),
                ),

                // ---------- Puntos ----------
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List<Widget>.generate(_contenido.length, (int i) {
                    final bool activo = i == _actual;
                    return AnimatedContainer(
                      duration: const Duration(milliseconds: 250),
                      margin: const EdgeInsets.symmetric(horizontal: 4),
                      width: activo ? 22 : 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: activo ? TemaApp.destacado : const Color(0x66FFFFFF),
                        borderRadius: BorderRadius.circular(4),
                      ),
                    );
                  }),
                ),
                const SizedBox(height: 20),

                // ---------- Botones ----------
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      ElevatedButton(
                        onPressed: () => Navigator.pushNamed(context, Rutas.registro),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: TemaApp.destacado,
                          foregroundColor: TemaApp.fondo, // texto negro sobre boton blanco
                        ),
                        child: const Text('Unirse gratis'),
                      ),
                      const SizedBox(height: 6),
                      TextButton(
                        onPressed: () => Navigator.pushNamed(context, Rutas.login),
                        style: TextButton.styleFrom(foregroundColor: const Color(0xFFFFFFFF)),
                        child: const Text('Ya tengo cuenta · Iniciar sesión'),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Una pagina: titulo dorado, texto blanco y foto en marco de telefono.
class _Pagina extends StatelessWidget {
  const _Pagina({required this.pagina});

  final _PaginaCarrusel pagina;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(28, 18, 28, 16),
      child: Column(
        children: <Widget>[
          Text(
            pagina.titulo,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: TemaApp.destacado,
              fontSize: 30,
              fontWeight: FontWeight.w900,
              height: 1.1,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            pagina.texto,
            textAlign: TextAlign.center,
            style: const TextStyle(color: Color(0xE6FFFFFF), fontSize: 16, height: 1.3),
          ),
          const SizedBox(height: 22),
          Expanded(
            child: Center(
              child: AspectRatio(
                aspectRatio: 0.72,
                child: _MarcoTelefono(foto: pagina.foto, icono: pagina.icono),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Marco blanco de telefono con la foto adentro y una insignia dorada.
class _MarcoTelefono extends StatelessWidget {
  const _MarcoTelefono({required this.foto, required this.icono});

  final String foto;
  final IconData icono;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: const Color(0xFFFFFFFF),
        borderRadius: BorderRadius.circular(34),
        boxShadow: const <BoxShadow>[
          BoxShadow(color: Color(0x66000000), blurRadius: 30, offset: Offset(0, 14)),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(26),
        child: Stack(
          fit: StackFit.expand,
          children: <Widget>[
            ImagenSegura(ruta: foto, iconoRespaldo: icono, oscurecer: 0.35),
            Positioned(
              left: 14,
              bottom: 14,
              child: Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: TemaApp.acento,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(icono, color: TemaApp.sobreAcento, size: 28),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
