import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'estado.dart';

/// Colores del paisaje para cada momento del día.
class _Paleta {
  const _Paleta({
    required this.cielo1,
    required this.cielo2,
    required this.monte1,
    required this.monte2,
    required this.monte3,
    required this.suelo,
    required this.estrellas,
    required this.sol,
    required this.astro,
    required this.nubes,
  });

  final Color cielo1;
  final Color cielo2;
  final Color monte1;
  final Color monte2;
  final Color monte3;
  final Color suelo;
  final double estrellas;
  final bool sol; // true = sol, false = luna
  final Offset astro; // posición en un lienzo de 1240 x 360
  final double nubes;
}

// Colores apagados, como un paisaje visto a través del parabrisas de noche.
const Map<Momento, _Paleta> _paletas = {
  Momento.noche: _Paleta(
    cielo1: Color(0xFF06070A),
    cielo2: Color(0xFF161A22),
    monte1: Color(0xFF1F232B),
    monte2: Color(0xFF181B21),
    monte3: Color(0xFF111317),
    suelo: Color(0xFF0C0D0F),
    estrellas: 0.8,
    sol: false,
    astro: Offset(1010, 70),
    nubes: 0.08,
  ),
  Momento.amanecer: _Paleta(
    cielo1: Color(0xFF1C1F27),
    cielo2: Color(0xFF8C6A4C),
    monte1: Color(0xFF3B3531),
    monte2: Color(0xFF2B2724),
    monte3: Color(0xFF1D1B1A),
    suelo: Color(0xFF141312),
    estrellas: 0.2,
    sol: true,
    astro: Offset(330, 230),
    nubes: 0.25,
  ),
  Momento.dia: _Paleta(
    cielo1: Color(0xFF3B5368),
    cielo2: Color(0xFF8DA1AE),
    monte1: Color(0xFF4C584F),
    monte2: Color(0xFF39443C),
    monte3: Color(0xFF29312B),
    suelo: Color(0xFF1B201D),
    estrellas: 0,
    sol: true,
    astro: Offset(930, 80),
    nubes: 0.45,
  ),
  Momento.atardecer: _Paleta(
    cielo1: Color(0xFF201C22),
    cielo2: Color(0xFF9A5C38),
    monte1: Color(0xFF3D2E29),
    monte2: Color(0xFF2D2320),
    monte3: Color(0xFF1E1816),
    suelo: Color(0xFF151110),
    estrellas: 0.1,
    sol: true,
    astro: Offset(1050, 210),
    nubes: 0.3,
  ),
};

/// Paisaje de montaña con carretera que cambia con la hora del día.
/// Se dibuja una vez y solo se vuelve a dibujar si cambia el momento del día.
class Paisaje extends StatelessWidget {
  const Paisaje({super.key, required this.momento, required this.animar});
  final Momento momento;
  final bool animar;

  @override
  Widget build(BuildContext context) {
    final p = _paletas[momento]!;
    return Stack(
      fit: StackFit.expand,
      children: [
        RepaintBoundary(child: CustomPaint(painter: _Cielo(p))),
        _Nubes(paleta: p, animar: animar),
        RepaintBoundary(child: CustomPaint(painter: _Montes(p))),
      ],
    );
  }
}

/// Escala el lienzo de 1240 x 360 para cubrir el espacio disponible.
void _ajustar(Canvas canvas, Size size) {
  final esc = math.max(size.width / 1240, size.height / 360);
  canvas.translate((size.width - 1240 * esc) / 2, (size.height - 360 * esc) / 2);
  canvas.scale(esc, esc);
}

final List<Offset> _posEstrellas = () {
  final r = math.Random(7);
  return List<Offset>.generate(36, (_) => Offset(10 + r.nextDouble() * 1220, 8 + r.nextDouble() * 170));
}();

class _Cielo extends CustomPainter {
  _Cielo(this.p);
  final _Paleta p;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [p.cielo1, p.cielo2],
        ).createShader(Offset.zero & size),
    );
    canvas.save();
    _ajustar(canvas, size);
    if (p.estrellas > 0) {
      final pintura = Paint()..color = Colors.white.withOpacity(0.85 * p.estrellas);
      for (var i = 0; i < _posEstrellas.length; i++) {
        canvas.drawCircle(_posEstrellas[i], i % 5 == 0 ? 1.6 : 1.0, pintura);
      }
    }
    final halo = Rect.fromCircle(center: p.astro, radius: p.sol ? 90 : 70);
    canvas.drawCircle(
      p.astro,
      halo.width / 2,
      Paint()
        ..shader = RadialGradient(colors: [
          const Color(0xFFFFD58A).withOpacity(p.sol ? 0.45 : 0.18),
          const Color(0x00FFD58A),
        ]).createShader(halo),
    );
    if (p.sol) {
      canvas.drawCircle(p.astro, 30, Paint()..color = const Color(0xFFFFC04D));
    } else {
      canvas.drawCircle(p.astro, 24, Paint()..color = const Color(0xFFE8E3D3));
      canvas.drawCircle(p.astro.translate(9, -6), 21, Paint()..color = p.cielo1);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _Cielo oldDelegate) => oldDelegate.p != p;
}

