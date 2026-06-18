import 'package:flutter/material.dart';

import 'screens/loading_screen.dart';
import 'theme/palette.dart';

class ZeusRisingApp extends StatelessWidget {
  const ZeusRisingApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Zeus Rising',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: ZPalette.deepNavy,
        colorScheme: ColorScheme.fromSeed(
          seedColor: ZPalette.bolt,
          brightness: Brightness.dark,
          surface: ZPalette.cardNavy,
        ),
        fontFamily: 'sans-serif',
      ),
      home: const LoadingScreen(),
    );
  }
}
