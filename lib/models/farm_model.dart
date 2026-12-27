enum LandUnit { acre, kanal, marla, squareFoot, squareMeter, hectare }

enum SoilType { loam, clay, sandy, silt, saline, unknown }

enum WaterSource { canal, tubewell, rain, river, other }

class FarmModel {
  const FarmModel({
    this.id = '',
    required this.userId,
    required this.name,
    required this.village,
    required this.district,
    required this.province,
    required this.area,
    required this.unit,
    required this.soil,
    required this.waterSource,
    this.latitude,
    this.longitude,
    this.createdAt,
    this.updatedAt,
  });

  /// Empty for a farm that has not been saved yet.
  final String id;
  final String userId;
  final String name;
  final String village;
  final String district;
  final String province;
  final double area;
  final LandUnit unit;
  final SoilType soil;
  final WaterSource waterSource;
  final double? latitude;
  final double? longitude;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  /// Punjab revenue measure: 20 marla = 1 kanal, 8 kanal = 1 acre,
  /// so 1 marla = 272.25 square feet.
  static double toAcres(double area, LandUnit unit) => switch (unit) {
        LandUnit.acre => area,
        LandUnit.kanal => area / 8,
        LandUnit.marla => area / 160,
        LandUnit.squareFoot => area / 43560,
        LandUnit.squareMeter => area / 4046.86,
        LandUnit.hectare => area * 2.47105,
      };

  double get areaInAcres => toAcres(area, unit);
}
