import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../comunes.dart';
import '../sistema.dart';
import '../tema.dart';

/// Radio FM del equipo, manejada desde aquí: emisora, cambiar de emisora y pausar.
class PaginaRadio extends StatelessWidget {
  const PaginaRadio({super.key});

  @override
  Widget build(BuildContext context) {
    final e = EstadoScope.of(context);
    final r = e.radio;
    final suena = r?.sonando ?? false;
    final emisora = (r?.titulo.isNotEmpty ?? false) ? r!.titulo : 'Radio FM';
    final detalle = (r?.subtitulo.isNotEmpty ?? false)
        ? r!.subtitulo
        : (suena ? 'Sonando' : 'Toca ▶ para encender la radio');
    return Column(
      children: [
        const Encabezado(titulo: 'Radio FM', subtitulo: 'Cambia de emisora sin salir de Mi Radio'),
        const SizedBox(height: 12),
        Expanded(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: Vidrio(
                  padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 26),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Etiqueta(suena ? 'Sonando ahora' : 'Radio del equipo'),
                      Column(
                        children: [
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              emisora,
                              maxLines: 1,
                              style: const TextStyle(
                                fontSize: 96,
                                fontFamily: fuenteNumeros,
                                fontWeight: FontWeight.w600,
                                letterSpacing: 1,
                                height: 1,
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            detalle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.center,
                            style: const TextStyle(fontSize: 20, color: C.suave),
                          ),
                          const SizedBox(height: 18),
                          Ecualizador(barras: 28, alto: 34, activo: suena && e.animaciones),
                        ],
                      ),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          BotonRedondo(
                            icono: Icons.skip_previous_rounded,
                            tam: 80,
                            etiqueta: 'Emisora anterior',
                            onTap: () => e.radioControl('anterior'),
                          ),
                          const SizedBox(width: 34),
                          BotonRedondo(
                            icono: suena ? Icons.pause_rounded : Icons.play_arrow_rounded,
                            tam: 100,
                            primario: true,
                            etiqueta: suena ? 'Pausar la radio' : 'Encender la radio',
                            onTap: () => suena ? e.radioControl('pausar') : e.encenderRadio(),
                          ),
                          const SizedBox(width: 34),
                          BotonRedondo(
                            icono: Icons.skip_next_rounded,
                            tam: 80,
                            etiqueta: 'Emisora siguiente',
                            onTap: () => e.radioControl('siguiente'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 14),
              SizedBox(
                width: math.min(360.0, MediaQuery.sizeOf(context).width * 0.3),
                child: Vidrio(
                  padding: const EdgeInsets.all(20),
                  child: ListView(
                    padding: EdgeInsets.zero,
                    children: [
                      const Etiqueta('Cómo funciona'),
                      const SizedBox(height: 12),
                      const _Consejo(icono: Icons.skip_next_rounded, texto: '◀ ▶ cambian a la emisora guardada anterior o siguiente'),
                      const _Consejo(icono: Icons.tune_rounded, texto: 'Los botones del volante también cambian de emisora'),
                      const _Consejo(icono: Icons.music_note_rounded, texto: 'Si pones tu música, la radio se pausa sola'),
                      const SizedBox(height: 10),
                      if (!e.permisoMusica) ...[
                        const Text(
                          'Para ver el nombre de la emisora aquí, dale permiso una sola vez:',
                          style: TextStyle(fontSize: 15, color: C.claro),
                        ),
                        const SizedBox(height: 10),
                        BotonPrimario(
                          alto: 54,
                          onTap: Sistema.pedirPermisoMusica,
                          child: const Text('Ver la emisora'),
                        ),
                        const SizedBox(height: 14),
                      ],
                      Text(
                        'Radio de tu equipo: ${e.nombreVinculada('radio')}',
                        style: const TextStyle(fontSize: 14, color: C.suave),
                      ),
                      const SizedBox(height: 8),
                      BotonVidrio(
                        alto: 50,
                        onTap: () => elegirApp(context, 'radio'),
                        child: const Text('Cambiar cuál es la radio', style: TextStyle(fontSize: 15)),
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

class _Consejo extends StatelessWidget {
  const _Consejo({required this.icono, required this.texto});
  final IconData icono;
  final String texto;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Mosaico(icono: icono, colores: G.ambar, tam: 38),
          const SizedBox(width: 12),
          Expanded(child: Text(texto, style: const TextStyle(fontSize: 16, height: 1.3))),
        ],
      ),
    );
  }
}
