import 'package:flutter/material.dart';
import '../theme/asset_paths.dart';
import '../theme/palette.dart';
import 'bolt_button.dart';

// ----------------------------------------------------------------------------
// PUSH PROMPT VIEW — soft pre-permission screen before the OS dialog.
//
// Primary "Accept" triggers the real system request; "Skip" snoozes. Buttons
// are centered (nudged 5px left to sit under the artwork's bell) and the skip
// action uses a dark pill so it stays legible over the bright sky backdrop.
// ----------------------------------------------------------------------------

class PushPromptView extends StatelessWidget {
  const PushPromptView({
    super.key,
    required this.onAccept,
    required this.onSkip,
  });

  final VoidCallback onAccept;
  final VoidCallback onSkip;

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final portrait = size.height >= size.width;
    final backdrop =
        portrait ? ZAssets.shellPushPortrait : ZAssets.shellPushLandscape;

    return Scaffold(
      backgroundColor: ZPalette.deepNavy,
      body: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(backdrop, fit: BoxFit.cover),
          SafeArea(
            child: Align(
              alignment: Alignment.bottomCenter,
              child: Padding(
                padding: EdgeInsets.only(bottom: size.height * 0.06),
                child: Transform.translate(
                  offset: const Offset(-5, 0),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      BoltAction(label: 'Accept', onTap: onAccept),
                      const SizedBox(height: 14),
                      BoltAction(
                        label: 'Skip',
                        onTap: onSkip,
                        primary: false,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
