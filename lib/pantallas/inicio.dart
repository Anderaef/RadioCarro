import 'package:flutter/material.dart';

import '../camioneta.dart';
import '../comunes.dart';
import '../estado.dart';
import '../paisaje.dart';
import '../sistema.dart';
import '../tema.dart';
import 'panel.dart';

class PaginaInicio extends StatelessWidget {
  const PaginaInicio({super.key, required this.irA});
  final ValueChanged<int> irA;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Expanded(flex: 64, child: _Portada(irA: irA)),
        const SizedBox(height: 14),
        Expanded(
          flex: 36,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(flex: 42, child: _TarjetaMusica(irA: irA)),
              const SizedBox(width: 14),
              Expanded(flex: 24, child: _TarjetaRadio(irA: irA)),
              const SizedBox(width: 14),
              Expanded(flex: 34, child: _TarjetaApps(irA: irA)),
            ],
          ),
        ),
      ],
    );
  }
}

// ------------------------------------------------------------------ Portada con paisaje

class _Portada extends StatelessWidget {
  const _Portada({required this.irA});
  final ValueChanged<int> irA;

  @override
  Widget build(BuildContext context) {
    final e = EstadoScope.of(context);
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: C.borde),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(13),
        child: ConReloj(
          cada: const Duration(seconds: 20),
          builder: (context, ahora) {
            final momento = e.momento(ahora);
            final luces = momento != Momento.dia;
            return LayoutBuilder(
              builder: (context, c) {
                final ancho = c.maxWidth;
                final alto = c.maxHeight;
                // El reloj se ajusta al alto disponible.
                final tamHora = (alto - 150).clamp(56.0, 124.0).toDouble();
                return Stack(
                  children: [
                    Positioned.fill(child: Paisaje(momento: momento, animar: e.animaciones)),
                    Positioned(
                      left: 0,
                      top: 0,
                      bottom: 0,
                      width: ancho * 0.6,
                      child: const IgnorePointer(
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(colors: [Color(0xB30B0C0E), Color(0x000B0C0E)]),
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      right: 0,
                      top: 0,
                      width: ancho * 0.3,
                      height: alto * 0.3,
                      child: const IgnorePointer(
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topRight,
                              end: Alignment.bottomLeft,
                              colors: [Color(0x8C0B0C0E), Color(0x000B0C0E)],
                            ),
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      right: ancho * 0.05,
                      bottom: 4,
                      width: ancho * 0.34,
                      child: VistaCamioneta(
                        luces: luces,
                        color: e.colorCamioneta,
                        foto: e.fotoCamioneta,
                        brilloPiso: false,
                      ),
                    ),
                    Positioned(
                      left: 32,
                      top: 22,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${AppState.saludo(ahora)}, ${e.nombre}',
                            style: const TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w500,
                              color: C.claro,
                              shadows: [Shadow(color: Color(0x80000000), blurRadius: 12)],
                            ),
                          ),
                          Text(
                            horaTexto(ahora, e.formato24),
                            style: TextStyle(
                              fontSize: tamHora,
                              fontFamily: fuenteNumeros,
                              fontWeight: FontWeight.w500,
                              letterSpacing: 1,
                              height: 1.0,
                              shadows: const [Shadow(color: Color(0x73000000), blurRadius: 18)],
                            ),
                          ),
                          Text(
                            fechaLarga(ahora).toUpperCase(),
                            style: const TextStyle(
                              fontSize: 17,
                              letterSpacing: 2.2,
                              fontWeight: FontWeight.w600,
                              color: C.acento,
                              shadows: [Shadow(color: Color(0x99000000), blurRadius: 10)],
                            ),
                          ),
                        ],
                      ),
                    ),
                    Positioned(left: 32, bottom: 22, child: _Accesos(irA: irA)),
                    const Positioned(
                      right: 26,
                      top: 18,
                      child: IgnorePointer(
                        child: Text(
                          'Creado por Anderaef',
                          style: TextStyle(
                            fontSize: 12,
                            letterSpacing: 0.6,
                            color: Color(0xA6FFFFFF),
                            shadows: [Shadow(color: Color(0x99000000), blurRadius: 8)],
                          ),
                        ),
                      ),
                    ),
                  ],
                );
              },
            );
          },
        ),
      ),
    );
  }
}

