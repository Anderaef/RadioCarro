import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'comunes.dart';
import 'estado.dart';
import 'sistema.dart';
import 'pantallas/ajustes.dart';
import 'pantallas/apps.dart';
import 'pantallas/avisos.dart';
import 'pantallas/bienvenida.dart';
import 'pantallas/inicio.dart';
import 'pantallas/mapas.dart';
import 'pantallas/musica.dart';
import 'pantallas/radio.dart';
import 'pantallas/telefono.dart';
import 'pantallas/videos.dart';
import 'tema.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
  ]);
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  final preferencias = await SharedPreferences.getInstance();
  runApp(MiRadio(estado: AppState(preferencias)));
}

class MiRadio extends StatelessWidget {
  const MiRadio({super.key, required this.estado});
  final AppState estado;

  @override
  Widget build(BuildContext context) {
    final base = ThemeData(brightness: Brightness.dark, useMaterial3: true);
    return EstadoScope(
      estado: estado,
      child: MaterialApp(
        title: 'Mi Radio',
        debugShowCheckedModeBanner: false,
        locale: const Locale('es'),
        supportedLocales: const [Locale('es'), Locale('en')],
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        theme: base.copyWith(
          scaffoldBackgroundColor: C.fondo,
          colorScheme: const ColorScheme.dark(
            primary: C.acento,
            onPrimary: C.fondo,
            secondary: C.acento,
            surface: C.panel,
          ),
          textTheme: base.textTheme.apply(bodyColor: C.texto, displayColor: C.texto),
          snackBarTheme: const SnackBarThemeData(
            backgroundColor: Color(0xFF1D1F23),
            contentTextStyle: TextStyle(color: C.texto, fontSize: 17),
            actionTextColor: C.acento,
          ),
        ),
        // La pantalla apagada queda encima de todo, incluso del video en pantalla completa.
        // Todo se adapta al tamaño de la pantalla (radio, tablet o celular).
        builder: (context, hijo) => _Escala(child: _Vigilante(child: hijo ?? const SizedBox.shrink())),
        home: const Raiz(),
      ),
    );
  }
}

/// Adapta la app a cualquier pantalla. Está diseñada para un mínimo de 1000 x 600:
/// en pantallas más chicas (celulares o radios de 7") todo se reduce en la misma proporción,
/// así nada queda pegado ni cortado. En pantallas grandes se usa el espacio extra.
class _Escala extends StatelessWidget {
  const _Escala({required this.child});
  final Widget child;

  static const double _altoBase = 600;
  static const double _anchoBase = 1000;

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    final tam = mq.size;
    if (tam.isEmpty) return child;
    final escala = math.min(1.0, math.min(tam.height / _altoBase, tam.width / _anchoBase));
    if (escala >= 0.999) return child;
    final logico = Size(tam.width / escala, tam.height / escala);
    return FittedBox(
      fit: BoxFit.fill,
      alignment: Alignment.topLeft,
      child: SizedBox(
        width: logico.width,
        height: logico.height,
        child: MediaQuery(
          data: mq.copyWith(
            size: logico,
            devicePixelRatio: mq.devicePixelRatio * escala,
            padding: mq.padding / escala,
            viewPadding: mq.viewPadding / escala,
            viewInsets: mq.viewInsets / escala,
            systemGestureInsets: mq.systemGestureInsets / escala,
          ),
          child: child,
        ),
      ),
    );
  }
}

/// Apaga la pantalla sola si nadie la toca (si está activado en Ajustes) y
/// pone la capa negra de "pantalla apagada". La música sigue sonando.
class _Vigilante extends StatefulWidget {
  const _Vigilante({required this.child});
  final Widget child;

  @override
  State<_Vigilante> createState() => _VigilanteState();
}

class _VigilanteState extends State<_Vigilante> {
  Timer? _espera;
  int _minutos = 0;

