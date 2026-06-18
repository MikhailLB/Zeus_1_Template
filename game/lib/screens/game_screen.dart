import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../game/bolt_model.dart';
import '../game/level_data.dart';
import '../main.dart';
import '../theme/asset_paths.dart';
import '../theme/palette.dart';

class GameScreen extends StatefulWidget {
  const GameScreen({super.key, required this.levelIndex});
  final int levelIndex;

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen>
    with SingleTickerProviderStateMixin {
  late final LevelDef _level;
  late List<List<GridCell>> _grid;

  /// player-placed reflectors: key = "row,col"
  final Map<String, Reflector> _reflectors = {};

  SimOutcome? _outcome;
  bool _showResult = false;

  late final AnimationController _resultAnim;

  static const _boulderImages = [
    ZAssets.boulderA,
    ZAssets.boulderB,
    ZAssets.boulderC,
    ZAssets.boulderD,
  ];

  @override
  void initState() {
    super.initState();
    _level = kLevels[widget.levelIndex];
    _grid = _level.buildGrid();
    _resultAnim = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
  }

  @override
  void dispose() {
    _resultAnim.dispose();
    super.dispose();
  }

  // ── Tap handling ──────────────────────────────────────────────────────────

  void _onCellTap(int row, int col) {
    if (_showResult) return;
    final cell = _grid[row][col];
    if (cell.type == CellType.boulder ||
        cell.type == CellType.forbidden ||
        cell.type == CellType.start ||
        cell.type == CellType.altar) {
      return;
    }
    setState(() {
      final key = '$row,$col';
      final current = _reflectors[key] ?? Reflector.none;
      if (current == Reflector.none) {
        if (_reflectorCount >= _level.maxReflectors) return;
        _reflectors[key] = Reflector.slash;
      } else if (current == Reflector.slash) {
        _reflectors[key] = Reflector.backslash;
      } else {
        _reflectors.remove(key);
      }
      // Clear any previous strike result
      _outcome = null;
    });
  }

  int get _reflectorCount => _reflectors.length;

  // ── Strike ────────────────────────────────────────────────────────────────

  void _strike() {
    if (_showResult) return;
    HapticFeedback.mediumImpact();
    final outcome = simulateBolt(
      grid: _grid,
      reflectors: _reflectors,
      startRow: _level.startRow,
      startCol: _level.startCol,
      startDir: _level.startDir,
    );
    setState(() {
      _outcome = outcome;
    });
    if (outcome.result == SimResult.victory) {
      Future.delayed(const Duration(milliseconds: 600), _showVictory);
    }
  }

  void _showVictory() {
    final stars = _calcStars();
    setState(() => _showResult = true);
    _resultAnim.forward(from: 0);
    progress.recordSolve(widget.levelIndex, stars);
  }

  int _calcStars() {
    final used = _reflectorCount;
    final max = _level.maxReflectors;
    if (used <= (max * 0.5).ceil()) return 3;
    if (used <= (max * 0.8).ceil()) return 2;
    return 1;
  }

  // ── Reset ─────────────────────────────────────────────────────────────────

  void _reset() {
    setState(() {
      _reflectors.clear();
      _outcome = null;
      _showResult = false;
    });
    _resultAnim.reset();
  }

  // ── Hint ──────────────────────────────────────────────────────────────────

  void _useHint() {
    if (progress.hints <= 0) return;
    if (_reflectorCount >= _level.maxReflectors) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Remove a shield first — no slots left for a hint.'),
          backgroundColor: ZPalette.cardNavy,
          duration: Duration(seconds: 2),
        ),
      );
      return;
    }
    // Very simple hint: find first empty cell that the correct path passes through
    // For now we reveal a reflector from the solution if it can be computed.
    // We brute-force single-reflector additions on empty cells.
    final emptyKeys = <String>[];
    for (var r = 0; r < _level.rows; r++) {
      for (var c = 0; c < _level.cols; c++) {
        final cell = _grid[r][c];
        if (cell.type == CellType.empty) {
          final key = '$r,$c';
          if (!_reflectors.containsKey(key)) {
            emptyKeys.add(key);
          }
        }
      }
    }
    // Try placing slash then backslash on each empty cell
    for (final key in emptyKeys) {
      for (final r in [Reflector.slash, Reflector.backslash]) {
        final testReflectors = Map<String, Reflector>.from(_reflectors)
          ..[key] = r;
        final result = simulateBolt(
          grid: _grid,
          reflectors: testReflectors,
          startRow: _level.startRow,
          startCol: _level.startCol,
          startDir: _level.startDir,
        );
        if (result.result == SimResult.victory) {
          setState(() {
            _reflectors[key] = r;
            _outcome = null;
          });
          progress.spendHint();
          HapticFeedback.lightImpact();
          return;
        }
      }
    }
    // No single-shot solution found — still spend hint and show message
    progress.spendHint();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('No immediate hint available for current placement.'),
        backgroundColor: ZPalette.cardNavy,
        duration: Duration(seconds: 2),
      ),
    );
  }

  // ── UI ────────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    SystemChrome.setPreferredOrientations(const [DeviceOrientation.portraitUp]);
    final size = MediaQuery.sizeOf(context);
    final safeTop = MediaQuery.paddingOf(context).top;
    final safeBottom = MediaQuery.paddingOf(context).bottom;

    // Available height for the grid
    final headerH = safeTop + 56.0;
    final footerH = safeBottom + 88.0;
    final availH = size.height - headerH - footerH - 24;
    final availW = size.width - 32;

    final cellSize =
        (math.min(availH / _level.rows, availW / _level.cols)).floorToDouble();
    final gridW = cellSize * _level.cols;
    final gridH = cellSize * _level.rows;

    return Scaffold(
      backgroundColor: ZPalette.deepNavy,
      body: Stack(
        fit: StackFit.expand,
        children: [
          // Background
          Positioned.fill(
            child: Image.asset(
              ZAssets.arenaZeus,
              fit: BoxFit.cover,
              color: Colors.black.withAlpha(150),
              colorBlendMode: BlendMode.darken,
            ),
          ),
          // Result overlay
          if (_showResult) _buildResultOverlay(size),
          // Main content
          if (!_showResult)
            SafeArea(
              child: Column(
                children: [
                  _buildHeader(context),
                  const SizedBox(height: 12),
                  Expanded(
                    child: Center(
                      child: SizedBox(
                        width: gridW,
                        height: gridH,
                        child: _buildGrid(cellSize),
                      ),
                    ),
                  ),
                  _buildFooter(context, cellSize),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Row(
        children: [
          IconButton(
            onPressed: () => Navigator.of(context).pop(),
            icon: const Icon(Icons.arrow_back_ios_new_rounded,
                color: ZPalette.goldLight, size: 20),
          ),
          const SizedBox(width: 4),
          Expanded(
            child: Text(
              '${widget.levelIndex + 1}. ${_level.name}',
              style: const TextStyle(
                color: ZPalette.textPrimary,
                fontSize: 16,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.5,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          // Reflectors remaining
          _ShieldCounter(
            used: _reflectorCount,
            max: _level.maxReflectors,
          ),
          const SizedBox(width: 8),
          // Hint button
          ListenableBuilder(
            listenable: progress,
            builder: (_, __) => GestureDetector(
              onTap: progress.hints > 0 ? _useHint : null,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: ZPalette.panelNavy,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: ZPalette.boltDim, width: 1),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.lightbulb_rounded,
                      color: progress.hints > 0
                          ? ZPalette.bolt
                          : ZPalette.textMuted,
                      size: 16,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      '${progress.hints}',
                      style: TextStyle(
                        color: progress.hints > 0
                            ? ZPalette.bolt
                            : ZPalette.textMuted,
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGrid(double cellSize) {
    final outcome = _outcome;
    final victory = outcome != null && outcome.result == SimResult.victory;

    return Stack(
      children: [
        // Cells layer
        ...List.generate(_level.rows, (r) {
          return List.generate(_level.cols, (c) {
            final key = '$r,$c';
            final cell = _grid[r][c];
            final reflector = _reflectors[key] ?? Reflector.none;
            return Positioned(
              left: c * cellSize,
              top: r * cellSize,
              width: cellSize,
              height: cellSize,
              child: _GridCell(
                cell: cell,
                reflector: reflector,
                cellSize: cellSize,
                boulderImages: _boulderImages,
                altarCharged: victory,
                onTap: () => _onCellTap(r, c),
              ),
            );
          });
        }).expand((list) => list),
        // Lightning path layer (glowing polyline drawn on top)
        if (outcome != null)
          Positioned.fill(
            child: IgnorePointer(
              child: CustomPaint(
                painter: _BoltPainter(
                  outcome: outcome,
                  cellSize: cellSize,
                  failed: outcome.result != SimResult.victory,
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildFooter(BuildContext context, double cellSize) {
    final isFail = _outcome != null && _outcome!.result != SimResult.victory;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (isFail)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(
                _failMessage(_outcome!.result),
                style: const TextStyle(
                  color: ZPalette.danger,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
                textAlign: TextAlign.center,
              ),
            ),
          Row(
            children: [
              // Reset
              _FooterButton(
                icon: Icons.refresh_rounded,
                label: 'RESET',
                onTap: _reset,
                color: ZPalette.marbleDim,
              ),
              const SizedBox(width: 12),
              // Strike
              Expanded(
                child: GestureDetector(
                  onTap: _strike,
                  child: Container(
                    height: 52,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFF1A4A6E), ZPalette.boltDim, ZPalette.bolt],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(14),
                      boxShadow: [
                        BoxShadow(
                          color: ZPalette.bolt.withAlpha(100),
                          blurRadius: 16,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    alignment: Alignment.center,
                    child: const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.bolt_rounded,
                            color: Colors.white, size: 22),
                        SizedBox(width: 6),
                        Text(
                          'STRIKE',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 2,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildResultOverlay(Size size) {
    final stars = _calcStars();
    final hasNext = widget.levelIndex < kLevels.length - 1;

    return AnimatedBuilder(
      animation: _resultAnim,
      builder: (_, __) {
        final t = _resultAnim.value;
        return Opacity(
          opacity: t.clamp(0.0, 1.0),
          child: Container(
            color: ZPalette.deepNavy.withAlpha(220),
            alignment: Alignment.center,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Image.asset(
                  ZAssets.sealVictory,
                  width: size.width * 0.45,
                ),
                const SizedBox(height: 20),
                const Text(
                  'DIVINE STRIKE!',
                  style: TextStyle(
                    color: ZPalette.goldLight,
                    fontSize: 26,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 3,
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(
                    3,
                    (i) => Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      child: Icon(
                        Icons.star_rounded,
                        size: 40,
                        color: i < stars ? ZPalette.gold : ZPalette.textMuted,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 36),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _ResultButton(
                      label: 'MENU',
                      onTap: () => Navigator.of(context).popUntil(
                        (r) => r.isFirst,
                      ),
                    ),
                    const SizedBox(width: 16),
                    if (hasNext)
                      _ResultButton(
                        label: 'NEXT',
                        primary: true,
                        onTap: () {
                          Navigator.of(context).pushReplacement(
                            MaterialPageRoute(
                              builder: (_) => GameScreen(
                                levelIndex: widget.levelIndex + 1,
                              ),
                            ),
                          );
                        },
                      )
                    else
                      _ResultButton(
                        label: 'LEVELS',
                        primary: true,
                        onTap: () => Navigator.of(context).pop(),
                      ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  String _failMessage(SimResult r) => switch (r) {
        SimResult.hitObstacle => 'The bolt hit a boulder!',
        SimResult.hitForbidden => 'The bolt hit a forbidden tile!',
        SimResult.outOfBounds => 'The bolt flew off the arena!',
        SimResult.looped => 'The bolt is trapped in a loop!',
        SimResult.victory => '',
      };
}

// ── Grid Cell Widget ──────────────────────────────────────────────────────────

class _GridCell extends StatelessWidget {
  const _GridCell({
    required this.cell,
    required this.reflector,
    required this.cellSize,
    required this.boulderImages,
    required this.altarCharged,
    required this.onTap,
  });

  final GridCell cell;
  final Reflector reflector;
  final double cellSize;
  final List<String> boulderImages;
  final bool altarCharged;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final pad = cellSize * 0.04;

    Widget content;
    switch (cell.type) {
      case CellType.empty:
        content = Padding(
          padding: EdgeInsets.all(pad),
          child: Image.asset(ZAssets.gridMarble, fit: BoxFit.fill),
        );
        break;
      case CellType.forbidden:
        content = Padding(
          padding: EdgeInsets.all(pad),
          child: Image.asset(ZAssets.gridForbidden, fit: BoxFit.fill),
        );
        break;
      case CellType.boulder:
        final img = boulderImages[cell.boulderVariant % boulderImages.length];
        content = Padding(
          padding: EdgeInsets.all(pad * 0.5),
          child: Image.asset(img, fit: BoxFit.contain),
        );
        break;
      case CellType.start:
        content = Padding(
          padding: EdgeInsets.all(pad * 0.5),
          child: Image.asset(ZAssets.stormCloud, fit: BoxFit.contain),
        );
        break;
      case CellType.altar:
        content = Padding(
          padding: EdgeInsets.all(pad * 0.5),
          child: Image.asset(
            altarCharged ? ZAssets.altarCharged : ZAssets.altarEmpty,
            fit: BoxFit.contain,
          ),
        );
        break;
    }

    // Overlay reflector on empty cell
    if (cell.type == CellType.empty && reflector != Reflector.none) {
      content = GestureDetector(
        onTap: onTap,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Padding(
              padding: EdgeInsets.all(pad),
              child: Image.asset(ZAssets.gridMarble, fit: BoxFit.fill),
            ),
            Padding(
              padding: EdgeInsets.all(pad * 1.5),
              child: Image.asset(
                reflector == Reflector.slash
                    ? ZAssets.reflectorSlash
                    : ZAssets.reflectorBackslash,
                fit: BoxFit.contain,
              ),
            ),
          ],
        ),
      );
    } else if (cell.type == CellType.empty) {
      content = GestureDetector(onTap: onTap, child: content);
    }

    return SizedBox(
      width: cellSize,
      height: cellSize,
      child: content,
    );
  }
}

// ── Lightning path painter ────────────────────────────────────────────────────

/// Draws the computed bolt path as a glowing polyline through the centres of
/// every cell the bolt travelled, turning at reflectors. Robust regardless of
/// any sprite orientation, and gives a clean neon-lightning look.
class _BoltPainter extends CustomPainter {
  _BoltPainter({
    required this.outcome,
    required this.cellSize,
    required this.failed,
  });

  final SimOutcome outcome;
  final double cellSize;
  final bool failed;

  Offset _center(int row, int col) =>
      Offset((col + 0.5) * cellSize, (row + 0.5) * cellSize);

  @override
  void paint(Canvas canvas, Size size) {
    final segs = outcome.path;
    if (segs.isEmpty) return;

    final points = <Offset>[for (final s in segs) _center(s.row, s.col)];

    // Extend the tail half a cell in the final travel direction so a missed
    // bolt visibly reaches toward the edge / blocker it ran into.
    if (failed && segs.isNotEmpty) {
      final last = segs.last;
      final dir = last.dir;
      final d = switch (dir) {
        BoltDir.right => const Offset(1, 0),
        BoltDir.left => const Offset(-1, 0),
        BoltDir.up => const Offset(0, -1),
        BoltDir.down => const Offset(0, 1),
      };
      points.add(points.last + d * (cellSize * 0.5));
    }

    final path = Path()..moveTo(points.first.dx, points.first.dy);
    for (var i = 1; i < points.length; i++) {
      path.lineTo(points[i].dx, points[i].dy);
    }

    final coreColor = failed ? ZPalette.danger : ZPalette.bolt;
    final glowColor = failed ? ZPalette.danger : ZPalette.bolt;

    // Outer glow
    final glow = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..color = glowColor.withAlpha(70)
      ..strokeWidth = cellSize * 0.34
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, cellSize * 0.16);
    canvas.drawPath(path, glow);

    // Mid stroke
    final mid = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..color = coreColor.withAlpha(180)
      ..strokeWidth = cellSize * 0.14;
    canvas.drawPath(path, mid);

    // Bright white core
    final core = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..color = failed ? const Color(0xFFFFD7D7) : Colors.white
      ..strokeWidth = cellSize * 0.05;
    canvas.drawPath(path, core);

    // Node dots at each turn/reflector for a crisp look
    final node = Paint()..color = Colors.white;
    for (var i = 0; i < segs.length; i++) {
      if (segs[i].isCorner) {
        canvas.drawCircle(points[i], cellSize * 0.05, node);
      }
    }
  }

  @override
  bool shouldRepaint(_BoltPainter old) =>
      old.outcome != outcome ||
      old.cellSize != cellSize ||
      old.failed != failed;
}

// ── Small widgets ─────────────────────────────────────────────────────────────

class _ShieldCounter extends StatelessWidget {
  const _ShieldCounter({required this.used, required this.max});
  final int used;
  final int max;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: ZPalette.panelNavy,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: used >= max ? ZPalette.warn : ZPalette.goldDark,
          width: 1,
        ),
      ),
      child: Row(
        children: [
          Image.asset(ZAssets.reflectorSlash, width: 16, height: 16),
          const SizedBox(width: 4),
          Text(
            '${max - used}',
            style: TextStyle(
              color: used >= max ? ZPalette.warn : ZPalette.goldLight,
              fontSize: 14,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}

class _FooterButton extends StatelessWidget {
  const _FooterButton({
    required this.icon,
    required this.label,
    required this.onTap,
    required this.color,
  });
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 80,
        height: 52,
        decoration: BoxDecoration(
          color: ZPalette.cardNavy,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: color.withAlpha(80), width: 1),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: color, size: 18),
            const SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(
                color: color,
                fontSize: 10,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ResultButton extends StatelessWidget {
  const _ResultButton({
    required this.label,
    required this.onTap,
    this.primary = false,
  });
  final String label;
  final VoidCallback onTap;
  final bool primary;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 130,
        height: 50,
        decoration: BoxDecoration(
          gradient: primary
              ? const LinearGradient(
                  colors: [ZPalette.goldDark, ZPalette.gold, ZPalette.goldLight],
                )
              : null,
          color: primary ? null : ZPalette.cardNavy,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: primary ? ZPalette.goldLight : ZPalette.panelNavy,
            width: 1.5,
          ),
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          style: TextStyle(
            color: primary ? ZPalette.deepNavy : ZPalette.textPrimary,
            fontSize: 14,
            fontWeight: FontWeight.w800,
            letterSpacing: 1.5,
          ),
        ),
      ),
    );
  }
}