class _BotonPortada extends StatelessWidget {
  const _BotonPortada({required this.child, required this.onTap, required this.etiqueta, this.ancho});
  final Widget child;
  final VoidCallback onTap;
  final String etiqueta;
  final double? ancho;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: etiqueta,
      child: BotonVidrio(
        alto: 58,
        ancho: ancho,
        radio: 10,
        padding: EdgeInsets.symmetric(horizontal: ancho == null ? 16 : 0),
        color: const Color(0xB30B0C0E),
        borde: const Color(0x40FFFFFF),
        onTap: onTap,
        child: child,
      ),
    );
  }
}

class _Accesos extends StatelessWidget {
  const _Accesos({required this.irA});
  final ValueChanged<int> irA;

  @override
  Widget build(BuildContext context) {
    final e = EstadoScope.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _BotonPortada(
          ancho: 58,
          etiqueta: 'Panel rápido',
          onTap: () => mostrarPanelRapido(context),
          child: const Icon(Icons.tune_rounded, size: 26),
        ),
        const SizedBox(width: 10),
        _BotonPortada(
          etiqueta: 'Apagar pantalla',
          onTap: e.apagarPantalla,
          child: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.power_settings_new_rounded, size: 24),
              SizedBox(width: 8),
              Text('Apagar pantalla', style: TextStyle(fontSize: 16)),
            ],
          ),
        ),
      ],
    );
  }
}

// ------------------------------------------------------------------ Tarjetas de abajo

class _TarjetaMusica extends StatelessWidget {
  const _TarjetaMusica({required this.irA});
  final ValueChanged<int> irA;

