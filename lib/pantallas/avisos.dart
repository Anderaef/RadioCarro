import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../comunes.dart';
import '../estado.dart';
import '../tema.dart';
import '../voz.dart';

/// Lo que la radio dice al encender: saludo, cinturón, clima, matrícula y tus recordatorios.
class PaginaAvisos extends StatelessWidget {
  const PaginaAvisos({super.key});

  @override
  Widget build(BuildContext context) {
    final e = EstadoScope.of(context);
    return Column(
      children: [
        const Encabezado(titulo: 'Avisos por voz', subtitulo: 'Lo que te dice la radio al encender'),
        const SizedBox(height: 12),
        Expanded(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: Vidrio(
                  padding: const EdgeInsets.all(20),
                  child: ListView(
                    padding: EdgeInsets.zero,
                    children: [
                      const Etiqueta('Avisos al encender'),
                      const SizedBox(height: 10),
                      _FilaAviso(
                        icono: Icons.emoji_people_rounded,
                        colores: G.violeta,
                        titulo: 'Saludo con tu nombre',
                        detalle: '«${AppState.saludo()}, ${e.nombre}» según la hora',
                        valor: e.avisoSaludo,
                        alCambiar: (v) => e.actualizar(() => e.avisoSaludo = v),
                      ),
                      _FilaAviso(
                        icono: Icons.airline_seat_recline_normal_rounded,
                        colores: G.ambar,
                        titulo: 'Ponte el cinturón',
                        detalle: 'Te lo recuerda cada vez que enciendes',
                        valor: e.avisoCinturon,
                        alCambiar: (v) => e.actualizar(() => e.avisoCinturon = v),
                      ),
                      _FilaAviso(
                        icono: Icons.wb_sunny_rounded,
                        colores: G.azul,
                        titulo: 'Clima del día',
                        detalle: 'Dice la temperatura de ${e.ciudad}',
                        valor: e.avisoClima,
                        alCambiar: (v) => e.actualizar(() => e.avisoClima = v),
                      ),
                      _FilaAviso(
                        icono: Icons.event_rounded,
                        colores: G.rosa,
                        titulo: 'Matrícula',
                        detalle: e.mesMatricula == null
                            ? 'Elige el mes en que te toca'
                            : 'Te avisa todo ${meses[e.mesMatricula! - 1]}',
                        valor: e.avisoMatricula,
                        alCambiar: (v) => e.actualizar(() {
                          e.avisoMatricula = v;
                          if (v && e.mesMatricula == null) e.mesMatricula = DateTime.now().month;
                        }),
                      ),
                      if (e.avisoMatricula) ...[
                        const SizedBox(height: 2),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            for (var m = 1; m <= 12; m++)
                              SizedBox(
                                width: 74,
                                child: ChipOpcion(
                                  texto: mayuscula(mesesCortos[m - 1]),
                                  etiqueta: meses[m - 1],
                                  activo: e.mesMatricula == m,
                                  alto: 48,
                                  onTap: () => e.actualizar(() => e.mesMatricula = m),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 12),
                      ],
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          Expanded(
                            child: BotonPrimario(
                              alto: 60,
                              onTap: () {
                                final texto = e.textoBienvenida();
                                if (texto.isEmpty) {
                                  avisar(context, 'Prende al menos un aviso para escucharlo.');
                                } else {
                                  Voz.hablar(texto);
                                }
                              },
                              child: const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(Icons.record_voice_over_rounded),
                                  SizedBox(width: 10),
                                  Text('Probar la voz', style: TextStyle(fontSize: 18)),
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
              const SizedBox(width: 14),
              SizedBox(
                width: math.min(470.0, MediaQuery.sizeOf(context).width * 0.38),
                child: const _TusRecordatorios(),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _FilaAviso extends StatelessWidget {
  const _FilaAviso({
    required this.icono,
    required this.colores,
    required this.titulo,
    required this.detalle,
    required this.valor,
    required this.alCambiar,
  });

  final IconData icono;
  final List<Color> colores;
  final String titulo;
  final String detalle;
  final bool valor;
  final ValueChanged<bool> alCambiar;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: () => alCambiar(!valor),
        child: Container(
          height: 76,
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.only(left: 14, right: 10),
          decoration: BoxDecoration(color: const Color(0x0DFFFFFF), borderRadius: BorderRadius.circular(10)),
          child: Row(
            children: [
              Mosaico(icono: icono, colores: colores, tam: 46),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(titulo, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w600)),
                    Text(
                      detalle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 15, color: C.suave),
                    ),
                  ],
                ),
              ),
              Semantics(
                label: titulo,
                child: Transform.scale(scale: 1.2, child: Switch(value: valor, onChanged: alCambiar)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Recordatorios propios: texto y fecha. Se dicen en voz alta el día anterior y el mismo día.
class _TusRecordatorios extends StatelessWidget {
  const _TusRecordatorios();

  Future<void> _agregar(BuildContext context) async {
    final e = EstadoScope.leer(context);
    final texto = TextEditingController();
    var fecha = DateTime.now().add(const Duration(days: 1));
    final r = await showDialog<Recordatorio>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          backgroundColor: C.panel,
          title: const Text('Nuevo recordatorio'),
          content: SizedBox(
            width: 500,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextField(
                  controller: texto,
                  autofocus: true,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: campo('¿Qué te recuerdo? (ej. Cita médica, pagar la luz)', icono: Icons.edit_note_rounded),
                ),
                const SizedBox(height: 14),
                BotonVidrio(
                  alto: 56,
                  onTap: () async {
                    final elegida = await showDatePicker(
                      context: ctx,
                      initialDate: fecha,
                      firstDate: DateTime.now().subtract(const Duration(days: 1)),
                      lastDate: DateTime.now().add(const Duration(days: 730)),
                      locale: const Locale('es'),
                    );
                    if (elegida != null) setLocal(() => fecha = elegida);
                  },
                  child: Row(
                    children: [
                      const Icon(Icons.calendar_month_rounded, color: C.acento),
                      const SizedBox(width: 12),
                      Expanded(child: Text(fechaLarga(fecha), style: const TextStyle(fontSize: 17))),
                      const Text('Cambiar', style: TextStyle(color: C.acento)),
                    ],
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
            FilledButton(
              onPressed: () {
                final t = texto.text.trim();
                if (t.isEmpty) return;
                Navigator.pop(ctx, Recordatorio(t, fecha));
              },
              child: const Text('Guardar'),
            ),
          ],
        ),
      ),
    );
    if (r != null) {
      e.actualizar(() {
        e.recordatorios = <Recordatorio>[...e.recordatorios, r]..sort((a, b) => a.fecha.compareTo(b.fecha));
      });
    }
  }

  String _cuando(DateTime f) {
    final hoy = DateTime.now();
    final dias = DateTime(f.year, f.month, f.day).difference(DateTime(hoy.year, hoy.month, hoy.day)).inDays;
    if (dias == 0) return 'Hoy';
    if (dias == 1) return 'Mañana';
    if (dias < 0) return 'Ya pasó · ${fechaCorta(f)}';
    return mayuscula(fechaCorta(f));
  }

  @override
  Widget build(BuildContext context) {
    final e = EstadoScope.of(context);
    final lista = e.recordatorios;
    return Vidrio(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Etiqueta('Tus recordatorios'),
          const SizedBox(height: 4),
          const Text(
            'La radio te los dice el día antes y el mismo día.',
            style: TextStyle(fontSize: 15, color: C.suave),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: lista.isEmpty
                ? const Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.notifications_none_rounded, size: 52, color: C.suave),
                        SizedBox(height: 8),
                        Text('No tienes recordatorios', style: TextStyle(fontSize: 17, color: C.suave)),
                      ],
                    ),
                  )
                : ListView.separated(
                    padding: EdgeInsets.zero,
                    itemCount: lista.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (context, i) {
                      final r = lista[i];
                      return Container(
                        height: 72,
                        padding: const EdgeInsets.only(left: 12, right: 4),
                        decoration: BoxDecoration(color: const Color(0x0DFFFFFF), borderRadius: BorderRadius.circular(10)),
                        child: Row(
                          children: [
                            const Mosaico(icono: Icons.notifications_active_rounded, colores: G.violeta, tam: 42),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    r.texto,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
                                  ),
                                  Text(_cuando(r.fecha), style: const TextStyle(fontSize: 15, color: C.suave)),
                                ],
                              ),
                            ),
                            IconButton(
                              tooltip: 'Borrar recordatorio',
                              onPressed: () => e.actualizar(
                                () => e.recordatorios = <Recordatorio>[...e.recordatorios]..removeAt(i),
                              ),
                              icon: const Icon(Icons.delete_outline_rounded, color: C.suave, size: 26),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
          ),
          const SizedBox(height: 12),
          BotonPrimario(
            alto: 60,
            onTap: () => _agregar(context),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [Icon(Icons.add_rounded), SizedBox(width: 8), Text('Agregar recordatorio', style: TextStyle(fontSize: 18))],
            ),
          ),
        ],
      ),
    );
  }
}
