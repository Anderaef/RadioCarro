import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../comunes.dart';
import '../estado.dart';
import '../sistema.dart';
import '../tema.dart';

/// Reproductor propio: lee las canciones del pendrive y de la memoria, sin otras apps.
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

  @override
  Widget build(BuildContext context) {
    final e = EstadoScope.of(context);
    final c = e.cancion;
    final sonando = e.sonandoMusica;
    final brillo = e.colorPortada ?? C.acento;
    final porcentaje = _maximo <= 0 ? 0 : (_volumen / _maximo * 100).round();

    return Column(
      children: [
        const Encabezado(titulo: 'Música', subtitulo: 'Tus canciones del pendrive y de la memoria'),
        const SizedBox(height: 12),
        Expanded(
          child: !e.permisoArchivos
              ? const _PedirPermiso()
              : Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Portada
                    Expanded(
                      flex: 34,
                      child: Vidrio(
                        padding: EdgeInsets.zero,
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(13),
                          child: Stack(
                            children: [
                              Positioned(
                                left: 0,
                                right: 0,
                                top: 0,
                                height: 4,
                                child: AnimatedContainer(duration: const Duration(milliseconds: 600), color: brillo),
                              ),
                              Padding(
                                padding: const EdgeInsets.all(26),
                                child: Column(
                                  children: [
                                    Expanded(
                                      child: Center(
                                        child: AspectRatio(
                                          aspectRatio: 1,
                                          child: Container(
                                            decoration: BoxDecoration(
                                              borderRadius: BorderRadius.circular(10),
                                              color: const Color(0xFF1C1E22),
                                              border: Border.all(color: C.borde),
                                            ),
                                            clipBehavior: Clip.antiAlias,
                                            child: e.portada != null
                                                ? Image.memory(e.portada!, fit: BoxFit.cover, gaplessPlayback: true)
                                                : const FittedBox(
                                                    child: Padding(
                                                      padding: EdgeInsets.all(40),
                                                      child: Icon(Icons.music_note_rounded, color: C.acento, size: 120),
                                                    ),
                                                  ),
                                          ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 20),
                                    Ecualizador(barras: 16, alto: 30, activo: sonando && e.animaciones, repartir: false, separacion: 6),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 14),
                    // Controles
                    Expanded(
                      flex: 66,
                      child: Vidrio(
                        padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Etiqueta(c == null
                                    ? (e.buscandoMedios ? 'Buscando canciones…' : '${e.cola.length} canciones')
                                    : (c.usb ? 'Desde el pendrive' : 'Desde la memoria')),
                                const SizedBox(height: 6),
                                Text(
                                  c?.titulo ?? (e.canciones.isEmpty ? 'No hay canciones' : 'Toca ▶ para empezar'),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontSize: 36, fontWeight: FontWeight.w700),
                                ),
                                Text(
                                  c == null
                                      ? (e.canciones.isEmpty
                                          ? 'Conecta el pendrive con tu música y toca ⟳ para buscar'
                                          : 'Se tocan en orden o al azar, como prefieras')
                                      : [c.artista, c.album].where((t) => t.isNotEmpty).join(' · '),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontSize: 18, color: C.suave),
                                ),
                              ],
                            ),
                            const _Progreso(),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                _Alternar(
                                  activo: e.aleatorio,
                                  icono: Icons.shuffle_rounded,
                                  etiqueta: 'Aleatorio',
                                  onTap: e.alternarAleatorio,
                                ),
                                const SizedBox(width: 22),
                                BotonRedondo(
                                  icono: Icons.skip_previous_rounded,
                                  tam: 70,
                                  etiqueta: 'Canción anterior',
                                  onTap: e.anteriorCancion,
                                ),
                                const SizedBox(width: 22),
                                BotonRedondo(
                                  icono: sonando ? Icons.pause_rounded : Icons.play_arrow_rounded,
                                  tam: 92,
                                  primario: true,
                                  etiqueta: sonando ? 'Pausar' : 'Reproducir',
                                  onTap: e.alternarMusica,
                                ),
                                const SizedBox(width: 22),
                                BotonRedondo(
                                  icono: Icons.skip_next_rounded,
                                  tam: 70,
                                  etiqueta: 'Canción siguiente',
                                  onTap: e.siguienteCancion,
                                ),
                                const SizedBox(width: 22),
                                _Alternar(
                                  activo: e.repetir,
                                  icono: Icons.repeat_one_rounded,
                                  etiqueta: 'Repetir',
                                  onTap: e.alternarRepetir,
                                ),
                              ],
                            ),
                            Row(
                              children: [
                                const Icon(Icons.volume_up_rounded, color: C.suave, size: 26),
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
                                if (e.hayUsb) ...[
                                  for (final (valor, texto) in const [('todo', 'Todo'), ('usb', 'Pendrive'), ('memoria', 'Memoria')]) ...[
                                    SizedBox(
                                      width: 100,
                                      child: ChipOpcion(
                                        texto: texto,
                                        activo: e.filtroMusica == valor,
                                        alto: 52,
                                        onTap: () => e.cambiarFiltro(valor),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                  ],
                                ],
                                const Spacer(),
                                Tooltip(
                                  message: 'Actualizar: buscar canciones otra vez',
                                  child: BotonVidrio(
                                    alto: 52,
                                    ancho: 52,
                                    padding: EdgeInsets.zero,
                                    onTap: e.buscandoMedios ? null : e.cargarMedios,
                                    child: Icon(e.buscandoMedios ? Icons.hourglass_top_rounded : Icons.refresh_rounded),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                BotonPrimario(
                                  alto: 52,
                                  padding: const EdgeInsets.symmetric(horizontal: 18),
                                  onTap: () => _mostrarLista(context),
                                  child: const Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [Icon(Icons.queue_music_rounded), SizedBox(width: 8), Text('Canciones')],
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

/// Lista de canciones con buscador.
Future<void> _mostrarLista(BuildContext context) {
  return showDialog<void>(
    context: context,
    barrierColor: const Color(0xB3000000),
    builder: (_) => const _ListaCanciones(),
  );
}

class _ListaCanciones extends StatefulWidget {
  const _ListaCanciones();

  @override
  State<_ListaCanciones> createState() => _ListaCancionesState();
}

class _ListaCancionesState extends State<_ListaCanciones> {
  String _busqueda = '';

  @override
  Widget build(BuildContext context) {
    final e = EstadoScope.of(context);
    final q = _busqueda.trim().toLowerCase();
    final lista = q.isEmpty
        ? e.cola
        : e.cola.where((c) => '${c.titulo} ${c.artista} ${c.album}'.toLowerCase().contains(q)).toList();
    return Dialog(
      backgroundColor: C.panel,
      insetPadding: const EdgeInsets.symmetric(horizontal: 60, vertical: 24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14), side: const BorderSide(color: C.borde)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 820),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 16, 22, 18),
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(child: Etiqueta('${lista.length} canciones')),
                  BotonRedondo(icono: Icons.close_rounded, etiqueta: 'Cerrar', tam: 50, onTap: () => Navigator.pop(context)),
                ],
              ),
              const SizedBox(height: 10),
              TextField(
                style: const TextStyle(fontSize: 18),
                decoration: campo('Buscar canción o artista', icono: Icons.search_rounded),
                onChanged: (v) => setState(() => _busqueda = v),
              ),
              const SizedBox(height: 10),
              Expanded(
                child: lista.isEmpty
                    ? const Center(child: Text('No se encontró nada', style: TextStyle(fontSize: 17, color: C.suave)))
                    : ListView.builder(
                        itemCount: lista.length,
                        itemExtent: 64,
                        itemBuilder: (context, i) {
                          final c = lista[i];
                          final actual = e.cancion?.uri == c.uri;
                          return InkWell(
                            borderRadius: BorderRadius.circular(8),
                            onTap: () {
                              e.reproducirCancion(c);
                              Navigator.pop(context);
                            },
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 10),
                              child: Row(
                                children: [
                                  Icon(
                                    actual ? Icons.graphic_eq_rounded : (c.usb ? Icons.usb_rounded : Icons.music_note_rounded),
                                    color: actual ? C.acento : C.suave,
                                  ),
                                  const SizedBox(width: 14),
                                  Expanded(
                                    child: Column(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          c.titulo,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: 18,
                                            fontWeight: FontWeight.w600,
                                            color: actual ? C.acento : C.texto,
                                          ),
                                        ),
                                        if (c.artista.isNotEmpty)
                                          Text(
                                            c.artista,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(fontSize: 14, color: C.suave),
                                          ),
                                      ],
                                    ),
                                  ),
                                  if (c.duracion > 0)
                                    Text(
                                      tiempo(Duration(milliseconds: c.duracion)),
                                      style: const TextStyle(fontSize: 15, color: C.suave),
                                    ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Se pide una sola vez el permiso para leer el pendrive y la memoria.
class _PedirPermiso extends StatelessWidget {
  const _PedirPermiso();

  @override
  Widget build(BuildContext context) {
    final e = EstadoScope.of(context);
    return Vidrio(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.usb_rounded, size: 72, color: C.acento),
              const SizedBox(height: 16),
              const Text(
                'Para tocar tu música, Mi Radio necesita leer el pendrive y la memoria',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              const Text(
                'Se pide una sola vez. Toca el botón y luego "Permitir".',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 17, color: C.suave),
              ),
              const SizedBox(height: 22),
              BotonPrimario(
                alto: 62,
                padding: const EdgeInsets.symmetric(horizontal: 36),
                onTap: e.pedirPermisoArchivos,
                child: const Text('Permitir leer el pendrive', style: TextStyle(fontSize: 19)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Alternar extends StatelessWidget {
  const _Alternar({required this.activo, required this.icono, required this.etiqueta, required this.onTap});
  final bool activo;
  final IconData icono;
  final String etiqueta;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: '$etiqueta: ${activo ? 'prendido' : 'apagado'}',
      child: Semantics(
        button: true,
        toggled: activo,
        label: etiqueta,
        child: SizedBox(
          width: 56,
          height: 56,
          child: Material(
            color: Colors.transparent,
            shape: const CircleBorder(),
            child: Ink(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: activo ? const Color(0x24FFB020) : C.boton,
                border: Border.all(color: activo ? C.acento : C.borde, width: activo ? 2 : 1),
              ),
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: onTap,
                child: Icon(icono, size: 26, color: activo ? C.acento : C.claro),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Barra de avance de la canción: se mueve cada segundo y se puede tocar para adelantar.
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
        final AppState e = EstadoScope.leer(context);
        final duracion = e.duracionMusica;
        if (e.cancion == null || duracion <= 0) return const SizedBox(height: 56);
        final posicion = (_arrastrando ?? e.posicionMusica.toDouble()).clamp(0, duracion.toDouble()).toDouble();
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
                  e.buscarEnCancion(v.round());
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
