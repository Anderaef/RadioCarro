import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'clima.dart';
import 'sistema.dart';

class Recordatorio {
  const Recordatorio(this.texto, this.fecha);
  final String texto;
  final DateTime fecha;

  Map<String, dynamic> aJson() => {'t': texto, 'f': fecha.toIso8601String()};
  static Recordatorio? deJson(dynamic j) {
    try {
      final m = Map<String, dynamic>.from(j as Map);
      final f = DateTime.tryParse(m['f'] as String);
      if (f == null) return null;
      return Recordatorio(m['t'] as String, f);
    } catch (_) {
      return null;
    }
  }
}

class Contacto {
  const Contacto(this.nombre, this.numero);
  final String nombre;
  final String numero;

  Map<String, dynamic> aJson() => {'n': nombre, 't': numero};
  static Contacto? deJson(dynamic j) {
    try {
      final m = Map<String, dynamic>.from(j as Map);
      return Contacto(m['n'] as String, m['t'] as String);
    } catch (_) {
      return null;
    }
  }
}

/// Momentos del día para el paisaje del inicio.
enum Momento { amanecer, dia, atardecer, noche }

/// Todo lo que la app recuerda (se guarda en la radio) y lo que pasa en vivo.
class AppState extends ChangeNotifier {
  AppState(this._p) {
    _cargar();
  }

  final SharedPreferences _p;

  // ---- Ajustes guardados
  String nombre = 'Anderson';
  String ciudad = 'Piñas';
  int acento = 0;
  int colorCamioneta = 0;
  String? fotoCamioneta;
  bool formato24 = true;
  bool animaciones = true;
  int minutosApagar = 0; // 0 = nunca
  bool avisoCinturon = true;
  bool avisoSaludo = true;
  bool avisoClima = true;
  bool avisoMatricula = false;
  int? mesMatricula; // 1 = enero ... 12 = diciembre
  List<Recordatorio> recordatorios = <Recordatorio>[];
  Map<String, String> lugares = <String, String>{'Casa': '', 'Trabajo': '', 'Familia': ''};
  List<String> recientesMapa = <String>[];
  List<Contacto> favoritos = <Contacto>[];
  List<String> recientesTel = <String>[];
  List<String> appsFavoritas = <String>[];
  String? appRadio;
  String? appTelefono;
  String? appMusica;
  List<String> videos = <String>[]; // direcciones content:// (o rutas de la versión anterior)
  Map<String, String> nombresVideos = <String, String>{};

  // ---- En vivo
  Clima? clima;
  bool climaCargando = false;
  List<AppInfo> apps = <AppInfo>[];
  bool cargandoApps = false;
  bool permisoMusica = false; // permiso de notificaciones: sirve para ver la emisora de la radio
  Color? colorPortada;

  // Música y videos del pendrive y la memoria
  bool permisoArchivos = false;
  bool buscandoMedios = false;
  List<Medio> canciones = <Medio>[];
  String filtroMusica = 'todo'; // todo, usb, memoria
  Medio? cancion; // la que suena o la última elegida
  Uint8List? portada;
  bool sonandoMusica = false;
  int posicionMusica = 0;
  int duracionMusica = 0;
  bool aleatorio = false;
  bool repetir = false;
  int _erroresSeguidos = 0;
  Timer? _timerReproductor;

  // Radio FM del equipo
  ({String titulo, String subtitulo, bool sonando})? radio;
  bool _radioEncendida = false;
  bool pantallaApagada = false;
  double brillo = -1; // -1 = brillo normal del sistema
  bool silenciado = false;
  DateTime? finTemporizador;
  final ValueNotifier<int> pausarVideos = ValueNotifier<int>(0);
  bool videoReproduciendo = false; // para no apagar la pantalla sola mientras se ve un video

  Timer? _timerClima;
  Timer? _timerMusica;
  Timer? _timerTemporizador;

  static const List<Color> acentos = <Color>[
    Color(0xFFFFB020), // ámbar
    Color(0xFFFF5A4E), // rojo
    Color(0xFF4CC38A), // verde
    Color(0xFF5AA9FF), // azul
  ];
  static const List<String> nombresAcento = <String>['Ámbar', 'Rojo', 'Verde', 'Azul'];

  Color get colorAcento => (acento >= 0 && acento < acentos.length) ? acentos[acento] : acentos[0];

