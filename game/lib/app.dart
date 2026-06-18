import 'package:flutter/material.dart';

import 'relay/link_probe.dart';
import 'relay/signal_hub.dart';
import 'relay/source_resolver.dart';
import 'relay/vault.dart';
import 'relay/verdict_gateway.dart';
import 'screens/loading_screen.dart';
import 'shell/boot_gate.dart';
import 'theme/palette.dart';

ThemeData _zeusTheme() {
  return ThemeData(
    useMaterial3: true,
    scaffoldBackgroundColor: ZPalette.deepNavy,
    colorScheme: ColorScheme.fromSeed(
      seedColor: ZPalette.bolt,
      brightness: Brightness.dark,
      surface: ZPalette.cardNavy,
    ),
    fontFamily: 'sans-serif',
  );
}

/// Root for the integrated build: the gateway decides between the WebView
/// shell (gray) and the native game (white). The native game keeps its
/// untouched entry point [LoadingScreen].
class ZeusRoot extends StatelessWidget {
  const ZeusRoot({
    super.key,
    required this.vault,
    required this.linkProbe,
    required this.resolver,
    required this.gateway,
    required this.signalHub,
  });

  final Vault vault;
  final LinkProbe linkProbe;
  final SourceResolver resolver;
  final VerdictGateway gateway;
  final SignalHub signalHub;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Zeus Rising',
      debugShowCheckedModeBanner: false,
      theme: _zeusTheme(),
      home: BootGate(
        vault: vault,
        linkProbe: linkProbe,
        resolver: resolver,
        gateway: gateway,
        signalHub: signalHub,
        nativeBuilder: (_) => const LoadingScreen(),
      ),
    );
  }
}

/// Pure white build (no gray flow) — kept for reference / offline-only runs.
class ZeusRisingApp extends StatelessWidget {
  const ZeusRisingApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Zeus Rising',
      debugShowCheckedModeBanner: false,
      theme: _zeusTheme(),
      home: const LoadingScreen(),
    );
  }
}
