// The app icon shows "99" in Latin digits (as Somali writes numbers),
// not Arabic-Indic digits.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('icon artwork draws "99" in Latin digits', () {
    final script = File('tool/icons/make_icons.py').readAsStringSync();
    expect(script, contains('>99</text>'));
    expect(RegExp('[٠-٩]').hasMatch(script), isFalse, reason: 'no Arabic-Indic digits');
  });
}
