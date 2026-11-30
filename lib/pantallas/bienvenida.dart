import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../camioneta.dart';
import '../comunes.dart';
import '../estado.dart';
import '../tema.dart';
import '../voz.dart';

/// Pantalla que sale al encender la camioneta: la camioneta entra, prende las luces,
/// saluda en voz alta y muestra los avisos del día.
class PantallaBienvenida extends StatefulWidget {
  const PantallaBienvenida({super.key, required this.alTerminar});
  final VoidCallback alTerminar;

  @override
  State<PantallaBienvenida> createState() => _PantallaBienvenidaState();
}

class _PantallaBienvenidaState extends State<PantallaBienvenida> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 2600));
  // Tramos de la animación (0 a 1).
  late final Animation<double> _entrada =
      CurvedAnimation(parent: _c, curve: const Interval(0, 0.55, curve: Curves.easeOutCubic));
  late final Animation<double> _textos = CurvedAnimation(parent: _c, curve: const Interval(0.5, 0.8, curve: Curves.easeOut));
  late final Animation<double> _chips = CurvedAnimation(parent: _c, curve: const Interval(0.68, 1, curve: Curves.easeOut));
  late final Animation<Offset> _subir =
      Tween<Offset>(begin: const Offset(0, 0.3), end: Offset.zero).animate(_textos);
  Timer? _cierre;
  bool _cerrado = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      final e = EstadoScope.leer(context);
      final quieto = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
      if (e.animaciones && !quieto) {
        unawaited(_c.forward());
      } else {
        _c.value = 1;
      }
      await Future<void>.delayed(const Duration(milliseconds: 1200));
      if (!mounted) return;
      unawaited(Voz.hablar(e.textoBienvenida()));
    });
    // Al terminar la animación pasa solo al inicio (la voz sigue hablando allá).
    _cierre = Timer(const Duration(milliseconds: 4500), _terminar);
  }

  void _terminar() {
    if (_cerrado) return;
    _cerrado = true;
    _cierre?.cancel();
    widget.alTerminar();
  }

  @override
  void dispose() {
    _cierre?.cancel();
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final e = EstadoScope.of(context);
    final tam = MediaQuery.sizeOf(context);
    final ancho = math.min(700.0, tam.width * 0.55);
    final clima = e.clima;
    final avisos = <(IconData, String, Color)>[
      if (e.avisoCinturon) (Icons.airline_seat_recline_normal_rounded, 'Ponte el cinturón', C.ambar),
      if (clima != null) (clima.icono, '${clima.temperatura.round()}° · ${clima.descripcion} en ${e.ciudad}', C.claro),
      for (final r in e.recordatoriosDeHoy()) (Icons.notifications_active_rounded, r, C.texto),
    ];

    final entrada = _entrada;
    final textos = _textos;
    final chips = _chips;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _terminar,
      child: Stack(
        children: [
          Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Camioneta entrando por la izquierda, con su carretera
                  SizedBox(
                    width: ancho + 200,
                    height: math.min(260.0, ancho / 3 + 30),
                    child: AnimatedBuilder(
                      animation: _c,
                      builder: (context, _) {
                        final luces = _c.value > 0.5;
                        final dx = (1 - entrada.value) * -(tam.width * 0.7);
                        return Stack(
                          alignment: Alignment.bottomCenter,
                          children: [
                            Positioned(
                              left: 0,
                              right: 0,
                              bottom: 8,
                              height: 6,
                              child: _Carretera(desplazamiento: entrada.value),
                            ),
                            Positioned(
                              bottom: 10,
                              width: ancho,
                              child: Transform.translate(
                                offset: Offset(dx, 0),
                                child: RepaintBoundary(
                                  child: VistaCamioneta(
                                    luces: luces,
                                    color: e.colorCamioneta,
                                    foto: e.fotoCamioneta,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 14),
                  FadeTransition(
                    opacity: textos,
                    child: SlideTransition(
                      position: _subir,
                      child: Column(
                        children: [
                          Text(
                            '${AppState.saludo()}, ${e.nombre}',
                            textAlign: TextAlign.center,
                            style: const TextStyle(fontSize: 58, fontWeight: FontWeight.w700, letterSpacing: -0.5),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            fechaLarga(DateTime.now()).toUpperCase(),
                            style: const TextStyle(fontSize: 18, letterSpacing: 2.4, fontWeight: FontWeight.w600, color: C.acento),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  FadeTransition(
                    opacity: chips,
                    child: Wrap(
                      spacing: 12,
                      runSpacing: 12,
                      alignment: WrapAlignment.center,
                      children: [
                        for (final a in avisos) _Aviso(icono: a.$1, texto: a.$2, color: a.$3),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const Positioned(
            right: 24,
            bottom: 16,
            child: IgnorePointer(
              child: Text(
                'Mi Radio · creado por Anderaef',
                style: TextStyle(fontSize: 13, letterSpacing: 0.6, color: Color(0x80FFFFFF)),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Línea de carretera que se mueve mientras la camioneta entra.
class _Carretera extends StatelessWidget {
  const _Carretera({required this.desplazamiento});
  final double desplazamiento;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(painter: _PintorCarretera(desplazamiento));
  }
}

class _PintorCarretera extends CustomPainter {
  _PintorCarretera(this.d);
  final double d;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect, const Radius.circular(3)),
      Paint()
        ..shader = const LinearGradient(
          colors: [Color(0x00FFFFFF), Color(0x40FFFFFF), Color(0x00FFFFFF)],
        ).createShader(rect),
    );
    final linea = Paint()
      ..color = const Color(0x99FFD66E)
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    final inicio = -(d * 400) % 60;
    for (double x = inicio; x < size.width; x += 60) {
      canvas.drawLine(Offset(x, size.height / 2), Offset(x + 30, size.height / 2), linea);
    }
  }

  @override
  bool shouldRepaint(covariant _PintorCarretera oldDelegate) => oldDelegate.d != d;
}

class _Aviso extends StatelessWidget {
  const _Aviso({required this.icono, required this.texto, required this.color});
  final IconData icono;
  final String texto;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 56,
      padding: const EdgeInsets.symmetric(horizontal: 22),
      decoration: BoxDecoration(
        color: C.vidrio,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withOpacity(0.55)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icono, color: color, size: 24),
          const SizedBox(width: 10),
          Text(texto, style: TextStyle(fontSize: 19, fontWeight: FontWeight.w600, color: color)),
        ],
      ),
    );
  }
}
