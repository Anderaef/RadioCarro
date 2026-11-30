import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Colores base de la app.
class C {
  static const fondo = Color(0xFF070A14);
  static const texto = Color(0xFFF4F6FB);
  static const suave = Color(0xFFA9B1C6);
  static const tenue = Color(0xFF8C94A8);
  static const claro = Color(0xFFC9D0DC);
  static const cian = Color(0xFF22D3EE);
  static const ambar = Color(0xFFFFB547);
  static const vidrio = Color(0x0FFFFFFF);
  static const borde = Color(0x1FFFFFFF);
  static const boton = Color(0x14FFFFFF);
  static const panel = Color(0xFF111526);
}

/// Degradados de los íconos de cada sección.
class G {
  static const violeta = [Color(0xFF8B7CFF), Color(0xFF4F46E5)];
  static const verde = [Color(0xFF10B981), Color(0xFF047857)];
  static const naranja = [Color(0xFFF97316), Color(0xFFC2410C)];
  static const rosa = [Color(0xFFEC4899), Color(0xFFBE185D)];
  static const rojo = [Color(0xFFEF4444), Color(0xFFB91C1C)];
  static const verde2 = [Color(0xFF22C55E), Color(0xFF15803D)];
  static const cian = [Color(0xFF06B6D4), Color(0xFF0E7490)];
  static const gris = [Color(0xFF64748B), Color(0xFF334155)];
  static const ambar = [Color(0xFFFFB547), Color(0xFFF97316)];
  static const azul = [Color(0xFF3B82F6), Color(0xFF1D4ED8)];
}

const List<String> diasSemana = ['lunes', 'martes', 'miércoles', 'jueves', 'viernes', 'sábado', 'domingo'];
const List<String> diasCortos = ['lun', 'mar', 'mié', 'jue', 'vie', 'sáb', 'dom'];
const List<String> meses = [
  'enero', 'febrero', 'marzo', 'abril', 'mayo', 'junio',
  'julio', 'agosto', 'septiembre', 'octubre', 'noviembre', 'diciembre',
];
const List<String> mesesCortos = ['ene', 'feb', 'mar', 'abr', 'may', 'jun', 'jul', 'ago', 'sep', 'oct', 'nov', 'dic'];

String mayuscula(String t) => t.isEmpty ? t : t[0].toUpperCase() + t.substring(1);

String horaTexto(DateTime d, [bool h24 = true]) {
  final m = d.minute.toString().padLeft(2, '0');
  if (h24) return '${d.hour.toString().padLeft(2, '0')}:$m';
  final h = d.hour % 12 == 0 ? 12 : d.hour % 12;
  return '$h:$m';
}

/// Número con punto de miles y coma decimal: 124.300 · 32,4
String numeroEs(num valor, {int decimales = 0}) {
  final negativo = valor < 0;
  final texto = valor.abs().toStringAsFixed(decimales);
  final partes = texto.split('.');
  final entero = partes[0];
  final buffer = StringBuffer();
  for (var i = 0; i < entero.length; i++) {
    if (i > 0 && (entero.length - i) % 3 == 0) buffer.write('.');
    buffer.write(entero[i]);
  }
  final dec = partes.length > 1 ? ',${partes[1]}' : '';
  return '${negativo ? '-' : ''}$buffer$dec';
}

String dinero(num valor) => '\$ ${numeroEs(valor, decimales: 2)}';

String fechaLarga(DateTime d) => mayuscula('${diasSemana[d.weekday - 1]}, ${d.day} de ${meses[d.month - 1]}');

String fechaCorta(DateTime d) => '${diasCortos[d.weekday - 1]} ${d.day} ${mesesCortos[d.month - 1]}';

String fechaNumerica(DateTime d) =>
    '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';

String tiempo(Duration d) {
  final m = d.inMinutes;
  final s = d.inSeconds % 60;
  return '$m:${s.toString().padLeft(2, '0')}';
}

String nombreArchivo(String ruta) => ruta.split(RegExp(r'[\\/]')).last;

/// Fondo oscuro con los brillos morado y celeste.
class Fondo extends StatelessWidget {
  const Fondo({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        const ColoredBox(color: C.fondo),
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: RadialGradient(
              center: Alignment(-0.76, -0.84),
              radius: 1.1,
              colors: [Color(0x617C5CFF), Color(0x007C5CFF)],
            ),
          ),
        ),
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: RadialGradient(
              center: Alignment(0.84, 0.9),
              radius: 1.0,
              colors: [Color(0x3D22D3EE), Color(0x0022D3EE)],
            ),
          ),
        ),
        child,
      ],
    );
  }
}

/// Tarjeta tipo vidrio.
class Vidrio extends StatelessWidget {
  const Vidrio({super.key, required this.child, this.padding = const EdgeInsets.all(22), this.radio = 28});
  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radio;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: C.vidrio,
        borderRadius: BorderRadius.circular(radio),
        border: Border.all(color: C.borde),
      ),
      child: child,
    );
  }
}

/// Texto pequeño en mayúsculas para los títulos de las tarjetas.
class Etiqueta extends StatelessWidget {
  const Etiqueta(this.texto, {super.key});
  final String texto;

  @override
  Widget build(BuildContext context) {
    return Text(
      texto.toUpperCase(),
      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, letterSpacing: 1.6, color: C.suave),
    );
  }
}

/// Ícono dentro de un cuadrito de color, como los de un celular.
class Mosaico extends StatelessWidget {
  const Mosaico({super.key, required this.icono, required this.colores, this.tam = 46, this.brillo = false});
  final IconData icono;
  final List<Color> colores;
  final double tam;
  final bool brillo;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: tam,
      height: tam,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(tam * 0.32),
        gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: colores),
        boxShadow: brillo ? [BoxShadow(color: colores.first.withOpacity(0.7), blurRadius: tam * 0.5)] : null,
      ),
      child: Icon(icono, color: Colors.white, size: tam * 0.52),
    );
  }
}

