import '../../core/constants/irrigation_assumptions.dart';
import '../../models/crop_model.dart';
import '../../models/farm_model.dart';

/// Everything needed to explain the result to the farmer.
class Recommendation {
  const Recommendation({
    required this.intervalDays,
    required this.nextDate,
    required this.lastDate,
    required this.depthMm,
    required this.litres,
    required this.overdue,
  });

  final int intervalDays;
  final DateTime nextDate;

  /// Last irrigation, or the planting date when there is none.
  final DateTime lastDate;
  final double depthMm;
  final double litres;
  final bool overdue;
}

/// Simple, transparent rules:
///   interval = crop days x soil factor x stage factor
///   litres   = depth (mm) x crop area (square metres)
abstract final class RecommendationEngine {
  static Recommendation? recommend({
    required FarmModel farm,
    required CropModel crop,
    required DateTime today,
    DateTime? lastIrrigation,
  }) {
    if (!crop.isActive || farm.area <= 0) return null;

    final interval = (IrrigationAssumptions.baseIntervalDays[crop.type]! *
            IrrigationAssumptions.soilFactor[farm.soil]! *
            IrrigationAssumptions.stageFactor[crop.stage]!)
        .round()
        .clamp(1, 60);

    DateTime day(DateTime d) => DateTime(d.year, d.month, d.day);
    final last = day(lastIrrigation ?? crop.plantingDate);
    final due = DateTime(last.year, last.month, last.day + interval);
    final overdue = due.isBefore(day(today));

    final acres = farm.areaInAcres * (crop.area / farm.area);
    final depth = IrrigationAssumptions.depthMm[crop.type]!;

    return Recommendation(
      intervalDays: interval,
      lastDate: last,
      nextDate: overdue ? day(today) : due,
      depthMm: depth,
      // 1 mm of water on 1 square metre is 1 litre.
      litres: depth * acres * IrrigationAssumptions.squareMetresPerAcre,
      overdue: overdue,
    );
  }
}