  static String saludo([DateTime? d]) {
    final h = (d ?? DateTime.now()).hour;
    if (h < 12) return 'Buenos días';
    if (h < 19) return 'Buenas tardes';
    return 'Buenas noches';
  }

  Momento momento([DateTime? d]) {
    final h = (d ?? DateTime.now()).hour;
    if (h >= 19 || h < 5) return Momento.noche;
    if (h < 7) return Momento.amanecer;
    if (h < 17) return Momento.dia;
    return Momento.atardecer;
  }

  // ------------------------------------------------------------ Guardar / cargar
  List<T> _lista<T>(String clave, T? Function(dynamic) convertir) {
    final texto = _p.getString(clave);
    if (texto == null) return <T>[];
    try {
      return (jsonDecode(texto) as List<dynamic>).map(convertir).whereType<T>().toList();
    } catch (_) {
      return <T>[];
    }
  }

  void _cargar() {
    nombre = _p.getString('nombre') ?? nombre;
    ciudad = _p.getString('ciudad') ?? ciudad;
    acento = _p.getInt('acento') ?? acento;
    colorCamioneta = _p.getInt('colorCamioneta') ?? colorCamioneta;
    fotoCamioneta = _p.getString('fotoCamioneta');
    formato24 = _p.getBool('formato24') ?? formato24;
    animaciones = _p.getBool('animaciones') ?? animaciones;
    minutosApagar = _p.getInt('minutosApagar') ?? minutosApagar;
    avisoCinturon = _p.getBool('avisoCinturon') ?? avisoCinturon;
    avisoSaludo = _p.getBool('avisoSaludo') ?? avisoSaludo;
    avisoClima = _p.getBool('avisoClima') ?? avisoClima;
    avisoMatricula = _p.getBool('avisoMatricula') ?? avisoMatricula;
    mesMatricula = _p.getInt('mesMatricula');
    recordatorios = _lista<Recordatorio>('recordatorios', Recordatorio.deJson);
    favoritos = _lista<Contacto>('favoritos', Contacto.deJson);
    final lj = _p.getString('lugares');
    if (lj != null) {
      try {
        lugares = Map<String, String>.from(jsonDecode(lj) as Map);
      } catch (_) {}
    }
    recientesMapa = _p.getStringList('recientesMapa') ?? <String>[];
    recientesTel = _p.getStringList('recientesTel') ?? <String>[];
    appsFavoritas = _p.getStringList('appsFavoritas') ?? <String>[];
    appRadio = _p.getString('appRadio');
    appTelefono = _p.getString('appTelefono');
    appMusica = _p.getString('appMusica');
    videos = _p.getStringList('videos') ?? <String>[];
    aleatorio = _p.getBool('aleatorio') ?? false;
    repetir = _p.getBool('repetir') ?? false;
    filtroMusica = _p.getString('filtroMusica') ?? 'todo';
    try {
      final n = jsonDecode(_p.getString('nombresVideos') ?? '{}') as Map<String, dynamic>;
      nombresVideos = n.map((k, v) => MapEntry(k, '$v'));
    } catch (_) {
      nombresVideos = <String, String>{};
    }
  }

  Future<void> _texto(String clave, String? valor) async {
    if (valor == null) {
      await _p.remove(clave);
    } else {
      await _p.setString(clave, valor);
    }
  }

  Future<void> _guardar() async {
    await _p.setString('nombre', nombre);
    await _p.setString('ciudad', ciudad);
    await _p.setInt('acento', acento);
    await _p.setInt('colorCamioneta', colorCamioneta);
    await _texto('fotoCamioneta', fotoCamioneta);
    await _p.setBool('formato24', formato24);
    await _p.setBool('animaciones', animaciones);
    await _p.setInt('minutosApagar', minutosApagar);
    await _p.setBool('avisoCinturon', avisoCinturon);
    await _p.setBool('avisoSaludo', avisoSaludo);
    await _p.setBool('avisoClima', avisoClima);
    await _p.setBool('avisoMatricula', avisoMatricula);
    if (mesMatricula == null) {
      await _p.remove('mesMatricula');
    } else {
      await _p.setInt('mesMatricula', mesMatricula!);
    }
    await _p.setString('recordatorios', jsonEncode(recordatorios.map((r) => r.aJson()).toList()));
    await _p.setString('favoritos', jsonEncode(favoritos.map((c) => c.aJson()).toList()));
    await _p.setString('lugares', jsonEncode(lugares));
    await _p.setStringList('recientesMapa', recientesMapa);
    await _p.setStringList('recientesTel', recientesTel);
    await _p.setStringList('appsFavoritas', appsFavoritas);
    await _texto('appRadio', appRadio);
    await _texto('appTelefono', appTelefono);
    await _texto('appMusica', appMusica);
    await _p.setStringList('videos', videos);
    await _p.setBool('aleatorio', aleatorio);
    await _p.setBool('repetir', repetir);
    await _p.setString('filtroMusica', filtroMusica);
    await _p.setString('nombresVideos', jsonEncode(nombresVideos));
  }

