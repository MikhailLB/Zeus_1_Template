import 'package:flutter/material.dart';
import '../relay/link_probe.dart';
import '../theme/asset_paths.dart';
import '../theme/palette.dart';
import 'bolt_button.dart';

// ----------------------------------------------------------------------------
// OFFLINE NOTICE — shown when there is no usable internet.
//
// On retry it re-probes the link. Only when the link is actually back does it
// replace itself with [retryBuilder] (which rebuilds either the boot gate or
// the portal at its last URL). Re-checking before navigating is what stops the
// "endless spinner on a dead page" loop.
// ----------------------------------------------------------------------------

class OfflineNotice extends StatefulWidget {
  const OfflineNotice({
    super.key,
    required this.linkProbe,
    required this.retryBuilder,
  });

  final LinkProbe linkProbe;
  final WidgetBuilder retryBuilder;

  @override
  State<OfflineNotice> createState() => _OfflineNoticeState();
}

class _OfflineNoticeState extends State<OfflineNotice> {
  bool _checking = false;

  Future<void> _retry() async {
    if (_checking) return;
    setState(() => _checking = true);

    final online = await widget.linkProbe.online();
    if (!mounted) return;

    if (online) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: widget.retryBuilder),
      );
      return;
    }

    // Still down — drop the spinner so the user can try again.
    setState(() => _checking = false);
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final portrait = size.height >= size.width;
    final backdrop = portrait
        ? ZAssets.shellOfflinePortrait
        : ZAssets.shellOfflineLandscape;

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
                padding: EdgeInsets.only(bottom: size.height * 0.07),
                child: _checking
                    ? const SizedBox(
                        height: 52,
                        width: 52,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.4,
                          valueColor:
                              AlwaysStoppedAnimation<Color>(ZPalette.bolt),
                        ),
                      )
                    : BoltAction(label: 'Reconnect', onTap: _retry),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