  @override
  Widget build(BuildContext context) {
    final e = EstadoScope.of(context);
    final c = e.cancion;
    final sonando = e.sonandoMusica;
    final brillo = e.colorPortada ?? C.acento;
    return Vidrio(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          GestureDetector(
            onTap: () => irA(3),
            child: AspectRatio(
              aspectRatio: 1,
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(8),
                  color: const Color(0xFF1C1E22),
                  border: Border.all(color: brillo.withOpacity(0.6), width: 1.5),
                ),
                clipBehavior: Clip.antiAlias,
                child: e.portada != null
                    ? Image.memory(e.portada!, fit: BoxFit.cover, gaplessPlayback: true)
                    : const Icon(Icons.music_note_rounded, size: 52, color: C.acento),
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Etiqueta(c == null ? 'Mi música' : (sonando ? 'Sonando' : 'En pausa')),
                const SizedBox(height: 4),
                Text(
                  c?.titulo ?? (!e.permisoArchivos || e.canciones.isEmpty ? 'Tu música del pendrive' : 'Toca ▶ para empezar'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w700),
                ),
                Text(
                  c == null
                      ? (e.canciones.isEmpty ? 'Conecta el pendrive' : '${e.cola.length} canciones')
                      : (c.artista.isEmpty ? (c.usb ? 'Pendrive' : 'Memoria') : c.artista),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 14, color: C.suave),
                ),
                const SizedBox(height: 8),
                if (!e.permisoArchivos)
                  BotonVidrio(
                    alto: 46,
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    onTap: () => irA(3),
                    child: const Text('Leer el pendrive', style: TextStyle(fontSize: 15)),
                  )
                else
                  Row(
                    children: [
                      BotonRedondo(
                        icono: Icons.skip_previous_rounded,
                        tam: 46,
                        etiqueta: 'Canción anterior',
                        onTap: e.anteriorCancion,
                      ),
                      const SizedBox(width: 12),
                      BotonRedondo(
                        icono: sonando ? Icons.pause_rounded : Icons.play_arrow_rounded,
                        tam: 56,
                        primario: true,
                        etiqueta: sonando ? 'Pausar' : 'Reproducir',
                        onTap: e.alternarMusica,
                      ),
                      const SizedBox(width: 12),
                      BotonRedondo(
                        icono: Icons.skip_next_rounded,
                        tam: 46,
                        etiqueta: 'Canción siguiente',
                        onTap: e.siguienteCancion,
                      ),
                    ],
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// La radio FM del equipo, controlada desde aquí (sin abrir su app).
class _TarjetaRadio extends StatelessWidget {
  const _TarjetaRadio({required this.irA});
  final ValueChanged<int> irA;

  @override
  Widget build(BuildContext context) {
    final e = EstadoScope.of(context);
    final r = e.radio;
    final suena = r?.sonando ?? false;
    final emisora = (r?.titulo.isNotEmpty ?? false) ? r!.titulo : 'Radio FM';
    return Vidrio(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          GestureDetector(
            onTap: () => irA(2),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Etiqueta(suena ? 'Radio · sonando' : 'Radio'),
                const SizedBox(height: 6),
                Text(
                  emisora,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w600, fontFamily: fuenteNumeros),
                ),
              ],
            ),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              BotonRedondo(
                icono: Icons.skip_previous_rounded,
                tam: 46,
                etiqueta: 'Emisora anterior',
                onTap: () => e.radioControl('anterior'),
              ),
              BotonRedondo(
                icono: suena ? Icons.pause_rounded : Icons.play_arrow_rounded,
                tam: 56,
                primario: true,
                etiqueta: suena ? 'Pausar la radio' : 'Encender la radio',
                onTap: () => suena ? e.radioControl('pausar') : e.encenderRadio(),
              ),
              BotonRedondo(
                icono: Icons.skip_next_rounded,
                tam: 46,
                etiqueta: 'Emisora siguiente',
                onTap: () => e.radioControl('siguiente'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _TarjetaApps extends StatelessWidget {
  const _TarjetaApps({required this.irA});
  final ValueChanged<int> irA;

  static const List<String> _sugeridas = [
    'com.google.android.youtube',
    'com.whatsapp',
    'com.waze',
    'com.spotify.music',
    'com.google.android.apps.maps',
    'com.google.android.apps.youtube.music',
  ];

  @override
  Widget build(BuildContext context) {
    final e = EstadoScope.of(context);
    final elegidas = e.appsFavoritas.map(e.app).whereType<AppInfo>().toList();
    final lista = (elegidas.isNotEmpty ? elegidas : _sugeridas.map(e.app).whereType<AppInfo>()).take(4).toList();

    Widget casilla(int i) {
      if (i < lista.length) {
        final a = lista[i];
        return BotonVidrio(
          alto: null,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          onTap: () => abrirPaquete(context, a.paquete, a.nombre),
          child: Row(
            children: [
              IconoApp(app: a, tam: 34),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  a.nombre,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
        );
      }
      return BotonVidrio(
        alto: null,
        onTap: () => irA(6),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.add_rounded, color: C.suave),
            SizedBox(width: 6),
            Text('Agregar', style: TextStyle(color: C.suave)),
          ],
        ),
      );
    }

    return Vidrio(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: 36,
            child: Row(
              children: [
                const Expanded(child: Etiqueta('Mis apps')),
                InkWell(
                  borderRadius: BorderRadius.circular(8),
                  onTap: () => irA(6),
                  child: const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                    child: Text('Cambiar', style: TextStyle(color: C.acento, fontWeight: FontWeight.w700, fontSize: 15)),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          Expanded(
            child: Column(
              children: [
                Expanded(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [Expanded(child: casilla(0)), const SizedBox(width: 10), Expanded(child: casilla(1))],
                  ),
                ),
                const SizedBox(height: 10),
                Expanded(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [Expanded(child: casilla(2)), const SizedBox(width: 10), Expanded(child: casilla(3))],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
