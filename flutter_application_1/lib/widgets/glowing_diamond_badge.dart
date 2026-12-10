import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../models/world_theme_data.dart';

/// `dünyalar/` klasöründeki elmas görselini parıltılı kristal madalyon içinde,
/// isteğe bağlı süzülme ve parıltı animasyonuyla gösterir.
class GlowingDiamondBadge extends StatefulWidget {
  const GlowingDiamondBadge({
    super.key,
    required this.world,
    this.size = 34,
    this.animate = true,
    this.dimmed = false,
  });

  final WorldThemeData world;
  final double size;
  final bool animate;
  final bool dimmed;

  @override
  State<GlowingDiamondBadge> createState() => _GlowingDiamondBadgeState();
}

class _GlowingDiamondBadgeState extends State<GlowingDiamondBadge>
    with SingleTickerProviderStateMixin {
  AnimationController? _controller;

  @override
  void initState() {
    super.initState();
    if (widget.animate) {
      _controller = AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 2200),
      )..repeat();
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final w = widget.world;

    Widget buildOrb(double phase) {
      final dy = widget.animate ? math.sin(phase * 2 * math.pi) * 2.2 : 0.0;
      final glow = widget.animate
          ? 0.55 + 0.45 * math.sin(phase * 2 * math.pi).abs()
          : 0.75;

      return Transform.translate(
        offset: Offset(0, dy),
        child: Opacity(
          opacity: widget.dimmed ? 0.35 : 1.0,
          child: Container(
            width: widget.size,
            height: widget.size,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: widget.dimmed
                    ? Colors.white30
                    : w.diamondGlowColor.withValues(alpha: 0.95),
                width: 1.8,
              ),
              boxShadow: widget.dimmed
                  ? null
                  : [
                      BoxShadow(
                        color: w.diamondGlowColor.withValues(alpha: 0.65 * glow),
                        blurRadius: widget.size * 0.42,
                        spreadRadius: 1,
                      ),
                    ],
            ),
            child: ClipOval(
              child: Image.asset(
                w.diamondAsset,
                fit: BoxFit.cover,
                filterQuality: FilterQuality.medium,
              ),
            ),
          ),
        ),
      );
    }

    if (_controller == null) return buildOrb(0);
    return AnimatedBuilder(
      animation: _controller!,
      builder: (_, _) => buildOrb(_controller!.value),
    );
  }
}
