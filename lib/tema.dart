import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Colores base: estilo tablero de carro (negro mate, ámbar y blanco cálido).
class C {
  static const fondo = Color(0xFF0B0C0E);
  static const texto = Color(0xFFF2EFE8);
  static const suave = Color(0xFF9A9DA3);
  static const tenue = Color(0xFF6E7178);
  static const claro = Color(0xFFC8C8C6);
  static const acento = Color(0xFFFFB020); // ámbar de tablero
  static const ambar = Color(0xFFFFC15A);
  static const vidrio = Color(0xFF15171A); // relleno de los paneles
  static const borde = Color(0xFF2A2D33);
  static const boton = Color(0xFF1D1F23);
  static const panel = Color(0xFF15171A);
  static const linea = Color(0xFF24272C);
}

/// Color del ícono de cada sección (sobre un cuadro oscuro, sin degradados).
class G {
  static const ambar = [Color(0xFFFFB020), Color(0xFFFFB020)];
  static const naranja = ambar;
  static const rosa = ambar;
  static const violeta = [Color(0xFFE9E6DF), Color(0xFFE9E6DF)];
  static const verde = [Color(0xFF4CC38A), Color(0xFF4CC38A)];
  static const verde2 = verde;
  static const rojo = [Color(0xFFFF5A4E), Color(0xFFFF5A4E)];
  static const azul = [Color(0xFF5AA9FF), Color(0xFF5AA9FF)];
  static const gris = [Color(0xFFA0A4AB), Color(0xFFA0A4AB)];
}

/// Fuente angosta para los números grandes (reloj, temperatura), como en un tablero.
const String fuenteNumeros = 'sans-serif-condensed';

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

/// Fondo negro mate, apenas más claro arriba.
class Fondo extends StatelessWidget {
  const Fondo({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF131417), C.fondo],
        ),
      ),
      child: child,
    );
  }
}

/// Panel sólido con borde fino.
class Vidrio extends StatelessWidget {
  const Vidrio({super.key, required this.child, this.padding = const EdgeInsets.all(22), this.radio = 14});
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

/// Título pequeño en mayúsculas con una rayita ámbar, como los rótulos de un tablero.
class Etiqueta extends StatelessWidget {
  const Etiqueta(this.texto, {super.key});
  final String texto;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(width: 3, height: 13, color: C.acento),
        const SizedBox(width: 8),
        Flexible(
          child: Text(
            texto.toUpperCase(),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, letterSpacing: 1.8, color: C.suave),
          ),
        ),
      ],
    );
  }
}

/// Ícono en un cuadro oscuro con el color de su sección.
class Mosaico extends StatelessWidget {
  const Mosaico({super.key, required this.icono, required this.colores, this.tam = 46, this.brillo = false});
  final IconData icono;
  final List<Color> colores;
  final double tam;
  final bool brillo; // resaltado (por ejemplo, la página activa)

  @override
  Widget build(BuildContext context) {
    return Container(
      width: tam,
      height: tam,
      decoration: BoxDecoration(
        color: brillo ? colores.first.withOpacity(0.16) : const Color(0xFF1C1E22),
        borderRadius: BorderRadius.circular(tam * 0.22),
        border: Border.all(color: brillo ? colores.first.withOpacity(0.7) : const Color(0xFF2E3137)),
      ),
      child: Icon(icono, color: colores.first, size: tam * 0.5),
    );
  }
}

/// Botón oscuro con borde fino.
class BotonVidrio extends StatelessWidget {
  const BotonVidrio({
    super.key,
    required this.child,
    required this.onTap,
    this.alto = 52,
    this.ancho,
    this.radio = 10,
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

/// Regla de 24 horas con una marca en la hora actual (como la escala de un velocímetro).
class RegletaHora extends StatelessWidget {
  const RegletaHora({super.key, required this.ahora, this.ancho = 360});
  final DateTime ahora;
  final double ancho;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: SizedBox(
        width: ancho,
        height: 40,
        child: CustomPaint(painter: _PintorRegleta(ahora.hour + ahora.minute / 60)),
      ),
    );
  }
}

class _PintorRegleta extends CustomPainter {
  _PintorRegleta(this.hora);
  final double hora;

  @override
  void paint(Canvas canvas, Size size) {
    final ancho = size.width;
    final base = 14.0;
    final fina = Paint()
      ..color = const Color(0x8CFFFFFF)
      ..strokeWidth = 1;
    final gruesa = Paint()
      ..color = const Color(0xE6FFFFFF)
      ..strokeWidth = 2;
    for (var h = 0; h <= 24; h++) {
      final x = ancho * h / 24;
      final larga = h % 6 == 0;
      canvas.drawLine(Offset(x, base - (larga ? 12 : 6)), Offset(x, base), larga ? gruesa : fina);
    }
    canvas.drawLine(Offset(0, base), Offset(ancho, base), fina);
    // tramo recorrido del día
    canvas.drawLine(
      Offset(0, base),
      Offset(ancho * hora / 24, base),
      Paint()
        ..color = C.acento
        ..strokeWidth = 3,
    );
    final xm = ancho * hora / 24;
    final marca = Path()
      ..moveTo(xm, base + 2)
      ..lineTo(xm - 6, base + 11)
      ..lineTo(xm + 6, base + 11)
      ..close();
    canvas.drawPath(marca, Paint()..color = C.acento);
    for (final h in const [0, 6, 12, 18, 24]) {
      final tp = TextPainter(
        text: TextSpan(
          text: '$h',
          style: const TextStyle(fontSize: 10, color: Color(0xB3FFFFFF), fontFamily: fuenteNumeros),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      final x = (ancho * h / 24 - tp.width / 2).clamp(0, ancho - tp.width).toDouble();
      tp.paint(canvas, Offset(x, base + 13));
    }
  }

  @override
  bool shouldRepaint(covariant _PintorRegleta old) => old.hora != hora;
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
        colors: [Color(0xFFFFC85A), Color(0xFFE08A00)],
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