  /// Cambia algo, avisa a las pantallas y lo guarda.
  /// Nombre para mostrar de un video.
  String nombreVideo(String v) {
    final guardado = nombresVideos[v];
    if (guardado != null) return guardado;
    var texto = v;
    try {
      texto = Uri.decodeFull(v);
    } catch (_) {}
    return texto.split(RegExp(r'[\\/:]')).last;
  }

  void actualizar(VoidCallback cambio) {
    cambio();
    notifyListeners();
    unawaited(_guardar());
  }

  // ------------------------------------------------------------ Arranque
  Future<void> iniciar() async {
    // Las rutas viejas que ya no existen se quitan. Los videos del USB (content://) se quedan
    // aunque la memoria no esté puesta todavía: se revisan al reproducir.
    final existentes = videos.where((v) => v.startsWith('content://') || File(v).existsSync()).toList();
    if (existentes.length != videos.length) actualizar(() => videos = existentes);
    // Los recordatorios que pasaron hace más de una semana se borran solos.
    final limite = DateTime.now().subtract(const Duration(days: 7));
    final vigentes = recordatorios.where((r) => r.fecha.isAfter(limite)).toList();
    if (vigentes.length != recordatorios.length) actualizar(() => recordatorios = vigentes);
    unawaited(actualizarClima());
    unawaited(cargarApps());
    unawaited(revisarPermisoMusica());
    unawaited(revisarArchivos());
    _timerReproductor ??= Timer.periodic(const Duration(seconds: 1), (_) => _leerReproductor());
    silenciado = await Sistema.estaSilenciado();
    _timerClima?.cancel();
    _timerClima = Timer.periodic(const Duration(minutes: 30), (_) => actualizarClima());
  }

  /// Se llama cuando la app vuelve a primer plano o se va a segundo plano.
  void enPrimerPlano(bool visible) {
    if (visible) {
      unawaited(revisarPermisoMusica());
      // al volver (por ejemplo, después de aceptar el permiso o conectar el pendrive) se vuelve a buscar
      unawaited(revisarArchivos());
    } else {
      _timerMusica?.cancel();
      _timerMusica = null;
    }
  }

  Future<void> actualizarClima() async {
    climaCargando = true;
    notifyListeners();
    final c = await Clima.obtener(ciudad);
    climaCargando = false;
    if (c != null) clima = c;
    notifyListeners();
  }

  Future<void> cargarApps() async {
    cargandoApps = true;
    notifyListeners();
    apps = await Sistema.apps();
    cargandoApps = false;
    notifyListeners();
  }

  AppInfo? app(String paquete) {
    for (final a in apps) {
      if (a.paquete == paquete) return a;
    }
    return null;
  }

  void alternarFavorita(String paquete) {
    actualizar(() {
      final lista = <String>[...appsFavoritas];
      if (lista.contains(paquete)) {
        lista.remove(paquete);
      } else {
        lista.add(paquete);
        if (lista.length > 8) lista.removeAt(0);
      }
      appsFavoritas = lista;
    });
  }

  // ------------------------------------------------------------ Radio FM del equipo
  /// El permiso de notificaciones solo sirve para ver qué emisora suena; los botones funcionan sin él.
  Future<void> revisarPermisoMusica() async {
    permisoMusica = await Sistema.permisoMusica();
    notifyListeners();
    _timerMusica?.cancel();
    _timerMusica = null;
    await _leerRadio();
    var vuelta = 0;
    _timerMusica = Timer.periodic(const Duration(seconds: 2), (_) {
      vuelta++;
      if (pantallaApagada && vuelta % 3 != 0) return;
      _leerRadio();
    });
  }

