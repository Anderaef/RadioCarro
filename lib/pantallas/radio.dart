import 'package:flutter/material.dart';

import '../comunes.dart';
import '../tema.dart';

const _consejos = [
  (Icons.tune_rounded, 'Cambia de emisora con los botones del volante'),
  (Icons.star_rounded, 'Tus emisoras guardadas quedan en la app de la radio'),
  (Icons.home_rounded, 'Vuelve aquí con el botón Inicio de abajo'),
];

/// La sintonía FM la maneja la app de radio del equipo; aquí se abre con un toque.
class PaginaRadio extends StatelessWidget {
  const PaginaRadio({super.key});

  @override
  Widget build(BuildContext context) {
    final e = EstadoScope.of(context);
    return Column(
      children: [
        const Encabezado(titulo: 'Radio FM', subtitulo: 'La app de radio de tu equipo, a un toque'),
        const SizedBox(height: 12),
        Expanded(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: Vidrio(
                  padding: const EdgeInsets.all(28),
                  child: Stack(
                    children: [
                      const Positioned.fill(
                        child: IgnorePointer(
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: RadialGradient(
                                center: Alignment(0, -0.4),
                                radius: 0.7,
                                colors: [Color(0x59F97316), Color(0x00F97316)],
                              ),
                            ),
                          ),
                        ),
                      ),
                      Column(
                        children: [
                          Expanded(
                            child: Center(
                              child: SingleChildScrollView(
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Mosaico(icono: Icons.radio_rounded, colores: G.naranja, tam: 104, brillo: true),
                                    const SizedBox(height: 18),
                                    const Text('Radio FM', style: TextStyle(fontSize: 44, fontWeight: FontWeight.w600)),
                                    const SizedBox(height: 8),
                                    ConstrainedBox(
                                      constraints: const BoxConstraints(maxWidth: 520),
                                      child: const Text(
                                        'Se abre la app de radio de tu equipo. La música sigue sonando cuando regresas al inicio.',
                                        textAlign: TextAlign.center,
                                        style: TextStyle(fontSize: 17, color: C.suave, height: 1.5),
                                      ),
                                    ),
                                    const SizedBox(height: 22),
                                    Wrap(
                                      spacing: 12,
                                      runSpacing: 12,
                                      alignment: WrapAlignment.center,
                                      children: [
                                        BotonPrimario(
                                          alto: 62,
                                          radio: 20,
                                          padding: const EdgeInsets.symmetric(horizontal: 36),
                                          onTap: () => abrirVinculada(context, 'radio'),
                                          child: const Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Icon(Icons.radio_rounded),
                                              SizedBox(width: 10),
                                              Text('Abrir la radio', style: TextStyle(fontSize: 18)),
                                            ],
                                          ),
                                        ),
                                        BotonVidrio(
                                          alto: 62,
                                          radio: 20,
                                          padding: const EdgeInsets.symmetric(horizontal: 26),
                                          onTap: () => elegirApp(context, 'radio'),
                                          child: const Text('Elegir app'),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          const Ecualizador(barras: 40, alto: 40),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 14),
              SizedBox(
                width: 380,
                child: Vidrio(
                  child: ListView(
                    padding: EdgeInsets.zero,
                    children: [
                      const Etiqueta('App vinculada'),
                      const SizedBox(height: 12),
                      Container(
                        height: 76,
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        decoration: BoxDecoration(
                          color: const Color(0x0DFFFFFF),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Row(
                          children: [
                            const Mosaico(icono: Icons.radio_rounded, colores: G.naranja, tam: 44),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    e.nombreVinculada('radio'),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                                  ),
                                  Text(
                                    e.appRadio == null ? 'Se detecta sola' : 'Elegida por ti',
                                    style: const TextStyle(fontSize: 13, color: C.suave),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 22),
                      const Etiqueta('Consejos'),
                      const SizedBox(height: 10),
                      for (final c in _consejos)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 6),
                          child: Row(
                            children: [
                              Mosaico(icono: c.$1, colores: G.gris, tam: 36),
                              const SizedBox(width: 12),
                              Expanded(child: Text(c.$2, style: const TextStyle(fontSize: 15, height: 1.35))),
                            ],
                          ),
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
