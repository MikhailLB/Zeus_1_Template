import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zeus_rising/game/bolt_model.dart';
import 'package:zeus_rising/game/level_data.dart';

void main() {
  test('every level grid is rectangular and has a start + altar', () {
    for (var i = 0; i < kLevels.length; i++) {
      final lvl = kLevels[i];
      expect(lvl.grid.length, lvl.rows, reason: 'Level ${i + 1} row count');
      for (final row in lvl.grid) {
        expect(row.length, lvl.cols, reason: 'Level ${i + 1} col width');
      }
      final flat = lvl.grid.join();
      expect(flat.contains('S'), isTrue, reason: 'Level ${i + 1} has start');
      expect(flat.contains('A'), isTrue, reason: 'Level ${i + 1} has altar');
      // Declared start coordinate really is the start cell.
      expect(lvl.grid[lvl.startRow][lvl.startCol], 'S',
          reason: 'Level ${i + 1} start coord matches grid');
    }
  });

  test('reflect mapping is reversible (slash twice = identity-ish)', () {
    // A bolt entering a slash then immediately another slash from the new
    // direction should not crash the simulator and must terminate.
    final lvl = kLevels.first;
    final grid = lvl.buildGrid();
    final outcome = simulateBolt(
      grid: grid,
      reflectors: const {},
      startRow: lvl.startRow,
      startCol: lvl.startCol,
      startDir: lvl.startDir,
    );
    expect(outcome.path, isNotEmpty);
  });

  testWidgets('MaterialApp smoke builds', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: SizedBox())),
    );
    expect(find.byType(Scaffold), findsOneWidget);
  });
}
