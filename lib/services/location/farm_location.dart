import 'dart:math' as math;

/// A valid pair; a half-entered coordinate is never persisted.
class FarmCoordinates {
  const FarmCoordinates._(this.latitude, this.longitude);
  final double latitude;
  final double longitude;

  static FarmCoordinates? fromValues(double? latitude, double? longitude) {
    if (latitude == null || longitude == null ||
        !latitude.isFinite || !longitude.isFinite ||
        latitude.abs() > 90 || longitude.abs() > 180) return null;
    return FarmCoordinates._(latitude, longitude);
  }

  static FarmCoordinates? parse(String latitude, String longitude) =>
      fromValues(double.tryParse(latitude.trim()), double.tryParse(longitude.trim()));

  static FarmCoordinates? parsePair(String value) {
    final input = value.trim();
    final uri = Uri.tryParse(input);
    if (uri != null && (uri.scheme == 'https' || uri.scheme == 'http')) {
      if (!const ['google.com', 'www.google.com', 'maps.google.com'].contains(uri.host) ||
          !uri.path.startsWith('/maps')) return null;
      final decoded = Uri.decodeFull(uri.toString());
      const number = r'(-?\d+(?:\.\d+)?)';
      final pin = RegExp('!3d${number}!4d${number}').firstMatch(decoded);
      if (pin != null) return parse(pin[1]!, pin[2]!);
      for (final key in ['query', 'q', 'll', 'center']) {
        final pair = uri.queryParameters[key];
        if (pair == null) continue;
        final parts = pair.trim().split(RegExp(r'[,\s]+'));
        if (parts.length == 2) {
          final point = parse(parts[0], parts[1]);
          if (point != null) return point;
        }
      }
      final center = RegExp('@${number},${number}').firstMatch(decoded);
      return center == null ? null : parse(center[1]!, center[2]!);
    }
    final fields = input.split(RegExp(r'[,\s]+'));
    if (fields.length != 2) return null;
    return parse(fields[0], fields[1]);
  }

  String get display => '${latitude.toStringAsFixed(6)}, ${longitude.toStringAsFixed(6)}';

  /// Google Maps URLs are documented and require no Maps API key.
  Uri get satelliteUrl => Uri.https('www.google.com', '/maps/@', {
    'api': '1', 'map_action': 'map', 'center': '$latitude,$longitude',
    'zoom': '17', 'basemap': 'satellite',
  });

  Uri get pinUrl => Uri.https('www.google.com', '/maps/search/', {
    'api': '1', 'query': '$latitude,$longitude',
  });

  /// Optional, user-authorized MapTiler static satellite image. Attribution
  /// is rendered by the provider. No image is requested until explicitly opened.
  Uri previewUrl(String key, {required int zoom, required int width, required int height}) =>
      Uri.https('api.maptiler.com',
        '/maps/satellite-v4/static/$longitude,$latitude,$zoom/${width}x${height}.jpg',
        {'key': key});

  /// North-up Web Mercator projection used by 512 px MapTiler static maps.
  /// Select an offset from the center of a displayed image in source pixels.
  FarmCoordinates? offsetByPixels(double dx, double dy, int zoom) {
    final world = 512.0 * math.pow(2, zoom);
    final boundedLat = latitude.clamp(-85.051129, 85.051129) * math.pi / 180;
    final sin = math.sin(boundedLat);
    final x = (longitude + 180) / 360 * world + dx;
    final y = ((.5 - math.log((1 + sin) / (1 - sin)) / (4 * math.pi)) * world + dy)
        .clamp(0.0, world);
    final lon = ((x / world * 360) % 360) - 180;
    final n = math.pi - 2 * math.pi * y / world;
    final lat = (2 * math.atan(math.exp(n)) - math.pi / 2) * 180 / math.pi;
    return fromValues(lat, lon);
  }
}

Uri farmSearchUrl(String query) => Uri.https('www.google.com', '/maps/search/', {
  'api': '1', 'query': query.trim().isEmpty ? 'Pakistan' : query.trim(),
});
