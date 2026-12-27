import 'dart:math' as math;
import '../../models/crop_model.dart';
import '../../models/farm_model.dart';
import '../../models/irrigation_model.dart';
import '../weather/weather_service.dart';

/// Educational, indicative three-day net atmospheric demand; NOT a calibrated
/// irrigation prescription. It does not know root-zone moisture, drainage,
/// application losses, or whether a rain forecast will materialise.
class WeatherWaterBalance {
  const WeatherWaterBalance({required this.cropEtMm, required this.rainMm,
    required this.netMm, required this.litres});
  final double cropEtMm, rainMm, netMm, litres;

  // Approximate stage coefficients, not locally calibrated. Rice (ponded
  // system), broad vegetable categories and unidentified crops are excluded.
  static const coefficients = <CropType, List<double>>{
    CropType.wheat: [.4, .5, .85, 1.15, .55],
    CropType.maize: [.3, .45, .85, 1.2, .6],
    CropType.cotton: [.35, .5, .9, 1.15, .65],
    CropType.sugarcane: [.4, .55, .95, 1.2, .75],
    CropType.potato: [.5, .6, .9, 1.15, .75],
  };

  static WeatherWaterBalance? estimate(FarmModel farm, CropModel crop, List<ForecastDay> forecast) {
    final kc = coefficients[crop.type];
    if (kc == null || !crop.isActive || crop.farmId != farm.id ||
        crop.userId != farm.userId || !crop.area.isFinite || crop.area <= 0 ||
        !farm.area.isFinite || farm.area <= 0 || crop.area > farm.area || forecast.length < 3) return null;
    final days = forecast.take(3);
    final et = days.fold(0.0, (sum, day) => sum + day.et0Mm * kc[crop.stage.index]);
    // Conservative demonstration assumption: 50% of forecast precipitation
    // may contribute; this is neither measured nor guaranteed effective rain.
    final rain = days.fold(0.0, (sum, day) => sum + day.rainMm * .5);
    final net = math.max(0.0, et - rain);
    final area = FarmModel.toAcres(crop.area, farm.unit) * 4046.86;
    return WeatherWaterBalance(cropEtMm: et, rainMm: rain, netMm: net, litres: net * area);
  }
}

/// Compare two equally long, adjacent windows for a selected crop. Missing
/// records are not assumed to be zero; only farmer-recorded water is compared.
class RecordedWaterComparison {
  const RecordedWaterComparison(this.previous, this.current, this.previousCount, this.currentCount);
  final double previous, current;
  final int previousCount, currentCount;
  double get difference => previous - current;
  double get percent => difference / previous * 100;

  static RecordedWaterComparison? forCrop(List<WaterRecordModel> records, String cropId, DateTime now) {
    final end = DateTime(now.year, now.month, now.day); // completed days only
    final middle = DateTime(end.year, end.month, end.day - 14);
    final start = DateTime(end.year, end.month, end.day - 28);
    final eligible = records.where((r) => r.cropId == cropId && !r.isEstimate &&
      r.litres.isFinite && r.litres >= 0 && !r.date.isBefore(start) && r.date.isBefore(end));
    final earlier = eligible.where((r) => r.date.isBefore(middle)).toList();
    final recent = eligible.where((r) => !r.date.isBefore(middle)).toList();
    if (earlier.isEmpty || recent.isEmpty) return null;
    final old = earlier.fold(0.0, (sum, r) => sum + r.litres);
    if (old <= 0) return null;
    return RecordedWaterComparison(old, recent.fold(0.0, (sum, r) => sum + r.litres), earlier.length, recent.length);
  }
}
