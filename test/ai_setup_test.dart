import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:zarai_saathi/services/ai/ai_app_check.dart';
import 'package:zarai_saathi/services/ai/ai_service.dart';
import 'package:zarai_saathi/viewmodels/ai_viewmodel.dart';

class _FakeAi implements AiService {
  Object? error;
  int requests = 0;

  @override
  Future<String> ask(String prompt, {Uint8List? image, String? mimeType}) async {
    requests++;
    if (error != null) throw error!;
    return 'Water when the soil needs it.';
  }
}

void main() {
  test('AI setup error is distinguished from a normal failure and can retry',
      () async {
    final service = _FakeAi()
      ..error = const AiSetupException('App Check is not configured');
    final model = AiViewModel(service);
    addTearDown(model.dispose);

    await model.ask('When should I water?');
    expect(model.isLoading, isFalse);
    expect(model.failed, isTrue);
    expect(model.needsSetup, isTrue);
    expect(model.answer, isEmpty);

    service.error = StateError('Temporary network problem');
    await model.ask('When should I water?');
    expect(model.failed, isTrue);
    expect(model.needsSetup, isFalse);

    service.error = null;
    await model.ask('When should I water?');
    expect(model.failed, isFalse);
    expect(model.needsSetup, isFalse);
    expect(model.answer, isNotEmpty);
  });

  test('offline requests never call AI and keep the last answer', () async {
    final service = _FakeAi();
    final model = AiViewModel(service);
    addTearDown(model.dispose);
    await model.ask('First question');
    final previous = model.answer;
    await model.ask('Offline question', online: false);
    expect(service.requests, 1);
    expect(model.offline, isTrue);
    expect(model.answer, previous);
    await model.ask('Retry after reconnecting');
    expect(service.requests, 2);
    expect(model.offline, isFalse);
    expect(model.answer, isNotEmpty);
  });
}
