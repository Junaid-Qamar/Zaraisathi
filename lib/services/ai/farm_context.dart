import '../../models/crop_model.dart';
import '../../models/farm_model.dart';
import '../../models/irrigation_model.dart';

/// Turns a farmer's records into text for the AI.
/// Names, phone numbers and GPS positions are deliberately left out.
String buildAiPrompt({
  required String question,
  required List<FarmModel> farms,
  required List<CropModel> crops,
  required List<WaterRecordModel> records,
  required DateTime today,
  required bool urdu,
}) {
  String day(DateTime d) => d.toIso8601String().substring(0, 10);
  final lines = <String>['Today: ${day(today)}'];

  for (final farm in farms.take(10)) {
    lines.add('Farm in ${farm.district}, ${farm.province}: '
        '${farm.areaInAcres.toStringAsFixed(2)} acres, '
        '${farm.soil.name} soil, ${farm.waterSource.name} water.');
    for (final crop in crops.where((c) => c.farmId == farm.id && c.isActive)) {
      final watered = records.where((r) => r.cropId == crop.id).toList()
        ..sort((a, b) => b.date.compareTo(a.date));
      lines.add('- ${crop.type.name} ${crop.customName}, '
          'stage ${crop.stage.name}, planted ${day(crop.plantingDate)}, '
          'last irrigation '
          '${watered.isEmpty ? 'not recorded' : day(watered.first.date)}.');
    }
  }
  lines
    ..add('Answer in ${urdu ? 'Urdu' : 'English'}.')
    ..add('Question: $question');
  return lines.join('\n');
}
