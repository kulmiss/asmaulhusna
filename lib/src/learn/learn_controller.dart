import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Which names the user has marked "learned". Saved on the phone.
class LearnController extends ChangeNotifier {
  LearnController(this._prefs, {required this._maxId}) {
    for (final s in _prefs.getStringList(prefsEntry) ?? const <String>[]) {
      final id = int.tryParse(s);
      if (id != null && id >= 1 && id <= _maxId) _learned.add(id);
    }
  }

  static const prefsEntry = 'learn.learned.v1';

  final SharedPreferences _prefs;
  final int _maxId;
  final Set<int> _learned = {};

  int get total => _maxId;
  int get learnedCount => _learned.length;
  double get progress => _learned.length / _maxId;
  bool isLearned(int id) => _learned.contains(id);

  /// Ids still to learn, in list order.
  List<int> get toLearn => [
    for (var i = 1; i <= _maxId; i++)
      if (!_learned.contains(i)) i,
  ];

  Future<void> setLearned(int id, bool learned) async {
    if (id < 1 || id > _maxId) throw RangeError.range(id, 1, _maxId, 'id');
    final changed = learned ? _learned.add(id) : _learned.remove(id);
    if (!changed) return;
    notifyListeners();
    await _save();
  }

  Future<void> resetAll() async {
    if (_learned.isEmpty) return;
    _learned.clear();
    notifyListeners();
    await _save();
  }

  Future<void> _save() =>
      _prefs.setStringList(prefsEntry, [for (final i in _learned.toList()..sort()) '$i']);
}
