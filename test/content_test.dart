// Checks the religious content files against their sources.
// These tests protect against typos and silent edits.
import 'dart:convert';
import 'dart:io';

import 'package:asmaulhusna/src/ui/strings.dart';
import 'package:flutter_test/flutter_test.dart';

final _json =
    jsonDecode(File('content/names-review.json').readAsStringSync()) as Map<String, Object?>;
final _rows = (_json['names']! as List<Object?>).cast<Map<String, Object?>>();

/// Tanzil verses as "sura:aya" -> list of words, exactly as in the file.
final Map<String, List<String>> _tanzil = {
  for (final line in File('tool/sources/quran-uthmani.txt').readAsLinesSync())
    if (line.isNotEmpty && !line.startsWith('#'))
      '${line.split('|')[0]}:${line.split('|')[1]}': line.split('|').skip(2).join('|').split(' '),
};

final String _hadithArabic =
    (((jsonDecode(File('tool/sources/tirmidhi-3507.json').readAsStringSync())
                        as Map<String, Object?>)['hadiths']!
                    as List<Object?>)
                .single!
            as Map<String, Object?>)['arabic']!
        as String;

final Map<String, Object?> _hilali =
    (jsonDecode(File('tool/sources/hilali-khan-excerpts.json').readAsStringSync())
            as Map<String, Object?>)['verses']!
        as Map<String, Object?>;

final String _hadithEnglish =
    ((((jsonDecode(File('tool/sources/tirmidhi-3507.json').readAsStringSync())
                            as Map<String, Object?>)['hadiths']!
                        as List<Object?>)
                    .single!
                as Map<String, Object?>)['english']!
            as Map<String, Object?>)['text']!
        as String;

const _requiredText = [
  'arabic',
  'arabic_source',
  'arabic_hadith',
  'arabic_hadith_source',
  'transliteration',
  'transliteration_source',
  'meaning',
  'meaning_source',
  'explanation_source',
];

/// Minimal RFC 4180 CSV reader (quotes, commas and new lines inside quotes).
List<List<String>> _readCsv(String text) {
  final rows = <List<String>>[];
  var row = <String>[];
  final field = StringBuffer();
  var quoted = false;
  for (var i = 0; i < text.length; i++) {
    final c = text[i];
    if (quoted) {
      if (c == '"') {
        if (i + 1 < text.length && text[i + 1] == '"') {
          field.write('"');
          i++;
        } else {
          quoted = false;
        }
      } else {
        field.write(c);
      }
    } else if (c == '"') {
      quoted = true;
    } else if (c == ',') {
      row.add(field.toString());
      field.clear();
    } else if (c == '\n' || c == '\r') {
      if (c == '\r' && i + 1 < text.length && text[i + 1] == '\n') i++;
      row.add(field.toString());
      field.clear();
      rows.add(row);
      row = <String>[];
    } else {
      field.write(c);
    }
  }
  if (field.isNotEmpty || row.isNotEmpty) {
    row.add(field.toString());
    rows.add(row);
  }
  return rows;
}