/// Botón con fondo de vidrio.
class BotonVidrio extends StatelessWidget {
  const BotonVidrio({
    super.key,
    required this.child,
    required this.onTap,
    this.alto = 52,
    this.ancho,
    this.radio = 16,
    this.padding = const EdgeInsets.symmetric(horizontal: 18),
    this.color = C.boton,
    this.borde = C.borde,
  });

  final Widget child;
  final VoidCallback? onTap;
  final double? alto;
  final double? ancho;
  final double radio;
  final EdgeInsetsGeometry padding;
  final Color color;
  final Color borde;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: alto,
      width: ancho,
      child: Material(
        color: Colors.transparent,
        child: Ink(
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(radio),
            border: Border.all(color: borde),
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(radio),
            onTap: onTap,
            child: Padding(
              padding: padding,
              child: DefaultTextStyle.merge(
                style: const TextStyle(color: C.texto, fontSize: 15, fontWeight: FontWeight.w600),
                child: IconTheme.merge(
                  data: const IconThemeData(color: C.texto, size: 22),
                  child: Center(child: child),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Barras animadas tipo ecualizador.
class Ecualizador extends StatefulWidget {
  const Ecualizador({
    super.key,
    this.barras = 14,
    this.alto = 40,
    this.activo = true,
    this.repartir = true,
    this.ancho = 4,
    this.separacion = 5,
  });

  final int barras;
  final double alto;
  final bool activo;
  final bool repartir;
  final double ancho;
  final double separacion;

  @override
  State<Ecualizador> createState() => _EcualizadorState();
}

class _EcualizadorState extends State<Ecualizador> {
  // Las barras cambian 8 veces por segundo con un temporizador: se ve igual de vivo
  // pero gasta mucho menos que una animación a 60 cuadros por segundo.
  final ValueNotifier<int> _paso = ValueNotifier<int>(0);
  Timer? _t;
  bool _visible = true;

  void _ajustar() {
    final quieto = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    final mover = widget.activo && !quieto && _visible;
    if (mover && _t == null) {
      _t = Timer.periodic(const Duration(milliseconds: 125), (_) => _paso.value++);
    } else if (!mover && _t != null) {
      _t?.cancel();
      _t = null;
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _visible = TickerMode.of(context);
    _ajustar();
  }

  @override
  void didUpdateWidget(covariant Ecualizador oldWidget) {
    super.didUpdateWidget(oldWidget);
    _ajustar();
  }

  @override
  void dispose() {
    _t?.cancel();
    _paso.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final w = widget;
    final anchoMin = w.barras * w.ancho + (w.barras - 1) * w.separacion;
    return ExcludeSemantics(
      child: RepaintBoundary(
        child: LayoutBuilder(
          builder: (context, c) => SizedBox(
            height: w.alto,
            width: w.repartir && c.hasBoundedWidth ? c.maxWidth : anchoMin,
            child: CustomPaint(
            painter: _PintorEcualizador(
              paso: _paso,
              barras: w.barras,
              ancho: w.ancho,
              separacion: w.separacion,
              repartir: w.repartir,
              activo: w.activo,
            ),
          ),
        ),
        ),
      ),
    );
  }
}

class _PintorEcualizador extends CustomPainter {
  _PintorEcualizador({
    required this.paso,
    required this.barras,
    required this.ancho,
    required this.separacion,
    required this.repartir,
    required this.activo,
  }) : super(repaint: paso);

  final ValueNotifier<int> paso;
  final int barras;
  final double ancho;
  final double separacion;
  final bool repartir;
  final bool activo;

  @override
  void paint(Canvas canvas, Size size) {
    if (barras <= 0) return;
    final hueco = repartir && barras > 1 ? (size.width - barras * ancho) / (barras - 1) : separacion;
    final pintura = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [C.cian, Color(0xFF8B7CFF)],
      ).createShader(Offset.zero & size);
    final t = paso.value;
    for (var i = 0; i < barras; i++) {
      final base = 0.45 + 0.55 * ((i * 37) % 10) / 10;
      final fase = (t * 0.11 + i * 0.13) * 2 * math.pi;
      final f = activo ? 0.3 + 0.7 * (0.5 + 0.5 * math.sin(fase)) : 0.35;
      final alto = size.height * base * f;
      final x = i * (ancho + hueco);
      canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTWH(x, size.height - alto, ancho, alto), const Radius.circular(2)),
        pintura,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _PintorEcualizador old) =>
      old.barras != barras || old.ancho != ancho || old.separacion != separacion || old.repartir != repartir || old.activo != activo;
}

class ConReloj extends StatefulWidget {
  const ConReloj({super.key, required this.builder, this.cada = const Duration(seconds: 10)});
  final Widget Function(BuildContext context, DateTime ahora) builder;
  final Duration cada;

  @override
  State<ConReloj> createState() => _ConRelojState();
}

class _ConRelojState extends State<ConReloj> {
  DateTime _ahora = DateTime.now();
  Timer? _t;
  bool _activo = true;

  @override
  void initState() {
    super.initState();
    _t = Timer.periodic(widget.cada, (_) {
      // Si la página no se ve, no se redibuja (ahorra memoria y batería).
      if (mounted && _activo) setState(() => _ahora = DateTime.now());
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final activo = TickerMode.of(context);
    if (activo && !_activo) _ahora = DateTime.now();
    _activo = activo;
  }

  @override
  void dispose() {
    _t?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(context, _ahora);
}
