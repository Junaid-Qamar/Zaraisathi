import 'package:flutter_test/flutter_test.dart';
import 'package:zarai_saathi/models/crop_model.dart';
import 'package:zarai_saathi/models/irrigation_model.dart';
import 'package:zarai_saathi/services/analytics/dashboard_analytics.dart';
import 'package:zarai_saathi/services/location/farm_location.dart';

void main() {
  test('water chart preserves records and estimates across exact calendar ranges', () {
    final today = DateTime(2026, 12, 27, 15);
    WaterRecordModel record(int day, double litres, bool estimated) =>
        WaterRecordModel(userId: 'u', farmId: 'f', cropId: 'c', date: DateTime(2026, 12, day),
          litres: litres, isEstimate: estimated);
    final records = [record(27, 320, false), record(27, 100, true),
      record(20, 50, false), record(10, 200, false), record(28, 999, false)];
    final week = dashboardWaterBuckets(records, today, days: 7);
    expect(week, hasLength(7));
    expect(week.first.start, DateTime(2026, 12, 21));
    expect(week.first.total.recorded, 0);
    expect(week.last.total.recorded, 320);
    expect(week.last.total.estimated, 100);
    final month = dashboardWaterBuckets(records, today, days: 30);
    expect(month, hasLength(6));
    expect(month.first.start, DateTime(2026, 11, 28));
    expect(month.fold(0.0, (sum, b) => sum + b.total.recorded), 570);
    expect(month.fold(0.0, (sum, b) => sum + b.total.estimated), 100);
  });

  test('only active crops count in the portfolio', () {
    CropModel crop(CropType type, GrowthStage stage) => CropModel(
      userId: 'u', farmId: 'f', type: type, area: 1,
      plantingDate: DateTime(2026), harvestDate: DateTime(2027), stage: stage,
    );
    final mix = activeCropMix([
      crop(CropType.wheat, GrowthStage.vegetative),
      crop(CropType.wheat, GrowthStage.sowing),
      crop(CropType.rice, GrowthStage.flowering),
      crop(CropType.rice, GrowthStage.harvested),
    ]);
    expect(mix, {CropType.wheat: 2, CropType.rice: 1});
  });

  test('coordinate pair validation, search, and real satellite URL', () {
    final point = FarmCoordinates.parsePair('31.5204, 74.3587')!;
    expect(point.latitude, 31.5204);
    expect(point.longitude, 74.3587);
    expect(point.satelliteUrl.host, 'www.google.com');
    expect(point.satelliteUrl.queryParameters['basemap'], 'satellite');
    expect(point.satelliteUrl.queryParameters['center'], '31.5204,74.3587');
    expect(farmSearchUrl('Chak 18, Sahiwal, Pakistan').queryParameters['query'], 'Chak 18, Sahiwal, Pakistan');
    expect(FarmCoordinates.parsePair('31.2'), isNull);
    expect(FarmCoordinates.parsePair('91, 74'), isNull);
    expect(FarmCoordinates.parsePair('31, NaN'), isNull);
    expect(FarmCoordinates.parsePair('31, 181'), isNull);
    expect(FarmCoordinates.parse('', '74'), isNull);
    expect(FarmCoordinates.parsePair('31.5 74.3')?.longitude, 74.3);
    final centered = point.offsetByPixels(0, 0, 16)!;
    expect(centered.latitude, closeTo(point.latitude, 0.000001));
    expect(centered.longitude, closeTo(point.longitude, 0.000001));
    expect(point.offsetByPixels(100, 0, 16)!.longitude, greaterThan(point.longitude));
    expect(point.offsetByPixels(0, 100, 16)!.latitude, lessThan(point.latitude));
  });
}
