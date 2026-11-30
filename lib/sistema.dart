import 'dart:typed_data';

import 'package:flutter/services.dart';

/// Una app instalada en la radio.
class AppInfo {
  const AppInfo(this.nombre, this.paquete, this.icono);
  final String nombre;
  final String paquete;
  final Uint8List? icono;
}

/// La canción que está sonando en cualquier app (Spotify, Bluetooth, USB...).
class MusicaActual {
  const MusicaActual({
    required this.titulo,
    required this.artista,
    required this.album,
    required this.app,
    required this.sonando,
    required this.duracion,
    required this.posicion,
    this.portada,
  });

  final String titulo;
  final String artista;
  final String album;
  final String app;
  final bool sonando;
  final int duracion; // milisegundos
  final int posicion; // milisegundos
  final Uint8List? portada;

  MusicaActual conPortada(Uint8List? p) => MusicaActual(
        titulo: titulo,
        artista: artista,
        album: album,
        app: app,
        sonando: sonando,
        duracion: duracion,
        posicion: posicion,
        portada: p,
      );
}

/// Puente con el código nativo de Android (MainActivity.kt).
class Sistema {
  static const MethodChannel _canal = MethodChannel('mi_radio/sistema');

  /// Lista de apps que se pueden abrir, con su ícono.
  static Future<List<AppInfo>> apps() async {
    try {
      final r = await _canal.invokeMethod<List<dynamic>>('apps');
      final lista = (r ?? <dynamic>[])
          .map((e) {
            final m = Map<String, dynamic>.from(e as Map);
            return AppInfo(
              (m['nombre'] as String?) ?? '',
              (m['paquete'] as String?) ?? '',
              m['icono'] as Uint8List?,
            );
          })
          .where((a) => a.paquete.isNotEmpty)
          .toList();
      lista.sort((a, b) => a.nombre.toLowerCase().compareTo(b.nombre.toLowerCase()));
      return lista;
    } catch (_) {
      return <AppInfo>[];
    }
  }

  static Future<bool> abrirApp(String paquete) async {
    try {
      return await _canal.invokeMethod<bool>('abrirApp', {'paquete': paquete}) ?? false;
    } catch (_) {
      return false;
    }
  }

  /// ¿La app tiene permiso para ver la canción que suena?
  static Future<bool> permisoMusica() async {
    try {
      return await _canal.invokeMethod<bool>('permisoMusica') ?? false;
    } catch (_) {
      return false;
    }
  }

  /// Abre la pantalla de Android para dar el permiso de notificaciones.
  static Future<void> pedirPermisoMusica() async {
    try {
      await _canal.invokeMethod<bool>('pedirPermisoMusica');
    } catch (_) {}
  }

  static Future<MusicaActual?> musicaActual({bool portada = false}) async {
    try {
      final r = await _canal.invokeMethod<Map<dynamic, dynamic>>('musicaActual', {'portada': portada});
      if (r == null) return null;
      final m = Map<String, dynamic>.from(r);
      return MusicaActual(
        titulo: (m['titulo'] as String?) ?? '',
        artista: (m['artista'] as String?) ?? '',
        album: (m['album'] as String?) ?? '',
        app: (m['app'] as String?) ?? '',
        sonando: (m['sonando'] as bool?) ?? false,
        duracion: (m['duracion'] as num?)?.toInt() ?? 0,
        posicion: (m['posicion'] as num?)?.toInt() ?? 0,
        portada: m['portada'] as Uint8List?,
      );
    } catch (_) {
      return null;
    }
  }

  /// 'play_pausa', 'siguiente' o 'anterior'. Controla lo que esté sonando.
  static Future<void> controlMusica(String accion) async {
    try {
      await _canal.invokeMethod<bool>('control', {'accion': accion});
    } catch (_) {}
  }

  static Future<void> buscarEnCancion(int milisegundos) async {
    try {
      await _canal.invokeMethod<bool>('buscar', {'ms': milisegundos});
    } catch (_) {}
  }

  static Future<bool> ecualizador() async {
    try {
      return await _canal.invokeMethod<bool>('ecualizador') ?? false;
    } catch (_) {
      return false;
    }
  }

  /// Devuelve [volumen actual, volumen máximo].
  static Future<List<int>> volumen() async {
    try {
      final r = await _canal.invokeMethod<List<dynamic>>('volumen');
      if (r != null && r.length == 2) return [r[0] as int, r[1] as int];
    } catch (_) {}
    return [0, 15];
  }

  static Future<void> ponerVolumen(int valor) async {
    try {
      await _canal.invokeMethod<bool>('ponerVolumen', {'valor': valor});
    } catch (_) {}
  }

  /// Brillo de la pantalla mientras se usa la app: 0 a 1, o -1 para el brillo normal del sistema.
  static Future<void> brillo(double valor) async {
    try {
      await _canal.invokeMethod<bool>('brillo', {'valor': valor});
    } catch (_) {}
  }

  /// Silencia o quita el silencio. Devuelve true si quedó en silencio.
  static Future<bool> silencio() async {
    try {
      return await _canal.invokeMethod<bool>('silencio') ?? false;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> estaSilenciado() async {
    try {
      return await _canal.invokeMethod<bool>('estaSilenciado') ?? false;
    } catch (_) {
      return false;
    }
  }

  static Future<void> abrirWifi() async {
    try {
      await _canal.invokeMethod<bool>('wifi');
    } catch (_) {}
  }

  static Future<void> abrirBluetooth() async {
    try {
      await _canal.invokeMethod<bool>('bluetooth');
    } catch (_) {}
  }

  static Future<void> abrirAjustes() async {
    try {
      await _canal.invokeMethod<bool>('ajustes');
    } catch (_) {}
  }

  static Future<void> abrirAjustesInicio() async {
    try {
      await _canal.invokeMethod<bool>('ajustesInicio');
    } catch (_) {}
  }

  /// Abre el selector de Android para elegir videos (memoria, USB o tarjeta).
  /// Devuelve la dirección de cada video y su nombre, o null si se canceló.
  static Future<List<({String uri, String nombre})>?> elegirVideos() async {
    final r = await _canal.invokeMethod<List<Object?>>('elegirVideos');
    if (r == null) return null;
    return [
      for (final v in r)
        if (v is Map && v['uri'] is String) (uri: v['uri'] as String, nombre: (v['nombre'] as String?) ?? 'Video'),
    ];
  }

  /// Elige una foto y la copia a la memoria de la app. Devuelve la ruta de la copia.
  static Future<String?> elegirFoto() => _canal.invokeMethod<String>('elegirFoto');

  /// Error que cerró la app la última vez (o null si no hubo).
  static Future<String?> ultimoError() async {
    try {
      return await _canal.invokeMethod<String>('ultimoError');
    } catch (_) {
      return null;
    }
  }

  /// Borra una foto vieja guardada por la app.
  static Future<void> borrarArchivo(String ruta) async {
    try {
      await _canal.invokeMethod<bool>('borrarArchivo', {'ruta': ruta});
    } catch (_) {}
  }
}