  String? get paqueteRadio => paqueteDe('radio') ?? _buscar('radio');

  Future<void> _leerRadio() async {
    final paquete = paqueteRadio;
    if (!permisoMusica || paquete == null) return;
    final r = await Sistema.radioEstado(paquete);
    if (r?.titulo != radio?.titulo || r?.subtitulo != radio?.subtitulo || r?.sonando != radio?.sonando) {
      radio = r;
      notifyListeners();
    }
  }

  /// Cambia de emisora o pausa la radio sin abrir su app.
  Future<void> radioControl(String accion) async {
    final paquete = paqueteRadio;
    if (paquete == null) return;
    if (accion != 'pausar' && sonandoMusica) await pausarMusica();
    await Sistema.radioControl(paquete, accion);
    await Future<void>.delayed(const Duration(milliseconds: 700));
    await _leerRadio();
  }

  /// Enciende la radio. La primera vez la app de radio se abre un instante para arrancar y vuelve sola.
  Future<void> encenderRadio() async {
    final paquete = paqueteRadio;
    if (paquete == null) return;
    if (sonandoMusica) await pausarMusica();
    pausarVideos.value++;
    await Sistema.radioControl(paquete, 'reproducir');
    await Future<void>.delayed(const Duration(milliseconds: 1200));
    await _leerRadio();
    final suena = radio?.sonando ?? false;
    if (!suena && !_radioEncendida) await Sistema.abrirYVolver(paquete);
    _radioEncendida = true;
  }

  // ------------------------------------------------------------ Música y videos del pendrive
  Future<void> revisarArchivos() async {
    permisoArchivos = await Sistema.permisoArchivos();
    notifyListeners();
    if (permisoArchivos) await cargarMedios();
  }

  /// Pide el permiso para leer el pendrive y la memoria (una sola vez).
  Future<void> pedirPermisoArchivos() async {
    await Sistema.pedirPermisoArchivos();
    // Android muestra su ventana; al aceptar, la app vuelve y se revisa de nuevo.
    for (var i = 0; i < 20 && !permisoArchivos; i++) {
      await Future<void>.delayed(const Duration(seconds: 1));
      permisoArchivos = await Sistema.permisoArchivos();
    }
    notifyListeners();
    if (permisoArchivos) await cargarMedios();
  }

  /// Busca toda la música y los videos del pendrive, la tarjeta y la memoria.
  Future<void> cargarMedios() async {
    if (buscandoMedios) return;
    buscandoMedios = true;
    notifyListeners();
    final musica = await Sistema.bibliotecaMusica();
    final vids = await Sistema.bibliotecaVideos();
    canciones = musica;
    videos = [for (final v in vids) v.uri];
    nombresVideos = {for (final v in vids) v.uri: v.titulo};
    buscandoMedios = false;
    notifyListeners();
  }

  /// Canciones según el filtro elegido (todo, pendrive o memoria).
  List<Medio> get cola {
    switch (filtroMusica) {
      case 'usb':
        return canciones.where((c) => c.usb).toList();
      case 'memoria':
        return canciones.where((c) => !c.usb).toList();
      default:
        return canciones;
    }
  }

  bool get hayUsb => canciones.any((c) => c.usb);

  Future<void> reproducirCancion(Medio m) async {
    cancion = m;
    portada = null;
    colorPortada = null;
    posicionMusica = 0;
    duracionMusica = m.duracion;
    sonandoMusica = true;
    notifyListeners();
    pausarVideos.value++;
    final paquete = paqueteRadio;
    if (paquete != null && (radio?.sonando ?? false)) unawaited(Sistema.radioControl(paquete, 'pausar'));
    await Sistema.reproducir(m.uri);
    final p = await Sistema.portadaDe(m.uri);
    if (cancion?.uri != m.uri) return;
    portada = p;
    colorPortada = p == null ? null : await colorDominante(p);
    notifyListeners();
  }

  Future<void> alternarMusica() async {
    final actual = cancion;
    if (actual == null) {
      final c = cola;
      if (c.isNotEmpty) await reproducirCancion(aleatorio ? c[math.Random().nextInt(c.length)] : c.first);
      return;
    }
    final e = await Sistema.estadoMusica();
    if (!e.hay) {
      await reproducirCancion(actual);
    } else if (e.sonando) {
      await pausarMusica();
    } else {
      sonandoMusica = true;
      notifyListeners();
      pausarVideos.value++;
      await Sistema.seguirMusica();
    }
  }

