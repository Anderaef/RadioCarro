import 'package:flutter_tts/flutter_tts.dart';

/// Voz de la radio (usa el motor de voz de Android).
class Voz {
  static final FlutterTts _tts = FlutterTts();
  static bool _listo = false;

  static Future<void> _preparar() async {
    if (_listo) return;
    try {
      final hayEspana = await _tts.isLanguageAvailable('es-ES');
      await _tts.setLanguage(hayEspana == true ? 'es-ES' : 'es-US');
      await _tts.setSpeechRate(0.48);
      await _tts.setPitch(1.0);
      await _tts.setVolume(1.0);
    } catch (_) {}
    _listo = true;
  }

  static Future<void> hablar(String texto) async {
    if (texto.trim().isEmpty) return;
    await _preparar();
    try {
      await _tts.stop();
      await _tts.speak(texto);
    } catch (_) {}
  }
}
