import '../../models/irrigation_model.dart';

/// Predicts next week's water use with linear regression (least squares)
/// on the weekly totals of recorded water.
class WaterPredictor {
  static const _weeks = 8;
  static const minimumWeeks = 3;

  /// Returns null when there is not enough history.
  static double? nextWeekLitres(List<WaterRecordModel> records, DateTime now) {
    // Week 0 is the last seven days, week 1 the seven before it, and so on.
    final totals = List<double>.filled(_weeks, 0);
    final used = <int>{};
    for (final record in records) {
      final days = now.difference(record.date).inDays;
      if (record.date.isAfter(now) || days >= _weeks * 7) continue;
      totals[days ~/ 7] += record.litres;
      used.add(days ~/ 7);
    }
    if (used.length < minimumWeeks) return null;

    final oldest = used.reduce((a, b) => a > b ? a : b);
    final y = totals.sublist(0, oldest + 1).reversed.toList();
    final n = y.length;
    final meanX = (n - 1) / 2;
    final meanY = y.reduce((a, b) => a + b) / n;
    var top = 0.0;
    var bottom = 0.0;
    for (var x = 0; x < n; x++) {
      top += (x - meanX) * (y[x] - meanY);
      bottom += (x - meanX) * (x - meanX);
    }
    final slope = top / bottom;
    final prediction = meanY + slope * (n - meanX);
    return prediction < 0 ? 0 : prediction;
  }
}
