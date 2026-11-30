import 'package:flutter/material.dart';

import '../comunes.dart';
import '../sistema.dart';
import '../tema.dart';

/// Panel rápido: brillo, volumen, silencio, apagar pantalla, temporizador, WiFi, Bluetooth y ecualizador.
Future<void> mostrarPanelRapido(BuildContext context) {
  return showDialog<void>(
    context: context,
    barrierColor: const Color(0x99040610),
    builder: (_) => const _PanelRapido(),
  );
}

class _PanelRapido extends StatefulWidget {
  const _PanelRapido();

  @override
  State<_PanelRapido> createState() => _PanelRapidoState();
}

class _PanelRapidoState extends State<_PanelRapido> {
  double _volumen = 0;
  double _maximo = 15;

  @override
  void initState() {
    super.initState();
    _leer();
  }

  Future<void> _leer() async {
    final v = await Sistema.volumen();
    if (!mounted) return;
    setState(() {
      _maximo = v[1] <= 0 ? 15 : v[1].toDouble();
      _volumen = v[0].clamp(0, _maximo.toInt()).toDouble();
    });
  }

  @override
  Widget build(BuildContext context) {
    final e = EstadoScope.of(context);
    final fin = e.finTemporizador;
    final minutosRestantes = fin == null ? 0 : fin.difference(DateTime.now()).inMinutes + 1;
    return Dialog(
      backgroundColor: const Color(0xF0111526),
      insetPadding: const EdgeInsets.symmetric(horizontal: 60, vertical: 24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 860),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(28, 22, 28, 26),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text('Panel rápido', style: TextStyle(fontSize: 28, fontWeight: FontWeight.w600)),
                  ),
                  BotonRedondo(
                    icono: Icons.close_rounded,
                    etiqueta: 'Cerrar',
                    tam: 52,
                    onTap: () => Navigator.pop(context),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              _Deslizador(
                icono: Icons.light_mode_rounded,
                color: const Color(0xFFFFD66E),
                titulo: 'Brillo',
                valor: e.brillo < 0 ? 0.7 : e.brillo,
                min: 0.05,
                max: 1,
                texto: e.brillo < 0 ? 'Auto' : '${(e.brillo * 100).round()}%',
                alCambiar: (v) => e.ponerBrillo(v),
              ),
              _Deslizador(
                icono: e.silenciado ? Icons.volume_off_rounded : Icons.volume_up_rounded,
                color: C.cian,
                titulo: 'Volumen',
                valor: _volumen,
                min: 0,
                max: _maximo,
                divisiones: _maximo.toInt(),
                texto: '${(_volumen / _maximo * 100).round()}%',
                alCambiar: (v) {
                  setState(() => _volumen = v);
                  Sistema.ponerVolumen(v.round());
                },
              ),
              const SizedBox(height: 12),
              GridView.count(
                crossAxisCount: 3,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                childAspectRatio: 3.0,
                children: [
                  _BotonPanel(
                    icono: Icons.power_settings_new_rounded,
                    titulo: 'Apagar pantalla',
                    detalle: 'La música sigue sonando',
                    resaltado: true,
                    onTap: () {
                      Navigator.pop(context);
                      e.apagarPantalla();
                    },
                  ),
                  _BotonPanel(
                    icono: e.silenciado ? Icons.volume_up_rounded : Icons.volume_off_rounded,
                    titulo: e.silenciado ? 'Quitar silencio' : 'Silenciar',
                    detalle: e.silenciado ? 'Ahora está en silencio' : 'Apaga todo el sonido',
                    onTap: e.alternarSilencio,
                  ),
                  _BotonPanel(
                    icono: Icons.timer_rounded,
                    titulo: 'Apagar música',
                    detalle: fin == null ? 'Toca: 15, 30 o 60 minutos' : 'Se pausa en $minutosRestantes min',
                    onTap: () {
                      const opciones = [0, 15, 30, 60];
                      final actual = fin == null
                          ? 0
                          : opciones.firstWhere((o) => o > 0 && o >= minutosRestantes, orElse: () => 60);
                      final i = opciones.indexOf(actual);
                      e.iniciarTemporizador(opciones[(i + 1) % opciones.length]);
                    },
                  ),
                  _BotonPanel(
                    icono: Icons.wifi_rounded,
                    titulo: 'WiFi',
                    detalle: 'Conectar a internet',
                    onTap: Sistema.abrirWifi,
                  ),
                  _BotonPanel(
                    icono: Icons.bluetooth_rounded,
                    titulo: 'Bluetooth',
                    detalle: 'Conectar el celular',
                    onTap: Sistema.abrirBluetooth,
                  ),
                  _BotonPanel(
                    icono: Icons.equalizer_rounded,
                    titulo: 'Ecualizador',
                    detalle: 'Graves y agudos',
                    onTap: () async {
                      final ok = await Sistema.ecualizador();
                      if (!ok && context.mounted) avisar(context, 'Tu radio no tiene ecualizador del sistema.');
                    },
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Deslizador extends StatelessWidget {
  const _Deslizador({
    required this.icono,
    required this.color,
    required this.titulo,
    required this.valor,
    required this.min,
    required this.max,
    required this.texto,
    required this.alCambiar,
    this.divisiones,
  });

  final IconData icono;
  final Color color;
  final String titulo;
  final double valor;
  final double min;
  final double max;
  final String texto;
  final ValueChanged<double> alCambiar;
  final int? divisiones;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 60,
      child: Row(
        children: [
          Icon(icono, color: color, size: 28),
          const SizedBox(width: 12),
          SizedBox(width: 90, child: Text(titulo, style: const TextStyle(fontSize: 17))),
          Expanded(
            child: SliderTheme(
              data: SliderTheme.of(context).copyWith(
                trackHeight: 8,
                activeTrackColor: color,
                thumbColor: color,
                thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 13),
              ),
              child: Slider(
                value: valor.clamp(min, max).toDouble(),
                min: min,
                max: max,
                divisions: divisiones,
                onChanged: alCambiar,
              ),
            ),
          ),
          SizedBox(width: 56, child: Text(texto, textAlign: TextAlign.right, style: const TextStyle(fontSize: 16))),
        ],
      ),
    );
  }
}

class _BotonPanel extends StatelessWidget {
  const _BotonPanel({
    required this.icono,
    required this.titulo,
    required this.detalle,
    required this.onTap,
    this.resaltado = false,
  });

  final IconData icono;
  final String titulo;
  final String detalle;
  final VoidCallback onTap;
  final bool resaltado;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: Ink(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          gradient: resaltado
              ? const LinearGradient(colors: [Color(0x738B7CFF), Color(0x594F46E5)])
              : null,
          color: resaltado ? null : const Color(0x12FFFFFF),
          border: Border.all(color: const Color(0x24FFFFFF)),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Icon(icono, color: Colors.white, size: 30),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        titulo,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
                      ),
                      Text(
                        detalle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 13, color: C.claro),
                      ),
                    ],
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