  Future<void> pausarMusica() async {
    sonandoMusica = false;
    notifyListeners();
    await Sistema.pausarMusica();
  }

  Future<void> siguienteCancion() async {
    final c = cola;
    if (c.isEmpty) return;
    if (aleatorio && c.length > 1) {
      final r = math.Random();
      var m = c[r.nextInt(c.length)];
      while (m.uri == cancion?.uri) {
        m = c[r.nextInt(c.length)];
      }
      await reproducirCancion(m);
      return;
    }
    final i = c.indexWhere((m) => m.uri == cancion?.uri);
    await reproducirCancion(c[(i + 1) % c.length]);
  }

  Future<void> anteriorCancion() async {
    if (posicionMusica > 5000) {
      posicionMusica = 0;
      await Sistema.buscarMusica(0);
      return;
    }
    final c = cola;
    if (c.isEmpty) return;
    final i = c.indexWhere((m) => m.uri == cancion?.uri);
    await reproducirCancion(c[i <= 0 ? c.length - 1 : i - 1]);
  }

  Future<void> buscarEnCancion(int ms) async {
    posicionMusica = ms;
    await Sistema.buscarMusica(ms);
  }

  void cambiarFiltro(String filtro) => actualizar(() => filtroMusica = filtro);
  void alternarAleatorio() => actualizar(() => aleatorio = !aleatorio);
  void alternarRepetir() => actualizar(() => repetir = !repetir);

  bool _leyendoReproductor = false;

  /// Cada segundo: avance de la canción y paso a la siguiente cuando termina.
  Future<void> _leerReproductor() async {
    if (_leyendoReproductor || cancion == null) return;
    _leyendoReproductor = true;
    try {
      final e = await Sistema.estadoMusica();
      posicionMusica = e.posicion;
      if (e.duracion > 0) duracionMusica = e.duracion;
      if (e.termino) {
        if (e.error) {
          _erroresSeguidos++;
          // si varias canciones seguidas no se pueden leer (pendrive sacado), se detiene
          if (_erroresSeguidos >= math.min(5, math.max(1, cola.length))) {
            _erroresSeguidos = 0;
            sonandoMusica = false;
            notifyListeners();
            return;
          }
        } else {
          _erroresSeguidos = 0;
        }
        if (repetir && !e.error && cancion != null) {
          await reproducirCancion(cancion!);
        } else {
          await siguienteCancion();
        }
        return;
      }
      if (e.hay && e.sonando != sonandoMusica) {
        sonandoMusica = e.sonando;
        notifyListeners();
      }
    } catch (_) {
      // se intenta en la siguiente vuelta
    } finally {
      _leyendoReproductor = false;
    }
  }

  // ------------------------------------------------------------ Pantalla, brillo, silencio, temporizador
  Future<void> apagarPantalla() async {
    pantallaApagada = true;
    notifyListeners();
    await Sistema.brillo(0);
  }

  Future<void> encenderPantalla() async {
    pantallaApagada = false;
    notifyListeners();
    await Sistema.brillo(brillo);
  }

  Future<void> ponerBrillo(double valor) async {
    brillo = valor;
    notifyListeners();
    await Sistema.brillo(valor);
  }

  Future<void> alternarSilencio() async {
    silenciado = await Sistema.silencio();
    notifyListeners();
  }

  void iniciarTemporizador(int minutos) {
    _timerTemporizador?.cancel();
    if (minutos <= 0) {
      finTemporizador = null;
      notifyListeners();
      return;
    }
    finTemporizador = DateTime.now().add(Duration(minutes: minutos));
    _timerTemporizador = Timer(Duration(minutes: minutos), () {
      finTemporizador = null;
      pausarMusica();
      final paquete = paqueteRadio;
      if (paquete != null) Sistema.radioControl(paquete, 'pausar');
      pausarVideos.value++;
      notifyListeners();
    });
    notifyListeners();
  }

