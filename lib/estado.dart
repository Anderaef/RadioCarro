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
  String escena = 'auto'; // auto, dia, noche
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
  bool permisoMusica = false;
  MusicaActual? musica;
  Color? colorPortada;
  bool pantallaApagada = false;
  double brillo = -1; // -1 = brillo normal del sistema
  bool silenciado = false;
  DateTime? finTemporizador;
  final ValueNotifier<int> pausarVideos = ValueNotifier<int>(0);
  bool videoReproduciendo = false; // para no apagar la pantalla sola mientras se ve un video

  Timer? _timerClima;
  Timer? _timerMusica;
  Timer? _timerTemporizador;
  String _ultimaCancion = '';

  static const List<Color> acentos = <Color>[
    Color(0xFF8B7CFF),
    Color(0xFF22D3EE),
    Color(0xFFF472B6),
    Color(0xFFFFB547),
  ];
  static const List<String> nombresAcento = <String>['Morado', 'Celeste', 'Rosado', 'Ámbar'];

  Color get colorAcento => (acento >= 0 && acento < acentos.length) ? acentos[acento] : acentos[0];

  static String saludo([DateTime? d]) {
    final h = (d ?? DateTime.now()).hour;
    if (h < 12) return 'Buenos días';
    if (h < 19) return 'Buenas tardes';
    return 'Buenas noches';
  }

  Momento momento([DateTime? d]) {
    if (escena == 'dia') return Momento.dia;
    if (escena == 'noche') return Momento.noche;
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
    escena = _p.getString('escena') ?? escena;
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
    await _p.setString('escena', escena);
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
    silenciado = await Sistema.estaSilenciado();
    _timerClima?.cancel();
    _timerClima = Timer.periodic(const Duration(minutes: 30), (_) => actualizarClima());
  }

  /// Se llama cuando la app vuelve a primer plano o se va a segundo plano.
  void enPrimerPlano(bool visible) {
    if (visible) {
      unawaited(revisarPermisoMusica());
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

  // ------------------------------------------------------------ Música que suena
  Future<void> revisarPermisoMusica() async {
    permisoMusica = await Sistema.permisoMusica();
    notifyListeners();
    _timerMusica?.cancel();
    _timerMusica = null;
    if (permisoMusica) {
      await _leerMusica();
      var vuelta = 0;
      _timerMusica = Timer.periodic(const Duration(seconds: 1), (_) {
        vuelta++;
        // Con la pantalla apagada se revisa cada 3 segundos para gastar menos.
        if (pantallaApagada && vuelta % 3 != 0) return;
        _leerMusica();
      });
    }
  }

  bool _leyendo = false;

  Future<void> _leerMusica() async {
    if (_leyendo) return; // si la lectura anterior no terminó, no se amontonan
    _leyendo = true;
    try {
      await _leerMusicaAhora();
    } catch (_) {
      // si Android no responde, se intenta en la siguiente vuelta
    } finally {
      _leyendo = false;
    }
  }

  Future<void> _leerMusicaAhora() async {
    final m = await Sistema.musicaActual();
    if (m == null) {
      if (musica != null) {
        musica = null;
        colorPortada = null;
        _ultimaCancion = '';
        notifyListeners();
      }
      return;
    }
    final clave = '${m.titulo}|${m.artista}|${m.app}';
    if (clave != _ultimaCancion) {
      _ultimaCancion = clave;
      final conPortada = await Sistema.musicaActual(portada: true);
      final portada = conPortada?.portada;
      musica = m.conPortada(portada);
      colorPortada = portada == null ? null : await colorDominante(portada);
      notifyListeners();
      return;
    }
    // La posición se actualiza sin redibujar toda la app: la barra de avance la lee sola cada segundo.
    final anterior = musica;
    musica = m.conPortada(anterior?.portada);
    if (anterior == null || anterior.sonando != m.sonando || anterior.duracion != m.duracion) {
      notifyListeners();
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
      Sistema.controlMusica('pausar');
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
