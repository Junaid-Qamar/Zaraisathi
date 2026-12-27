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
    final fields = value.trim().split(RegExp(r'[,\s]+'));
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
