enum CropType { wheat, rice, cotton, sugarcane, maize, potato, vegetables, other }

enum CropCategory { cereal, cash, vegetable, other }

/// In growing order.
enum GrowthStage {
  sowing,
  germination,
  vegetative,
  flowering,
  maturity,
  harvested,
}

class CropModel {
  const CropModel({
    this.id = '',
    required this.userId,
    required this.farmId,
    required this.type,
    this.customName = '',
    required this.area,
    required this.plantingDate,
    required this.harvestDate,
    required this.stage,
    this.stageDates = const {},
    this.irrigationNeeds = '',
    this.notes = '',
    this.updatedAt,
  });

  final String id;
  final String userId;
  final String farmId;
  final CropType type;

  /// Used when [type] is "other" or "vegetables".
  final String customName;

  /// In the same unit as the farm.
  final double area;
  final DateTime plantingDate;
  final DateTime harvestDate;
  final GrowthStage stage;

  /// Crop history: when each stage was recorded.
  final Map<GrowthStage, DateTime> stageDates;
  final String irrigationNeeds;
  final String notes;
  final DateTime? updatedAt;

  bool get isActive => stage != GrowthStage.harvested;

  /// 0.0 at sowing, 1.0 when harvested.
  double get progress => stage.index / (GrowthStage.values.length - 1);

  CropCategory get category => switch (type) {
        CropType.wheat ||
        CropType.rice ||
        CropType.maize =>
          CropCategory.cereal,
        CropType.cotton || CropType.sugarcane => CropCategory.cash,
        CropType.potato || CropType.vegetables => CropCategory.vegetable,
        CropType.other => CropCategory.other,
      };

  CropModel withStage(GrowthStage next, DateTime when) => CropModel(
        id: id,
        userId: userId,
        farmId: farmId,
        type: type,
        customName: customName,
        area: area,
        plantingDate: plantingDate,
        harvestDate: harvestDate,
        stage: next,
        stageDates: {...stageDates, next: when},
        irrigationNeeds: irrigationNeeds,
        notes: notes,
        updatedAt: updatedAt,
      );
}
