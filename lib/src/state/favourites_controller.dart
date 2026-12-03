import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Keeps the set of favourite name ids, saved on the phone.
class FavouritesController extends ChangeNotifier {
  FavouritesController(this._prefs, {required this._maxId}) {
    final saved = _prefs.getStringList(prefsEntry) ?? const [];
    for (final s in saved) {
      final id = int.tryParse(s);
      // Ignore anything broken or out of range instead of crashing.
      if (id != null && id >= 1 && id <= _maxId) _ids.add(id);
    }
  }

  static const prefsEntry = 'favourites.v1';

  final SharedPreferences _prefs;
  final int _maxId;
  final Set<int> _ids = {};

  bool isFavourite(int id) => _ids.contains(id);

  /// Favourite ids in list order (1..99), not in the order they were added.
  List<int> get ids => _ids.toList()..sort();

  Future<void> toggle(int id) async {
    if (id < 1 || id > _maxId) {
      throw RangeError.range(id, 1, _maxId, 'id');
    }
    if (!_ids.remove(id)) _ids.add(id);
    notifyListeners();
    await _prefs.setStringList(prefsEntry, [for (final i in ids) '$i']);
  }
}