  void _reiniciar() {
    _espera?.cancel();
    _espera = null;
    if (_minutos <= 0) return;
    _espera = Timer(Duration(minutes: _minutos), () {
      if (!mounted) return;
      final e = EstadoScope.leer(context);
      if (e.pantallaApagada) return;
      if (e.videoReproduciendo) {
        _reiniciar(); // mientras se ve un video no se apaga
        return;
      }
      e.apagarPantalla();
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final minutos = EstadoScope.of(context).minutosApagar;
    if (minutos != _minutos) {
      _minutos = minutos;
      _reiniciar();
    }
  }

  @override
  void dispose() {
    _espera?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final e = EstadoScope.of(context);
    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: (_) => _reiniciar(),
      child: Stack(
        fit: StackFit.expand,
        children: [
          widget.child,
          if (e.pantallaApagada) const _PantallaApagada(),
        ],
      ),
    );
  }
}

class _PantallaApagada extends StatelessWidget {
  const _PantallaApagada();

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Pantalla apagada. Toca para encender.',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => EstadoScope.leer(context).encenderPantalla(),
        child: const Material(
          color: Colors.black,
          child: Align(
            alignment: Alignment(0, 0.85),
            child: Text('Toca para encender', style: TextStyle(fontSize: 16, color: Color(0x33FFFFFF))),
          ),
        ),
      ),
    );
  }
}

/// Páginas: 0 Inicio, 1 Mapas, 2 Radio, 3 Música, 4 Videos, 5 Teléfono, 6 Apps, 7 Ajustes, 8 Avisos.
class Raiz extends StatefulWidget {
  const Raiz({super.key});

  @override
  State<Raiz> createState() => _RaizState();
}

class _RaizState extends State<Raiz> {
  int _pagina = 0;
  bool _bienvenida = true;
  late final AppLifecycleListener _ciclo;

  @override
  void initState() {
    super.initState();
    // Después del primer dibujo: clima, lista de apps y música.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      EstadoScope.leer(context).iniciar();
      _revisarError();
    });
    _ciclo = AppLifecycleListener(
      onResume: () {
        if (!mounted) return;
        SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
        EstadoScope.leer(context).enPrimerPlano(true);
      },
      onPause: () {
        if (mounted) EstadoScope.leer(context).enPrimerPlano(false);
      },
    );
  }

  @override
  void dispose() {
    _ciclo.dispose();
    super.dispose();
  }

  /// Si la app se cerró sola la última vez, muestra el error para poder corregirlo.
  Future<void> _revisarError() async {
    final error = await Sistema.ultimoError();
    if (error == null || error.trim().isEmpty || !mounted) return;
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: C.panel,
        title: const Text('La app se cerró sola la última vez'),
        content: SizedBox(
          width: 640,
          height: 260,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Toma una captura de esto y mándasela a Anderaef para corregirlo:'),
              const SizedBox(height: 10),
              Expanded(
                child: SingleChildScrollView(
                  child: SelectableText(
                    error,
                    style: const TextStyle(fontSize: 12, fontFamily: 'monospace', color: C.claro),
                  ),
                ),
              ),
            ],
          ),
        ),
        actions: [
          FilledButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cerrar')),
        ],
      ),
    );
  }

  void _irA(int i) => setState(() => _pagina = i);

  @override
  Widget build(BuildContext context) {
    final paginas = <Widget>[
      PaginaInicio(irA: _irA),
      const PaginaMapas(),
      const PaginaRadio(),
      PaginaMusica(irA: _irA),
      PaginaVideos(irA: _irA),
      const PaginaTelefono(),
      const PaginaApps(),
      PaginaAjustes(irA: _irA),
      const PaginaAvisos(),
    ];
    return PopScope(
      canPop: false,
      // El botón "atrás" de la radio: enciende la pantalla o vuelve al inicio.
      onPopInvokedWithResult: (_, __) {
        final e = EstadoScope.leer(context);
        if (e.pantallaApagada) {
          e.encenderPantalla();
        } else if (_bienvenida) {
          setState(() => _bienvenida = false);
        } else if (_pagina != 0) {
          _irA(0);
        }
      },
      child: Scaffold(
        body: Fondo(
          child: SafeArea(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 500),
              child: _bienvenida
                ? PantallaBienvenida(
                    key: const ValueKey('bienvenida'),
                    alTerminar: () {
                      if (mounted) setState(() => _bienvenida = false);
                    },
                  )
                : Padding(
                    key: const ValueKey('inicio'),
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                    child: Column(
                      children: [
                        Expanded(
                          child: IndexedStack(
                            index: _pagina,
                            sizing: StackFit.expand,
                            children: [
                              // Las páginas que no se ven quedan quietas (no gastan memoria animando).
                              for (var i = 0; i < paginas.length; i++)
                                TickerMode(enabled: i == _pagina, child: paginas[i]),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                        SizedBox(height: 96, child: Dock(actual: _pagina, alTocar: _irA)),
                      ],
                    ),
                  ),
            ),
          ),
        ),
      ),
    );
  }
}
