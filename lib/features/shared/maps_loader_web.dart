import 'dart:async';
import 'dart:js_interop';

import 'package:web/web.dart' as web;

/// Adds the Google Maps JS <script> tag. Returns false if it cannot load.
Future<bool> loadMapsScript(String key) async {
  if (key.isEmpty) return false;
  final done = Completer<bool>();
  final script = web.HTMLScriptElement()
    ..src = 'https://maps.googleapis.com/maps/api/js?key=$key'
    ..async = true;
  script.onload = ((web.Event _) => done.complete(true)).toJS;
  script.onerror = ((web.Event _) => done.complete(false)).toJS;
  web.document.head!.appendChild(script);
  return done.future.timeout(const Duration(seconds: 10), onTimeout: () => false);
}
