import '../../models/crop_model.dart';
import '../../models/farm_model.dart';
import '../localization/generated/app_localizations.dart';

/// Names of farm and crop choices in the chosen language.
extension FarmLabels on AppLocalizations {
  String unitName(LandUnit value) => switch (value) {
        LandUnit.acre => unitAcre,
        LandUnit.kanal => unitKanal,
        LandUnit.hectare => unitHectare,
        LandUnit.marla => unitMarla,
        LandUnit.squareFoot => unitSquareFoot,
        LandUnit.squareMeter => unitSquareMeter,
      };

  String soilName(SoilType value) => switch (value) {
        SoilType.loam => soilLoam,
        SoilType.clay => soilClay,
        SoilType.sandy => soilSandy,
        SoilType.silt => soilSilt,
        SoilType.saline => soilSaline,
        SoilType.unknown => soilUnknown,
      };

  String sourceName(WaterSource value) => switch (value) {
        WaterSource.canal => sourceCanal,
        WaterSource.tubewell => sourceTubewell,
        WaterSource.rain => sourceRain,
        WaterSource.river => sourceRiver,
        WaterSource.other => sourceOther,
      };

  String cropName(CropType value) => switch (value) {
        CropType.wheat => cropWheat,
        CropType.rice => cropRice,
        CropType.cotton => cropCotton,
        CropType.sugarcane => cropSugarcane,
        CropType.maize => cropMaize,
        CropType.potato => cropPotato,
        CropType.vegetables => cropVegetables,
        CropType.other => cropOther,
      };

  /// "Vegetables (Okra)" when the farmer typed a specific name.
  String cropTitle(CropModel crop) => crop.customName.isEmpty
      ? cropName(crop.type)
      : '${cropName(crop.type)} (${crop.customName})';

  String stageName(GrowthStage value) => switch (value) {
        GrowthStage.sowing => stageSowing,
        GrowthStage.germination => stageGermination,
        GrowthStage.vegetative => stageVegetative,
        GrowthStage.flowering => stageFlowering,
        GrowthStage.maturity => stageMaturity,
        GrowthStage.harvested => stageHarvested,
      };
}

String formatDate(DateTime date) => '${date.day}/${date.month}/${date.year}';
