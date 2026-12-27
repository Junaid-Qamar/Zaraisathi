import 'package:flutter_test/flutter_test.dart';
import 'package:zarai_saathi/models/irrigation_model.dart';
import 'package:zarai_saathi/services/irrigation/water_predictor.dart';

void main() {
  final now = DateTime(2026, 12, 26);

  WaterRecordModel record(int daysAgo, double litres) => WaterRecordModel(
        userId: 'u',
        farmId: 'f',
        cropId: 'c',
        date: now.subtract(Duration(days: daysAgo)),
        litres: litres,
        isEstimate: false,
      );

  test('needs three weeks of records', () {
    expect(
        WaterPredictor.nextWeekLitres([record(1, 100), record(8, 100)], now),
        isNull);
  });

  test('follows a rising trend', () {
    final result = WaterPredictor.nextWeekLitres(
        [record(15, 100), record(8, 200), record(1, 300)], now);
    expect(result, closeTo(400, 0.001));
  });
}
