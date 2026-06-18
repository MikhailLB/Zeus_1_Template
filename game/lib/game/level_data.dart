import 'bolt_model.dart';

/// A single puzzle level.
class LevelDef {
  const LevelDef({
    required this.name,
    required this.rows,
    required this.cols,
    required this.grid,
    required this.startRow,
    required this.startCol,
    required this.startDir,
    required this.maxReflectors,
  });

  final String name;
  final int rows;
  final int cols;

  /// Row-major list of cell codes (each string length must equal [cols]):
  /// '.' = empty, 'B'/'1'/'2'/'3' = boulder variants, 'X' = forbidden,
  /// 'S' = start (storm cloud), 'A' = altar.
  final List<String> grid;
  final int startRow;
  final int startCol;
  final BoltDir startDir;
  final int maxReflectors;

  List<List<GridCell>> buildGrid() {
    return List.generate(rows, (r) {
      return List.generate(cols, (c) {
        final ch = grid[r][c];
        return switch (ch) {
          'B' => GridCell(type: CellType.boulder, boulderVariant: 0),
          '1' => GridCell(type: CellType.boulder, boulderVariant: 1),
          '2' => GridCell(type: CellType.boulder, boulderVariant: 2),
          '3' => GridCell(type: CellType.boulder, boulderVariant: 3),
          'X' => GridCell(type: CellType.forbidden),
          'S' => GridCell(type: CellType.start),
          'A' => GridCell(type: CellType.altar),
          _ => GridCell(type: CellType.empty),
        };
      });
    });
  }
}

/// 10 curated, verified-solvable levels with a gentle difficulty ramp.
final List<LevelDef> kLevels = [
  // ── 1. simplest single turn ─────────────────────────────────────────
  const LevelDef(
    name: 'First Spark',
    rows: 5, cols: 5,
    grid: [
      'S....',
      '.....',
      '.....',
      '.....',
      '....A',
    ],
    startRow: 0, startCol: 0, startDir: BoltDir.right,
    maxReflectors: 2,
  ),
  // ── 2. one boulder in the way ───────────────────────────────────────
  const LevelDef(
    name: 'Marble Path',
    rows: 5, cols: 5,
    grid: [
      'S....',
      '.....',
      '..B..',
      '.....',
      '....A',
    ],
    startRow: 0, startCol: 0, startDir: BoltDir.right,
    maxReflectors: 2,
  ),
  // ── 3. start from the side ──────────────────────────────────────────
  const LevelDef(
    name: 'Side Step',
    rows: 5, cols: 5,
    grid: [
      '.S...',
      '.....',
      'B...B',
      '.....',
      '..A..',
    ],
    startRow: 0, startCol: 1, startDir: BoltDir.down,
    maxReflectors: 2,
  ),
  // ── 4. corner target ────────────────────────────────────────────────
  const LevelDef(
    name: 'Corner Shot',
    rows: 5, cols: 5,
    grid: [
      'S....',
      '.....',
      '.....',
      '.....',
      '..A..',
    ],
    startRow: 0, startCol: 0, startDir: BoltDir.right,
    maxReflectors: 2,
  ),
  // ── 5. forbidden tiles introduced ───────────────────────────────────
  const LevelDef(
    name: 'Forbidden Zone',
    rows: 5, cols: 5,
    grid: [
      'S....',
      '.....',
      '.XXX.',
      '.....',
      '....A',
    ],
    startRow: 0, startCol: 0, startDir: BoltDir.right,
    maxReflectors: 2,
  ),
  // ── 6. diagonal boulder wall, 3 shields ─────────────────────────────
  const LevelDef(
    name: 'Diagonal Wall',
    rows: 5, cols: 5,
    grid: [
      'S....',
      '.B...',
      '..B..',
      '...B.',
      '....A',
    ],
    startRow: 0, startCol: 0, startDir: BoltDir.right,
    maxReflectors: 3,
  ),
  // ── 7. bigger arena 6×6 ─────────────────────────────────────────────
  const LevelDef(
    name: 'Wider Arena',
    rows: 6, cols: 6,
    grid: [
      'S.....',
      '......',
      '..B...',
      '......',
      '...B..',
      '.....A',
    ],
    startRow: 0, startCol: 0, startDir: BoltDir.right,
    maxReflectors: 2,
  ),
  // ── 8. pillars hall 6×6 ─────────────────────────────────────────────
  const LevelDef(
    name: 'Pillar Hall',
    rows: 6, cols: 6,
    grid: [
      'S.....',
      '..B...',
      '......',
      '...B..',
      '......',
      '.....A',
    ],
    startRow: 0, startCol: 0, startDir: BoltDir.right,
    maxReflectors: 3,
  ),
  // ── 9. grand 7×7 arena ──────────────────────────────────────────────
  const LevelDef(
    name: 'Grand Arena',
    rows: 7, cols: 7,
    grid: [
      'S......',
      '.......',
      '...B...',
      '.......',
      '...B...',
      '.......',
      '......A',
    ],
    startRow: 0, startCol: 0, startDir: BoltDir.right,
    maxReflectors: 3,
  ),
  // ── 10. sacred cross 7×7, forbidden core ────────────────────────────
  const LevelDef(
    name: 'Sacred Cross',
    rows: 7, cols: 7,
    grid: [
      'S......',
      '.......',
      '..XXX..',
      '..X.X..',
      '..XXX..',
      '.......',
      '......A',
    ],
    startRow: 0, startCol: 0, startDir: BoltDir.right,
    maxReflectors: 3,
  ),
];
