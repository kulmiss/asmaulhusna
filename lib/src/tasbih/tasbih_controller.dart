import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Result of one tap.
typedef TasbihTick = ({int today, bool reachedGoal});

/// Tasbih counter for each name: today's count (starts again each day),
/// an all-time total, one daily goal and a vibrate switch. All saved.
class TasbihController extends ChangeNotifier {
  TasbihController(this._prefs, {required this._now}) {
    _goal = _prefs.getInt(goalEntry) ?? defaultGoal;
    if (_goal < minGoal || _goal > maxGoal) _goal = defaultGoal;
    _vibrate = _prefs.getBool(vibrateEntry) ?? true;
    try {
      final raw = jsonDecode(_prefs.getString(countsEntry) ?? '{}');
      if (raw is Map<String, Object?>) {
        raw.forEach((k, v) {
          final id = int.tryParse(k);
          if (id == null || v is! Map<String, Object?>) return;
          final day = v['day'], today = v['today'], total = v['total'];
          if (day is String && today is int && total is int && today >= 0 && total >= today) {
            _records[id] = (day: day, today: today, total: total);
          }
        });
      }
    } on FormatException {
      // Broken data: start from zero rather than crash.
    }
  }

  static const goalEntry = 'tasbih.goal.v1';
  static const vibrateEntry = 'tasbih.vibrate.v1';
  static const countsEntry = 'tasbih.counts.v1';
  static const defaultGoal = 33;
  static const minGoal = 1;
  static const maxGoal = 9999;
  static const goalChoices = [33, 99, 100];

  final SharedPreferences _prefs;
  final DateTime Function() _now;
  late int _goal;
  late bool _vibrate;
  final Map<int, ({String day, int today, int total})> _records = {};

  int get goal => _goal;
  bool get vibrate => _vibrate;

  String get _today {
    final n = _now();
    return '${n.year.toString().padLeft(4, '0')}-${n.month.toString().padLeft(2, '0')}-'
        '${n.day.toString().padLeft(2, '0')}';
  }

  /// Today's count for [id] (0 on a new day).
  int today(int id) {
    final r = _records[id];
    return r != null && r.day == _today ? r.today : 0;
  }

  int total(int id) => _records[id]?.total ?? 0;

  TasbihTick increment(int id) {
    final todayKey = _today;
    final r = _records[id];
    final before = r != null && r.day == todayKey ? r.today : 0;
    final next = before + 1;
    _records[id] = (day: todayKey, today: next, total: (r?.total ?? 0) + 1);
    notifyListeners();
    _save();
    return (today: next, reachedGoal: next == _goal);
  }

  /// Sets today's count back to 0. The total keeps what was counted.
  void resetToday(int id) {
    final r = _records[id];
    if (r == null || today(id) == 0) return;
    _records[id] = (day: _today, today: 0, total: r.total);
    notifyListeners();
    _save();
  }

  Future<void> setGoal(int goal) async {
    if (goal < minGoal || goal > maxGoal) throw RangeError.range(goal, minGoal, maxGoal, 'goal');
    if (goal == _goal) return;
    _goal = goal;
    notifyListeners();
    await _prefs.setInt(goalEntry, goal);
  }

  Future<void> setVibrate(bool on) async {
    if (on == _vibrate) return;
    _vibrate = on;
    notifyListeners();
    await _prefs.setBool(vibrateEntry, on);
  }

  /// Saved after every tap; the write is not awaited so taps stay instant.
  void _save() {
    unawaited(
      _prefs.setString(
        countsEntry,
        jsonEncode({
          for (final e in _records.entries)
            '${e.key}': {'day': e.value.day, 'today': e.value.today, 'total': e.value.total},
        }),
      ),
    );
  }
}
