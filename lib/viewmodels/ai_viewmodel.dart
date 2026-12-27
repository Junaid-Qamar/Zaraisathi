import 'dart:typed_data';

import 'package:flutter/foundation.dart';

import '../services/ai/ai_service.dart';

/// One question to the AI and its answer.
class AiViewModel extends ChangeNotifier {
  AiViewModel(this._service);

  final AiService _service;
  bool _disposed = false;

  bool isLoading = false;
  bool failed = false;
  String answer = '';

  Future<void> ask(String prompt, {Uint8List? image, String? mimeType}) async {
    if (isLoading) return;
    isLoading = true;
    failed = false;
    answer = '';
    notifyListeners();
    try {
      answer =
          await _service.ask(prompt, image: image, mimeType: mimeType);
    } catch (error) {
      debugPrint('AI request failed: $error');
      failed = true;
    }
    isLoading = false;
    notifyListeners();
  }

  @override
  void notifyListeners() {
    if (!_disposed) super.notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
