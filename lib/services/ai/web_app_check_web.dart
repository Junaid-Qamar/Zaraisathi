import 'dart:js_interop';

// Firebase's documented web debug switch. Only called in opt-in debug builds.
@JS('FIREBASE_APPCHECK_DEBUG_TOKEN')
external set _debugToken(JSBoolean value);

void enableWebAppCheckDebug() {
  _debugToken = true.toJS;
}
