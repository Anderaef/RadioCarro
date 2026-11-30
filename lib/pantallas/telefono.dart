import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../comunes.dart';
import '../estado.dart';
import '../tema.dart';

/// Teclado para marcar y acceso a la app de teléfono Bluetooth de la radio.
class PaginaTelefono extends StatefulWidget {
  const PaginaTelefono({super.key});

  @override
  State<PaginaTelefono> createState() => _PaginaTelefonoState();
}

class _PaginaTelefonoState extends State<PaginaTelefono> {
  String _numero = '';

  static const _teclas = [
    ('1', ''), ('2', 'ABC'), ('3', 'DEF'),
    ('4', 'GHI'), ('5', 'JKL'), ('6', 'MNO'),
    ('7', 'PQRS'), ('8', 'TUV'), ('9', 'WXYZ'),
    ('*', ''), ('0', '+'), ('#', ''),
  ];

  void _pulsar(String d) {
    if (_numero.length < 15) setState(() => _numero += d);
  }

  Future<void> _llamar() async {
    if (_numero.isEmpty) {
      avisar(context, 'Marca un número primero.');
      return;
    }
    await llamar(context, _numero);
  }

  /// Agrega o edita un contacto favorito.
  Future<void> _nuevoFavorito({String numero = ''}) async {
    final e = EstadoScope.leer(context);
    final nombre = TextEditingController();
    final telefono = TextEditingController(text: numero);
    final r = await showDialog<Contacto>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: C.panel,
        title: const Text('Nuevo contacto favorito'),
        content: SizedBox(
          width: 480,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nombre,
                autofocus: true,
                textCapitalization: TextCapitalization.words,
                decoration: campo('Nombre (ej. Casa, Hija, Doctor)', icono: Icons.person_rounded),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: telefono,
                keyboardType: TextInputType.phone,
                decoration: campo('Número', icono: Icons.phone_rounded),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
          FilledButton(
            onPressed: () {
              final n = nombre.text.trim();
              final t = telefono.text.trim();
              if (n.isEmpty || t.isEmpty) return;
              Navigator.pop(ctx, Contacto(n, t));
            },
            child: const Text('Guardar'),
          ),
        ],
      ),
    );
    if (r != null) e.actualizar(() => e.favoritos = <Contacto>[...e.favoritos, r]);
  }

  Future<void> _quitarFavorito(int i) async {
    final e = EstadoScope.leer(context);
    final c = e.favoritos[i];
    final si = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: C.panel,
        title: Text('¿Quitar a ${c.nombre}?'),
        content: Text('Se borra de tus favoritos (${c.numero}).'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('No')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Sí, quitar')),
        ],
      ),
    );
    if (si == true) e.actualizar(() => e.favoritos = <Contacto>[...e.favoritos]..removeAt(i));
  }

  String _nombreDe(AppState e, String numero) {
    for (final c in e.favoritos) {
      if (c.numero.replaceAll(RegExp(r'[^0-9+*#]'), '') == numero) return c.nombre;
    }
    if (numero == '911') return 'ECU 911';
    return numero;
  }

  @override
  Widget build(BuildContext context) {
    final e = EstadoScope.of(context);
    return Column(
      children: [
        const Encabezado(titulo: 'Teléfono', subtitulo: 'Llama con un toque a tus favoritos'),
        const SizedBox(height: 12),
        Expanded(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                width: math.min(440.0, MediaQuery.sizeOf(context).width * 0.36),
                child: Vidrio(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SizedBox(
                        height: 56,
                        child: Row(
                          children: [
                            const SizedBox(width: 8),
                            Expanded(
                              child: Semantics(
                                liveRegion: true,
                                child: Text(
                                  _numero.isEmpty ? 'Marca un número' : _numero,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: _numero.isEmpty
                                      ? const TextStyle(fontSize: 20, color: C.tenue)
                                      : const TextStyle(fontSize: 34, fontWeight: FontWeight.w600, letterSpacing: 1),
                                ),
                              ),
                            ),
                            if (_numero.isNotEmpty)
                              IconButton(
                                tooltip: 'Guardar como favorito',
                                onPressed: () => _nuevoFavorito(numero: _numero),
                                icon: const Icon(Icons.star_border_rounded, size: 28),
                              ),
                            IconButton(
                              tooltip: 'Borrar',
                              onPressed: _numero.isEmpty
                                  ? null
                                  : () => setState(() => _numero = _numero.substring(0, _numero.length - 1)),
                              icon: const Icon(Icons.backspace_rounded),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 10),
                      Expanded(
                        child: Column(
                          children: [
                            for (var f = 0; f < 4; f++)
                              Expanded(
                                child: Padding(
                                  padding: EdgeInsets.only(bottom: f < 3 ? 10 : 0),
                                  child: Row(
                                    crossAxisAlignment: CrossAxisAlignment.stretch,
                                    children: [
                                      for (var k = 0; k < 3; k++)
                                        Expanded(
                                          child: Padding(
                                            padding: EdgeInsets.only(right: k < 2 ? 10 : 0),
                                            child: _Tecla(
                                              digito: _teclas[f * 3 + k].$1,
                                              letras: _teclas[f * 3 + k].$2,
                                              onTap: () => _pulsar(_teclas[f * 3 + k].$1),
                                            ),
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      SizedBox(
                        height: 60,
                        child: Material(
                          color: Colors.transparent,
                          child: Ink(
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(18),
                              gradient: const LinearGradient(colors: [Color(0xFF4ADE80), Color(0xFF16A34A)]),
                              boxShadow: const [
                                BoxShadow(color: Color(0x6622C55E), blurRadius: 30, offset: Offset(0, 10)),
                              ],
                            ),
                            child: InkWell(
                              borderRadius: BorderRadius.circular(18),
                              onTap: _llamar,
                              child: const Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(Icons.call_rounded, color: Color(0xFF04130A)),
                                  SizedBox(width: 10),
                                  Text(
                                    'Llamar',
                                    style: TextStyle(
                                      fontSize: 20,
                                      fontWeight: FontWeight.w600,
                                      color: Color(0xFF04130A),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Vidrio(
                  padding: const EdgeInsets.fromLTRB(22, 14, 22, 18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          const Expanded(child: Etiqueta('Favoritos')),
                          TextButton.icon(
                            onPressed: () => _nuevoFavorito(),
                            icon: const Icon(Icons.person_add_alt_1_rounded, color: C.cian),
                            label: const Text('Agregar', style: TextStyle(color: C.cian, fontSize: 16)),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Expanded(
                        flex: 6,
                        child: LayoutBuilder(
                          builder: (context, c) {
                            final columnas = c.maxWidth > 560 ? 3 : 2;
                            return GridView.count(
                              crossAxisCount: columnas,
                              mainAxisSpacing: 10,
                              crossAxisSpacing: 10,
                              childAspectRatio: 2.6,
                              padding: EdgeInsets.zero,
                              children: [
                                for (var i = 0; i < e.favoritos.length; i++)
                                  _Favorito(
                                    contacto: e.favoritos[i],
                                    colores: _coloresFavorito[i % _coloresFavorito.length],
                                    onTap: () => llamar(context, e.favoritos[i].numero),
                                    onQuitar: () => _quitarFavorito(i),
                                  ),
                                _Favorito(
                                  contacto: const Contacto('ECU 911', '911'),
                                  colores: G.rojo,
                                  onTap: () => llamar(context, '911'),
                                ),
                                if (e.favoritos.isEmpty)
                                  BotonVidrio(
                                    alto: null,
                                    radio: 18,
                                    onTap: () => _nuevoFavorito(),
                                    child: const Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(Icons.add_rounded),
                                        SizedBox(width: 8),
                                        Text('Agregar contacto', style: TextStyle(fontSize: 16)),
                                      ],
                                    ),
                                  ),
                              ],
                            );
                          },
                        ),
                      ),
                      const SizedBox(height: 12),
                      const Etiqueta('Llamadas recientes'),
                      const SizedBox(height: 6),
                      Expanded(
                        flex: 4,
                        child: e.recientesTel.isEmpty
                            ? const Center(
                                child: Text('Aquí salen los números que llames', style: TextStyle(color: C.suave, fontSize: 15)),
                              )
                            : ListView.separated(
                                padding: EdgeInsets.zero,
                                itemCount: e.recientesTel.length,
                                separatorBuilder: (_, __) => const SizedBox(height: 6),
                                itemBuilder: (context, i) {
                                  final n = e.recientesTel[i];
                                  final nombre = _nombreDe(e, n);
                                  return BotonVidrio(
                                    alto: 56,
                                    radio: 14,
                                    padding: const EdgeInsets.symmetric(horizontal: 14),
                                    onTap: () => llamar(context, n),
                                    child: Row(
                                      children: [
                                        const Icon(Icons.call_made_rounded, color: Color(0xFF4ADE80)),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: Text(
                                            nombre,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(fontSize: 17),
                                          ),
                                        ),
                                        if (nombre != n) Text(n, style: const TextStyle(fontSize: 14, color: C.suave)),
                                        const SizedBox(width: 10),
                                        const Icon(Icons.call_rounded, color: C.cian),
                                      ],
                                    ),
                                  );
                                },
                              ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: BotonPrimario(
                              alto: 58,
                              padding: const EdgeInsets.symmetric(horizontal: 14),
                              onTap: () => abrirVinculada(context, 'telefono'),
                              child: const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(Icons.bluetooth_rounded),
                                  SizedBox(width: 8),
                                  Flexible(child: Text('Contactos del celular (Bluetooth)', overflow: TextOverflow.ellipsis)),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          BotonVidrio(
                            alto: 58,
                            radio: 18,
                            padding: const EdgeInsets.symmetric(horizontal: 18),
                            onTap: () => elegirApp(context, 'telefono'),
                            child: const Text('Elegir app'),
                          ),
                        ],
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

const List<List<Color>> _coloresFavorito = [G.verde2, G.violeta, G.azul, G.ambar, G.rosa, G.cian];

class _Favorito extends StatelessWidget {
  const _Favorito({required this.contacto, required this.colores, required this.onTap, this.onQuitar});
  final Contacto contacto;
  final List<Color> colores;
  final VoidCallback onTap;
  final VoidCallback? onQuitar;

  @override
  Widget build(BuildContext context) {
    final inicial = contacto.nombre.isEmpty ? '?' : contacto.nombre.characters.first.toUpperCase();
    return Material(
      color: Colors.transparent,
      child: Ink(
        decoration: BoxDecoration(
          color: const Color(0x0FFFFFFF),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: C.borde),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: onTap,
          onLongPress: onQuitar,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              children: [
                Container(
                  width: 46,
                  height: 46,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: colores),
                  ),
                  child: Text(inicial, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        contacto.nombre,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
                      ),
                      Text(
                        contacto.numero,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 14, color: C.suave),
                      ),
                    ],
                  ),
                ),
                if (onQuitar != null)
                  IconButton(
                    tooltip: 'Quitar de favoritos',
                    onPressed: onQuitar,
                    icon: const Icon(Icons.close_rounded, size: 20, color: C.suave),
                  )
                else
                  const Icon(Icons.call_rounded, color: Colors.white),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Tecla extends StatelessWidget {
  const _Tecla({required this.digito, required this.letras, required this.onTap});
  final String digito;
  final String letras;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return BotonVidrio(
      alto: null,
      radio: 18,
      padding: EdgeInsets.zero,
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(digito, style: const TextStyle(fontSize: 30, height: 1.1)),
          if (letras.isNotEmpty)
            Text(
              letras,
              style: const TextStyle(fontSize: 11, letterSpacing: 1, color: C.suave, fontWeight: FontWeight.w500),
            ),
        ],
      ),
    );
  }
}
