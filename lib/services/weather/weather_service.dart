import 'dart:convert';
import 'package:http/http.dart' as http;

import '../location/farm_location.dart';

/// A forecast is modelled weather, never a field or soil-moisture measurement.
class ForecastDay {
  const ForecastDay({required this.date, required this.high, required this.low,
    required this.rainMm, required this.rainProbability, required this.et0Mm,
    required this.code, required this.windKmh});
  final DateTime date;
  final double high, low, rainMm, rainProbability, et0Mm, windKmh;
  final int code;
}

class FarmForecast {
  const FarmForecast(this.days, this.fetchedAt);
  final List<ForecastDay> days;
  final DateTime fetchedAt;
}

abstract class WeatherService {
  Future<FarmForecast> fetch(FarmCoordinates point);
}

/// Public Open-Meteo weather data. Only a rounded grid point is transmitted,
/// not a name, account identifier, or exact farm location.
class OpenMeteoWeatherService implements WeatherService {
  OpenMeteoWeatherService({http.Client? client}) : _client = client;
  final http.Client? _client;

  static Uri forecastUri(FarmCoordinates point) => Uri.https(
    'api.open-meteo.com', '/v1/forecast', {
      'latitude': point.latitude.toStringAsFixed(2),
      'longitude': point.longitude.toStringAsFixed(2),
      'daily': 'temperature_2m_max,temperature_2m_min,precipitation_sum,precipitation_probability_max,et0_fao_evapotranspiration,weather_code,wind_speed_10m_max',
      'timezone': 'Asia/Karachi', 'forecast_days': '7',
    });

  @override
  Future<FarmForecast> fetch(FarmCoordinates point) async {
    final client = _client ?? http.Client();
    try {
      final response = await client.get(forecastUri(point)).timeout(const Duration(seconds: 15));
      if (response.statusCode != 200) throw StateError('Weather provider unavailable');
      final forecast = parse(jsonDecode(response.body) as Map<String, dynamic>, DateTime.now());
      final pakistan = DateTime.now().toUtc().add(const Duration(hours: 5));
      final today = DateTime(pakistan.year, pakistan.month, pakistan.day);
      if (forecast.days.first.date != today) throw const FormatException('Stale forecast');
      return forecast;
    } finally {
      if (_client == null) client.close();
    }
  }

  static FarmForecast parse(Map<String, dynamic> json, DateTime fetchedAt) {
    final daily = json['daily'] as Map<String, dynamic>;
    final times = daily['time'] as List;
    double number(String key, int index) {
      final value = (daily[key] as List)[index];
      if (value is! num || !value.isFinite) throw const FormatException('Missing weather data');
      return value.toDouble();
    }
    final days = <ForecastDay>[];
    for (var i = 0; i < times.length && i < 7; i++) {
      final date = DateTime.parse(times[i] as String);
      final high = number('temperature_2m_max', i);
      final low = number('temperature_2m_min', i);
      final rain = number('precipitation_sum', i);
      final probability = number('precipitation_probability_max', i);
      final et0 = number('et0_fao_evapotranspiration', i);
      final wind = number('wind_speed_10m_max', i);
      if (high < low || rain < 0 || et0 < 0 || wind < 0 ||
          probability < 0 || probability > 100) {
        throw const FormatException('Invalid weather data');
      }
      if (i > 0 && date.difference(days.last.date).inDays != 1) {
        throw const FormatException('Non-consecutive forecast');
      }
      days.add(ForecastDay(date: date, high: high, low: low, rainMm: rain,
        rainProbability: probability, et0Mm: et0, code: number('weather_code', i).round(),
        windKmh: wind));
    }
    if (days.length < 3) throw const FormatException('Insufficient weather data');
    return FarmForecast(List.unmodifiable(days), fetchedAt);
  }
}