  // ------------------------------------------------------------ Avisos
  List<String> recordatoriosDeHoy() {
    final hoy = DateTime.now();
    final dia = DateTime(hoy.year, hoy.month, hoy.day);
    final r = <String>[];
    for (final rec in recordatorios) {
      final f = DateTime(rec.fecha.year, rec.fecha.month, rec.fecha.day);
      final faltan = f.difference(dia).inDays;
      if (faltan == 0) {
        r.add('Hoy: ${rec.texto}');
      } else if (faltan == 1) {
        r.add('Mañana: ${rec.texto}');
      } else if (faltan < 0 && faltan >= -3) {
        r.add('Pendiente: ${rec.texto}');
      }
    }
    if (avisoMatricula && mesMatricula == hoy.month) {
      r.add('Este mes te toca la matrícula');
    }
    return r;
  }

  String textoBienvenida() {
    final partes = <String>[];
    if (avisoSaludo) partes.add('${saludo()}, $nombre.');
    if (avisoCinturon) partes.add('Recuerda ponerte el cinturón.');
    final c = clima;
    if (avisoClima && c != null) {
      partes.add('En $ciudad está ${c.descripcion.toLowerCase()}, con ${c.temperatura.round()} grados.');
    }
    partes.addAll(recordatoriosDeHoy().map((t) => '$t.'));
    return partes.join(' ');
  }

  // ------------------------------------------------------------ Apps vinculadas
  static const Map<String, List<String>> _claves = {
    'radio': ['radio', 'fm', 'tuner', 'sintonizador'],
    'telefono': ['bluetooth', 'btphone', 'bt phone', 'teléfono', 'telefono', 'phone', 'dialer', 'bt'],
    'musica': ['bt music', 'música', 'musica', 'music', 'media', 'player'],
  };

  String? paqueteDe(String tipo) {
    switch (tipo) {
      case 'radio':
        return appRadio;
      case 'telefono':
        return appTelefono;
      default:
        return appMusica;
    }
  }

  void vincular(String tipo, String paquete) {
    actualizar(() {
      switch (tipo) {
        case 'radio':
          appRadio = paquete;
          break;
        case 'telefono':
          appTelefono = paquete;
          break;
        default:
          appMusica = paquete;
      }
    });
  }

  String? _buscar(String tipo) {
    final claves = _claves[tipo] ?? const <String>[];
    for (final c in claves) {
      for (final a in apps) {
        if (a.paquete == 'com.anderson.mi_radio') continue; // no confundirse con esta misma app
        if (a.nombre.toLowerCase().contains(c) || a.paquete.toLowerCase().contains(c)) return a.paquete;
      }
    }
    return null;
  }

  String nombreVinculada(String tipo) {
    final paquete = paqueteDe(tipo) ?? _buscar(tipo);
    if (paquete == null) return 'Sin elegir';
    return app(paquete)?.nombre ?? paquete;
  }

  Future<bool> abrirVinculada(String tipo) async {
    if (apps.isEmpty) await cargarApps();
    final paquete = paqueteDe(tipo) ?? _buscar(tipo);
    if (paquete == null) return false;
    return Sistema.abrirApp(paquete);
  }

  @override
  void dispose() {
    _timerClima?.cancel();
    _timerMusica?.cancel();
    _timerReproductor?.cancel();
    _timerTemporizador?.cancel();
    pausarVideos.dispose();
    super.dispose();
  }
}

/// Color principal de una portada (para teñir el brillo del fondo).
Future<Color?> colorDominante(Uint8List bytes) async {
  try {
    final codec = await ui.instantiateImageCodec(bytes, targetWidth: 24, targetHeight: 24);
    final cuadro = await codec.getNextFrame();
    final datos = await cuadro.image.toByteData(format: ui.ImageByteFormat.rawRgba);
    cuadro.image.dispose();
    if (datos == null) return null;
    double r = 0, g = 0, b = 0, peso = 0;
    for (var i = 0; i + 3 < datos.lengthInBytes; i += 4) {
      final pr = datos.getUint8(i);
      final pg = datos.getUint8(i + 1);
      final pb = datos.getUint8(i + 2);
      final maximo = math.max(pr, math.max(pg, pb));
      final minimo = math.min(pr, math.min(pg, pb));
      final saturacion = maximo == 0 ? 0.0 : (maximo - minimo) / maximo;
      final w = 0.1 + saturacion * (maximo / 255);
      r += pr * w;
      g += pg * w;
      b += pb * w;
      peso += w;
    }
    if (peso == 0) return null;
    return Color.fromARGB(255, (r / peso).round(), (g / peso).round(), (b / peso).round());
  } catch (_) {
    return null;
  }
}
