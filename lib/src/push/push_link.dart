import 'package:flutter/foundation.dart';
import 'package:url_launcher/url_launcher.dart';

import '../notifications/local_notifier.dart';

/// What a tapped push should open: a name, or a link. Never both.
@immutable
class PushTap {
  const PushTap({this.nameId, this.link}) : assert(nameId == null || link == null);

  final int? nameId;
  final Uri? link;

  @override
  bool operator ==(Object other) =>
      other is PushTap && other.nameId == nameId && other.link == link;

  @override
  int get hashCode => Object.hash(nameId, link);

  @override
  String toString() => 'PushTap(nameId: $nameId, link: $link)';
}

/// Longest link accepted from a push.
const maxPushLinkLength = 2000;

/// A link from a push (data key "link"), or null when it must be ignored.
///
/// Allowed: web pages (https, http) and Play Store links (market://).
/// Everything else (javascript:, file:, content:, intent:, tel: ...) is
/// ignored, so a push can never reach into the phone or run code.
Uri? parsePushLink(Object? raw) {
  if (raw is! String) return null;
  final text = raw.trim();
  if (text.isEmpty || text.length > maxPushLinkLength) return null;
  final uri = Uri.tryParse(text);
  if (uri == null) return null;
  return switch (uri.scheme) {
    'https' || 'http' => uri.host.isEmpty ? null : uri,
    'market' => uri,
    _ => null,
  };
}

/// Reads the custom data of a push. A valid "nameId" (1–99) wins over "link".
PushTap? tapFromData(Map<String, Object?> data) {
  final id = int.tryParse('${data['nameId'] ?? ''}');
  if (id != null && id >= 1 && id <= 99) return PushTap(nameId: id);
  final link = parsePushLink(data['link']);
  return link == null ? null : PushTap(link: link);
}

const _linkPrefix = 'link:';

/// Payload for the notification shown while the app is open.
String? payloadForTap(PushTap? tap) {
  if (tap?.nameId != null) return payloadForName(tap!.nameId!);
  if (tap?.link != null) return '$_linkPrefix${tap!.link}';
  return null;
}

/// Reads a notification payload back (reminders use the same name format).
PushTap? tapFromPayload(String? payload, {int maxNameId = 99}) {
  final id = nameIdFromPayload(payload, max: maxNameId);
  if (id != null) return PushTap(nameId: id);
  if (payload == null || !payload.startsWith(_linkPrefix)) return null;
  final link = parsePushLink(payload.substring(_linkPrefix.length));
  return link == null ? null : PushTap(link: link);
}

/// What a tapped notification opens. The daily backup reminder opens the
/// name of the day as it is at the moment of the tap ([todayId]).
PushTap? tapFromNotificationPayload(String? payload, {required int todayId, int maxNameId = 99}) {
  if (parseTodayPayload(payload)) return PushTap(nameId: todayId);
  return tapFromPayload(payload, maxNameId: maxNameId);
}

/// Opens a link outside the app.
abstract class LinkOpener {
  /// Returns false when no app on the phone can open it.
  Future<bool> open(Uri link);
}

/// The phone decides: websites open in the default browser (usually Chrome),
/// Play links in the Play Store app, other links in the app that owns them.
class ExternalLinkOpener implements LinkOpener {
  const ExternalLinkOpener();

  @override
  Future<bool> open(Uri link) async {
    try {
      return await launchUrl(link, mode: LaunchMode.externalApplication);
    } catch (e) {
      debugPrint('No app could open the push link: $e');
      return false;
    }
  }
}

/// Sends a tap to the right place.
Future<void> routePushTap(
  PushTap tap, {
  required void Function(int nameId) openName,
  required LinkOpener opener,
}) async {
  if (tap.nameId != null) {
    openName(tap.nameId!);
  } else if (tap.link != null) {
    await opener.open(tap.link!);
  }
}
