import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import 'estado.dart';
import 'sistema.dart';
import 'tema.dart';

/// Hace que todas las pantallas lean el mismo estado.
class EstadoScope extends InheritedNotifier<AppState> {
  const EstadoScope({super.key, required AppState estado, required super.child}) : super(notifier: estado);

  /// Lee el estado y se redibuja cuando cambia.
  static AppState of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<EstadoScope>()!.notifier!;

  /// Lee el estado sin redibujarse (para usar dentro de acciones).
  static AppState leer(BuildContext context) =>
      context.getInheritedWidgetOfExactType<EstadoScope>()!.notifier!;
}

// ------------------------------------------------------------------ Acciones

void avisar(BuildContext context, String texto, {SnackBarAction? accion}) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(
      content: Text(texto),
      action: accion,
      behavior: SnackBarBehavior.floating,
      width: 640,
    ));
}

Future<bool> abrirEnlace(Uri uri) async {
  try {
    return await launchUrl(uri, mode: LaunchMode.externalApplication);
  } catch (_) {
    return false;
  }
}

Future<void> abrirPaquete(BuildContext context, String paquete, String nombre) async {
  final ok = await Sistema.abrirApp(paquete);
  if (!ok && context.mounted) avisar(context, '$nombre no está instalada en tu radio.');
}

/// Llama a un número: abre el marcador o, si no hay, la app de teléfono de la radio.
Future<void> llamar(BuildContext context, String numero) async {
  final limpio = numero.replaceAll(RegExp(r'[^0-9+*#]'), '');
  if (limpio.isEmpty) return;
  final e = EstadoScope.leer(context);
  e.actualizar(() {
    final lista = <String>[limpio, ...e.recientesTel.where((n) => n != limpio)];
    e.recientesTel = lista.take(10).toList();
  });
  final ok = await abrirEnlace(Uri(scheme: 'tel', path: limpio));
  if (!ok && context.mounted) {
    await abrirVinculada(context, 'telefono');
    if (context.mounted) avisar(context, 'Marca el $limpio en la app de teléfono de tu radio.');
  }
}

String nombreTipo(String tipo) {
  switch (tipo) {
    case 'radio':
      return 'radio';
    case 'telefono':
      return 'teléfono';
    default:
      return 'música';
  }
}

/// Abre la app de radio, teléfono o música del equipo.
Future<void> abrirVinculada(BuildContext context, String tipo) async {
  final e = EstadoScope.leer(context);
  final ok = await e.abrirVinculada(tipo);
  if (!ok && context.mounted) {
    avisar(
      context,
      'No encontré la app de ${nombreTipo(tipo)}. Elígela una vez y queda guardada.',
      accion: SnackBarAction(label: 'Elegir', onPressed: () => elegirApp(context, tipo)),
    );
  }
}

/// Muestra la lista de apps para elegir cuál es la de radio, teléfono o música.
Future<void> elegirApp(BuildContext context, String tipo) async {
  final e = EstadoScope.leer(context);
  if (e.apps.isEmpty) await e.cargarApps();
  if (!context.mounted) return;
  final paquete = await showDialog<String>(
    context: context,
    builder: (ctx) => Dialog(
      backgroundColor: C.panel,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: SizedBox(
        width: 560,
        height: 480,
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Elige la app de ${nombreTipo(tipo)}',
                style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 12),
              Expanded(
                child: e.apps.isEmpty
                    ? const Center(child: Text('No se encontraron apps', style: TextStyle(color: C.suave)))
                    : ListView.builder(
                        itemCount: e.apps.length,
                        itemBuilder: (_, i) {
                          final a = e.apps[i];
                          return ListTile(
                            leading: IconoApp(app: a, tam: 40),
                            title: Text(a.nombre),
                            subtitle: Text(a.paquete, style: const TextStyle(fontSize: 12, color: C.suave)),
                            onTap: () => Navigator.pop(ctx, a.paquete),
                          );
                        },
                      ),
              ),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
              ),
            ],
          ),
        ),
      ),
    ),
  );
  if (paquete != null) e.vincular(tipo, paquete);
}

InputDecoration campo(String etiqueta, {IconData? icono}) {
  OutlineInputBorder borde(Color c, double ancho) => OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: c, width: ancho),
      );
  return InputDecoration(
    labelText: etiqueta,
    prefixIcon: icono == null ? null : Icon(icono),
    filled: true,
    fillColor: const Color(0x14FFFFFF),
    border: borde(const Color(0x29FFFFFF), 1),
    enabledBorder: borde(const Color(0x29FFFFFF), 1),
    focusedBorder: borde(C.cian, 2),
  );
}

// ------------------------------------------------------------------ Widgets comunes

