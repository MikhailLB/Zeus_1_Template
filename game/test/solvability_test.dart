import 'package:flutter_test/flutter_test.dart';
import 'package:zeus_rising/game/bolt_model.dart';
import 'package:zeus_rising/game/level_data.dart';

/// Recursive search: can the bolt reach the altar using <= budget reflectors?
/// At each empty, unoccupied cell the bolt enters we branch:
///   - continue straight (no reflector)
///   - place slash
///   - place backslash
bool _solve(
  List<List<GridCell>> grid,
  int r,
  int c,
  BoltDir dir,
  int budget,
  Set<String> placed,
  Set<String> visitedStates,
) {
  final rows = grid.length;
  final cols = grid[0].length;

  final stateKey = '$r,$c,${dir.index}';
  if (visitedStates.contains(stateKey)) return false;
  final localVisited = {...visitedStates, stateKey};

  if (r < 0 || r >= rows || c < 0 || c >= cols) return false;
  final cell = grid[r][c];
  if (cell.type == CellType.boulder) return false;
  if (cell.type == CellType.forbidden) return false;
  if (cell.type == CellType.altar) return true;

  final cellKey = '$r,$c';
  final canPlace = cell.type == CellType.empty &&
      !placed.contains(cellKey) &&
      budget > 0;

  final options = <BoltDir>[dir];
  final placeOptions = <(BoltDir, bool)>[(dir, false)];
  if (canPlace) {
    placeOptions.add((_reflectDir(dir, true), true)); // slash
    placeOptions.add((_reflectDir(dir, false), true)); // backslash
  }

  for (final (newDir, didPlace) in placeOptions) {
    final nextPlaced = didPlace ? ({...placed, cellKey}) : placed;
    final nextBudget = didPlace ? budget - 1 : budget;
    int nr = r, nc = c;
    switch (newDir) {
      case BoltDir.right: nc++; break;
      case BoltDir.left: nc--; break;
      case BoltDir.up: nr--; break;
      case BoltDir.down: nr++; break;
    }
    if (_solve(grid, nr, nc, newDir, nextBudget, nextPlaced, localVisited)) {
      return true;
    }
  }
  return false;
}

BoltDir _reflectDir(BoltDir dir, bool slash) {
  if (slash) {
    return switch (dir) {
      BoltDir.right => BoltDir.up,
      BoltDir.left => BoltDir.down,
      BoltDir.up => BoltDir.right,
      BoltDir.down => BoltDir.left,
    };
  }
  return switch (dir) {
    BoltDir.right => BoltDir.down,
    BoltDir.left => BoltDir.up,
    BoltDir.up => BoltDir.left,
    BoltDir.down => BoltDir.right,
  };
}

void main() {
  test('all levels are solvable within their reflector budget', () {
    final unsolvable = <String>[];
    for (var i = 0; i < kLevels.length; i++) {
      final level = kLevels[i];
      final grid = level.buildGrid();
      final ok = _solve(
        grid,
        level.startRow,
        level.startCol,
        level.startDir,
        level.maxReflectors,
        <String>{},
        <String>{},
      );
      if (!ok) {
        unsolvable.add('Level ${i + 1} (${level.name})');
      }
    }
    // ignore: avoid_print
    print('Unsolvable: $unsolvable');
    expect(unsolvable, isEmpty,
        reason: 'These levels cannot be solved: $unsolvable');
  });
}
