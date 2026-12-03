import 'dart:convert';
import 'dart:io';

import 'package:asmaulhusna/src/data/divine_name.dart';
import 'package:asmaulhusna/src/data/names_repository.dart';
import 'package:asmaulhusna/src/data/search.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers.dart';

Map<String, Object?> _content() =>
    jsonDecode(File(NamesRepository.assetPath).readAsStringSync()) as Map<String, Object?>;

List<Map<String, Object?>> _names(Map<String, Object?> c) =>
    (c['names']! as List<Object?>).cast<Map<String, Object?>>();

void main() {
  group('NamesRepository.parse', () {
    test('loads the real file', () {
      final repo = realNames();
      expect(repo.names, hasLength(99));
      expect(repo.byId(1).id, 1);
      expect(repo.byId(99).id, 99);
      expect(repo.listSource, contains('Tirmidhī 3507'));
      expect(repo.names.any((n) => n.needsReview), isFalse, reason: 'owner approved all 99');
    });

    test('rejects 98 names', () {
      final c = _content();
      _names(c).removeLast();
      expect(() => NamesRepository.parse(jsonEncode(c)), throwsFormatException);
    });

    test('rejects ids out of order', () {
      final c = _content();
      final list = _names(c);
      final first = list.removeAt(0);
      list.insert(1, first);
      expect(() => NamesRepository.parse(jsonEncode(c)), throwsFormatException);
    });

    test('rejects an empty Arabic name', () {
      final c = _content();
      _names(c)[4]['arabic'] = '   ';
      expect(() => NamesRepository.parse(jsonEncode(c)), throwsFormatException);
    });

    test('rejects an unknown status', () {
      final c = _content();
      _names(c)[0]['status'] = 'maybe';
      expect(() => NamesRepository.parse(jsonEncode(c)), throwsFormatException);
    });

    test('rejects broken JSON shapes', () {
      expect(() => NamesRepository.parse('[]'), throwsFormatException);
      expect(() => NamesRepository.parse('{"names": 3}'), throwsFormatException);
      expect(() => NamesRepository.parse('{"names": [1]}'), throwsFormatException);
    });

    test('rejects a non-boolean spelling_ref_hidden', () {
      final c = _content();
      _names(c)[0]['spelling_ref_hidden'] = 'yes';
      expect(() => NamesRepository.parse(jsonEncode(c)), throwsFormatException);
    });

    test('approved status is understood', () {
      final c = _content();
      _names(c)[0]['status'] = 'approved';
      final repo = NamesRepository.parse(jsonEncode(c));
      expect(repo.byId(1).status, ReviewStatus.approved);
      expect(repo.byId(1).needsReview, isFalse);
    });
  });

  group('search', () {
    final names = realNames().names;
    List<int> ids(String q) => [for (final n in searchNames(names, q)) n.id];

    test('empty or blank query shows all 99', () {
      expect(ids(''), hasLength(99));
      expect(ids('   '), hasLength(99));
    });

    test('Latin without accents, hyphens or spaces', () {
      expect(ids('rahman'), contains(2));
      expect(ids('Ar Rahman'), contains(2));
      expect(ids('AR-RAḤMĀN'), contains(2));
    });

    test('Arabic without tashkeel finds the name', () {
      expect(ids('الرحمن'), [2]);
      expect(ids('القدوس'), [5]);
      expect(ids('ذو الجلال والإكرام'), [85]);
    });

    test('number finds exactly that name', () {
      expect(ids('33'), [33]);
      expect(ids(' 99 '), [99]);
      expect(ids('0'), isEmpty);
      expect(ids('100'), isEmpty);
    });

    test('meaning search', () {
      expect(ids('provider'), [18]);
    });

    test('no match gives an empty list', () {
      expect(ids('zzzz'), isEmpty);
    });

    test('folding helpers', () {
      expect(foldLatin('Al-`Azīz'), 'alaziz');
      expect(foldArabic('ٱلْأَوَّلُ'), foldArabic('الأول'));
    });
  });
}
