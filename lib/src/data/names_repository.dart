import 'dart:convert';

import 'package:flutter/services.dart';

import 'divine_name.dart';

/// Loads and checks the bundled list of names.
class NamesRepository {
  NamesRepository._(this.names, this.listSource);

  static const assetPath = 'content/names-review.json';
  static const expectedCount = 99;

  final List<DivineName> names;

  /// Where the list itself comes from (e.g. Jami` at-Tirmidhi 3507).
  final String listSource;

  static Future<NamesRepository> load(AssetBundle bundle) async {
    final raw = await bundle.loadString(assetPath);
    return parse(raw);
  }

  /// Throws [FormatException] when the data is not exactly 99 valid names
  /// with ids 1..99 in order. A broken file must never ship silently.
  static NamesRepository parse(String raw) {
    final decoded = jsonDecode(raw);
    if (decoded is! Map<String, Object?>) {
      throw const FormatException('Content root must be an object');
    }
    final list = decoded['names'];
    if (list is! List) throw const FormatException('"names" must be a list');
    final names = [
      for (final item in list)
        if (item is Map<String, Object?>)
          DivineName.fromJson(item)
        else
          throw const FormatException('Each name must be an object'),
    ];
    if (names.length != expectedCount) {
      throw FormatException('Expected $expectedCount names, found ${names.length}');
    }
    for (var i = 0; i < names.length; i++) {
      if (names[i].id != i + 1) {
        throw FormatException('Name at position ${i + 1} has id ${names[i].id}');
      }
    }
    final source = decoded['list'];
    return NamesRepository._(List.unmodifiable(names), source is String ? source : '');
  }

  DivineName byId(int id) => names[id - 1];
}
