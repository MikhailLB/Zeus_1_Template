/// Enumerates what each grid cell can contain by default (the level layout).
enum CellType {
  empty,      // plain marble tile
  boulder,    // boulder obstacle (blocks bolt)
  forbidden,  // dark tile — bolt must NOT pass through
  start,      // storm cloud — bolt origin
  altar,      // target — bolt must reach here
}

/// Which reflector, if any, the PLAYER has placed on a cell.
enum Reflector {
  none,
  slash,      //  /  — reflects: right→up, down→left, left→down, up→right
  backslash,  //  \  — reflects: right→down, up→left, left→up, down→right
}

enum BoltDir { right, left, up, down }

BoltDir _reflect(BoltDir dir, Reflector r) {
  if (r == Reflector.slash) {
    return switch (dir) {
      BoltDir.right => BoltDir.up,
      BoltDir.left  => BoltDir.down,
      BoltDir.up    => BoltDir.right,
      BoltDir.down  => BoltDir.left,
    };
  }
  // backslash
  return switch (dir) {
    BoltDir.right => BoltDir.down,
    BoltDir.left  => BoltDir.up,
    BoltDir.up    => BoltDir.left,
    BoltDir.down  => BoltDir.right,
  };
}

/// One cell in the grid.
class GridCell {
  GridCell({required this.type, this.boulderVariant = 0});
  final CellType type;
  /// 0..3 selects which boulder image to use (only meaningful for [CellType.boulder]).
  final int boulderVariant;
}

/// A segment of the computed bolt path.
class BoltSegment {
  const BoltSegment({
    required this.row,
    required this.col,
    required this.dir,
    required this.isCorner,
    required this.cornerFrom,
  });
  final int row;
  final int col;
  final BoltDir dir;      // direction the bolt is travelling while on this cell
  final bool isCorner;    // true if direction changed on this cell
  final BoltDir cornerFrom; // direction the bolt arrived from (for rotation)
}

/// The outcome of a bolt simulation.
enum SimResult { victory, hitObstacle, hitForbidden, outOfBounds, looped }

class SimOutcome {
  const SimOutcome({required this.result, required this.path});
  final SimResult result;
  final List<BoltSegment> path;
}

/// Simulate the bolt from the [start] cell in [startDir], given [grid] layout
/// and [reflectors] placed by the player.
SimOutcome simulateBolt({
  required List<List<GridCell>> grid,
  required Map<String, Reflector> reflectors,
  required int startRow,
  required int startCol,
  required BoltDir startDir,
}) {
  final rows = grid.length;
  final cols = grid[0].length;

  int r = startRow;
  int c = startCol;
  BoltDir dir = startDir;

  final path = <BoltSegment>[];
  final visited = <String>{};

  while (true) {
    final key = '$r,$c,${dir.index}';
    if (visited.contains(key)) {
      return SimOutcome(result: SimResult.looped, path: path);
    }
    visited.add(key);

    if (r < 0 || r >= rows || c < 0 || c >= cols) {
      return SimOutcome(result: SimResult.outOfBounds, path: path);
    }

    final cell = grid[r][c];
    final cellKey = '$r,$c';
    final reflector = reflectors[cellKey] ?? Reflector.none;
    final arrivalDir = dir;

    if (cell.type == CellType.boulder) {
      return SimOutcome(result: SimResult.hitObstacle, path: path);
    }
    if (cell.type == CellType.forbidden) {
      return SimOutcome(result: SimResult.hitForbidden, path: path);
    }

    // Reflect if player placed a shield
    if (reflector != Reflector.none) {
      dir = _reflect(dir, reflector);
    }

    path.add(BoltSegment(
      row: r,
      col: c,
      dir: dir,
      isCorner: reflector != Reflector.none,
      cornerFrom: arrivalDir,
    ));

    if (cell.type == CellType.altar) {
      return SimOutcome(result: SimResult.victory, path: path);
    }

    // Advance
    switch (dir) {
      case BoltDir.right: c++; break;
      case BoltDir.left:  c--; break;
      case BoltDir.up:    r--; break;
      case BoltDir.down:  r++; break;
    }
  }
}
