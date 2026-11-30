import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../comunes.dart';
import '../tema.dart';

/// Busca un destino y lo abre en Google Maps o Waze.
class PaginaMapas extends StatefulWidget {
  const PaginaMapas({super.key});

  @override
  State<PaginaMapas> createState() => _PaginaMapasState();
}

class _PaginaMapasState extends State<PaginaMapas> {
  final TextEditingController _destino = TextEditingController();

  @override
  void dispose() {
    _destino.dispose();
    super.dispose();
  }

  Future<void> _ir(String destino, {bool waze = false}) async {
    final d = destino.trim();
    if (d.isEmpty) {
      avisar(context, 'Escribe a dónde quieres ir.');
      return;
    }
    bool ok;
    if (waze) {
      ok = await abrirEnlace(Uri.https('waze.com', '/ul', {'q': d, 'navigate': 'yes'}));
    } else {
      ok = await abrirEnlace(Uri.parse('google.navigation:q=${Uri.encodeComponent(d)}'));
      if (!ok) {
        ok = await abrirEnlace(Uri.https('www.google.com', '/maps/dir/', {'api': '1', 'destination': d}));
      }
    }
    if (!ok && mounted) {
      avisar(context, waze ? 'Waze no está instalada.' : 'No se pudo abrir el mapa.');
      return;
    }
    if (!mounted) return;
    final e = EstadoScope.leer(context);
    final guardados = e.lugares.values.map((v) => v.toLowerCase()).toSet();
    if (!guardados.contains(d.toLowerCase())) {
      e.actualizar(() {
        e.recientesMapa = <String>[d, ...e.recientesMapa.where((r) => r.toLowerCase() != d.toLowerCase())].take(6).toList();
      });
    }
  }