void main() {
  test('exactly 99 names, ids 1..99 in order', () {
    expect(_rows, hasLength(99));
    for (var i = 0; i < 99; i++) {
      expect(_rows[i]['id'], i + 1);
    }
  });

  test('only names the owner listed in approvals.json are approved', () {
    final approvals =
        jsonDecode(File('tool/sources/approvals.json').readAsStringSync()) as Map<String, Object?>;
    final approved = (approvals['approved_ids']! as List<Object?>).cast<int>().toSet();
    for (final r in _rows) {
      final want = approved.contains(r['id']) ? 'approved' : 'needs_review';
      expect(r['status'], want, reason: 'name ${r['id']}');
    }
    final all = approved.length == 99;
    expect(_json['status'], all ? 'approved' : 'needs_review');
  });

  test('every required field and its source is filled in', () {
    for (final r in _rows) {
      for (final key in _requiredText) {
        final v = r[key];
        expect(v, isA<String>(), reason: '${r['id']} $key');
        expect((v! as String).trim(), isNotEmpty, reason: '${r['id']} $key');
      }
    }
  });

  test('explanations stay empty until the owner picks a source', () {
    for (final r in _rows) {
      expect(r['explanation'], '', reason: 'name ${r['id']}');
    }
  });

  test('every Arabic name has Arabic letters and tashkeel', () {
    final letters = RegExp('[ء-يٱ]');
    final harakat = RegExp('[ً-ْ]');
    for (final r in _rows) {
      final a = r['arabic']! as String;
      expect(letters.hasMatch(a), isTrue, reason: 'name ${r['id']}');
      expect(harakat.hasMatch(a), isTrue, reason: 'name ${r['id']} has no tashkeel');
      expect(RegExp('[A-Za-z0-9]').hasMatch(a), isFalse, reason: 'name ${r['id']}');
    }
  });

  test('Quran spelling is copied verbatim from the cited Tanzil verse', () {
    var fromQuran = 0;
    for (final r in _rows) {
      final ref = r['spelling_ref']! as String;
      if (ref.isEmpty) continue;
      fromQuran++;
      final verse = _tanzil[ref];
      expect(verse, isNotNull, reason: 'verse $ref');
      final words = (r['arabic']! as String).split(' ');
      var found = false;
      for (var i = 0; i + words.length <= verse!.length; i++) {
        if (verse.sublist(i, i + words.length).join(' ') == words.join(' ')) found = true;
      }
      expect(found, isTrue, reason: 'name ${r['id']} not found verbatim in $ref');
      expect(r['arabic_source'], contains(ref));
    }
    expect(fromQuran, greaterThan(40));
  });

  test('other names use the exact Arabic of Tirmidhi 3507', () {
    for (final r in _rows) {
      expect(_hadithArabic, contains(r['arabic_hadith']! as String), reason: 'name ${r['id']}');
      if ((r['spelling_ref']! as String).isEmpty) {
        expect(r['arabic'], r['arabic_hadith'], reason: 'name ${r['id']}');
        expect(r['arabic_source'], contains('Tirmidhī 3507'));
      }
    }
  });

  test('CSV review file matches the JSON, row by row', () {
    var text = File('content/names-review.csv').readAsStringSync();
    if (text.startsWith('﻿')) text = text.substring(1); // Excel BOM
    final rows = _readCsv(text).where((r) => r.any((f) => f.isNotEmpty)).toList();
    final header = rows.first;
    expect(rows.skip(1), hasLength(99));
    for (var i = 0; i < 99; i++) {
      final csv = Map.fromIterables(header, rows[i + 1]);
      for (final key in header) {
        expect(csv[key], '${_rows[i][key]}', reason: 'row ${i + 1} $key');
      }
    }
  });

  test('the list (Allah + 98) is confirmed final by the owner', () {
    expect(_json['list_status'], 'confirmed_final');
    expect(_rows.first['review_note'], contains('CONFIRMED FINAL'));
    expect(_rows.first['review_note'], isNot(contains('PENDING')));
    expect(_rows.first['transliteration'], 'Allāh');
  });

  test('every meaning is verbatim from its named Darussalam source', () {
    for (final r in _rows) {
      final meaning = r['meaning']! as String;
      final source = r['meaning_source']! as String;
      final original = r['meaning_tirmidhi_3507']! as String;
      expect(_hadithEnglish.toLowerCase(), contains(original.toLowerCase()), reason: '${r['id']}');
      if (source.startsWith("Owner's choice")) {
        expect(r['id'], 98, reason: 'only 98 is the owner\'s own wording');
      } else if (source.contains('Hilali')) {
        final ref = RegExp(r'Quran (\d+:\d+)').firstMatch(source)!.group(1)!;
        expect(_hilali[ref]! as String, contains(meaning), reason: '${r['id']} not in $ref');
      } else {
        expect(meaning, original, reason: '${r['id']}');
      }
    }
  });

  test('no two names share a meaning', () {
    final seen = <String>{};
    for (final r in _rows) {
      expect(seen.add((r['meaning']! as String).toLowerCase()), isTrue, reason: '${r['id']}');
    }
  });

  test('verse numbers hidden for exactly the 5 verses not about Allah', () {
    final hidden = [
      for (final r in _rows)
        if (r['spelling_ref_hidden'] == true) r['id'],
    ];
    expect(hidden, [33, 36, 43, 93, 98]);
    for (final r in _rows) {
      expect(r['spelling_ref_hidden'], isA<bool>(), reason: '${r['id']}');
    }
  });

  test('app title Arabic is verbatim from Tanzil', () {
    expect(_tanzil[AppText.titleArabicRef]!.join(' '), contains(AppText.titleArabic));
  });

  test('Tanzil licence block is kept with the text', () {
    final text = File('tool/sources/quran-uthmani.txt').readAsStringSync();
    expect(text, contains('Tanzil Quran Text'));
    expect(text, contains('Creative Commons Attribution 3.0'));
  });
}
