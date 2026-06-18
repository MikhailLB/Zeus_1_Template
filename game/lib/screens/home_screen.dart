import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../game/level_data.dart';
import '../main.dart';
import '../theme/asset_paths.dart';
import '../theme/palette.dart';
import 'level_select_screen.dart';
import 'web_view_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    SystemChrome.setPreferredOrientations(const [DeviceOrientation.portraitUp]);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);

    final size = MediaQuery.sizeOf(context);

    return Scaffold(
      backgroundColor: ZPalette.deepNavy,
      body: Stack(
        fit: StackFit.expand,
        children: [
          Positioned.fill(
            child: Image.asset(
              ZAssets.arenaZeus,
              fit: BoxFit.cover,
              color: Colors.black.withAlpha(80),
              colorBlendMode: BlendMode.darken,
            ),
          ),
          // Gradient overlay bottom
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.transparent,
                    ZPalette.deepNavy.withAlpha(220),
                    ZPalette.deepNavy,
                  ],
                  stops: const [0.3, 0.7, 1.0],
                ),
              ),
            ),
          ),
          SafeArea(
            child: Column(
              children: [
                const Spacer(flex: 2),
                // Game name
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 32),
                  child: Image.asset(
                    ZAssets.gameName,
                    width: size.width * 0.75,
                    fit: BoxFit.contain,
                  ),
                ),
                const SizedBox(height: 8),
                // Zeus hero
                Image.asset(
                  ZAssets.zeusHero,
                  width: size.width * 0.55,
                  fit: BoxFit.contain,
                ),
                const Spacer(),
                // Stars count
                ListenableBuilder(
                  listenable: progress,
                  builder: (context, _) {
                    final total = List.generate(
                      kLevels.length,
                      (i) => progress.starsFor(i),
                    ).fold(0, (a, b) => a + b);
                    return Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.star_rounded,
                            color: ZPalette.goldLight, size: 22),
                        const SizedBox(width: 6),
                        Text(
                          '$total / ${kLevels.length * 3}',
                          style: const TextStyle(
                            color: ZPalette.goldLight,
                            fontSize: 18,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ],
                    );
                  },
                ),
                const SizedBox(height: 28),
                _GoldButton(
                  label: 'PLAY',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                        builder: (_) => const LevelSelectScreen()),
                  ),
                  width: size.width * 0.65,
                ),
                const SizedBox(height: 16),
                _GoldButton(
                  label: 'HOW TO PLAY',
                  onTap: () => _showHowToPlay(context),
                  width: size.width * 0.65,
                  secondary: true,
                ),
                const SizedBox(height: 20),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _LinkButton(
                      label: 'Privacy Policy',
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const WebViewScreen(
                            url: 'https://zeusriising.com/privacy-policy.html',
                            title: 'Privacy Policy',
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 24),
                    _LinkButton(
                      label: 'Support',
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const WebViewScreen(
                            url: 'https://zeusriising.com/support.html',
                            title: 'Support',
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _showHowToPlay(BuildContext context) {
    showDialog(
      context: context,
      builder: (_) => Dialog(
        backgroundColor: ZPalette.cardNavy,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'HOW TO PLAY',
                style: TextStyle(
                  color: ZPalette.goldLight,
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1.5,
                ),
              ),
              const SizedBox(height: 20),
              ..._kHowToItems.map(
                (item) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(item.$1,
                          style: const TextStyle(fontSize: 22)),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          item.$2,
                          style: const TextStyle(
                            color: ZPalette.textPrimary,
                            fontSize: 14,
                            height: 1.4,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('GOT IT',
                    style: TextStyle(
                        color: ZPalette.bolt,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1.2)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

const _kHowToItems = [
  ('⚡', 'A lightning bolt fires from the storm cloud in a straight line.'),
  ('🛡️',
      'Tap an empty cell to place a mirror shield. Tap again to rotate it (/ or \\).'),
  (
    '🎯',
    "Tap STRIKE to fire the bolt. Guide it to the altar to win!"
  ),
  ('🪨', 'Boulders and dark (forbidden) tiles block or invalidate the shot.'),
  ('💡', 'Use hints to reveal one correct shield position.'),
];

class _LinkButton extends StatelessWidget {
  const _LinkButton({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Text(
        label,
        style: const TextStyle(
          color: ZPalette.textSecondary,
          fontSize: 12,
          decoration: TextDecoration.underline,
          decorationColor: ZPalette.textSecondary,
          letterSpacing: 0.4,
        ),
      ),
    );
  }
}

class _GoldButton extends StatelessWidget {
  const _GoldButton({
    required this.label,
    required this.onTap,
    required this.width,
    this.secondary = false,
  });

  final String label;
  final VoidCallback onTap;
  final double width;
  final bool secondary;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: width,
        height: 52,
        decoration: BoxDecoration(
          gradient: secondary
              ? null
              : const LinearGradient(
                  colors: [ZPalette.goldDark, ZPalette.gold, ZPalette.goldLight],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
          color: secondary ? Colors.transparent : null,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: secondary ? ZPalette.goldDark : ZPalette.goldLight,
            width: 1.5,
          ),
          boxShadow: secondary
              ? null
              : [
                  BoxShadow(
                    color: ZPalette.gold.withAlpha(80),
                    blurRadius: 16,
                    offset: const Offset(0, 4),
                  ),
                ],
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          style: TextStyle(
            color: secondary ? ZPalette.goldLight : ZPalette.deepNavy,
            fontSize: 15,
            fontWeight: FontWeight.w800,
            letterSpacing: 2.0,
          ),
        ),
      ),
    );
  }
}
