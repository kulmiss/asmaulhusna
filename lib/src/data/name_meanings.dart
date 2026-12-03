import 'dart:convert';

import 'divine_name.dart';

/// The meaning of each name in the chosen language.
///
/// English comes from the reviewed content file. Somali comes from
/// content/names-somali.json, which is filled only from a verified, named
/// source (never AI-written). A name without a Somali meaning shows its
/// English meaning.
class NameMeanings {
  const NameMeanings._(this._somali, this._somaliSources, this._approved);

  /// For tests and for the parsed file.
  factory NameMeanings.fromSomali(
    Map<int, String> somali, {
    Map<int, String> sources = const {},
    Set<int> approved = const {},
  }) {
    final kept = {
      for (final e in somali.entries)
        if (e.value.trim().isNotEmpty) e.key: e.value.trim(),
    };
    return NameMeanings._(
      kept,
      {for (final id in kept.keys) id: (sources[id] ?? '').trim()},
      {
        for (final id in approved)
          if (kept.containsKey(id)) id,
      },
    );
  }

  static const assetPath = 'content/names-somali.json';
  static const none = NameMeanings._({}, {}, {});

  final Map<int, String> _somali;
  final Map<int, String> _somaliSources;
  final Set<int> _approved;

  /// Reads content/names-somali.json. Every Somali meaning must name its
  /// source, and its status must fit (empty / needs_review / approved).
  static NameMeanings parseSomali(String raw) {
    final data = jsonDecode(raw) as Map<String, Object?>;
    final rows = (data['names']! as List<Object?>).cast<Map<String, Object?>>();
    if (rows.length != 99) throw FormatException('Expected 99 Somali rows, got ${rows.length}');
    for (final r in rows) {
      final meaning = ((r['meaning_so'] as String?) ?? '').trim();
      final source = ((r['meaning_so_source'] as String?) ?? '').trim();
      final status = r['status'] as String?;
      if (meaning.isNotEmpty && source.isEmpty) {
        throw FormatException('Somali meaning of name ${r['id']} has no source');
      }
      final fits = meaning.isEmpty
          ? status == 'empty'
          : status == 'needs_review' || status == 'approved';
      if (!fits) {
        throw FormatException('Somali meaning of name ${r['id']}: status "$status" does not fit');
      }
    }
    return NameMeanings.fromSomali(
      {for (final r in rows) r['id']! as int: (r['meaning_so'] as String?) ?? ''},
      sources: {for (final r in rows) r['id']! as int: (r['meaning_so_source'] as String?) ?? ''},
      approved: {
        for (final r in rows)
          if (r['status'] == 'approved') r['id']! as int,
      },
    );
  }

  bool hasSomali(int id) => _somali.containsKey(id);

  /// Where the Somali meaning of [id] comes from ('' when there is none).
  String somaliSource(int id) => _somaliSources[id] ?? '';

  /// True once the owner approved the Somali meaning of [id].
  bool somaliApproved(int id) => _approved.contains(id);

  /// [languageCode] is 'en' or 'so'.
  String meaning(DivineName name, String languageCode) =>
      languageCode == 'so' ? (_somali[name.id] ?? name.meaning) : name.meaning;
}
