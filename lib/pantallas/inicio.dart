import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../camioneta.dart';
import '../comunes.dart';
import '../estado.dart';
import '../paisaje.dart';
import '../sistema.dart';
import '../tema.dart';
import '../voz.dart';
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
              const Expanded(flex: 34, child: _TarjetaMusica()),
              const SizedBox(width: 14),
              const Expanded(flex: 18, child: _TarjetaRadio()),
              const SizedBox(width: 14),
              Expanded(flex: 24, child: _TarjetaLlamar(irA: irA)),
              const SizedBox(width: 14),
              Expanded(flex: 24, child: _TarjetaRecordatorios(irA: irA)),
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
        borderRadius: BorderRadius.circular(30),
        border: Border.all(color: const Color(0x24FFFFFF)),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(29),
        child: ConReloj(
          cada: const Duration(seconds: 20),
          builder: (context, ahora) {
            final momento = e.momento(ahora);
            final luces = momento != Momento.dia;
            return LayoutBuilder(
              builder: (context, c) {
                final ancho = c.maxWidth;
                final alto = c.maxHeight;
                final tamHora = math.min(108.0, alto * 0.33);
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
                            gradient: LinearGradient(colors: [Color(0xA3070A14), Color(0x00070A14)]),
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      right: 0,
                      top: 0,
                      width: ancho * 0.45,
                      height: alto * 0.62,
                      child: const IgnorePointer(
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topRight,
                              end: Alignment.bottomLeft,
                              colors: [Color(0x8C070A14), Color(0x00070A14)],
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
                              fontSize: 24,
                              fontWeight: FontWeight.w600,
                              shadows: [Shadow(color: Color(0x80000000), blurRadius: 12)],
                            ),
                          ),
                          Text(
                            horaTexto(ahora, e.formato24),
                            style: TextStyle(
                              fontSize: tamHora,
                              fontWeight: FontWeight.w600,
                              letterSpacing: -3,
                              height: 1.05,
                              shadows: const [Shadow(color: Color(0x73000000), blurRadius: 24)],
                            ),
                          ),
                          Text(
                            fechaLarga(ahora),
                            style: const TextStyle(
                              fontSize: 20,
                              color: Color(0xFFE4E8F0),
                              shadows: [Shadow(color: Color(0x80000000), blurRadius: 12)],
                            ),
                          ),
                        ],
                      ),
                    ),
                    Positioned(left: 32, bottom: 22, child: _Accesos(irA: irA)),
                    Positioned(right: 26, top: 34, child: _Clima()),
                    const Positioned(
                      right: 26,
                      top: 10,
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
        radio: 18,
        padding: EdgeInsets.symmetric(horizontal: ancho == null ? 16 : 0),
        color: const Color(0x73070A14),
        borde: const Color(0x38FFFFFF),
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
    final favoritas = e.appsFavoritas.map(e.app).whereType<AppInfo>().take(4).toList();
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final a in favoritas) ...[
          _BotonPortada(
            ancho: 58,
            etiqueta: 'Abrir ${a.nombre}',
            onTap: () => abrirPaquete(context, a.paquete, a.nombre),
            child: IconoApp(app: a, tam: 42),
          ),
          const SizedBox(width: 10),
        ],
        if (favoritas.isEmpty) ...[
          _BotonPortada(
            etiqueta: 'Agregar apps favoritas',
            onTap: () => irA(6),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [Icon(Icons.add_rounded), SizedBox(width: 6), Text('Apps favoritas')],
            ),
          ),
          const SizedBox(width: 10),
        ],
        Container(width: 1, height: 38, color: const Color(0x4DFFFFFF)),
        const SizedBox(width: 10),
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

