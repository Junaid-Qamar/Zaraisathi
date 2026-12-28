import 'dart:js_interop';

// Firebase's documented web debug switch. Only called in opt-in debug builds.
@JS('FIREBASE_APPCHECK_DEBUG_TOKEN')
external set _debugToken(JSAny value);

void enableWebAppCheckDebug(String token) {
  _debugToken = token.trim().isEmpty ? true.toJS : token.trim().toJS;
}
