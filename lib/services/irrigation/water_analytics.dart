import '../../models/irrigation_model.dart';

enum Period { day, week, month }

/// Water in one period (or one farm), split by where the figure came from.
class WaterTotal {
  double recorded = 0;
  double estimated = 0;

  void add(WaterRecordModel record) {
    if (record.isEstimate) {
      estimated += record.litres;
    } else {
      recorded += record.litres;
    }
  }
}

abstract final class WaterAnalytics {
  /// Records dated from [from] to [to], both days included.
  static List<WaterRecordModel> inRange(
      List<WaterRecordModel> records, DateTime from, DateTime to) {
    final start = DateTime(from.year, from.month, from.day);
    final end = DateTime(to.year, to.month, to.day + 1);
    return records
        .where((r) => !r.date.isBefore(start) && r.date.isBefore(end))
        .toList();
  }

  /// First day of the period containing [date]. Weeks start on Monday.
  static DateTime periodStart(DateTime date, Period period) => switch (period) {
        Period.day => DateTime(date.year, date.month, date.day),
        Period.week =>
          DateTime(date.year, date.month, date.day - (date.weekday - 1)),
        Period.month => DateTime(date.year, date.month),
      };

  /// Totals in date order. Periods without water are left out.
  static Map<DateTime, WaterTotal> byPeriod(
      List<WaterRecordModel> records, Period period) {
    final sorted = [...records]..sort((a, b) => a.date.compareTo(b.date));
    final totals = <DateTime, WaterTotal>{};
    for (final record in sorted) {
      totals
          .putIfAbsent(periodStart(record.date, period), WaterTotal.new)
          .add(record);
    }
    return totals;
  }

  static Map<String, WaterTotal> byCrop(List<WaterRecordModel> records) {
    final totals = <String, WaterTotal>{};
    for (final record in records) { totals.putIfAbsent(record.cropId, WaterTotal.new).add(record); }
    return totals;
  }

  static Map<String, WaterTotal> byFarm(List<WaterRecordModel> records) {
    final totals = <String, WaterTotal>{};
    for (final record in records) {
      totals.putIfAbsent(record.farmId, WaterTotal.new).add(record);
    }
    return totals;
  }
}