class _Clima extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final e = EstadoScope.of(context);
    final clima = e.clima;
    final dias = clima?.pronostico.take(4).toList() ?? const [];
    final hoy = DateTime.now();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(clima?.icono ?? Icons.cloud_rounded, size: 48, color: Colors.white),
            const SizedBox(width: 14),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  clima == null ? '--°' : '${clima.temperatura.round()}°',
                  style: const TextStyle(fontSize: 56, fontWeight: FontWeight.w600, height: 1),
                ),
                Text(
                  clima == null ? 'Sin datos del clima · ${e.ciudad}' : '${clima.descripcion} · ${e.ciudad}',
                  style: const TextStyle(fontSize: 16, color: Color(0xFFE4E8F0)),
                ),
              ],
            ),
          ],
        ),
        if (dias.isNotEmpty) ...[
          const SizedBox(height: 10),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final d in dias)
                Container(
                  width: 74,
                  margin: const EdgeInsets.only(left: 8),
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  decoration: BoxDecoration(
                    color: const Color(0x6B070A14),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: const Color(0x29FFFFFF)),
                  ),
                  child: Column(
                    children: [
                      Text(
                        d.fecha.day == hoy.day && d.fecha.month == hoy.month
                            ? 'Hoy'
                            : mayuscula(diasCortos[d.fecha.weekday - 1]),
                        style: const TextStyle(fontSize: 13, color: Color(0xFFE4E8F0)),
                      ),
                      const SizedBox(height: 3),
                      Icon(d.icono, size: 22, color: Colors.white),
                      const SizedBox(height: 3),
                      Text.rich(
                        TextSpan(children: [
                          TextSpan(text: '${d.maxima.round()}° ', style: const TextStyle(fontWeight: FontWeight.w600)),
                          TextSpan(text: '${d.minima.round()}°', style: const TextStyle(color: C.claro)),
                        ]),
                        style: const TextStyle(fontSize: 14),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ],
      ],
    );
  }
}

// ------------------------------------------------------------------ Tarjetas de abajo

class _TarjetaMusica extends StatelessWidget {
  const _TarjetaMusica();

  @override
  Widget build(BuildContext context) {
    final e = EstadoScope.of(context);
    final m = e.musica;
    final portada = m?.portada;
    final brillo = e.colorPortada ?? const Color(0xFFF472B6);
    final sonando = m?.sonando ?? false;
    return Vidrio(
      padding: EdgeInsets.zero,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(27),
        child: Stack(
          children: [
            Positioned(
              left: -60,
              top: -80,
              width: 320,
              height: 320,
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: RadialGradient(colors: [brillo.withOpacity(0.45), brillo.withOpacity(0)]),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  AspectRatio(
                    aspectRatio: 1,
                    child: Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(22),
                        gradient: const LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [Color(0xFFF472B6), Color(0xFF8B7CFF), C.cian],
                          stops: [0, 0.6, 1],
                        ),
                        boxShadow: [BoxShadow(color: brillo.withOpacity(0.4), blurRadius: 28, offset: const Offset(0, 12))],
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: portada != null
                          ? Image.memory(portada, fit: BoxFit.cover, gaplessPlayback: true)
                          : const Icon(Icons.music_note_rounded, size: 52, color: Colors.white),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Etiqueta(
                                !e.permisoMusica
                                    ? 'Música'
                                    : (m == null ? 'Nada sonando' : (sonando ? 'Sonando en ${m.app}' : 'En pausa · ${m.app}')),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Ecualizador(barras: 5, alto: 14, activo: sonando && e.animaciones, repartir: false, ancho: 3, separacion: 3),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          m == null || m.titulo.isEmpty ? 'Tu música' : m.titulo,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w600),
                        ),
                        Text(
                          m == null ? 'Bluetooth, USB o apps' : m.artista,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 14, color: C.suave),
                        ),
                        const SizedBox(height: 8),
                        if (!e.permisoMusica)
                          BotonVidrio(
                            alto: 46,
                            radio: 14,
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            onTap: Sistema.pedirPermisoMusica,
                            child: const Text('Ver la canción que suena', style: TextStyle(fontSize: 14)),
                          )
                        else
                          Row(
                            children: [
                              BotonRedondo(
                                icono: Icons.skip_previous_rounded,
                                tam: 46,
                                etiqueta: 'Canción anterior',
                                onTap: () => Sistema.controlMusica('anterior'),
                              ),
                              const SizedBox(width: 12),
                              BotonRedondo(
                                icono: sonando ? Icons.pause_rounded : Icons.play_arrow_rounded,
                                tam: 56,
                                primario: true,
                                etiqueta: sonando ? 'Pausar' : 'Reproducir',
                                onTap: () => Sistema.controlMusica('play_pausa'),
                              ),
                              const SizedBox(width: 12),
                              BotonRedondo(
                                icono: Icons.skip_next_rounded,
                                tam: 46,
                                etiqueta: 'Canción siguiente',
                                onTap: () => Sistema.controlMusica('siguiente'),
                              ),
                            ],
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TarjetaRadio extends StatelessWidget {
  const _TarjetaRadio();

  @override
  Widget build(BuildContext context) {
    final animar = EstadoScope.of(context).animaciones;
    return Vidrio(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          const Row(
            children: [
              Mosaico(icono: Icons.radio_rounded, colores: G.naranja, tam: 44),
              SizedBox(width: 12),
              Expanded(child: Text('Radio FM', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600))),
            ],
          ),
          Ecualizador(barras: 12, alto: 28, activo: animar),
          BotonPrimario(
            alto: 54,
            radio: 16,
            padding: const EdgeInsets.symmetric(horizontal: 10),
            onTap: () => abrirVinculada(context, 'radio'),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [Icon(Icons.radio_rounded, size: 22), SizedBox(width: 8), Text('Abrir', style: TextStyle(fontSize: 18))],
            ),
          ),
        ],
      ),
    );
  }
}

class _BotonLlamada extends StatelessWidget {
  const _BotonLlamada({required this.texto, required this.colores, required this.colorTexto, required this.onTap});
  final String texto;
  final List<Color> colores;
  final Color colorTexto;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: Ink(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          gradient: LinearGradient(colors: colores),
          boxShadow: [BoxShadow(color: colores.last.withOpacity(0.35), blurRadius: 20, offset: const Offset(0, 8))],
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Icon(Icons.call_rounded, color: colorTexto, size: 26),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    texto,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 19, fontWeight: FontWeight.w700, color: colorTexto),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _TarjetaLlamar extends StatelessWidget {
  const _TarjetaLlamar({required this.irA});
  final ValueChanged<int> irA;

  @override
  Widget build(BuildContext context) {
    final e = EstadoScope.of(context);
    final primero = e.favoritos.isEmpty ? null : e.favoritos.first;
    return Vidrio(
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: 30,
            child: Row(
              children: [
                const Expanded(child: Etiqueta('Llamar rápido')),
                InkWell(
                  borderRadius: BorderRadius.circular(10),
                  onTap: () => irA(5),
                  child: const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    child: Text('Más', style: TextStyle(color: C.cian, fontWeight: FontWeight.w600, fontSize: 16)),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 4),
          Expanded(
            child: primero == null
                ? BotonVidrio(
                    alto: null,
                    radio: 18,
                    onTap: () => irA(5),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [Icon(Icons.person_add_alt_1_rounded), SizedBox(width: 8), Text('Agregar contacto')],
                    ),
                  )
                : _BotonLlamada(
                    texto: primero.nombre,
                    colores: const [Color(0xFF4ADE80), Color(0xFF16A34A)],
                    colorTexto: const Color(0xFF04130A),
                    onTap: () => llamar(context, primero.numero),
                  ),
          ),
          const SizedBox(height: 10),
          Expanded(
            child: _BotonLlamada(
              texto: 'ECU 911',
              colores: const [Color(0xFFF87171), Color(0xFFB91C1C)],
              colorTexto: Colors.white,
              onTap: () => llamar(context, '911'),
            ),
          ),
        ],
      ),
    );
  }
}

class _TarjetaRecordatorios extends StatelessWidget {
  const _TarjetaRecordatorios({required this.irA});
  final ValueChanged<int> irA;