class IconoApp extends StatelessWidget {
  const IconoApp({super.key, required this.app, this.tam = 56});
  final AppInfo app;
  final double tam;

  @override
  Widget build(BuildContext context) {
    final icono = app.icono;
    if (icono == null) return Mosaico(icono: Icons.android_rounded, colores: G.gris, tam: tam);
    return ClipRRect(
      borderRadius: BorderRadius.circular(tam * 0.22),
      child: Image.memory(icono, width: tam, height: tam, gaplessPlayback: true),
    );
  }
}

class BotonPrimario extends StatelessWidget {
  const BotonPrimario({
    super.key,
    required this.child,
    required this.onTap,
    this.alto = 56,
    this.ancho,
    this.radio = 18,
    this.padding = const EdgeInsets.symmetric(horizontal: 22),
  });

  final Widget child;
  final VoidCallback? onTap;
  final double alto;
  final double? ancho;
  final double radio;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final acento = EstadoScope.of(context).colorAcento;
    return Opacity(
      opacity: onTap == null ? 0.5 : 1,
      child: SizedBox(
        height: alto,
        width: ancho,
        child: Material(
          color: Colors.transparent,
          child: Ink(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(radio),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [C.cian, acento],
              ),
              boxShadow: [BoxShadow(color: acento.withOpacity(0.4), blurRadius: 28, offset: const Offset(0, 10))],
            ),
            child: InkWell(
              borderRadius: BorderRadius.circular(radio),
              onTap: onTap,
              child: Padding(
                padding: padding,
                child: DefaultTextStyle.merge(
                  style: const TextStyle(color: C.fondo, fontSize: 16, fontWeight: FontWeight.w600),
                  child: IconTheme.merge(
                    data: const IconThemeData(color: C.fondo, size: 22),
                    child: Center(child: child),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class BotonRedondo extends StatelessWidget {
  const BotonRedondo({
    super.key,
    required this.icono,
    required this.onTap,
    required this.etiqueta,
    this.tam = 52,
    this.primario = false,
    this.oscuro = false,
  });

  final IconData icono;
  final VoidCallback? onTap;
  final String etiqueta;
  final double tam;
  final bool primario;
  final bool oscuro;

  @override
  Widget build(BuildContext context) {
    final acento = EstadoScope.of(context).colorAcento;
    final decoracion = primario
        ? BoxDecoration(
            shape: BoxShape.circle,
            gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [C.cian, acento]),
            boxShadow: [BoxShadow(color: acento.withOpacity(0.45), blurRadius: 30, offset: const Offset(0, 10))],
          )
        : BoxDecoration(
            shape: BoxShape.circle,
            color: oscuro ? const Color(0x80000000) : C.boton,
            border: Border.all(color: oscuro ? const Color(0x40FFFFFF) : C.borde),
          );
    return Semantics(
      button: true,
      label: etiqueta,
      child: SizedBox(
        width: tam,
        height: tam,
        child: Material(
          color: Colors.transparent,
          shape: const CircleBorder(),
          child: Ink(
            decoration: decoracion,
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: onTap,
              child: Icon(icono, size: tam * 0.45, color: primario ? C.fondo : Colors.white),
            ),
          ),
        ),
      ),
    );
  }
}

/// Botón ancho con ícono de color, título y subtítulo.
class BotonGrande extends StatelessWidget {
  const BotonGrande({
    super.key,
    required this.icono,
    required this.titulo,
    required this.subtitulo,
    required this.onTap,
    this.colores,
    this.resaltado = false,
    this.alto = 68,
  });

  final IconData icono;
  final String titulo;
  final String subtitulo;
  final VoidCallback? onTap;
  final List<Color>? colores;
  final bool resaltado;
  final double alto;

  @override
  Widget build(BuildContext context) {
    final cols = colores;
    return BotonVidrio(
      alto: alto,
      radio: 20,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      color: resaltado ? const Color(0x24FFB547) : C.vidrio,
      borde: resaltado ? const Color(0xA6FFB547) : C.borde,
      onTap: onTap,
      child: Row(
        children: [
          if (cols == null)
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(color: const Color(0x1AFFFFFF), borderRadius: BorderRadius.circular(12)),
              child: Icon(icono, color: Colors.white, size: 22),
            )
          else
            Mosaico(icono: icono, colores: cols, tam: 40),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(titulo, maxLines: 1, overflow: TextOverflow.ellipsis),
                Text(
                  subtitulo,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 12, color: C.suave, fontWeight: FontWeight.w400),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Botón de opción (dígitos, días, colores...).
class ChipOpcion extends StatelessWidget {
  const ChipOpcion({
    super.key,
    required this.texto,
    required this.activo,
    required this.onTap,
    this.etiqueta,
    this.alto = 44,
  });

  final String texto;
  final bool activo;
  final VoidCallback onTap;
  final String? etiqueta;
  final double alto;

  @override
  Widget build(BuildContext context) {
    final acento = EstadoScope.of(context).colorAcento;
    return Semantics(
      button: true,
      selected: activo,
      label: etiqueta ?? texto,
      excludeSemantics: true,
      child: SizedBox(
        height: alto,
        child: Material(
          color: Colors.transparent,
          child: Ink(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              gradient: activo ? LinearGradient(colors: [C.cian, acento]) : null,
              color: activo ? null : const Color(0x0FFFFFFF),
              border: Border.all(color: const Color(0x1AFFFFFF)),
            ),
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: onTap,
              child: Center(
                child: Text(
                  texto,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: activo ? C.fondo : C.texto,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Pastilla extends StatelessWidget {
  const _Pastilla({required this.icono, required this.colorIcono, required this.child});
  final IconData icono;
  final Color colorIcono;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 44,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: const Color(0x14FFFFFF),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: C.borde),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [Icon(icono, color: colorIcono, size: 20), const SizedBox(width: 8), child],
      ),
    );
  }
}

/// Título de cada pantalla con la hora y el clima.
class Encabezado extends StatelessWidget {
  const Encabezado({super.key, required this.titulo, required this.subtitulo, this.mostrarHora = true});
  final String titulo;
  final String subtitulo;
  final bool mostrarHora;

  @override
  Widget build(BuildContext context) {
    final e = EstadoScope.of(context);
    final clima = e.clima;
    return SizedBox(
      height: 56,
      child: Row(
        children: [
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  titulo,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w600, letterSpacing: -0.5, height: 1.1),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitulo,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 15, color: C.suave),
                ),
              ],
            ),
          ),
          if (mostrarHora) ...[
            _Pastilla(
              icono: Icons.schedule_rounded,
              colorIcono: const Color(0xFF8B7CFF),
              child: ConReloj(
                builder: (_, ahora) => Text(
                  horaTexto(ahora, e.formato24),
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                ),
              ),
            ),
            const SizedBox(width: 10),
          ],
          _Pastilla(
            icono: clima?.icono ?? Icons.cloud_rounded,
            colorIcono: C.cian,
            child: Text.rich(
              TextSpan(children: [
                TextSpan(
                  text: clima == null ? '--°' : '${clima.temperatura.round()}°',
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                TextSpan(
                  text: '  ${clima?.descripcion ?? 'Clima'} · ${e.ciudad}',
                  style: const TextStyle(color: C.suave),
                ),
              ]),
              style: const TextStyle(fontSize: 15),
            ),
          ),
        ],
      ),
    );
  }
}

// ------------------------------------------------------------------ Barra de abajo

class ItemDock {
  const ItemDock(this.icono, this.texto, this.colores);
  final IconData icono;
  final String texto;
  final List<Color> colores;
}

const List<ItemDock> itemsDock = [
  ItemDock(Icons.home_rounded, 'Inicio', G.violeta),
  ItemDock(Icons.navigation_rounded, 'Mapas', G.verde),
  ItemDock(Icons.radio_rounded, 'Radio', G.naranja),
  ItemDock(Icons.music_note_rounded, 'Música', G.rosa),
  ItemDock(Icons.smart_display_rounded, 'Videos', G.rojo),
  ItemDock(Icons.phone_rounded, 'Teléfono', G.verde2),
  ItemDock(Icons.apps_rounded, 'Apps', G.cian),
  ItemDock(Icons.tune_rounded, 'Ajustes', G.gris),
];

class Dock extends StatelessWidget {
  const Dock({super.key, required this.actual, required this.alTocar});
  final int actual;
  final ValueChanged<int> alTocar;

  @override
  Widget build(BuildContext context) {
    return Vidrio(
      radio: 26,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      child: Row(
        children: [
          for (var i = 0; i < itemsDock.length; i++)
            Expanded(child: _BotonDock(item: itemsDock[i], activo: i == actual, onTap: () => alTocar(i))),
        ],
      ),
    );
  }
}

class _BotonDock extends StatelessWidget {
  const _BotonDock({required this.item, required this.activo, required this.onTap});
  final ItemDock item;
  final bool activo;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      selected: activo,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: onTap,
          child: Container(
            margin: const EdgeInsets.symmetric(horizontal: 3),
            decoration: BoxDecoration(
              color: activo ? const Color(0x1AFFFFFF) : Colors.transparent,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Mosaico(icono: item.icono, colores: item.colores, tam: 48, brillo: activo),
                const SizedBox(height: 5),
                Text(
                  item.texto,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: activo ? FontWeight.w600 : FontWeight.w500,
                    color: activo ? Colors.white : const Color(0xFFAEB6C4),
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
