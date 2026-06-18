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
    final paths = [
      ZAssets.loadingScreenPortrait,
      ZAssets.loadingScreenLandscape,
      ...ZAssets.allGameplay,
    ];
    for (final path in paths) {
      if (!mounted) return;
      try {
        await precacheImage(AssetImage(path), context);
      } catch (_) {}
    }
  }

  Future<void> _lockPortraitAndGo() async {
    await SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
    ]);
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        pageBuilder: (_, a, __) => const HomeScreen(),
        transitionDuration: const Duration(milliseconds: 500),
        transitionsBuilder: (_, a, __, child) =>
            FadeTransition(opacity: a, child: child),
      ),
    );
  }

  void _goNext() {
    if (_navigated || !mounted) return;
    _navigated = true;
    _lockPortraitAndGo();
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
    final bgAsset = isPortrait
        ? ZAssets.loadingScreenPortrait
        : ZAssets.loadingScreenLandscape;
    final barW = isPortrait
        ? (size.width * 0.65).clamp(200.0, 400.0)
        : (size.width * 0.35).clamp(200.0, 500.0);

    return Scaffold(
      backgroundColor: ZPalette.deepNavy,
      body: Stack(
        fit: StackFit.expand,
        children: [
          Positioned.fill(
            child: Image.asset(
              bgAsset,
              fit: BoxFit.cover,
              alignment: Alignment.center,
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: size.height * 0.08,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(
                  width: barW,
                  height: 8,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: Stack(
                      children: [
                        Container(color: ZPalette.panelNavy.withAlpha(180)),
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
                    color: Colors.white,
                    fontSize: 15,
                    letterSpacing: 1.2,
                    fontWeight: FontWeight.bold,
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
