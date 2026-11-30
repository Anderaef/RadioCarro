import 'dart:io';

import 'package:flutter/material.dart';

class ColoresCamioneta {
  static const List<String> nombres = ['Rojo', 'Plata', 'Blanco', 'Negro', 'Azul'];
  static const List<List<Color>> tonos = [
    [Color(0xFFFF8A8A), Color(0xFFD62828), Color(0xFF6E0F14)],
    [Color(0xFFEEF1F6), Color(0xFFAEB6C2), Color(0xFF5E6775)],
    [Color(0xFFFFFFFF), Color(0xFFE3E7ED), Color(0xFF9AA3B0)],
    [Color(0xFF6B7280), Color(0xFF2B303A), Color(0xFF0E1117)],
    [Color(0xFF93C5FD), Color(0xFF2563EB), Color(0xFF1E3A8A)],
  ];
}

/// Muestra la foto de la camioneta si hay una; si no, el dibujo.
class VistaCamioneta extends StatelessWidget {
  const VistaCamioneta({
    super.key,
    required this.luces,
    required this.color,
    this.foto,
    this.brilloPiso = true,
  });

  final bool luces;
  final int color;
  final String? foto;
  final bool brilloPiso;

  @override
  Widget build(BuildContext context) {
    final ruta = foto;
    if (ruta != null && File(ruta).existsSync()) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: Image.file(File(ruta), fit: BoxFit.contain),
      );
    }
    return Camioneta(luces: luces, color: color, brilloPiso: brilloPiso);
  }
}

/// Dibujo de una camioneta doble cabina de los años 2000, vista de lado.
class Camioneta extends StatelessWidget {
  const Camioneta({super.key, required this.luces, required this.color, this.brilloPiso = true});
  final bool luces;
  final int color;
  final bool brilloPiso;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Dibujo de tu camioneta Chevrolet',
      child: AspectRatio(
        aspectRatio: 3,
        child: CustomPaint(painter: _Pintor(luces, color, brilloPiso)),
      ),
    );
  }
}

class _Pintor extends CustomPainter {
  _Pintor(this.luces, this.color, this.brilloPiso);
  final bool luces;
  final int color;
  final bool brilloPiso;

