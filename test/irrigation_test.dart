import 'package:flutter_test/flutter_test.dart';
import 'package:zarai_saathi/models/crop_model.dart';
import 'package:zarai_saathi/models/farm_model.dart';
import 'package:zarai_saathi/models/irrigation_model.dart';
import 'package:zarai_saathi/services/irrigation/recommendation_engine.dart';
import 'package:zarai_saathi/services/irrigation/water_analytics.dart';

const farm = FarmModel(
  id: 'f1',
  userId: 'u1',
  name: 'F',
  village: 'V',
  district: 'D',
  province: 'P',
  area: 1,
  unit: LandUnit.acre,
  soil: SoilType.loam,
  waterSource: WaterSource.canal,
);

final crop = CropModel(
  userId: 'u1',
  farmId: 'f1',
  type: CropType.wheat,
  area: 1,
  plantingDate: DateTime(2026, 11, 1),
  harvestDate: DateTime(2027, 4, 1),
  stage: GrowthStage.vegetative,
);

WaterRecordModel record(int day, double litres, {bool estimate = false}) =>
    WaterRecordModel(
      userId: 'u1',
      farmId: 'f1',
      cropId: 'c1',
      date: DateTime(2026, 12, day, 15),
      litres: litres,
      isEstimate: estimate,
    );

void main() {
  test('next date and volume follow the rules', () {
    final advice = RecommendationEngine.recommend(
      farm: farm,
      crop: crop,
      today: DateTime(2026, 11, 5),
    )!;
    expect(advice.intervalDays, 21);
    expect(advice.nextDate, DateTime(2026, 11, 22));
    expect(advice.litres, closeTo(75 * 4046.86, 0.1));
    expect(advice.overdue, isFalse);
  });

  test('a late irrigation is due today', () {
    final advice = RecommendationEngine.recommend(
      farm: farm,
      crop: crop,
      today: DateTime(2026, 12, 25),
    )!;
    expect(advice.overdue, isTrue);
    expect(advice.nextDate, DateTime(2026, 12, 25));
  });

  test('no advice for a harvested crop', () {
    final done = crop.withStage(GrowthStage.harvested, DateTime(2027));
    expect(
      RecommendationEngine.recommend(
          farm: farm, crop: done, today: DateTime(2027)),
      isNull,
    );
  });

  test('analytics keep recorded and estimated water apart', () {
    final records = [record(1, 100), record(2, 50, estimate: true)];
    final inRange = WaterAnalytics.inRange(
        records, DateTime(2026, 12, 1), DateTime(2026, 12, 2));
    expect(inRange, hasLength(2));

    final month = WaterAnalytics.byPeriod(inRange, Period.month).values.single;
    expect(month.recorded, 100);
    expect(month.estimated, 50);
    expect(WaterAnalytics.byPeriod(inRange, Period.day), hasLength(2));
  });
}
