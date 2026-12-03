import 'dart:async';

import 'package:flutter/widgets.dart';

/// 1 January 2026 shows name 1, the next day name 2, and so on in a cycle.
final DateTime _cycleStart = DateTime.utc(2026, 1, 1);

/// The name id (1..[count]) for a calendar date. Only the date counts, not
/// the time, so everyone with the same date sees the same name.
int nameOfDayId(DateTime date, {int count = 99}) {
  // Work in UTC on the date alone, so summer-time changes cannot shift it.
  final day = DateTime.utc(date.year, date.month, date.day);
  final days = day.difference(_cycleStart).inDays;
  return days % count + 1; // Dart's % is never negative for a positive count.
}

/// Keeps "today's name" correct while the app is open: it changes at local
/// midnight and is checked again whenever the app comes back to the front.
class DailyController extends ChangeNotifier {
  DailyController({required this._now, this._count = 99}) {
    _todayId = nameOfDayId(_now(), count: _count);
    _scheduleMidnight();
    _lifecycle = AppLifecycleListener(onResume: refresh);
  }

  final DateTime Function() _now;
  final int _count;
  late int _todayId;
  Timer? _timer;
  late final AppLifecycleListener _lifecycle;

  int get todayId => _todayId;

  void refresh() {
    final id = nameOfDayId(_now(), count: _count);
    if (id != _todayId) {
      _todayId = id;
      notifyListeners();
    }
    _scheduleMidnight();
  }

  void _scheduleMidnight() {
    _timer?.cancel();
    final now = _now();
    final next = DateTime(now.year, now.month, now.day + 1, 0, 0, 1);
    _timer = Timer(next.difference(now), refresh);
  }

  @override
  void dispose() {
    _timer?.cancel();
    _lifecycle.dispose();
    super.dispose();
  }
}