  @override
  Widget build(BuildContext context) {
    final e = EstadoScope.of(context);
    final items = <(IconData, List<Color>, String)>[
      if (e.avisoCinturon) (Icons.airline_seat_recline_normal_rounded, G.ambar, 'Ponte el cinturón'),
      for (final r in e.recordatoriosDeHoy()) (Icons.notifications_active_rounded, G.violeta, r),
    ];
    return Vidrio(
      padding: const EdgeInsets.fromLTRB(18, 6, 10, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: 40,
            child: Row(
              children: [
                const Expanded(child: Etiqueta('Recordatorios')),
                IconButton(
                  tooltip: 'Escuchar avisos',
                  padding: EdgeInsets.zero,
                  onPressed: () => Voz.hablar(e.textoBienvenida()),
                  icon: const Icon(Icons.volume_up_rounded, size: 26),
                ),
                InkWell(
                  borderRadius: BorderRadius.circular(10),
                  onTap: () => irA(8),
                  child: const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    child: Text('Ver', style: TextStyle(color: C.cian, fontWeight: FontWeight.w600, fontSize: 16)),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: items.isEmpty
                ? const Center(child: Text('Sin recordatorios para hoy', style: TextStyle(color: C.suave, fontSize: 15)))
                : ListView(
                    padding: EdgeInsets.zero,
                    children: [
                      for (final it in items)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 4),
                          child: Row(
                            children: [
                              Mosaico(icono: it.$1, colores: it.$2, tam: 36),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  it.$3,
                                  maxLines: 2,
                                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                                ),
                              ),
                            ],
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
