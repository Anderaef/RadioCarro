import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

import '../comunes.dart';
import '../sistema.dart';
import '../estado.dart';
import '../tema.dart';

/// Videos del USB (videoclips) con reproductor propio y pantalla completa.
class PaginaVideos extends StatefulWidget {
  const PaginaVideos({super.key, required this.irA});
  final ValueChanged<int> irA;

  @override
  State<PaginaVideos> createState() => _PaginaVideosState();
}

class _PaginaVideosState extends State<PaginaVideos> {
  final ValueNotifier<VideoPlayerController?> _ctrl = ValueNotifier<VideoPlayerController?>(null);
  final ValueNotifier<int> _indice = ValueNotifier<int>(-1);
  final ValueNotifier<bool> _aleatorio = ValueNotifier<bool>(false);
  final ValueNotifier<bool> _repetir = ValueNotifier<bool>(false);
  final math.Random _azar = math.Random();
  bool _eligiendo = false;
  bool _avanzando = false;
  bool _enPantallaCompleta = false;
  bool _visible = false;
  ValueNotifier<int>? _orden;

  List<String> get _lista => EstadoScope.leer(context).videos;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // El temporizador del Panel rápido también pausa los videos.
    final orden = EstadoScope.leer(context).pausarVideos;
    if (_orden != orden) {
      _orden?.removeListener(_pausar);
      _orden = orden..addListener(_pausar);
    }
    // Si se cambia a otra página, el video se pausa (no si es pantalla completa).
    final visible = TickerMode.of(context);
    if (_visible && !visible && !_enPantallaCompleta) _pausar();
    _visible = visible;
  }

  void _pausar() {
    final c = _ctrl.value;
    if (c != null && c.value.isInitialized && c.value.isPlaying) c.pause();
  }

  @override
  void dispose() {
    _orden?.removeListener(_pausar);
    _aleatorio.dispose();
    _repetir.dispose();
    final c = _ctrl.value;
    c?.removeListener(_alCambiar);
    c?.dispose();
    _ctrl.dispose();
    _indice.dispose();
    super.dispose();
  }

  String _titulo() {
    final i = _indice.value;
    final lista = _lista;
    if (i < 0 || i >= lista.length) return 'Ningún video';
    return EstadoScope.leer(context).nombreVideo(lista[i]);
  }

  Future<void> _elegir() async {
    setState(() => _eligiendo = true);
    try {
      final r = await Sistema.elegirVideos();
      if (r != null && r.isNotEmpty && mounted) {
        final e = EstadoScope.leer(context);
        final todos = <String>[...e.videos];
        final nombres = <String, String>{...e.nombresVideos};
        for (final v in r) {
          if (!todos.contains(v.uri)) todos.add(v.uri);
          nombres[v.uri] = v.nombre;
        }
        e.actualizar(() {
          e.videos = todos;
          e.nombresVideos = nombres;
        });
        if (_ctrl.value == null) await _reproducir(todos.indexOf(r.first.uri));
      }
    } catch (_) {
      if (mounted) avisar(context, 'No se pudieron abrir los videos.');
    }
    if (mounted) setState(() => _eligiendo = false);
  }

  Future<void> _reproducir(int i) async {
    final lista = _lista;
    if (i < 0 || i >= lista.length) return;
    final viejo = _ctrl.value;
    viejo?.removeListener(_alCambiar);
    final v = lista[i];
    final nuevo = v.startsWith('content://')
        ? VideoPlayerController.contentUri(Uri.parse(v))
        : VideoPlayerController.file(File(v));
    _ctrl.value = nuevo;
    _indice.value = i;
    if (viejo != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => viejo.dispose());
    }
    try {
      await nuevo.initialize();
      if (!mounted || _ctrl.value != nuevo) return;
      nuevo.addListener(_alCambiar);
      await nuevo.play();
    } catch (_) {
      if (mounted) avisar(context, 'No se pudo abrir este video. Revisa que la memoria USB esté conectada.');
    }
  }

  void _alCambiar() {
    final c = _ctrl.value;
    if (c == null || !c.value.isInitialized) return;
    if (mounted) EstadoScope.leer(context).videoReproduciendo = c.value.isPlaying;
    if (_avanzando) return;
    final v = c.value;
    if (v.duration > Duration.zero && v.position >= v.duration && !v.isPlaying) {
      _avanzando = true;
      unawaited(Future<void>(() async {
        if (_repetir.value) {
          await c.seekTo(Duration.zero);
          await c.play();
        } else {
          final siguiente = _siguienteIndice();
          if (siguiente != null) await _reproducir(siguiente);
        }
        _avanzando = false;
      }));
    }
  }

  /// El próximo video: en orden o al azar.
  int? _siguienteIndice() {
    final total = _lista.length;
    if (total == 0) return null;
    final actual = _indice.value;
    if (_aleatorio.value && total > 1) {
      var i = actual;
      while (i == actual) {
        i = _azar.nextInt(total);
      }
      return i;
    }
    final i = actual + 1;
    return i < total ? i : null;
  }

  void _siguiente() {
    final i = _siguienteIndice();
    if (i != null) {
      _reproducir(i);
    } else if (_lista.isNotEmpty) {
      _reproducir(0);
    }
  }

  void _anterior() {
    final c = _ctrl.value;
    if (c != null && c.value.position > const Duration(seconds: 5)) {
      c.seekTo(Duration.zero);
      return;
    }
    if (_indice.value > 0) _reproducir(_indice.value - 1);
  }

  void _quitar(int i) {
    final e = EstadoScope.leer(context);
    final lista = <String>[...e.videos]..removeAt(i);
    if (i == _indice.value) {
      final c = _ctrl.value;
      c?.removeListener(_alCambiar);
      _ctrl.value = null;
      _indice.value = -1;
      if (c != null) WidgetsBinding.instance.addPostFrameCallback((_) => c.dispose());
    } else if (i < _indice.value) {
      _indice.value = _indice.value - 1;
    }
    e.actualizar(() => e.videos = lista);
  }

  Future<void> _pantallaCompleta() async {
    final c = _ctrl.value;
    if (c == null || !c.value.isInitialized) {
      avisar(context, 'Primero elige un video.');
      return;
    }
    _enPantallaCompleta = true;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => PantallaCompletaVideo(
          controlador: _ctrl,
          titulo: _titulo,
          alAnterior: _anterior,
          alSiguiente: _siguiente,
          aleatorio: _aleatorio,
          repetir: _repetir,
        ),
      ),
    );
    _enPantallaCompleta = false;
    if (mounted) setState(() {});
  }

  Widget _reproductor(AppState e) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: ColoredBox(
        color: Colors.black,
        child: ValueListenableBuilder<VideoPlayerController?>(
          valueListenable: _ctrl,
          builder: (context, c, _) {
            if (c == null) {
              return const Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.smart_display_rounded, size: 56, color: C.suave),
                    SizedBox(height: 10),
                    Text('Elige un video de tu USB', style: TextStyle(fontSize: 18, color: C.suave)),
                  ],
                ),
              );
            }
            return ValueListenableBuilder<VideoPlayerValue>(
              valueListenable: c,
              builder: (context, v, _) {
                return Stack(
                  fit: StackFit.expand,
                  children: [
                    if (v.isInitialized)
                      Center(child: AspectRatio(aspectRatio: v.aspectRatio, child: VideoPlayer(c)))
                    else
                      const Center(child: CircularProgressIndicator(color: C.cian)),
                    Positioned.fill(
                      child: GestureDetector(
                        behavior: HitTestBehavior.translucent,
                        onTap: () => v.isPlaying ? c.pause() : c.play(),
                      ),
                    ),
                    if (v.isInitialized && !v.isPlaying)
                      Center(
                        child: BotonRedondo(
                          icono: Icons.play_arrow_rounded,
                          tam: 80,
                          primario: true,
                          etiqueta: 'Reproducir',
                          onTap: c.play,
                        ),
                      ),
                    Positioned(
                      top: 12,
                      right: 12,
                      child: BotonRedondo(
                        icono: Icons.fullscreen_rounded,
                        tam: 48,
                        oscuro: true,
                        etiqueta: 'Ver en pantalla completa',
                        onTap: _pantallaCompleta,
                      ),
                    ),
                    Positioned(
                      left: 16,
                      right: 16,
                      bottom: 6,
                      child: Row(
                        children: [
                          Text(tiempo(v.position), style: const TextStyle(fontSize: 12)),
                          const SizedBox(width: 10),
                          Expanded(
                            child: VideoProgressIndicator(
                              c,
                              allowScrubbing: true,
                              padding: const EdgeInsets.symmetric(vertical: 10),
                              colors: const VideoProgressColors(
                                playedColor: C.cian,
                                bufferedColor: Color(0x55FFFFFF),
                                backgroundColor: Color(0x33FFFFFF),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Text(tiempo(v.duration), style: const TextStyle(fontSize: 12)),
                        ],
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

  @override
  Widget build(BuildContext context) {
    final e = EstadoScope.of(context);
    final lista = e.videos;
    return Column(
      children: [
        const Encabezado(titulo: 'Videos', subtitulo: 'Videoclips de tu USB en grande o en pantalla completa'),
        const SizedBox(height: 12),
        Expanded(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: Vidrio(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(child: _reproductor(e)),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: ValueListenableBuilder<int>(
                              valueListenable: _indice,
                              builder: (context, _, __) => Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    _titulo(),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
                                  ),
                                  Text(
                                    _indice.value < 0
                                        ? '${lista.length} videos en tu lista'
                                        : 'Video ${_indice.value + 1} de ${lista.length}',
                                    style: const TextStyle(fontSize: 15, color: C.suave),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          BotonRedondo(
                            icono: Icons.skip_previous_rounded,
                            tam: 52,
                            etiqueta: 'Video anterior',
                            onTap: _anterior,
                          ),
                          const SizedBox(width: 8),
                          BotonRedondo(
                            icono: Icons.skip_next_rounded,
                            tam: 52,
                            etiqueta: 'Video siguiente',
                            onTap: _siguiente,
                          ),
                          const SizedBox(width: 8),
                          _Alternar(valor: _aleatorio, icono: Icons.shuffle_rounded, etiqueta: 'Aleatorio'),
                          const SizedBox(width: 8),
                          _Alternar(valor: _repetir, icono: Icons.repeat_one_rounded, etiqueta: 'Repetir'),
                          const SizedBox(width: 12),
                          BotonPrimario(
                            alto: 52,
                            radio: 16,
                            padding: const EdgeInsets.symmetric(horizontal: 18),
                            onTap: _pantallaCompleta,
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.fullscreen_rounded, size: 20),
                                SizedBox(width: 8),
                                Text('Pantalla completa', style: TextStyle(fontSize: 15)),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 14),
              SizedBox(
                width: math.min(380.0, MediaQuery.sizeOf(context).width * 0.3),
                child: Vidrio(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      BotonPrimario(
                        alto: 56,
                        onTap: _eligiendo ? null : _elegir,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(_eligiendo ? Icons.hourglass_top_rounded : Icons.folder_open_rounded),
                            const SizedBox(width: 10),
                            Text(_eligiendo ? 'Cargando…' : 'Elegir videos del USB'),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                      const Etiqueta('Tus videos'),
                      const SizedBox(height: 8),
                      Expanded(
                        child: lista.isEmpty
                            ? const Center(
                                child: Text('Todavía no elegiste videos', style: TextStyle(color: C.suave)),
                              )
                            : ValueListenableBuilder<int>(
                                valueListenable: _indice,
                                builder: (context, actual, _) => ListView.separated(
                                  padding: EdgeInsets.zero,
                                  itemCount: lista.length,
                                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                                  itemBuilder: (context, i) => _FilaVideo(
                                    nombre: e.nombreVideo(lista[i]),
                                    activo: i == actual,
                                    onTap: () => _reproducir(i),
                                    onQuitar: () => _quitar(i),
                                  ),
                                ),
                              ),
                      ),
                      const SizedBox(height: 12),
                      const Etiqueta('Apps de video'),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: _BotonAppVideo(
                              icono: Icons.smart_display_rounded,
                              colores: G.rojo,
                              texto: 'YouTube',
                              onTap: () => abrirPaquete(context, 'com.google.android.youtube', 'YouTube'),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: _BotonAppVideo(
                              icono: Icons.movie_rounded,
                              colores: G.rosa,
                              texto: 'Netflix',
                              onTap: () => abrirPaquete(context, 'com.netflix.mediaclient', 'Netflix'),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: _BotonAppVideo(
                              icono: Icons.apps_rounded,
                              colores: G.cian,
                              texto: 'Más apps',
                              onTap: () => widget.irA(6),
                            ),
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

class _FilaVideo extends StatelessWidget {
  const _FilaVideo({required this.nombre, required this.activo, required this.onTap, required this.onQuitar});
  final String nombre;
  final bool activo;
  final VoidCallback onTap;
  final VoidCallback onQuitar;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: Ink(
        decoration: BoxDecoration(
          color: activo ? const Color(0x2E8B7CFF) : const Color(0x0DFFFFFF),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: activo ? const Color(0x998B7CFF) : const Color(0x14FFFFFF)),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: SizedBox(
            height: 56,
            child: Row(
              children: [
                const SizedBox(width: 10),
                Container(
                  width: 64,
                  height: 36,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(8),
                    gradient: const LinearGradient(colors: [Color(0xFF24124A), Color(0xFF05070A)]),
                  ),
                  child: const Icon(Icons.play_arrow_rounded, size: 20, color: Colors.white),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    nombre,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                  ),
                ),
                IconButton(
                  tooltip: 'Quitar de la lista',
                  onPressed: onQuitar,
                  icon: const Icon(Icons.close_rounded, size: 20, color: C.suave),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _BotonAppVideo extends StatelessWidget {
  const _BotonAppVideo({required this.icono, required this.colores, required this.texto, required this.onTap});
  final IconData icono;
  final List<Color> colores;
  final String texto;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return BotonVidrio(
      alto: 76,
      padding: const EdgeInsets.symmetric(horizontal: 6),
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Mosaico(icono: icono, colores: colores, tam: 34),
          const SizedBox(height: 6),
          Text(texto, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13)),
        ],
      ),
    );
  }
}

/// Botón para prender o apagar "aleatorio" o "repetir".
class _Alternar extends StatelessWidget {
  const _Alternar({required this.valor, required this.icono, required this.etiqueta, this.tam = 52});
  final ValueNotifier<bool> valor;
  final IconData icono;
  final String etiqueta;
  final double tam;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: valor,
      builder: (context, activo, _) => Tooltip(
        message: '$etiqueta: ${activo ? 'prendido' : 'apagado'}',
        child: Semantics(
          button: true,
          toggled: activo,
          label: etiqueta,
          child: SizedBox(
            width: tam,
            height: tam,
            child: Material(
              color: Colors.transparent,
              shape: const CircleBorder(),
              child: Ink(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: activo ? const Color(0x3322D3EE) : const Color(0x80000000),
                  border: Border.all(color: activo ? C.cian : const Color(0x40FFFFFF), width: activo ? 2 : 1),
                ),
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: () => valor.value = !activo,
                  child: Icon(icono, size: tam * 0.45, color: activo ? C.cian : Colors.white),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Video en pantalla completa. Toca la pantalla para mostrar u ocultar los controles.
class PantallaCompletaVideo extends StatefulWidget {
  const PantallaCompletaVideo({
    super.key,
    required this.controlador,
    required this.titulo,
    required this.alAnterior,
    required this.alSiguiente,
    required this.aleatorio,
    required this.repetir,
  });

  final ValueNotifier<VideoPlayerController?> controlador;
  final String Function() titulo;
  final VoidCallback alAnterior;
  final VoidCallback alSiguiente;
  final ValueNotifier<bool> aleatorio;
  final ValueNotifier<bool> repetir;

  @override
  State<PantallaCompletaVideo> createState() => _PantallaCompletaVideoState();
}

class _PantallaCompletaVideoState extends State<PantallaCompletaVideo> {
  bool _controles = true;
  Timer? _ocultar;

  @override
  void initState() {
    super.initState();
    _programar();
  }

  @override
  void dispose() {
    _ocultar?.cancel();
    super.dispose();
  }

  void _programar() {
    _ocultar?.cancel();
    _ocultar = Timer(const Duration(seconds: 4), () {
      if (mounted) setState(() => _controles = false);
    });
  }

  void _tocar() {
    setState(() => _controles = !_controles);
    if (_controles) _programar();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: ValueListenableBuilder<VideoPlayerController?>(
        valueListenable: widget.controlador,
        builder: (context, c, _) {
          if (c == null) {
            return Center(
              child: BotonVidrio(onTap: () => Navigator.pop(context), child: const Text('Volver')),
            );
          }
          return ValueListenableBuilder<VideoPlayerValue>(
            valueListenable: c,
            builder: (context, v, _) {
              return GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: _tocar,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Center(
                      child: v.isInitialized
                          ? AspectRatio(aspectRatio: v.aspectRatio, child: VideoPlayer(c))
                          : const CircularProgressIndicator(color: C.cian),
                    ),
                    IgnorePointer(
                      ignoring: !_controles,
                      child: AnimatedOpacity(
                        opacity: _controles ? 1 : 0,
                        duration: const Duration(milliseconds: 250),
                        child: _controlesPantalla(c, v),
                      ),
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }

  Widget _controlesPantalla(VideoPlayerController c, VideoPlayerValue v) {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.fromLTRB(24, 20, 24, 40),
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xCC000000), Color(0x00000000)],
            ),
          ),
          child: Row(
            children: [
              BotonRedondo(
                icono: Icons.arrow_back_rounded,
                tam: 52,
                oscuro: true,
                etiqueta: 'Volver a Videos',
                onTap: () => Navigator.pop(context),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Text(
                  widget.titulo(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: Center(
            child: BotonRedondo(
              icono: v.isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
              tam: 100,
              primario: true,
              etiqueta: v.isPlaying ? 'Pausar' : 'Reproducir',
              onTap: () {
                v.isPlaying ? c.pause() : c.play();
                _programar();
              },
            ),
          ),
        ),
        Container(
          padding: const EdgeInsets.fromLTRB(28, 40, 28, 22),
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.bottomCenter,
              end: Alignment.topCenter,
              colors: [Color(0xD9000000), Color(0x00000000)],
            ),
          ),
          child: Column(
            children: [
              Row(
                children: [
                  Text(tiempo(v.position), style: const TextStyle(fontSize: 14)),
                  const SizedBox(width: 14),
                  Expanded(
                    child: VideoProgressIndicator(
                      c,
                      allowScrubbing: true,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      colors: const VideoProgressColors(
                        playedColor: C.cian,
                        bufferedColor: Color(0x55FFFFFF),
                        backgroundColor: Color(0x33FFFFFF),
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Text(tiempo(v.duration), style: const TextStyle(fontSize: 14)),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  BotonRedondo(
                    icono: Icons.skip_previous_rounded,
                    tam: 56,
                    oscuro: true,
                    etiqueta: 'Video anterior',
                    onTap: () {
                      widget.alAnterior();
                      _programar();
                    },
                  ),
                  const SizedBox(width: 14),
                  BotonRedondo(
                    icono: Icons.skip_next_rounded,
                    tam: 56,
                    oscuro: true,
                    etiqueta: 'Video siguiente',
                    onTap: () {
                      widget.alSiguiente();
                      _programar();
                    },
                  ),
                  const SizedBox(width: 14),
                  _Alternar(valor: widget.aleatorio, icono: Icons.shuffle_rounded, etiqueta: 'Aleatorio', tam: 56),
                  const SizedBox(width: 14),
                  _Alternar(valor: widget.repetir, icono: Icons.repeat_one_rounded, etiqueta: 'Repetir', tam: 56),
                  const Spacer(),
                  BotonVidrio(
                    alto: 52,
                    color: const Color(0x1AFFFFFF),
                    borde: const Color(0x40FFFFFF),
                    onTap: () => Navigator.pop(context),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.fullscreen_exit_rounded, size: 20),
                        SizedBox(width: 8),
                        Text('Salir de pantalla completa'),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}
