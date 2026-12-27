import 'package:flutter_test/flutter_test.dart';
import 'package:zarai_saathi/models/farm_model.dart';
import 'package:zarai_saathi/services/ai/farm_context.dart';

void main() {
  test('land units convert to acres', () {
    expect(FarmModel.toAcres(160, LandUnit.marla), 1);
    expect(FarmModel.toAcres(43560, LandUnit.squareFoot), 1);
    expect(FarmModel.toAcres(8, LandUnit.kanal), 1);
  });

  test('AI prompt carries the question and language', () {
    final prompt = buildAiPrompt(
      question: 'When to water?',
      farms: const [],
      crops: const [],
      records: const [],
      today: DateTime(2026, 12, 26),
      urdu: true,
    );
    expect(prompt, contains('When to water?'));
    expect(prompt, contains('Urdu'));
  });
}