  @override
  void paint(Canvas canvas, Size size) {
    final esc = size.width / 600;
    canvas.save();
    canvas.scale(esc, esc);
    final tonos = ColoresCamioneta.tonos[(color >= 0 && color < ColoresCamioneta.tonos.length) ? color : 0];

    if (brilloPiso) {
      final r = Rect.fromCenter(center: const Offset(280, 174), width: 600, height: 48);
      canvas.drawOval(
        r,
        Paint()..shader = const RadialGradient(colors: [Color(0xB3000000), Color(0x00000000)]).createShader(r),
      );
    }
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(276, 172), width: 460, height: 12),
      Paint()..color = const Color(0x99000000),
    );

    if (luces) {
      final haz = Path()
        ..moveTo(520, 92)
        ..lineTo(600, 58)
        ..lineTo(600, 142)
        ..lineTo(520, 102)
        ..close();
      canvas.drawPath(
        haz,
        Paint()
          ..shader = const LinearGradient(colors: [Color(0xD9FFE3A3), Color(0x00FFB547)])
              .createShader(const Rect.fromLTRB(520, 58, 600, 142)),
      );
    }

    final cuerpo = Path()
      ..moveTo(30, 82)
      ..lineTo(215, 82)
      ..lineTo(215, 50)
      ..quadraticBezierTo(216, 42, 226, 42)
      ..lineTo(328, 42)
      ..quadraticBezierTo(336, 42, 342, 48)
      ..lineTo(374, 80)
      ..lineTo(498, 86)
      ..quadraticBezierTo(516, 88, 520, 98)
      ..lineTo(522, 134)
      ..quadraticBezierTo(522, 140, 516, 140)
      ..lineTo(456, 140)
      ..arcToPoint(const Offset(384, 140), radius: const Radius.circular(36), clockwise: false)
      ..lineTo(156, 140)
      ..arcToPoint(const Offset(84, 140), radius: const Radius.circular(36), clockwise: false)
      ..lineTo(36, 140)
      ..quadraticBezierTo(30, 140, 30, 134)
      ..close();
    canvas.drawPath(
      cuerpo,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: tonos,
          stops: const [0, 0.55, 1],
        ).createShader(const Rect.fromLTRB(0, 42, 600, 140)),
    );

    // Baranda del balde y separación con la cabina
    canvas.drawRect(const Rect.fromLTWH(30, 82, 185, 7), Paint()..color = const Color(0x47000000));
    canvas.drawLine(
      const Offset(215, 82),
      const Offset(215, 138),
      Paint()
        ..strokeWidth = 2
        ..color = const Color(0x59000000),
    );

    // Ventanas
    final vidrio = Paint()..color = const Color(0xFF141A2A);
    canvas.drawPath(
      Path()
        ..moveTo(228, 52)
        ..lineTo(282, 52)
        ..lineTo(282, 78)
        ..lineTo(222, 78)
        ..lineTo(222, 58)
        ..quadraticBezierTo(222, 52, 228, 52)
        ..close(),
      vidrio,
    );
    canvas.drawPath(
      Path()
        ..moveTo(292, 52)
        ..lineTo(330, 52)
        ..quadraticBezierTo(334, 52, 338, 56)
        ..lineTo(360, 78)
        ..lineTo(292, 78)
        ..close(),
      vidrio,
    );
    canvas.drawPath(
      Path()
        ..moveTo(232, 56)
        ..lineTo(250, 56)
        ..lineTo(240, 76)
        ..lineTo(228, 76)
        ..close(),
      Paint()..color = const Color(0x1FFFFFFF),
    );
    canvas.drawPath(
      Path()
        ..moveTo(300, 56)
        ..lineTo(314, 56)
        ..lineTo(306, 76)
        ..lineTo(296, 76)
        ..close(),
      Paint()..color = const Color(0x17FFFFFF),
    );

    // Línea del costado y puertas
    canvas.drawLine(
      const Offset(38, 106),
      const Offset(514, 106),
      Paint()
        ..strokeWidth = 1.5
        ..color = const Color(0x66FFFFFF),
    );
    final puerta = Paint()
      ..strokeWidth = 1.5
      ..color = const Color(0x59000000);
    canvas.drawLine(const Offset(287, 80), const Offset(287, 136), puerta);
    canvas.drawLine(const Offset(366, 82), const Offset(366, 132), puerta);

    final oscuro = Paint()..color = const Color(0xFF1F242D);
    canvas.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(262, 94, 16, 4), const Radius.circular(2)), oscuro);
    canvas.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(340, 94, 16, 4), const Radius.circular(2)), oscuro);
    canvas.drawPath(
      Path()
        ..moveTo(356, 70)
        ..lineTo(372, 68)
        ..lineTo(374, 80)
        ..lineTo(358, 81)
        ..close(),
      oscuro,
    );

    // Parrilla y defensas
    canvas.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTWH(514, 106, 8, 20), const Radius.circular(2)),
      Paint()..color = const Color(0xFF11151C),
    );
    final defensa = Paint()..color = const Color(0xFF2B303A);
    canvas.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(500, 128, 28, 12), const Radius.circular(3)), defensa);
    canvas.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(22, 128, 20, 12), const Radius.circular(3)), defensa);

    // Faro y stop
    if (luces) {
      canvas.drawCircle(
        const Offset(512, 96),
        16,
        Paint()
          ..color = const Color(0x66FFE3A3)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10),
      );
      canvas.drawCircle(
        const Offset(34, 98),
        12,
        Paint()
          ..color = const Color(0x66FF4D4D)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8),
      );
    }
    canvas.drawPath(
      Path()
        ..moveTo(500, 90)
        ..lineTo(518, 94)
        ..quadraticBezierTo(521, 98, 518, 102)
        ..lineTo(502, 101)
        ..close(),
      Paint()..color = luces ? const Color(0xFFFFF1CC) : const Color(0xFFC7CCD4),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTWH(30, 88, 8, 20), const Radius.circular(2)),
      Paint()..color = luces ? const Color(0xFFFF4D4D) : const Color(0xFF6E2A2A),
    );

    // Guardafangos y ruedas
    final guardafango = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 7
      ..color = const Color(0xFF1F242D);
    canvas.drawPath(
      Path()
        ..moveTo(78, 140)
        ..arcToPoint(const Offset(162, 140), radius: const Radius.circular(42)),
      guardafango,
    );
    canvas.drawPath(
      Path()
        ..moveTo(378, 140)
        ..arcToPoint(const Offset(462, 140), radius: const Radius.circular(42)),
      guardafango,
    );
    for (final x in const [120.0, 420.0]) {
      canvas.drawCircle(Offset(x, 142), 30, Paint()..color = const Color(0xFF0A0D14));
      canvas.drawCircle(Offset(x, 142), 18, Paint()..color = const Color(0xFF7A8494));
      canvas.drawCircle(
        Offset(x, 142),
        18,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = const Color(0xFFC9D0DA),
      );
      canvas.drawCircle(Offset(x, 142), 6, Paint()..color = const Color(0xFF2A313B));
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _Pintor oldDelegate) =>
      oldDelegate.luces != luces || oldDelegate.color != color || oldDelegate.brilloPiso != brilloPiso;
}
