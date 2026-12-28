
import 'package:flutter/foundation.dart';

import '../services/ai/ai_app_check.dart';
import '../services/ai/ai_service.dart';

/// One question to the AI and its answer.
class AiViewModel extends ChangeNotifier {
  AiViewModel(this._service);

  final AiService _service;
  bool _disposed = false;

  bool isLoading = false;
  bool failed = false;
  bool needsSetup = false;
  bool offline = false;
  String answer = '';

  Future<void> ask(String prompt, {
    Uint8List? image,
    String? mimeType,
    bool online = true,
  }) async {
    if (isLoading || _disposed) return;
    if (!online) {
      offline = true;
      failed = false;
      needsSetup = false;
      // Keep a previous answer visible and never send data while offline.
      notifyListeners();
      return;
    }
    offline = false;
    isLoading = true;
    failed = false;
    needsSetup = false;
    answer = '';
    notifyListeners();
    try {
      answer =
          await _service.ask(prompt, image: image, mimeType: mimeType);
    } on AiSetupException catch (error) {
      debugPrint('AI request failed: ${error.runtimeType}');
      failed = true;
      needsSetup = true;
    } catch (error) {
      debugPrint('AI request failed: ${error.runtimeType}');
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
