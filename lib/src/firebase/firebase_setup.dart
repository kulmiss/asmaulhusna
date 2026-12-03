import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

/// Starts Firebase once for push, analytics, crash reports and remote flags.
///
/// Returns false when Firebase is not set up (no google-services.json, or
/// any other problem). Then every Firebase feature quietly stays off and the
/// rest of the app works as normal.
Future<bool> initFirebase() async {
  try {
    await Firebase.initializeApp();
    return true;
  } catch (e) {
    debugPrint('Firebase is not configured; push, analytics and crash reports are off ($e)');
    return false;
  }
}
