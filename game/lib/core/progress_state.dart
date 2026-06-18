import 'package:flutter/foundation.dart';

import 'save_store.dart';

/// Observable player progress. Screens listen via [ListenableBuilder].
class ProgressState extends ChangeNotifier {
  ProgressState(this._store)
      : _unlockedLevels = _store.unlockedLevels,
        _levelStars = Map<int, int>.from(_store.levelStars),
        _hints = _store.hints,
        _totalSolved = _store.totalSolved;

  final SaveStore _store;
  int _unlockedLevels;
  Map<int, int> _levelStars;
  int _hints;
  int _totalSolved;

  int get unlockedLevels => _unlockedLevels;
  int get hints => _hints;
  int get totalSolved => _totalSolved;

  int starsFor(int levelIndex) => _levelStars[levelIndex] ?? 0;
  bool isUnlocked(int levelIndex) => levelIndex < _unlockedLevels;

  Future<void> recordSolve(int levelIndex, int stars) async {
    await _store.recordSolve(levelIndex, stars);
    _unlockedLevels = _store.unlockedLevels;
    _levelStars = Map<int, int>.from(_store.levelStars);
    _totalSolved = _store.totalSolved;
    notifyListeners();
  }

  Future<void> spendHint() async {
    if (_hints <= 0) return;
    await _store.spendHint();
    _hints = _store.hints;
    notifyListeners();
  }

  Future<void> addHints(int n) async {
    await _store.addHints(n);
    _hints = _store.hints;
    notifyListeners();
  }
}
