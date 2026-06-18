import 'package:shared_preferences/shared_preferences.dart';

/// Persistent key/value store. Prefix `zr_` is unique to this project.
class SaveStore {
  SaveStore._(this._prefs);

  static const _kUnlocked = 'zr_unlocked';
  static const _kStars = 'zr_stars';
  static const _kHints = 'zr_hints';
  static const _kTotalSolved = 'zr_total_solved';

  final SharedPreferences _prefs;

  static Future<SaveStore> open() async {
    final prefs = await SharedPreferences.getInstance();
    final store = SaveStore._(prefs);
    await store._seed();
    return store;
  }

  Future<void> _seed() async {
    if (!_prefs.containsKey(_kUnlocked)) {
      await _prefs.setInt(_kUnlocked, 1);
    }
    if (!_prefs.containsKey(_kHints)) {
      await _prefs.setInt(_kHints, 3);
    }
  }

  int get unlockedLevels => _prefs.getInt(_kUnlocked) ?? 1;
  int get hints => _prefs.getInt(_kHints) ?? 3;
  int get totalSolved => _prefs.getInt(_kTotalSolved) ?? 0;

  Map<int, int> get levelStars {
    final raw = _prefs.getStringList(_kStars) ?? const [];
    final map = <int, int>{};
    for (final entry in raw) {
      final i = entry.indexOf('=');
      if (i <= 0) continue;
      final k = int.tryParse(entry.substring(0, i));
      final v = int.tryParse(entry.substring(i + 1));
      if (k != null && v != null) map[k] = v;
    }
    return map;
  }

  Future<void> recordSolve(int levelIndex, int stars) async {
    final current = levelStars;
    final prev = current[levelIndex] ?? 0;
    if (stars > prev) {
      current[levelIndex] = stars;
      final encoded =
          current.entries.map((e) => '${e.key}=${e.value}').toList();
      await _prefs.setStringList(_kStars, encoded);
    }

    final newUnlocked = levelIndex + 2;
    if (newUnlocked > unlockedLevels) {
      await _prefs.setInt(_kUnlocked, newUnlocked);
    }

    await _prefs.setInt(_kTotalSolved, totalSolved + 1);
  }

  Future<void> spendHint() async {
    final h = hints - 1;
    await _prefs.setInt(_kHints, h < 0 ? 0 : h);
  }

  Future<void> addHints(int n) async {
    await _prefs.setInt(_kHints, hints + n);
  }
}
