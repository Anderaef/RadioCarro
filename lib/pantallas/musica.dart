import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../comunes.dart';
import '../sistema.dart';
import '../tema.dart';

/// Muestra y controla la canción que suena en cualquier app (Bluetooth, USB, Spotify...).
class PaginaMusica extends StatefulWidget {
  const PaginaMusica({super.key, required this.irA});
  final ValueChanged<int> irA;

  @override
  State<PaginaMusica> createState() => _PaginaMusicaState();
}

class _PaginaMusicaState extends State<PaginaMusica> {
  double _volumen = 0;
  double _maximo = 15;
  bool _activo = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final activo = TickerMode.of(context);
    if (activo && !_activo) _leerVolumen();
    _activo = activo;
  }

  Future<void> _leerVolumen() async {
    final v = await Sistema.volumen();
    if (!mounted) return;
    setState(() {
      _maximo = v[1] <= 0 ? 15 : v[1].toDouble();
      _volumen = math.min(math.max(v[0], 0), _maximo.toInt()).toDouble();
    });
  }

  Widget _botonApp(IconData icono, List<Color> colores, String texto, VoidCallback onTap) {
    return BotonVidrio(
      alto: 68,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      onTap: onTap,
      child: Row(
        children: [
          Mosaico(icono: icono, colores: colores, tam: 40),
          const SizedBox(width: 10),
          Expanded(child: Text(texto, maxLines: 2, style: const TextStyle(fontSize: 15))),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final e = EstadoScope.of(context);
    final m = e.musica;
    final sonando = m?.sonando ?? false;
    final portada = m?.portada;
    final brillo = e.colorPortada ?? const Color(0xFFF472B6);
    final porcentaje = _maximo <= 0 ? 0 : (_volumen / _maximo * 100).round();

    final String etiqueta;
    if (!e.permisoMusica) {
      etiqueta = 'Música';
    } else if (m == null) {
      etiqueta = 'Nada sonando';
    } else {
      etiqueta = sonando ? 'Sonando en ${m.app}' : 'En pausa · ${m.app}';
    }

    return Column(
      children: [
        const Encabezado(titulo: 'Música', subtitulo: 'Lo que suena en tu radio: Bluetooth, USB o apps'),
        const SizedBox(height: 12),
        Expanded(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Portada con brillo del color de la portada
              Expanded(
                flex: 36,
                child: Vidrio(
                  padding: EdgeInsets.zero,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(27),
                    child: Stack(
                      children: [
                        Positioned.fill(
                          child: IgnorePointer(
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 800),
                              decoration: BoxDecoration(
                                gradient: RadialGradient(
                                  center: const Alignment(0, -0.2),
                                  radius: 0.9,
                                  colors: [brillo.withOpacity(0.5), brillo.withOpacity(0)],
                                ),
                              ),
                            ),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.all(28),
                          child: Column(
                            children: [
                              Expanded(
                                child: Center(
                                  child: AspectRatio(
                                    aspectRatio: 1,
                                    child: Container(
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(30),
                                        gradient: const LinearGradient(
                                          begin: Alignment.topLeft,
                                          end: Alignment.bottomRight,
                                          colors: [Color(0xFFF472B6), Color(0xFF8B7CFF), C.cian],
                                          stops: [0, 0.6, 1],
                                        ),
                                        boxShadow: [
                                          BoxShadow(color: brillo.withOpacity(0.45), blurRadius: 60, offset: const Offset(0, 24)),
                                        ],
                                      ),
                                      clipBehavior: Clip.antiAlias,
                                      child: portada != null
                                          ? Image.memory(portada, fit: BoxFit.cover, gaplessPlayback: true)
                                          : const FittedBox(
                                              child: Padding(
                                                padding: EdgeInsets.all(40),
                                                child: Icon(Icons.music_note_rounded, color: Colors.white, size: 120),
                                              ),
                                            ),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 22),
                              Ecualizador(barras: 16, alto: 34, activo: sonando && e.animaciones, repartir: false, separacion: 6),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                flex: 64,
                child: Vidrio(
                  padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 22),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Etiqueta(etiqueta),
                          const SizedBox(height: 6),
                          Text(
                            m == null || m.titulo.isEmpty ? 'Tu música' : m.titulo,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 38, fontWeight: FontWeight.w600, letterSpacing: -0.5),
                          ),
                          Text(
                            m == null
                                ? 'Pon una canción en Bluetooth, USB o cualquier app'
                                : [m.artista, m.album].where((t) => t.isNotEmpty).join(' · '),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 18, color: C.suave),
                          ),
                        ],
                      ),
                      if (!e.permisoMusica)
                        _AvisoPermiso()
                      else
                        const _Progreso(),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          BotonRedondo(
                            icono: Icons.skip_previous_rounded,
                            tam: 72,
                            etiqueta: 'Canción anterior',
                            onTap: () => Sistema.controlMusica('anterior'),
                          ),
                          const SizedBox(width: 28),
                          BotonRedondo(
                            icono: sonando ? Icons.pause_rounded : Icons.play_arrow_rounded,
                            tam: 96,
                            primario: true,
                            etiqueta: sonando ? 'Pausar' : 'Reproducir',
                            onTap: () => Sistema.controlMusica('play_pausa'),
                          ),
                          const SizedBox(width: 28),
                          BotonRedondo(
                            icono: Icons.skip_next_rounded,
                            tam: 72,
                            etiqueta: 'Canción siguiente',
                            onTap: () => Sistema.controlMusica('siguiente'),
                          ),
                        ],
                      ),
                      Row(
                        children: [
                          const Icon(Icons.volume_up_rounded, color: C.suave, size: 26),
                          const SizedBox(width: 10),
                          const Text('Volumen', style: TextStyle(fontSize: 16, color: C.suave)),
                          Expanded(
                            child: SliderTheme(
                              data: SliderTheme.of(context).copyWith(
                                trackHeight: 8,
                                thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 13),
                              ),
                              child: Slider(
                                value: _volumen,
                                min: 0,
                                max: _maximo,
                                divisions: _maximo.toInt(),
                                label: '$porcentaje%',
                                onChanged: (v) {
                                  setState(() => _volumen = v);
                                  Sistema.ponerVolumen(v.round());
                                },
                              ),
                            ),
                          ),
                          SizedBox(
                            width: 52,
                            child: Text('$porcentaje%', textAlign: TextAlign.right, style: const TextStyle(fontSize: 16)),
                          ),
                        ],
                      ),
                      Row(
                        children: [
                          Expanded(
                            child: _botonApp(Icons.bluetooth_audio_rounded, G.rosa, 'Música de la radio',
                                () => abrirVinculada(context, 'musica')),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _botonApp(Icons.music_note_rounded, G.rojo, 'YouTube Music',
                                () => abrirPaquete(context, 'com.google.android.apps.youtube.music', 'YouTube Music')),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _botonApp(Icons.music_note_rounded, G.verde2, 'Spotify',
                                () => abrirPaquete(context, 'com.spotify.music', 'Spotify')),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _botonApp(Icons.equalizer_rounded, G.violeta, 'Ecualizador', () async {
                              final ok = await Sistema.ecualizador();
                              if (!ok && context.mounted) avisar(context, 'Tu radio no tiene ecualizador del sistema.');
                            }),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _AvisoPermiso extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0x24FFB547),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0x80FFB547)),
      ),
      child: Row(
        children: [
          const Icon(Icons.info_rounded, color: C.ambar, size: 28),
          const SizedBox(width: 12),
          const Expanded(
            child: Text(
              'Para ver el nombre de la canción y la portada, dale permiso una sola vez.',
              style: TextStyle(fontSize: 16),
            ),
          ),
          const SizedBox(width: 12),
          BotonPrimario(
            alto: 52,
            padding: const EdgeInsets.symmetric(horizontal: 18),
            onTap: Sistema.pedirPermisoMusica,
            child: const Text('Dar permiso'),
          ),
        ],
      ),
    );
  }
}

/// Barra de avance de la canción. Se mueve sola cada segundo y se puede tocar para adelantar.
class _Progreso extends StatefulWidget {
  const _Progreso();

  @override
  State<_Progreso> createState() => _ProgresoState();
}

class _ProgresoState extends State<_Progreso> {
  double? _arrastrando;

  @override
  Widget build(BuildContext context) {
    return ConReloj(
      cada: const Duration(seconds: 1),
      builder: (context, _) {
        final m = EstadoScope.leer(context).musica;
        final duracion = m?.duracion ?? 0;
        if (m == null || duracion <= 0) {
          return const SizedBox(height: 56);
        }
        final posicion = (_arrastrando ?? m.posicion.toDouble()).clamp(0, duracion.toDouble()).toDouble();
        return Column(
          children: [
            SliderTheme(
              data: SliderTheme.of(context).copyWith(
                trackHeight: 6,
                thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 10),
              ),
              child: Slider(
                value: posicion,
                min: 0,
                max: duracion.toDouble(),
                onChanged: (v) => setState(() => _arrastrando = v),
                onChangeEnd: (v) {
                  Sistema.buscarEnCancion(v.round());
                  setState(() => _arrastrando = null);
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(tiempo(Duration(milliseconds: posicion.round())), style: const TextStyle(fontSize: 15, color: C.suave)),
                  Text(tiempo(Duration(milliseconds: duracion)), style: const TextStyle(fontSize: 15, color: C.suave)),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}
