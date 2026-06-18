import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/asset_paths.dart';
import '../theme/palette.dart';
import 'home_screen.dart';

class LoadingScreen extends StatefulWidget {
  const LoadingScreen({super.key});

  @override
  State<LoadingScreen> createState() => _LoadingScreenState();
}

class _LoadingScreenState extends State<LoadingScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _bar;
  bool _navigated = false;

  @override
  void initState() {
    super.initState();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    _bar = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3200),
    )
      ..addListener(() {
        if (mounted) setState(() {});
      })
      ..addStatusListener((s) {
        if (s == AnimationStatus.completed) _goNext();
      });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _warmAssets();
    if (!_bar.isAnimating && _bar.value == 0.0) {
      _bar.forward();
    }
  }

  Future<void> _warmAssets() async {
    for (final path in ZAssets.allGameplay) {
      if (!mounted) return;
      try {
        await precacheImage(AssetImage(path), context);
      } catch (_) {}
    }
  }

  void _goNext() {
    if (_navigated || !mounted) return;
    _navigated = true;
    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        pageBuilder: (_, a, __) => const HomeScreen(),
        transitionDuration: const Duration(milliseconds: 500),
        transitionsBuilder: (_, a, __, child) =>
            FadeTransition(opacity: a, child: child),
      ),
    );
  }

  @override
  void dispose() {
    _bar.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final isPortrait = size.height >= size.width;
    final barW = (isPortrait ? size.width * 0.65 : size.width * 0.35)
        .clamp(200.0, 400.0);

    return Scaffold(
      backgroundColor: ZPalette.deepNavy,
      body: Stack(
        fit: StackFit.expand,
        children: [
          // Background arena
          Positioned.fill(
            child: Image.asset(
              ZAssets.arenaZeus,
              fit: BoxFit.cover,
              color: Colors.black.withAlpha(120),
              colorBlendMode: BlendMode.darken,
            ),
          ),
          // Logo
          Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Spacer(flex: 3),
                Image.asset(
                  ZAssets.gameName,
                  width: barW * 1.1,
                  fit: BoxFit.contain,
                ),
                const SizedBox(height: 16),
                Image.asset(
                  ZAssets.zeusHero,
                  width: isPortrait ? size.width * 0.4 : size.width * 0.2,
                  fit: BoxFit.contain,
                ),
                const Spacer(flex: 2),
                // Progress bar
                SizedBox(
                  width: barW,
                  height: 8,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: Stack(
                      children: [
                        Container(color: ZPalette.panelNavy),
                        FractionallySizedBox(
                          widthFactor: _bar.value,
                          child: Container(
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [ZPalette.bolt, ZPalette.goldLight],
                              ),
                              borderRadius: BorderRadius.circular(4),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  'Loading…',
                  style: TextStyle(
                    color: ZPalette.textSecondary,
                    fontSize: 13,
                    letterSpacing: 1.2,
                    fontWeight: FontWeight.w300,
                  ),
                ),
                const Spacer(),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
