# Zeus Rising — Bolt Reflection
## Spec for AI agents

---

## Project location

```
/Users/artsiom/greensun/Zeus Rising/game/
```

Flutter project, iOS target. Run `flutter build ios --simulator --no-codesign` to verify.

---

## What the game is

A static puzzle game. The player directs a lightning bolt fired by Zeus across a grid so it reaches an altar. No animation required to play — the bolt path is computed instantly on tap.

---

## Core mechanic

### Grid
- NxN grid of cells (5×5 early, 6×6 mid, 7×7 late).
- Each cell is one of: **empty marble**, **boulder** (obstacle), **forbidden** (dark tile), **start** (storm cloud), **altar** (target).

### Player action
1. Tap an empty cell → places a mirror shield `/`.
2. Tap the same cell again → rotates shield to `\`.
3. Tap again → removes shield.
4. Each level has a **maxReflectors** limit (1–5). Counter shown in header.
5. Tap **STRIKE** → bolt is simulated from start, path drawn as glowing line.

### Bolt simulation (`lib/game/bolt_model.dart → simulateBolt()`)
- Bolt travels in a straight line.
- On hitting a **shield `/`**: right→up, left→down, up→right, down→left.
- On hitting a **shield `\`**: right→down, left→up, up→left, down→right.
- Stops with **failure** if: hits boulder, hits forbidden tile, exits grid, loops.
- Stops with **victory** if: reaches altar cell.

### Visual feedback
- Bolt path drawn by `_BoltPainter` (CustomPainter): outer glow + mid stroke + white core.
- On failure: path turns red, extends half-cell toward blocker.
- On victory: altar switches to `br_altar_charged.webp`, result overlay appears.

### Stars
- 3 stars: used ≤ 50% of max shields.
- 2 stars: used ≤ 80%.
- 1 star: used all shields.

### Hint
- Costs 1 hint token (player starts with 3).
- Brute-forces one empty cell + one reflector orientation that leads to victory.
- Won't fire if shield limit is already full.

---

## Assets available (`assets/gameplay/`)

| File | Used for |
|------|----------|
| `arena_zeus.png` | Full-screen background on all screens |
| `zeus_hero.webp` | Hero image on home/loading screen |
| `bolt_frame1–3.webp` | **NOT YET USED** — bolt animation frames, decorative |
| `boulder_a–d.webp` | Obstacle cells (4 variants, assigned by `boulderVariant`) |
| `br_grid_tile_marble.webp` | Empty cell background |
| `br_grid_tile_forbidden.webp` | Forbidden cell |
| `br_storm_cloud_start.webp` | Start cell |
| `br_altar_empty.webp` | Altar before bolt reaches it |
| `br_altar_charged.webp` | Altar after victory |
| `br_reflector_shield_slash.webp` | Player shield `/` |
| `br_reflector_shield_backslash.webp` | Player shield `\` |
| `br_lightning_horizontal.webp` | **NOT YET USED** |
| `br_lightning_vertical.webp` | **NOT YET USED** |
| `br_lightning_corner.webp` | **NOT YET USED** |
| `br_seal_victory.webp` | Victory overlay |
| `br_seal_failed.webp` | **NOT YET USED** — show on repeated failures |

---

## Current problems to fix

### 1. Grid border — use bolt assets as frame
The grid currently has no border. Use `br_lightning_horizontal.webp` and `br_lightning_vertical.webp` to draw a decorative frame around the grid:
- Top and bottom edges: `br_lightning_horizontal.webp` tiled or stretched.
- Left and right edges: `br_lightning_vertical.webp`.
- Corners: `br_lightning_corner.webp` rotated 0°/90°/180°/270°.

Implementation hint: wrap the grid Stack in a `DecoratedBox` or draw the frame as a `CustomPainter` layer just outside the grid bounds.

### 2. `br_seal_failed.webp` never shown
Show the failed seal overlay (same as victory overlay structure) after 3 consecutive failed strikes on the same level. Currently only the red bolt path and a small text label indicate failure.

### 3. `bolt_frame1–3.webp` never used
Use as decorative elements:
- Sprinkle small bolt icons in the corners of the level select screen tiles.
- Or use as animated corner accents on the game header.

### 4. Levels too easy — need redesign

All current levels can be solved with 1–2 shields placed near the start in an obvious straight path. Good levels should:
- Force the player to think about **where** to place shields, not just **how many**.
- Have multiple wrong-looking placements that fail (hit forbidden/boulder).
- Require the bolt to travel a non-trivial path with 2–4 turns.
- Use the full grid area — altar should not be reachable in a straight line from start.

#### Design rules for harder levels
- **Never** place altar directly in the same row or column as start with a clear path.
- **Always** surround the most obvious routes with boulders or forbidden tiles.
- Use forbidden tiles to block the "easy" diagonal shortcuts.
- For 6×6 and 7×7: require at least 3 turns to reach the altar.
- `maxReflectors` should equal the **minimum** shields needed + 0 (no slack), so 3-star requires exact play.

#### Example of a well-designed level (6×6)
```
S.B...
......
BBB...
......
...BBB
.....A
```
Start fires right. Obvious top path blocked by boulder at (0,2). Must go around via 3 reflectors. Altar at bottom-right unreachable without precise routing.

---

## File map

```
lib/
├── main.dart                  — boot, global ProgressState
├── app.dart                   — MaterialApp
├── theme/
│   ├── palette.dart           — ZPalette colors
│   └── asset_paths.dart       — ZAssets constants
├── core/
│   ├── save_store.dart        — SharedPreferences (prefix zr_)
│   └── progress_state.dart    — ChangeNotifier
├── game/
│   ├── bolt_model.dart        — CellType, Reflector, simulateBolt()
│   └── level_data.dart        — kLevels list (10 levels)
└── screens/
    ├── loading_screen.dart
    ├── home_screen.dart
    ├── level_select_screen.dart
    └── game_screen.dart       — _BoltPainter, _GridCell, _ShieldCounter
```

---

## How to add levels

Edit `lib/game/level_data.dart`. Add a `const LevelDef(...)` to `kLevels`.

Grid string rules:
- `.` = empty marble
- `B` = boulder variant 0, `1` = variant 1, `2` = variant 2, `3` = variant 3
- `X` = forbidden (dark tile, bolt must not pass)
- `S` = start (storm cloud), exactly one per level
- `A` = altar (target), exactly one per level
- Each string must be exactly `cols` characters long
- List must have exactly `rows` strings

After adding levels, run:
```bash
flutter test test/solvability_test.dart
```
The test brute-forces all levels and fails if any are unsolvable within `maxReflectors`. Fix levels until all pass.

---

## How to run

```bash
cd "/Users/artsiom/greensun/Zeus Rising/game"
flutter pub get
flutter build ios --simulator --no-codesign
```
