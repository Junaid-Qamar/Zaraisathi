import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:flutter/foundation.dart';

import 'web_app_check_stub.dart'
    if (dart.library.js_interop) 'web_app_check_web.dart';

/// A configuration problem, rather than a failed farming question.
class AiSetupException implements Exception {
  const AiSetupException(this.reason);
  final String reason;

  @override
  String toString() => 'AI setup: $reason';
}

/// Run before Firebase.initializeApp: the FlutterFire web plugin may restore
/// a previously activated App Check provider from browser session storage.
/// A stable, already registered token may be passed in a LOCAL debug build.
const _localDebugToken = String.fromEnvironment('APPCHECK_DEBUG_TOKEN');

bool isAppCheckFailure(Object error) {
  final message = error.toString().toLowerCase();
  return message.contains('app-check/') || message.contains('app check') ||
      message.contains('app attestation') || message.contains('appcheck') ||
      message.contains('attestation failed');
}

void prepareWebAiAppCheck() {
  const requestedDebug = bool.fromEnvironment('APPCHECK_DEBUG');
  const emulators = bool.fromEnvironment('USE_EMULATORS');
  if (kIsWeb && kDebugMode && requestedDebug && !emulators && _isLoopback) {
    enableWebAppCheckDebug(_localDebugToken);
  }
}

bool get _isLoopback {
  final host = Uri.base.host;
  return host == 'localhost' || host == '127.0.0.1' || host == '::1';
}

/// Initialize App Check before the first AI request. Keeping this separate
/// means an unconfigured AI service cannot prevent the farmer from signing in.
class AiAppCheck {
  Future<void>? _activation;

  Future<FirebaseAppCheck> ready() async {
    const emulators = bool.fromEnvironment('USE_EMULATORS');
    if (emulators) {
      throw const AiSetupException('AI Logic has no local emulator.');
    }
    const siteKey = String.fromEnvironment('APPCHECK_WEB_SITE_KEY');
    if (kIsWeb && siteKey.trim().isEmpty) {
      throw const AiSetupException('APPCHECK_WEB_SITE_KEY is missing.');
    }

    final check = FirebaseAppCheck.instance;
    try {
      await (_activation ??= _activate(check, siteKey));
    } catch (error) {
      // Allow the next request to retry if configuration or networking changes.
      _activation = null;
      if (isAppCheckFailure(error)) {
        throw const AiSetupException('App Check activation failed. Verify the provider configuration.');
      }
      rethrow;
    }
    // Make a missing/invalid attestation visible before sending farming data.
    // Never log the token or include it in the UI.
    try {
      final token = await check.getToken().timeout(const Duration(seconds: 25));
      if (token == null || token.isEmpty) {
        throw const AiSetupException('App Check did not issue a token.');
      }
      return check;
    } on AiSetupException {
      rethrow;
    } catch (error) {
      if (isAppCheckFailure(error)) {
        throw const AiSetupException('App Check attestation failed. Verify the configured provider or registered local debug token.');
      }
      rethrow;
    }
  }

  Future<void> _activate(FirebaseAppCheck check, String siteKey) async {
    const requestedDebug = bool.fromEnvironment('APPCHECK_DEBUG');
    const enterprise = bool.fromEnvironment('APPCHECK_WEB_ENTERPRISE');
    // Debug attestation is opt-in and unavailable in release builds.
    final debug = kDebugMode && requestedDebug;
    if (kIsWeb && debug) {
      if (!_isLoopback) {
        throw const AiSetupException('Web App Check debug requires localhost.');
      }
      enableWebAppCheckDebug(_localDebugToken);
    }

    await check.activate(
      webProvider: kIsWeb
          ? (enterprise
              ? ReCaptchaEnterpriseProvider(siteKey)
              : ReCaptchaV3Provider(siteKey))
          : null,
      androidProvider:
          debug ? AndroidProvider.debug : AndroidProvider.playIntegrity,
    );
  }
}
