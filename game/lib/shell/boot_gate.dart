import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../contracts/launch_route.dart';
import '../env/app_facade.dart';
import '../relay/link_probe.dart';
import '../relay/signal_hub.dart';
import '../relay/source_resolver.dart';
import '../relay/vault.dart';
import '../relay/verdict_gateway.dart';
import '../theme/asset_paths.dart';
import '../theme/palette.dart';
import 'offline_notice.dart';
import 'portal_view.dart';
import 'push_prompt_view.dart';

// ----------------------------------------------------------------------------
// BOOT GATE — single async entry that decides portal vs native.
//
// The splash (with an animated bar) stays on screen for the whole resolution
// so EVERY cold start re-runs the flow — the destination is never silently
// reused without a fresh gateway check. A cached/saved URL is only a fallback
// for a returning portal user when the gateway momentarily fails.
//
//   offline at boot     → OfflineNotice (retry rebuilds the gate)
//   route == native     → white game
//   otherwise           → attribution → gateway → portal | (cached) | native
// ----------------------------------------------------------------------------

enum _Phase { booting, push }

class BootGate extends StatefulWidget {
  const BootGate({
    super.key,
    required this.vault,
    required this.linkProbe,
    required this.resolver,
    required this.gateway,
    required this.signalHub,
    required this.nativeBuilder,
  });

  final Vault vault;
  final LinkProbe linkProbe;
  final SourceResolver resolver;
  final VerdictGateway gateway;
  final SignalHub signalHub;
  final WidgetBuilder nativeBuilder;

  @override
  State<BootGate> createState() => _BootGateState();
}

class _BootGateState extends State<BootGate>
    with SingleTickerProviderStateMixin {
  _Phase _phase = _Phase.booting;
  Completer<void>? _pushGate;
  bool _started = false;

  // Monotonic, single-pass loading bar. It eases up to 90% while the flow
  // resolves, then snaps to 100% right before entering the app.
  late final AnimationController _barCtrl;

  @override
  void initState() {
    super.initState();
    _barCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 6500),
    );
    _barCtrl.animateTo(0.9, curve: Curves.easeOut);
    WidgetsBinding.instance.addPostFrameCallback((_) => _resolve());
  }

  @override
  void dispose() {
    _barCtrl.dispose();
    super.dispose();
  }

  Future<void> _fillBar() async {
    await _barCtrl.animateTo(
      1.0,
      duration: const Duration(milliseconds: 350),
      curve: Curves.easeIn,
    );
    await Future<void>.delayed(const Duration(milliseconds: 120));
  }

  BootGate _fresh() => BootGate(
        vault: widget.vault,
        linkProbe: widget.linkProbe,
        resolver: widget.resolver,
        gateway: widget.gateway,
        signalHub: widget.signalHub,
        nativeBuilder: widget.nativeBuilder,
      );

  Future<void> _resolve() async {
    if (_started) return;
    _started = true;

    final online = await widget.linkProbe.online();
    if (!online) {
      _goOffline();
      return;
    }

    final inboundCold = await widget.vault.takeInboundUrl();
    final route = widget.vault.route;

    if (route == LaunchRoute.native) {
      await _goNative();
      return;
    }

    await widget.resolver.boot();
    final firstRun = route == LaunchRoute.undecided;
    await widget.resolver.awaitInstall(
      firstRun
          ? AppFacade.firstAttributionWait
          : AppFacade.returningAttributionWait,
    );
    await widget.resolver.awaitDeepLink();

    final payload = await widget.resolver.assemblePayload(
      locale:
          WidgetsBinding.instance.platformDispatcher.locale.toLanguageTag(),
      pushToken: widget.signalHub.token,
    );
    final verdict = await widget.gateway.consult(payload);

    String? destination;
    if (inboundCold != null && inboundCold.isNotEmpty) {
      destination = inboundCold; // cold-start push URL takes priority
    } else if (verdict.hasDestination) {
      destination = verdict.destination;
    } else if (route == LaunchRoute.portal) {
      // Returning portal user + transient gateway failure → keep them online.
      destination = await widget.gateway.cachedDestination();
    }

    if (destination != null && destination.isNotEmpty) {
      await widget.vault.setRoute(LaunchRoute.portal);
      await _maybePromptPush();
      await _goPortal(destination);
    } else {
      await widget.vault.setRoute(LaunchRoute.native);
      await _goNative();
    }
  }

  Future<void> _maybePromptPush() async {
    if (!widget.vault.shouldPromptPush) return;
    final gate = Completer<void>();
    _pushGate = gate;
    if (mounted) setState(() => _phase = _Phase.push);
    await gate.future;
  }

  Future<void> _onPushAccept() async {
    await widget.signalHub.askPermission();
    if (!(_pushGate?.isCompleted ?? true)) _pushGate?.complete();
  }

  Future<void> _onPushSkip() async {
    final until = DateTime.now().millisecondsSinceEpoch ~/ 1000 +
        AppFacade.pushSnoozeSeconds;
    await widget.vault.snoozePush(until);
    if (!(_pushGate?.isCompleted ?? true)) _pushGate?.complete();
  }

  void _goOffline() {
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => OfflineNotice(
          linkProbe: widget.linkProbe,
          retryBuilder: (_) => _fresh(),
        ),
      ),
    );
  }

  Future<void> _goNative() async {
    await _fillBar();
    await SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
    ]);
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: widget.nativeBuilder),
    );
  }

  Future<void> _goPortal(String url) async {
    await _fillBar();
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => PortalView(
          url: url,
          signalHub: widget.signalHub,
          linkProbe: widget.linkProbe,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return switch (_phase) {
      _Phase.push => PushPromptView(
          onAccept: _onPushAccept,
          onSkip: _onPushSkip,
        ),
      _Phase.booting => _BootSplash(progress: _barCtrl),
    };
  }
}

class _BootSplash extends StatelessWidget {
  const _BootSplash({required this.progress});

  final Animation<double> progress;

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final portrait = size.height >= size.width;
    final backdrop =
        portrait ? ZAssets.shellBootPortrait : ZAssets.shellBootLandscape;
    final barW = portrait
        ? (size.width * 0.65).clamp(200.0, 400.0)
        : (size.width * 0.35).clamp(200.0, 500.0);

    return Scaffold(
      backgroundColor: ZPalette.deepNavy,
      body: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(backdrop, fit: BoxFit.cover),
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
                    child: AnimatedBuilder(
                      animation: progress,
                      builder: (context, _) {
                        return Stack(
                          children: [
                            Container(color: ZPalette.panelNavy.withAlpha(180)),
                            FractionallySizedBox(
                              widthFactor: progress.value.clamp(0.0, 1.0),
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
                        );
                      },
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
