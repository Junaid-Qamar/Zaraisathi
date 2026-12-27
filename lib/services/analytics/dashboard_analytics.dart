import '../../models/crop_model.dart';
import '../../models/irrigation_model.dart';
import '../irrigation/water_analytics.dart';

class WaterBucket {
  const WaterBucket(this.start, this.end, this.total);
  final DateTime start;
  final DateTime end;
  final WaterTotal total;
}

/// Consistent calendar buckets, including days with no records. All figures
/// come from stored water records; no synthetic sensor measurements.
List<WaterBucket> dashboardWaterBuckets(List<WaterRecordModel> records, DateTime today,
    {required int days}) {
  assert(days == 7 || days == 30);
  final start = DateTime(today.year, today.month, today.day - days + 1);
  final end = DateTime(today.year, today.month, today.day);
  final bucketSize = days == 7 ? 1 : 5;
  return [
    for (var i = 0; i < days; i += bucketSize)
      (() {
        final from = DateTime(start.year, start.month, start.day + i);
        final to = DateTime(start.year, start.month, start.day + i + bucketSize - 1);
        final actualEnd = to.isAfter(end) ? end : to;
        final total = WaterTotal();
        for (final record in WaterAnalytics.inRange(records, from, actualEnd)) {
          if (record.litres.isFinite && record.litres > 0) total.add(record);
        }
        return WaterBucket(from, actualEnd, total);
      })(),
  ];
}

Map<CropType, int> activeCropMix(List<CropModel> crops) {
  final counts = <CropType, int>{};
  for (final crop in crops.where((crop) => crop.isActive)) {
    counts.update(crop.type, (count) => count + 1, ifAbsent: () => 1);
  }
  final sorted = counts.entries.toList()..sort((a, b) {
    final order = b.value.compareTo(a.value);
    return order == 0 ? a.key.index.compareTo(b.key.index) : order;
  });
  return Map.fromEntries(sorted);
}