  Future<void> _editar(String lugar) async {
    final e = EstadoScope.leer(context);
    final ctrl = TextEditingController(text: e.lugares[lugar] ?? '');
    final r = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: C.panel,
        title: Text('Dirección de $lugar'),
        content: SizedBox(
          width: 480,
          child: TextField(
            controller: ctrl,
            autofocus: true,
            decoration: campo('Calle, barrio o lugar'),
            onSubmitted: (v) => Navigator.pop(ctx, v),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
          FilledButton(onPressed: () => Navigator.pop(ctx, ctrl.text), child: const Text('Guardar')),
        ],
      ),
    );
    if (r != null) {
      e.actualizar(() => e.lugares = {...e.lugares, lugar: r.trim()});
    }
  }

  Future<void> _abrirLugar(String lugar) async {
    final direccion = EstadoScope.leer(context).lugares[lugar] ?? '';
    if (direccion.isEmpty) {
      await _editar(lugar);
      return;
    }
    await _ir(direccion);
  }

  Future<void> _gasolinera() async {
    final ok = await abrirEnlace(Uri.parse('geo:0,0?q=gasolinera'));
    if (!ok && mounted) avisar(context, 'No se pudo abrir el mapa.');
  }

  @override
  Widget build(BuildContext context) {
    final e = EstadoScope.of(context);
    const iconos = {'Casa': Icons.home_rounded, 'Trabajo': Icons.work_rounded, 'Familia': Icons.favorite_rounded};
    const colores = {'Casa': G.violeta, 'Trabajo': G.ambar, 'Familia': G.rosa};
    return Column(
      children: [
        const Encabezado(titulo: 'Mapas', subtitulo: 'Tus destinos con Google Maps o Waze'),
        const SizedBox(height: 12),
        Expanded(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: Vidrio(
                  padding: EdgeInsets.zero,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        CustomPaint(painter: _MapaDecorativo(e.colorAcento)),
                        Positioned(
                          top: 18,
                          left: 18,
                          width: math.min(460.0, MediaQuery.sizeOf(context).width * 0.38),
                          child: Container(
                            padding: const EdgeInsets.all(18),
                            decoration: BoxDecoration(
                              color: const Color(0xE60E0F11),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: const Color(0x24FFFFFF)),
                            ),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                const Text('¿A dónde vamos?', style: TextStyle(fontSize: 26, fontWeight: FontWeight.w600)),
                                const SizedBox(height: 12),
                                TextField(
                                  controller: _destino,
                                  textInputAction: TextInputAction.go,
                                  onSubmitted: (v) => _ir(v),
                                  decoration: campo('Dirección o lugar', icono: Icons.search_rounded),
                                ),
                                const SizedBox(height: 12),
                                Row(
                                  children: [
                                    Expanded(
                                      child: BotonPrimario(
                                        alto: 56,
                                        radio: 14,
                                        padding: const EdgeInsets.symmetric(horizontal: 10),
                                        onTap: () => _ir(_destino.text),
                                        child: const Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Icon(Icons.navigation_rounded, size: 18),
                                            SizedBox(width: 8),
                                            Text('Google Maps', style: TextStyle(fontSize: 15)),
                                          ],
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: BotonVidrio(
                                        alto: 56,
                                        radio: 14,
                                        padding: const EdgeInsets.symmetric(horizontal: 10),
                                        onTap: () => _ir(_destino.text, waze: true),
                                        child: const Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Icon(Icons.navigation_rounded, size: 18, color: C.acento),
                                            SizedBox(width: 8),
                                            Text('Waze'),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                        Positioned(
                          left: 18,
                          bottom: 18,
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                            decoration: BoxDecoration(
                              color: const Color(0xE60E0F11),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: const Color(0x24FFFFFF)),
                            ),
                            child: const Text(
                              'Vista decorativa · la ruta se abre en tu app de mapas',
                              style: TextStyle(fontSize: 13, color: C.claro),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 14),
              SizedBox(
                width: math.min(380.0, MediaQuery.sizeOf(context).width * 0.3),
                child: Vidrio(
                  padding: const EdgeInsets.all(20),
                  child: ListView(
                    padding: EdgeInsets.zero,
                    children: [
                      const Etiqueta('Lugares guardados'),
                      const SizedBox(height: 10),
                      for (final lugar in const ['Casa', 'Trabajo', 'Familia'])
                        _FilaLugar(
                          icono: iconos[lugar]!,
                          colores: colores[lugar]!,
                          nombre: lugar,
                          detalle: (e.lugares[lugar] ?? '').isEmpty ? 'Agrega la dirección' : e.lugares[lugar]!,
                          onTap: () => _abrirLugar(lugar),
                          onEditar: () => _editar(lugar),
                        ),
                      _FilaLugar(
                        icono: Icons.local_gas_station_rounded,
                        colores: G.verde,
                        nombre: 'Gasolinera',
                        detalle: 'Busca la más cercana',
                        onTap: _gasolinera,
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Toca un lugar para ir. Con el lápiz cambias la dirección.',
                        style: TextStyle(fontSize: 14, color: C.suave, height: 1.4),
                      ),
                      if (e.recientesMapa.isNotEmpty) ...[
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            const Expanded(child: Etiqueta('Búsquedas recientes')),
                            TextButton(
                              onPressed: () => e.actualizar(() => e.recientesMapa = <String>[]),
                              child: const Text('Borrar', style: TextStyle(color: C.acento)),
                            ),
                          ],
                        ),
                        for (final r in e.recientesMapa)
                          _FilaLugar(
                            icono: Icons.history_rounded,
                            colores: G.gris,
                            nombre: r,
                            detalle: 'Ir otra vez',
                            onTap: () => _ir(r),
                          ),
                      ],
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

class _FilaLugar extends StatelessWidget {
  const _FilaLugar({
    required this.icono,
    required this.colores,
    required this.nombre,
    required this.detalle,
    required this.onTap,
    this.onEditar,
  });

  final IconData icono;
  final List<Color> colores;
  final String nombre;
  final String detalle;
  final VoidCallback onTap;
  final VoidCallback? onEditar;

  @override
  Widget build(BuildContext context) {
    final editar = onEditar;
    return Container(
      height: 76,
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.only(left: 6, right: 4),
      decoration: BoxDecoration(color: const Color(0x0DFFFFFF), borderRadius: BorderRadius.circular(10)),
      child: Row(
        children: [
          Expanded(
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: onTap,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
                  child: Row(
                    children: [
                      Mosaico(icono: icono, colores: colores, tam: 42),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              nombre,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
                            ),
                            Text(
                              detalle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 14, color: C.suave),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          if (editar != null)
            IconButton(
              tooltip: 'Editar $nombre',
              onPressed: editar,
              icon: const Icon(Icons.edit_rounded, size: 20, color: C.claro),
            ),
        ],
      ),
    );
  }
}

/// Mapa de adorno (el mapa real se abre en Google Maps o Waze).
class _MapaDecorativo extends CustomPainter {
  _MapaDecorativo(this.acento);
  final Color acento;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = const Color(0xFF0E0F11));
    final esc = math.max(size.width / 824, size.height / 496);
    canvas.save();
    canvas.translate((size.width - 824 * esc) / 2, (size.height - 496 * esc) / 2);
    canvas.scale(esc, esc);

    final rio = Path()
      ..moveTo(0, 250)
      ..cubicTo(200, 210, 320, 320, 520, 260)
      ..cubicTo(640, 224, 720, 250, 824, 230);
    canvas.drawPath(
      rio,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 34
        ..color = const Color(0xFF14202A),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTWH(640, 320, 150, 110), const Radius.circular(14)),
      Paint()..color = const Color(0xFF15201A),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTWH(40, 96, 150, 70), const Radius.circular(12)),
      Paint()..color = const Color(0xFF16181C),
    );

    final calle = Paint()
      ..style = PaintingStyle.stroke
      ..color = const Color(0xFF23262B);
    for (final (y, ancho) in const [(70.0, 10.0), (180.0, 14.0), (300.0, 10.0), (420.0, 14.0)]) {
      calle.strokeWidth = ancho;
      canvas.drawLine(Offset(0, y), Offset(824, y - 30), calle);
    }
    for (final (x, ancho) in const [(90.0, 10.0), (250.0, 14.0), (420.0, 10.0), (600.0, 14.0), (740.0, 10.0)]) {
      calle.strokeWidth = ancho;
      canvas.drawLine(Offset(x, 0), Offset(x + 30, 496), calle);
    }

    final ruta = Path()
      ..moveTo(140, 440)
      ..lineTo(160, 330)
      ..lineTo(330, 318)
      ..lineTo(322, 200)
      ..lineTo(520, 186)
      ..lineTo(566, 96);
    canvas.drawPath(
      ruta,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 20
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..color = const Color(0x2EFFB020),
    );
    canvas.drawPath(
      ruta,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 7
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..shader = LinearGradient(
          begin: Alignment.bottomLeft,
          end: Alignment.topRight,
          colors: [C.acento, acento],
        ).createShader(const Rect.fromLTRB(140, 96, 566, 440)),
    );
    canvas.drawCircle(const Offset(140, 440), 20, Paint()..color = const Color(0x40FFB020));
    canvas.drawCircle(const Offset(140, 440), 9, Paint()..color = C.acento);
    canvas.drawCircle(
      const Offset(140, 440),
      9,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..color = Colors.white,
    );
    final pin = Path()
      ..moveTo(566, 92)
      ..cubicTo(558, 80, 542, 66, 542, 50)
      ..arcToPoint(const Offset(590, 50), radius: const Radius.circular(24))
      ..cubicTo(590, 66, 574, 80, 566, 92)
      ..close();
    canvas.drawPath(pin, Paint()..color = C.ambar);
    canvas.drawCircle(const Offset(566, 50), 8, Paint()..color = const Color(0xFF0E0F11));
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _MapaDecorativo oldDelegate) => oldDelegate.acento != acento;
}
