import 'package:flutter/material.dart';
import '../theme/palette.dart';

// ----------------------------------------------------------------------------
// BOLT ACTION — the gray-flow's call-to-action button.
//
// Electric Zeus styling: a rectangular slab with a bright bolt-coloured edge,
// a soft glow that tightens on press, and a leading lightning glyph for the
// primary variant. The secondary variant is a flat outline. Press feedback is
// a quick scale-down rather than an opacity/ink ripple.
// ----------------------------------------------------------------------------

class BoltAction extends StatefulWidget {
  const BoltAction({
    super.key,
    required this.label,
    required this.onTap,
    this.primary = true,
  });

  final String label;
  final VoidCallback onTap;
  final bool primary;

  @override
  State<BoltAction> createState() => _BoltActionState();
}

class _BoltActionState extends State<BoltAction> {
  bool _pressed = false;

  void _set(bool v) {
    if (mounted) setState(() => _pressed = v);
  }

  @override
  Widget build(BuildContext context) {
    // Secondary stays legible over bright artwork: dark translucent pill with
    // a bright bolt edge and white text, instead of a faint grey outline.
    final Color edge = widget.primary ? ZPalette.bolt : ZPalette.goldLight;
    final Color fill = widget.primary
        ? (_pressed ? ZPalette.boltDim : ZPalette.panelNavy)
        : ZPalette.deepNavy.withValues(alpha: _pressed ? 0.55 : 0.72);

    return GestureDetector(
      onTapDown: (_) => _set(true),
      onTapCancel: () => _set(false),
      onTapUp: (_) {
        _set(false);
        widget.onTap();
      },
      child: AnimatedScale(
        scale: _pressed ? 0.93 : 1.0,
        duration: const Duration(milliseconds: 110),
        curve: Curves.easeOut,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 110),
          padding: const EdgeInsets.symmetric(horizontal: 34, vertical: 15),
          decoration: BoxDecoration(
            color: fill,
            borderRadius: BorderRadius.circular(7),
            border: Border.all(color: edge, width: widget.primary ? 1.6 : 1.3),
            boxShadow: widget.primary
                ? [
                    BoxShadow(
                      color: ZPalette.boltGlow,
                      blurRadius: _pressed ? 6 : 18,
                      spreadRadius: _pressed ? 0 : 1,
                    ),
                  ]
                : null,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (widget.primary) ...[
                Icon(Icons.bolt, size: 19, color: edge),
                const SizedBox(width: 8),
              ],
              Text(
                widget.label.toUpperCase(),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.4,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
