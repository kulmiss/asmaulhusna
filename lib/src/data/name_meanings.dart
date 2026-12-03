import 'dart:convert';

import 'divine_name.dart';

/// The meaning of each name in the chosen language.
///
/// English comes from the reviewed content file. Somali comes from
/// content/names-somali.json, which only the owner fills in from a verified
/// source. A name without a Somali meaning shows its English meaning.
class NameMeanings {
  const NameMeanings._(this._somali, this._somaliSources);

  /// For tests and for the parsed file.
  factory NameMeanings.fromSomali(Map<int, String> somali, {Map<int, String> sources = const {}}) {
    final kept = {
      for (final e in somali.entries)
        if (e.value.trim().isNotEmpty) e.key: e.value.trim(),
    };
    return NameMeanings._(kept, {for (final id in kept.keys) id: (sources[id] ?? '').trim()});
  }

  static const assetPath = 'content/names-somali.json';
  static const none = NameMeanings._({}, {});

  final Map<int, String> _somali;
  final Map<int, String> _somaliSources;

  static NameMeanings parseSomali(String raw) {
    final data = jsonDecode(raw) as Map<String, Object?>;
    final rows = (data['names']! as List<Object?>).cast<Map<String, Object?>>();
    if (rows.length != 99) throw FormatException('Expected 99 Somali rows, got ${rows.length}');
    return NameMeanings.fromSomali(
      {for (final r in rows) r['id']! as int: (r['meaning_so'] as String?) ?? ''},
      sources: {for (final r in rows) r['id']! as int: (r['meaning_so_source'] as String?) ?? ''},
    );
  }

  bool hasSomali(int id) => _somali.containsKey(id);

  /// Where the Somali meaning of [id] comes from ('' when there is none).
  String somaliSource(int id) => _somaliSources[id] ?? '';

  /// [languageCode] is 'en' or 'so'.
  String meaning(DivineName name, String languageCode) =>
      languageCode == 'so' ? (_somali[name.id] ?? name.meaning) : name.meaning;
}
