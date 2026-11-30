import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';

import '../camioneta.dart';
import '../comunes.dart';
import '../estado.dart';
import '../sistema.dart';
import '../tema.dart';

class PaginaAjustes extends StatefulWidget {
  const PaginaAjustes({super.key, required this.irA});
  final ValueChanged<int> irA;

  @override
  State<PaginaAjustes> createState() => _PaginaAjustesState();
}

class _PaginaAjustesState extends State<PaginaAjustes> {
  TextEditingController? _nombre;
  TextEditingController? _ciudad;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_nombre == null) {
      final e = EstadoScope.leer(context);
      _nombre = TextEditingController(text: e.nombre);
      _ciudad = TextEditingController(text: e.ciudad);
    }
  }

  @override
  void dispose() {
    _nombre?.dispose();
    _ciudad?.dispose();
    super.dispose();
  }

  Future<void> _elegirFoto(AppState e) async {
    try {
      final r = await FilePicker.platform.pickFiles(type: FileType.image);
      final ruta = (r == null || r.files.isEmpty) ? null : r.files.first.path;
      if (ruta == null) return;
      final dir = await getApplicationDocumentsDirectory();
      final punto = ruta.lastIndexOf('.');
      final extension = punto >= 0 ? ruta.substring(punto) : '.jpg';
      final destino = '${dir.path}/camioneta_${DateTime.now().millisecondsSinceEpoch}$extension';
      await File(ruta).copy(destino);
      final anterior = e.fotoCamioneta;
      e.actualizar(() => e.fotoCamioneta = destino);
      if (anterior != null) {
        try {
          await File(anterior).delete();
        } catch (_) {}
      }
    } catch (_) {
      if (mounted) avisar(context, 'No se pudo cargar la foto.');
    }
  }

  void _guardarCiudad(AppState e) {
    final c = (_ciudad?.text ?? '').trim();
    if (c.isEmpty) return;
    e.actualizar(() => e.ciudad = c);
    e.actualizarClima();
  }

  Widget _perfil(AppState e) {
    return _Tarjeta(
      titulo: 'Tu camioneta',
      children: [
        Container(
          height: 110,
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(color: const Color(0x4D000000), borderRadius: BorderRadius.circular(16)),
          child: Center(
            child: VistaCamioneta(luces: false, color: e.colorCamioneta, foto: e.fotoCamioneta, brilloPiso: false),
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: BotonVidrio(
                alto: 52,
                radio: 14,
                padding: const EdgeInsets.symmetric(horizontal: 10),
                onTap: () => _elegirFoto(e),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.photo_library_rounded, size: 20),
                    SizedBox(width: 8),
                    Flexible(child: Text('Poner foto real', style: TextStyle(fontSize: 15))),
                  ],
                ),
              ),
            ),
            if (e.fotoCamioneta != null) ...[
              const SizedBox(width: 8),
              Expanded(
                child: BotonVidrio(
                  alto: 52,
                  radio: 14,
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  onTap: () => e.actualizar(() => e.fotoCamioneta = null),
                  child: const Text('Usar el dibujo', style: TextStyle(fontSize: 15)),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 12),
        const Text('Color del dibujo', style: TextStyle(fontSize: 15, color: C.claro)),
        const SizedBox(height: 8),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            for (var i = 0; i < ColoresCamioneta.tonos.length; i++)
              _Muestra(
                colores: [ColoresCamioneta.tonos[i][0], ColoresCamioneta.tonos[i][2]],
                activo: e.colorCamioneta == i,
                etiqueta: 'Camioneta ${ColoresCamioneta.nombres[i].toLowerCase()}',
                tam: 48,
                onTap: () => e.actualizar(() => e.colorCamioneta = i),
              ),
          ],
        ),
        const SizedBox(height: 16),
        TextField(
          controller: _nombre,
          style: const TextStyle(fontSize: 18),
          decoration: campo('Nombre para el saludo', icono: Icons.person_rounded),
          textCapitalization: TextCapitalization.words,
          onChanged: (v) => e.actualizar(() => e.nombre = v.trim().isEmpty ? 'Anderson' : v.trim()),
        ),
        const SizedBox(height: 16),
        const Text('Color de la app', style: TextStyle(fontSize: 15, color: C.claro)),
        const SizedBox(height: 8),
        Wrap(
          spacing: 12,
          runSpacing: 10,
          children: [
            for (var i = 0; i < AppState.acentos.length; i++)
              _Muestra(
                colores: [C.cian, AppState.acentos[i]],
                activo: e.acento == i,
                tam: 48,
                etiqueta: 'Color ${AppState.nombresAcento[i].toLowerCase()}',
                onTap: () => e.actualizar(() => e.acento = i),
              ),
          ],
        ),
      ],
    );
  }

  Widget _pantalla(AppState e) {
    return _Tarjeta(
      titulo: 'Pantalla',
      children: [
        _Interruptor(
          titulo: 'Hora de 24 horas',
          detalle: e.formato24 ? 'Ejemplo: 19:30' : 'Ejemplo: 7:30',
          valor: e.formato24,
          alCambiar: (v) => e.actualizar(() => e.formato24 = v),
        ),
        _Interruptor(
          titulo: 'Animaciones',
          detalle: 'Apágalas si la radio se pone lenta',
          valor: e.animaciones,
          alCambiar: (v) => e.actualizar(() => e.animaciones = v),
        ),
        const SizedBox(height: 10),
        const Text('Apagar la pantalla sola si no se usa', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
        const Text('La música sigue sonando', style: TextStyle(fontSize: 14, color: C.suave)),
        const SizedBox(height: 8),
        Row(
          children: [
            for (final (min, texto) in const [(0, 'Nunca'), (5, '5 min'), (10, '10 min'), (30, '30 min')]) ...[
              Expanded(
                child: ChipOpcion(
                  texto: texto,
                  activo: e.minutosApagar == min,
                  alto: 50,
                  onTap: () => e.actualizar(() => e.minutosApagar = min),
                ),
              ),
              if (min != 30) const SizedBox(width: 8),
            ],
          ],
        ),
        const SizedBox(height: 14),
        const Text('Paisaje del inicio', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
        const Text('Automático cambia con la hora del día', style: TextStyle(fontSize: 14, color: C.suave)),
        const SizedBox(height: 8),
        Row(
          children: [
            for (final (valor, texto) in const [('auto', 'Automático'), ('dia', 'Día'), ('noche', 'Noche')]) ...[
              Expanded(
                child: ChipOpcion(
                  texto: texto,
                  activo: e.escena == valor,
                  alto: 50,
                  onTap: () => e.actualizar(() => e.escena = valor),
                ),
              ),
              if (valor != 'noche') const SizedBox(width: 8),
            ],
          ],
        ),
        const SizedBox(height: 14),
        BotonVidrio(
          alto: 56,
          onTap: e.apagarPantalla,
          child: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.power_settings_new_rounded),
              SizedBox(width: 10),
              Text('Apagar pantalla ahora', style: TextStyle(fontSize: 16)),
            ],
          ),
        ),
      ],
    );
  }

  Widget _musica(AppState e) {
    return _Tarjeta(
      titulo: 'Música',
      children: [
        Row(
          children: [
            Icon(
              e.permisoMusica ? Icons.check_circle_rounded : Icons.error_outline_rounded,
              color: e.permisoMusica ? const Color(0xFF4ADE80) : C.ambar,
              size: 30,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    e.permisoMusica ? 'Ve la canción que suena' : 'Falta un permiso',
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                  ),
                  Text(
                    e.permisoMusica
                        ? 'Nombre, artista y portada de cualquier app'
                        : 'Activa «Mi Radio» en Acceso a notificaciones',
                    style: const TextStyle(fontSize: 14, color: C.suave),
                  ),
                ],
              ),
            ),
          ],
        ),
        if (!e.permisoMusica) ...[
          const SizedBox(height: 10),
          BotonPrimario(
            alto: 54,
            onTap: Sistema.pedirPermisoMusica,
            child: const Text('Dar permiso'),
          ),
        ],
      ],
    );
  }

  Widget _vinculadas() {
    return const _Tarjeta(
      titulo: 'Apps de la radio',
      children: [
        _FilaVinculada(tipo: 'radio', icono: Icons.radio_rounded, colores: G.naranja, titulo: 'Radio FM'),
        _FilaVinculada(tipo: 'telefono', icono: Icons.phone_rounded, colores: G.verde2, titulo: 'Teléfono Bluetooth'),
        _FilaVinculada(tipo: 'musica', icono: Icons.music_note_rounded, colores: G.rosa, titulo: 'Música'),
      ],
    );
  }

  Widget _clima(AppState e) {
    final clima = e.clima;
    return _Tarjeta(
      titulo: 'Clima',
      children: [
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _ciudad,
                style: const TextStyle(fontSize: 18),
                decoration: campo('Ciudad', icono: Icons.location_city_rounded),
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => _guardarCiudad(e),
              ),
            ),
            const SizedBox(width: 10),
            Tooltip(
              message: 'Actualizar el clima',
              child: BotonVidrio(
                alto: 56,
                ancho: 56,
                padding: EdgeInsets.zero,
                onTap: () => _guardarCiudad(e),
                child: const Icon(Icons.refresh_rounded),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          clima != null
              ? 'Ahora: ${clima.temperatura.round()}° · ${clima.descripcion}'
              : (e.climaCargando ? 'Buscando el clima…' : 'Sin datos del clima (necesita internet)'),
          style: const TextStyle(fontSize: 14, color: C.suave),
        ),
      ],
    );
  }

  Widget _sistema() {
    Widget boton(IconData icono, String texto, VoidCallback onTap) => Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: BotonVidrio(
            alto: 54,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            onTap: onTap,
            child: Row(
              children: [
                Icon(icono, size: 22),
                const SizedBox(width: 12),
                Expanded(child: Text(texto, style: const TextStyle(fontSize: 16))),
                const Icon(Icons.chevron_right_rounded, color: C.suave),
              ],
            ),
          ),
        );
    return _Tarjeta(
      titulo: 'Más opciones',
      children: [
        boton(Icons.record_voice_over_rounded, 'Avisos por voz y recordatorios', () => widget.irA(8)),
        boton(Icons.star_rounded, 'Apps favoritas (mantén presionada una app)', () => widget.irA(6)),
        boton(Icons.settings_rounded, 'Ajustes de la radio', Sistema.abrirAjustes),
        boton(Icons.home_rounded, 'Cambiar app de inicio', Sistema.abrirAjustesInicio),
        const Padding(
          padding: EdgeInsets.only(top: 4),
          child: Text('Mi Radio · versión 2.0', style: TextStyle(fontSize: 13, color: C.suave)),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final e = EstadoScope.of(context);
    return Column(
      children: [
        const Encabezado(titulo: 'Ajustes', subtitulo: 'Se configura una vez y queda guardado'),
        const SizedBox(height: 12),
        Expanded(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: ListView(padding: EdgeInsets.zero, children: [_perfil(e)]),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: ListView(
                  padding: EdgeInsets.zero,
                  children: [_pantalla(e), const SizedBox(height: 14), _musica(e)],
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: ListView(
                  padding: EdgeInsets.zero,
                  children: [_vinculadas(), const SizedBox(height: 14), _clima(e), const SizedBox(height: 14), _sistema()],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Tarjeta extends StatelessWidget {
  const _Tarjeta({required this.titulo, required this.children});
  final String titulo;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Vidrio(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [Etiqueta(titulo), const SizedBox(height: 12), ...children],
      ),
    );
  }
}

class _Interruptor extends StatelessWidget {
  const _Interruptor({required this.titulo, required this.detalle, required this.valor, required this.alCambiar});
  final String titulo;
  final String detalle;
  final bool valor;
  final ValueChanged<bool> alCambiar;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: () => alCambiar(!valor),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(titulo, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                  Text(detalle, style: const TextStyle(fontSize: 14, color: C.suave)),
                ],
              ),
            ),
            Semantics(label: titulo, child: Switch(value: valor, onChanged: alCambiar)),
          ],
        ),
      ),
    );
  }
}

class _Muestra extends StatelessWidget {
  const _Muestra({required this.colores, required this.activo, required this.etiqueta, required this.onTap, this.tam = 44});
  final List<Color> colores;
  final bool activo;
  final String etiqueta;
  final VoidCallback onTap;
  final double tam;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: activo,
      label: etiqueta,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          width: tam,
          height: tam,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: colores),
            border: Border.all(color: activo ? Colors.white : const Color(0x26FFFFFF), width: 3),
          ),
        ),
      ),
    );
  }
}

class _FilaVinculada extends StatelessWidget {
  const _FilaVinculada({required this.tipo, required this.icono, required this.colores, required this.titulo});
  final String tipo;
  final IconData icono;
  final List<Color> colores;
  final String titulo;

  @override
  Widget build(BuildContext context) {
    final e = EstadoScope.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Mosaico(icono: icono, colores: colores, tam: 42),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(titulo, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                Text(
                  e.nombreVinculada(tipo),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 14, color: C.suave),
                ),
              ],
            ),
          ),
          BotonVidrio(
            alto: 48,
            radio: 14,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            onTap: () => elegirApp(context, tipo),
            child: const Text('Cambiar', style: TextStyle(fontSize: 15)),
          ),
        ],
      ),
    );
  }
}
