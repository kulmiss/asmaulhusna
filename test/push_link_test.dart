// Push taps: open a name, or open a link with the phone's default app
// (browser for websites, Play Store for Play links).
import 'package:asmaulhusna/src/notifications/local_notifier.dart';
import 'package:asmaulhusna/src/push/push_link.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeOpener implements LinkOpener {
  _FakeOpener({this.works = true});
  final bool works;
  final opened = <Uri>[];

  @override
  Future<bool> open(Uri link) async {
    opened.add(link);
    return works;
  }
}

void main() {
  group('which links are allowed', () {
    for (final ok in [
      'https://example.com/news?x=1',
      'http://example.com',
      'https://play.google.com/store/apps/details?id=com.kulmis.asmaulhusna',
      'market://details?id=com.kulmis.asmaulhusna',
      '  https://example.com  ',
    ]) {
      test('opens: $ok', () => expect(parsePushLink(ok), Uri.parse(ok.trim())));
    }

    for (final bad in <Object?>[
      null,
      '',
      'hello',
      'javascript:alert(1)',
      'file:///sdcard/x',
      'content://contacts/1',
      'intent://scan/#Intent;scheme=zxing;end',
      'tel:123',
      'https://',
      'https:///path-only',
      42,
      'https://example.com/${'a' * 2100}',
    ]) {
      test('ignored: ${'$bad'.length > 40 ? '${'$bad'.substring(0, 40)}…' : bad}', () {
        expect(parsePushLink(bad), isNull);
      });
    }
  });

  group('tap from push data', () {
    test('name only', () => expect(tapFromData({'nameId': '7'}), const PushTap(nameId: 7)));
    test('link only', () {
      expect(
        tapFromData({'link': 'https://example.com'}),
        PushTap(link: Uri.parse('https://example.com')),
      );
    });
    test('both: the name wins', () {
      expect(tapFromData({'nameId': '7', 'link': 'https://example.com'}), const PushTap(nameId: 7));
    });
    test('bad name, good link: the link', () {
      expect(
        tapFromData({'nameId': '500', 'link': 'https://example.com'}),
        PushTap(link: Uri.parse('https://example.com')),
      );
    });
    test('nothing useful: just opens the app', () {
      expect(tapFromData({'link': 'javascript:x'}), isNull);
      expect(tapFromData({}), isNull);
    });
  });

  group('notification payload', () {
    test('link round trip', () {
      final link = Uri.parse('https://example.com/a?b=c');
      final tap = tapFromPayload(payloadForTap(PushTap(link: link)));
      expect(tap, PushTap(link: link));
    });
    test('name round trip, same format as reminders', () {
      expect(payloadForTap(const PushTap(nameId: 5)), payloadForName(5));
      expect(tapFromPayload(payloadForName(5)), const PushTap(nameId: 5));
    });
    test('a bad link payload is ignored', () {
      expect(tapFromPayload('link:javascript:x'), isNull);
      expect(tapFromPayload(null), isNull);
    });
  });

  group('routing a tap', () {
    test('name opens the name, never a link', () async {
      final opener = _FakeOpener();
      final names = <int>[];
      await routePushTap(const PushTap(nameId: 3), openName: names.add, opener: opener);
      expect(names, [3]);
      expect(opener.opened, isEmpty);
    });
    test('link opens with the phone default app', () async {
      final opener = _FakeOpener();
      final names = <int>[];
      final link = Uri.parse('market://details?id=com.kulmis.asmaulhusna');
      await routePushTap(
        PushTap(link: link),
        openName: names.add,
        opener: opener,
      );
      expect(opener.opened, [link]);
      expect(names, isEmpty);
    });
    test('no app can open it: nothing breaks', () async {
      final opener = _FakeOpener(works: false);
      await routePushTap(
        PushTap(link: Uri.parse('https://example.com')),
        openName: (_) {},
        opener: opener,
      );
      expect(opener.opened, hasLength(1));
    });
  });
}
