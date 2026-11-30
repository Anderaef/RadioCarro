import 'package:flutter/material.dart';

import '../comunes.dart';
import '../sistema.dart';
import '../tema.dart';

/// Todas las apps instaladas en la radio (una app de inicio necesita esto).
class PaginaApps extends StatefulWidget {
  const PaginaApps({super.key});

  @override
  State<PaginaApps> createState() => _PaginaAppsState();
}

class _PaginaAppsState extends State<PaginaApps> {
  String _busqueda = '';

  @override
  Widget build(BuildContext context) {
    final e = EstadoScope.of(context);
    final q = _busqueda.toLowerCase();
    final lista = e.apps.where((a) => a.nombre.toLowerCase().contains(q)).toList();
    Widget contenido;
    if (e.cargandoApps && e.apps.isEmpty) {
      contenido = const Center(child: CircularProgressIndicator(color: C.acento));
    } else if (lista.isEmpty) {
      contenido = Center(
        child: Text(
          e.apps.isEmpty ? 'No se encontraron apps' : 'No hay apps con ese nombre',
          style: const TextStyle(color: C.suave),
        ),
      );
    } else {
      contenido = GridView.builder(
        padding: EdgeInsets.zero,
        gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
          maxCrossAxisExtent: 160,
          mainAxisExtent: 136,
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
        ),
        itemCount: lista.length,
        itemBuilder: (context, i) => _BotonApp(app: lista[i], favorita: e.appsFavoritas.contains(lista[i].paquete)),
      );
    }
    return Column(
      children: [
        const Encabezado(
          titulo: 'Todas tus apps',
          subtitulo: 'Toca para abrir · mantén presionada para ponerla en el inicio ★',
        ),
        const SizedBox(height: 12),
        Expanded(
          child: Vidrio(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    SizedBox(
                      width: 420,
                      child: TextField(
                        style: const TextStyle(fontSize: 18),
                        onChanged: (v) => setState(() => _busqueda = v),
                        decoration: campo('Buscar app', icono: Icons.search_rounded),
                      ),
                    ),
                    const Spacer(),
                    const Icon(Icons.star_rounded, color: C.ambar, size: 20),
                    const SizedBox(width: 6),
                    Text(
                      '${e.appsFavoritas.length} en el inicio · ${lista.length} apps',
                      style: const TextStyle(fontSize: 15, color: C.suave),
                    ),
                    const SizedBox(width: 12),
                    BotonVidrio(
                      alto: 48,
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      onTap: e.cargarApps,
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.refresh_rounded, size: 18),
                          SizedBox(width: 8),
                          Text('Actualizar', style: TextStyle(fontSize: 14)),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Expanded(child: contenido),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _BotonApp extends StatelessWidget {
  const _BotonApp({required this.app, required this.favorita});
  final AppInfo app;
  final bool favorita;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: () => abrirPaquete(context, app.paquete, app.nombre),
        onLongPress: () {
          final e = EstadoScope.leer(context);
          e.alternarFavorita(app.paquete);
          avisar(
            context,
            favorita ? '${app.nombre} ya no está en el inicio.' : '${app.nombre} ahora sale en el inicio.',
          );
        },
        child: Stack(
          children: [
            Positioned.fill(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    IconoApp(app: app, tam: 66),
                    const SizedBox(height: 8),
                    Text(
                      app.nombre,
                      maxLines: 2,
                      textAlign: TextAlign.center,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 15, height: 1.2),
                    ),
                  ],
                ),
              ),
            ),
            if (favorita)
              const Positioned(
                top: 6,
                right: 18,
                child: Icon(Icons.star_rounded, color: C.ambar, size: 26, shadows: [Shadow(blurRadius: 8)]),
              ),
          ],
        ),
      ),
    );
  }
}
