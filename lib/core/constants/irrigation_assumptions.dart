import '../../models/crop_model.dart';
import '../../models/farm_model.dart';

/// ASSUMPTIONS FOR DEMONSTRATION. These numbers are NOT verified agronomy.
/// Replace them with values from a local agriculture extension office before
/// anyone relies on the results. Changing them needs no other code change.
abstract final class IrrigationAssumptions {
  /// Days between irrigations, before adjustments.
  static const baseIntervalDays = <CropType, int>{
    CropType.wheat: 21,
    CropType.rice: 5,
    CropType.cotton: 14,
    CropType.sugarcane: 12,
    CropType.maize: 10,
    CropType.potato: 8,
    CropType.vegetables: 6,
    CropType.other: 10,
  };

  /// Water depth applied each time, in millimetres.
  static const depthMm = <CropType, double>{
    CropType.wheat: 75,
    CropType.rice: 75,
    CropType.cotton: 75,
    CropType.sugarcane: 75,
    CropType.maize: 60,
    CropType.potato: 40,
    CropType.vegetables: 40,
    CropType.other: 50,
  };

  /// Below 1 = water more often; above 1 = less often.
  static const soilFactor = <SoilType, double>{
    SoilType.sandy: 0.7,
    SoilType.loam: 1.0,
    SoilType.silt: 1.1,
    SoilType.clay: 1.3,
    SoilType.saline: 0.9,
    SoilType.unknown: 1.0,
  };

  static const stageFactor = <GrowthStage, double>{
    GrowthStage.sowing: 0.8,
    GrowthStage.germination: 0.8,
    GrowthStage.vegetative: 1.0,
    GrowthStage.flowering: 0.8,
    GrowthStage.maturity: 1.4,
    GrowthStage.harvested: 1.0,
  };

  static const squareMetresPerAcre = 4046.86;
}
