import 'package:firebase_ai/firebase_ai.dart';
import 'package:flutter/foundation.dart';

import 'ai_app_check.dart';

/// Abstract so tests and other AI providers can be swapped in.
abstract class AiService {
  Future<String> ask(String prompt, {Uint8List? image, String? mimeType});
}

/// Google Gemini through Firebase AI Logic. No API key is stored in the app.
class GeminiAiService implements AiService {
  final _appCheck = AiAppCheck();

  /// The second name is used if the first is unavailable.
  /// Check these against the Firebase AI Logic model list before release.
  static const _models = ['gemini-3.8-flash', 'gemini-3.5-flash-lite'];

  static const _rules =
      'You are an agriculture assistant for small farmers in Pakistan. '
      'Use simple words and short points, in plain text without markdown. '
      'Base your advice on the farm details given and say what you are '
      'unsure about. For a plant photo, name the most likely problem, how '
      'sure you are, and safe next steps. Never give pesticide or fertilizer '
      'doses; tell the farmer to follow the product label and ask the local '
      'agriculture extension officer. Refuse topics unrelated to farming.';

  @override
  Future<String> ask(String prompt,
      {Uint8List? image, String? mimeType}) async {
    final check = await _appCheck.ready();
    Object? lastError;
    for (final name in _models) {
      try {
        final model = FirebaseAI.googleAI(appCheck: check).generativeModel(
          model: name,
          systemInstruction: Content.system(_rules),
        );
        final response = await model.generateContent([
          Content.multi([
            TextPart(prompt),
            if (image != null) InlineDataPart(mimeType ?? 'image/jpeg', image),
          ]),
        ]).timeout(const Duration(seconds: 60));
        final text = response.text?.trim() ?? '';
        if (text.isNotEmpty) return text;
      } catch (error) {
        // Authentication / attestation failures are not model failures.
        // Retrying a second model cannot fix an invalid App Check token.
        if (isAppCheckFailure(error)) {
          throw const AiSetupException('App Check rejected the request. Check the registered provider or local debug token.');
        }
        debugPrint('AI model $name failed: ${error.runtimeType}');
        lastError = error;
      }
    }
    throw lastError ?? StateError('Empty answer');
  }
}
