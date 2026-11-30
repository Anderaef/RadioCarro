import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

String descripcionClima(int c) {
  if (c == 0) return 'Despejado';
  if (c <= 2) return 'Poco nublado';
  if (c == 3) return 'Nublado';
  if (c == 45 || c == 48) return 'Neblina';
  if (c >= 51 && c <= 57) return 'Llovizna';
  if ((c >= 61 && c <= 67) || (c >= 80 && c <= 82)) return 'Lluvia';
  if (c >= 71 && c <= 77) return 'Nieve';
  if (c >= 95) return 'Tormenta';
  return 'Nublado';
}

IconData iconoClima(int c) {
  if (c == 0) return Icons.wb_sunny_rounded;
  if (c <= 2) return Icons.wb_cloudy_rounded;
  if (c == 45 || c == 48) return Icons.blur_on_rounded;
  if ((c >= 51 && c <= 67) || (c >= 80 && c <= 82)) return Icons.water_drop_rounded;
  if (c >= 71 && c <= 77) return Icons.ac_unit_rounded;
  if (c >= 95) return Icons.flash_on_rounded;
  return Icons.cloud_rounded;
}

class DiaClima {
  const DiaClima(this.fecha, this.maxima, this.minima, this.codigo);
  final DateTime fecha;
  final double maxima;
  final double minima;
  final int codigo;

  IconData get icono => iconoClima(codigo);
}

/// Clima actual y pronóstico desde Open-Meteo (gratis, sin clave). Necesita internet.
class Clima {
  const Clima({
    required this.temperatura,
    required this.codigo,
    required this.humedad,
    required this.viento,
    required this.pronostico,
  });

  final double temperatura;
  final int codigo;
  final int humedad;
  final double viento;
  final List<DiaClima> pronostico;

  String get descripcion => descripcionClima(codigo);
  IconData get icono => iconoClima(codigo);

  static Future<Clima?> obtener(String ciudad) async {
    try {
      final g = await http
          .get(Uri.https('geocoding-api.open-meteo.com', '/v1/search', {
            'name': ciudad,
            'count': '1',
            'language': 'es',
          }))
          .timeout(const Duration(seconds: 12));
      if (g.statusCode != 200) return null;
      final gj = jsonDecode(g.body) as Map<String, dynamic>;
      final resultados = gj['results'] as List<dynamic>?;
      if (resultados == null || resultados.isEmpty) return null;
      final lugar = resultados.first as Map<String, dynamic>;
      final lat = (lugar['latitude'] as num).toDouble();
      final lon = (lugar['longitude'] as num).toDouble();

      final f = await http
          .get(Uri.https('api.open-meteo.com', '/v1/forecast', {
            'latitude': '$lat',
            'longitude': '$lon',
            'current': 'temperature_2m,weather_code,relative_humidity_2m,wind_speed_10m',
            'daily': 'weather_code,temperature_2m_max,temperature_2m_min',
            'forecast_days': '5',
            'timezone': 'auto',
          }))
          .timeout(const Duration(seconds: 12));
      if (f.statusCode != 200) return null;
      final fj = jsonDecode(f.body) as Map<String, dynamic>;
      final actual = fj['current'] as Map<String, dynamic>;
      final dias = <DiaClima>[];
      final daily = fj['daily'] as Map<String, dynamic>?;
      if (daily != null) {
        final fechas = (daily['time'] as List<dynamic>?) ?? const [];
        final codigos = (daily['weather_code'] as List<dynamic>?) ?? const [];
        final maximas = (daily['temperature_2m_max'] as List<dynamic>?) ?? const [];
        final minimas = (daily['temperature_2m_min'] as List<dynamic>?) ?? const [];
        for (var i = 0; i < fechas.length && i < codigos.length && i < maximas.length && i < minimas.length; i++) {
          final fecha = DateTime.tryParse(fechas[i] as String);
          if (fecha == null || codigos[i] == null || maximas[i] == null || minimas[i] == null) continue;
          dias.add(DiaClima(
            fecha,
            (maximas[i] as num).toDouble(),
            (minimas[i] as num).toDouble(),
            (codigos[i] as num).toInt(),
          ));
        }
      }
      return Clima(
        temperatura: (actual['temperature_2m'] as num).toDouble(),
        codigo: (actual['weather_code'] as num).toInt(),
        humedad: (actual['relative_humidity_2m'] as num?)?.toInt() ?? 0,
        viento: (actual['wind_speed_10m'] as num?)?.toDouble() ?? 0,
        pronostico: dias,
      );
    } catch (_) {
      return null;
    }
  }
}