class _Nubes extends StatefulWidget {
  const _Nubes({required this.paleta, required this.animar});
  final _Paleta paleta;
  final bool animar;

  @override
  State<_Nubes> createState() => _NubesState();
}

class _NubesState extends State<_Nubes> {
  // Las nubes avanzan medio píxel 4 veces por segundo (casi no gasta).
  final ValueNotifier<double> _x = ValueNotifier<double>(0);
  Timer? _t;
  double _direccion = 1;
  bool _visible = true;

  void _ajustarAnimacion() {
    final quieto = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    final mover = widget.animar && !quieto && _visible && widget.paleta.nubes > 0;
    if (mover && _t == null) {
      _t = Timer.periodic(const Duration(milliseconds: 250), (_) {
        var x = _x.value + 0.5 * _direccion;
        if (x > 50 || x < -50) {
          _direccion = -_direccion;
          x = x.clamp(-50, 50).toDouble();
        }
        _x.value = x;
      });
    } else if (!mover && _t != null) {
      _t?.cancel();
      _t = null;
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _visible = TickerMode.of(context);
    _ajustarAnimacion();
  }

  @override
  void didUpdateWidget(covariant _Nubes oldWidget) {
    super.didUpdateWidget(oldWidget);
    _ajustarAnimacion();
  }

  @override
  void dispose() {
    _t?.cancel();
    _x.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Las nubes se dibujan una sola vez; el temporizador solo las desplaza.
    final nubes = RepaintBoundary(child: CustomPaint(painter: _PintorNubes(widget.paleta.nubes)));
    return ValueListenableBuilder<double>(
      valueListenable: _x,
      child: nubes,
      builder: (context, x, hijo) => Transform.translate(offset: Offset(x, 0), child: hijo),
    );
  }
}

class _PintorNubes extends CustomPainter {
  _PintorNubes(this.opacidad);
  final double opacidad;

  @override
  void paint(Canvas canvas, Size size) {
    if (opacidad <= 0) return;
    canvas.save();
    _ajustar(canvas, size);
    final pintura = Paint()..color = Colors.white.withOpacity(0.9 * opacidad);
    void nube(double x, double y, double e) {
      canvas.drawOval(Rect.fromCenter(center: Offset(x, y), width: 120 * e, height: 44 * e), pintura);
      canvas.drawOval(Rect.fromCenter(center: Offset(x - 34 * e, y + 6 * e), width: 76 * e, height: 36 * e), pintura);
      canvas.drawOval(Rect.fromCenter(center: Offset(x + 38 * e, y + 6 * e), width: 84 * e, height: 34 * e), pintura);
      canvas.drawOval(Rect.fromCenter(center: Offset(x + 6 * e, y - 14 * e), width: 68 * e, height: 40 * e), pintura);
    }

    nube(250, 70, 0.8);
    nube(620, 50, 1.0);
    nube(880, 120, 0.6);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _PintorNubes oldDelegate) => oldDelegate.opacidad != opacidad;
}

class _Montes extends CustomPainter {
  _Montes(this.p);
  final _Paleta p;

  Path _sierra(List<double> puntos) {
    final camino = Path()..moveTo(puntos[0], puntos[1]);
    for (var i = 2; i < puntos.length; i += 2) {
      camino.lineTo(puntos[i], puntos[i + 1]);
    }
    camino
      ..lineTo(1240, 360)
      ..lineTo(0, 360)
      ..close();
    return camino;
  }

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    _ajustar(canvas, size);
    canvas.drawPath(
      _sierra(const [0, 250, 90, 190, 170, 225, 280, 140, 380, 215, 470, 170, 560, 232, 660, 150, 760, 210, 860, 160, 960, 222, 1060, 175, 1160, 215, 1240, 185]),
      Paint()..color = p.monte1,
    );
    canvas.drawPath(
      _sierra(const [0, 280, 120, 225, 230, 262, 340, 205, 460, 268, 580, 222, 700, 270, 820, 230, 940, 276, 1060, 232, 1170, 266, 1240, 240]),
      Paint()..color = p.monte2,
    );
    canvas.drawPath(
      _sierra(const [0, 305, 160, 268, 300, 296, 450, 262, 620, 300, 780, 272, 940, 302, 1100, 276, 1240, 296]),
      Paint()..color = p.monte3,
    );
    canvas.drawRect(const Rect.fromLTWH(-200, 318, 1640, 60), Paint()..color = p.suelo);
    const carretera = Rect.fromLTWH(-200, 326, 1640, 60);
    canvas.drawRect(
      carretera,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF2A2F3A), Color(0xFF14171E)],
        ).createShader(carretera),
    );
    final linea = Paint()
      ..color = const Color(0xCCFFD66E)
      ..strokeWidth = 3;
    for (double x = -200; x < 1440; x += 60) {
      canvas.drawLine(Offset(x, 343), Offset(x + 34, 343), linea);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _Montes oldDelegate) => oldDelegate.p != p;
}
