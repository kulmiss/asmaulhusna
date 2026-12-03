import 'dart:async';

import 'package:flutter_test/flutter_test.dart';

import 'helpers.dart';

/// Every test uses the app's real fonts, as on a phone. With the default
/// test font every letter is a wide box, so short Arabic names would look
/// too long (and start scrolling) in tests only.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  TestWidgetsFlutterBinding.ensureInitialized();
  await loadAppFonts();
  await testMain();
}
