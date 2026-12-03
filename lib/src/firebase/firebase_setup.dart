import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

/// Starts Firebase once for push, analytics, crash reports and remote flags.
///
/// Returns false when Firebase is not set up (no google-services.json, or
/// any other problem). Then every Firebase feature quietly stays off and the
/// rest of the app works as normal.
///
/// Android reads the settings from android/app/google-services.json (the
/// same project and app id as `flutterfire configure` puts in
/// lib/firebase_options.dart). The app does not import firebase_options.dart
/// on purpose: Dart cannot build when an imported file is missing, and that
/// file is kept out of the public repo.
Future<bool> initFirebase() async {
  try {
    await Firebase.initializeApp();
    return true;
  } catch (e) {
    debugPrint('Firebase is not configured; push, analytics and crash reports are off ($e)');
    return false;
  }
}
