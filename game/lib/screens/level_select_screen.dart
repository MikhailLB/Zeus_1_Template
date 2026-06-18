import 'package:flutter/material.dart';

import '../game/level_data.dart';
import '../main.dart';
import '../theme/asset_paths.dart';
import '../theme/palette.dart';
import 'game_screen.dart';

class LevelSelectScreen extends StatelessWidget {
  const LevelSelectScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ZPalette.deepNavy,
      body: Stack(
        fit: StackFit.expand,
        children: [
          Positioned.fill(
            child: Image.asset(
              ZAssets.arenaZeus,
              fit: BoxFit.cover,
              color: Colors.black.withAlpha(140),
              colorBlendMode: BlendMode.darken,
            ),
          ),
          SafeArea(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
                  child: Row(
                    children: [
                      IconButton(
                        onPressed: () => Navigator.of(context).pop(),
                        icon: const Icon(Icons.arrow_back_ios_new_rounded,
                            color: ZPalette.goldLight),
                      ),
                      const SizedBox(width: 8),
                      const Text(
                        'SELECT LEVEL',
                        style: TextStyle(
                          color: ZPalette.goldLight,
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 2,
                        ),
                      ),
                      const Spacer(),
                      ListenableBuilder(
                        listenable: progress,
                        builder: (_, __) {
                          final stars = List.generate(
                            kLevels.length,
                            (i) => progress.starsFor(i),
                          ).fold(0, (a, b) => a + b);
                          return Row(
                            children: [
                              const Icon(Icons.star_rounded,
                                  color: ZPalette.goldLight, size: 18),
                              const SizedBox(width: 4),
                              Text(
                                '$stars',
                                style: const TextStyle(
                                  color: ZPalette.goldLight,
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          );
                        },
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                Expanded(
                  child: ListenableBuilder(
                    listenable: progress,
                    builder: (context, _) {
                      return SingleChildScrollView(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                        child: _GroupSection(
                          title: 'TRIALS OF OLYMPUS',
                          levelIndices: List.generate(
                              kLevels.length, (i) => i),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _GroupSection extends StatelessWidget {
  const _GroupSection({required this.title, required this.levelIndices});
  final String title;
  final List<int> levelIndices;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 20, 4, 12),
          child: Text(
            title,
            style: const TextStyle(
              color: ZPalette.bolt,
              fontSize: 13,
              fontWeight: FontWeight.w700,
              letterSpacing: 2,
            ),
          ),
        ),
        GridView.count(
          crossAxisCount: 5,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          children: levelIndices.map((idx) => _LevelTile(idx: idx)).toList(),
        ),
      ],
    );
  }
}

class _LevelTile extends StatelessWidget {
  const _LevelTile({required this.idx});
  final int idx;

  @override
  Widget build(BuildContext context) {
    final isUnlocked = progress.isUnlocked(idx);
    final stars = progress.starsFor(idx);
    final level = kLevels[idx];

    return GestureDetector(
      onTap: isUnlocked
          ? () => Navigator.of(context).push(
                MaterialPageRoute(
                    builder: (_) => GameScreen(levelIndex: idx)),
              )
          : null,
      child: Container(
        decoration: BoxDecoration(
          color: isUnlocked
              ? (stars > 0 ? ZPalette.panelNavy : ZPalette.cardNavy)
              : ZPalette.deepNavy,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: stars > 0
                ? ZPalette.gold.withAlpha(180)
                : isUnlocked
                    ? ZPalette.panelNavy
                    : ZPalette.textMuted.withAlpha(80),
            width: 1.5,
          ),
          boxShadow: stars > 0
              ? [
                  BoxShadow(
                    color: ZPalette.gold.withAlpha(40),
                    blurRadius: 8,
                  )
                ]
              : null,
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (!isUnlocked)
              const Icon(Icons.lock_rounded,
                  color: ZPalette.textMuted, size: 18)
            else ...[
              Text(
                '${idx + 1}',
                style: TextStyle(
                  color: stars > 0 ? ZPalette.goldLight : ZPalette.textPrimary,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 4),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(
                  3,
                  (i) => Icon(
                    Icons.star_rounded,
                    size: 10,
                    color: i < stars ? ZPalette.gold : ZPalette.textMuted,
                  ),
                ),
              ),
            ],
            if (isUnlocked)
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Text(
                  level.name,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: ZPalette.textMuted,
                    fontSize: 7,
                    letterSpacing: 0.3,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
