import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../models/world_theme_data.dart';

/// `dünyalar/` klasöründeki prenses görsellerini zemin gölgesi, büyülü ışık halesi
/// (radial glow) ve zarif nefes alma / hafifçe salınma animasyonuyla canlı sunar.
class LivingPrincessWidget extends StatefulWidget {
  const LivingPrincessWidget({
    super.key,
    required this.world,
    this.width = 165,
    this.height = 225,
    this.showNameBadge = true,
  });

  final WorldThemeData world;
  final double width;
  final double height;
  final bool showNameBadge;

  @override
  State<LivingPrincessWidget> createState() => _LivingPrincessWidgetState();
}

class _LivingPrincessWidgetState extends State<LivingPrincessWidget>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3400),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final w = widget.world;
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final angle = _controller.value * 2.0 * math.pi;
        final breath = math.sin(angle); // -1..1
        final floatY = breath * 4.5;
        final scale = 1.0 + (breath * 0.018);
        final glowPulse = 0.72 + 0.28 * math.cos(angle);

        return SizedBox(
          width: widget.width + 44,
          height: widget.height + (widget.showNameBadge ? 52 : 30),
          child: Stack(
            alignment: Alignment.center,
            children: [
              // Yumuşak zemin gölgesi
              Positioned(
                bottom: widget.showNameBadge ? 28 : 6,
                child: Container(
                  width: widget.width * (0.72 - breath * 0.04),
                  height: 18,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(100),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.55),
                        blurRadius: 18,
                        spreadRadius: 4,
                      ),
                    ],
                  ),
                ),
              ),

              // Arkada büyülü ışık halesi (radial glow)
              Transform.translate(
                offset: Offset(0, floatY - 6),
                child: Container(
                  width: widget.width + 38,
                  height: widget.height + 26,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.vertical(
                      top: Radius.circular(widget.width * 0.55),
                      bottom: const Radius.circular(32),
                    ),
                    gradient: RadialGradient(
                      colors: [
                        w.accentColor.withValues(alpha: 0.45 * glowPulse),
                        w.primaryColor.withValues(alpha: 0.30 * glowPulse),
                        Colors.transparent,
                      ],
                      stops: const [0.15, 0.62, 1.0],
                    ),
                  ),
                ),
              ),

              // Nefes alan, hafifçe salınan canlı prenses portresi
              Transform.translate(
                offset: Offset(0, floatY - 8),
                child: Transform.scale(
                  scale: scale,
                  child: Container(
                    width: widget.width,
                    height: widget.height,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.vertical(
                        top: Radius.circular(widget.width * 0.5),
                        bottom: const Radius.circular(24),
                      ),
                      border: Border.all(
                        color: w.accentColor.withValues(alpha: 0.88),
                        width: 2.6,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: w.diamondGlowColor.withValues(
                            alpha: 0.50 * glowPulse,
                          ),
                          blurRadius: 24,
                          spreadRadius: 2,
                        ),
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.45),
                          blurRadius: 14,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.vertical(
                        top: Radius.circular(widget.width * 0.5 - 2),
                        bottom: const Radius.circular(21),
                      ),
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          Image.asset(
                            w.princessAsset,
                            fit: BoxFit.cover,
                            alignment: Alignment.topCenter,
                            filterQuality: FilterQuality.medium,
                          ),
                          // Üstten yumuşak büyülü ışık yansıması
                          DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: [
                                  Colors.white.withValues(
                                    alpha: 0.16 * glowPulse,
                                  ),
                                  Colors.transparent,
                                  w.primaryColor.withValues(alpha: 0.18),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),

              // Etrafında dönen minik büyülü parıltı yıldızları
              ...List.generate(4, (idx) {
                final a = angle + idx * (math.pi / 2);
                final ox = math.cos(a) * (widget.width * 0.56);
                final oy = math.sin(a) * (widget.height * 0.44) - 8;
                final starOpacity = 0.45 + 0.55 * math.sin(angle * 2 + idx).abs();
                return Transform.translate(
                  offset: Offset(ox, oy),
                  child: Icon(
                    Icons.auto_awesome,
                    size: 14 + (idx % 2) * 4,
                    color: w.accentColor.withValues(alpha: starOpacity),
                  ),
                );
              }),

              // Prenses isim etiketi
              if (widget.showNameBadge)
                Positioned(
                  bottom: 0,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          w.vignetteColor.withValues(alpha: 0.92),
                          w.primaryColor.withValues(alpha: 0.85),
                        ],
                      ),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: w.accentColor.withValues(alpha: 0.9),
                        width: 1.4,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: w.primaryColor.withValues(alpha: 0.45),
                          blurRadius: 10,
                        ),
                      ],
                    ),
                    child: Text(
                      w.princessName,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                        fontSize: 13.5,
                        letterSpacing: 0.4,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}
