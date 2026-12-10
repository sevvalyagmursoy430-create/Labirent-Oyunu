import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../models/world_theme_data.dart';

/// Bölüm seçim ekranında sıradan butonlar yerine kullanılan, her dünyanın
/// mimarisine uygun kemerli Şato Oda Kapısı bileşeni.
class CastleDoorTile extends StatefulWidget {
  const CastleDoorTile({
    super.key,
    required this.levelNumber,
    required this.world,
    required this.isUnlocked,
    required this.isCompleted,
    required this.stars,
    required this.isCurrentHighlight,
    this.isNewlyUnlocked = false,
    required this.onTap,
  });

  final int levelNumber;
  final WorldThemeData world;
  final bool isUnlocked;
  final bool isCompleted;
  final int stars;
  final bool isCurrentHighlight;
  final bool isNewlyUnlocked;
  final VoidCallback onTap;

  @override
  State<CastleDoorTile> createState() => _CastleDoorTileState();
}

class _CastleDoorTileState extends State<CastleDoorTile>
    with SingleTickerProviderStateMixin {
  AnimationController? _glowController;

  bool get _shouldAnimate =>
      widget.isUnlocked && (widget.isCurrentHighlight || widget.isNewlyUnlocked);

  @override
  void initState() {
    super.initState();
    _syncController();
  }

  @override
  void didUpdateWidget(covariant CastleDoorTile oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncController();
  }

  void _syncController() {
    if (_shouldAnimate) {
      _glowController ??= AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 1800),
      )..repeat();
    } else {
      _glowController?.dispose();
      _glowController = null;
    }
  }

  @override
  void dispose() {
    _glowController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    Widget buildDoor(double pulsePhase) {
      final pulse = _shouldAnimate
          ? 0.55 + 0.45 * math.sin(pulsePhase * 2 * math.pi)
          : 0.0;
      final w = widget.world;
      final isMilestone = widget.levelNumber % 10 == 0;

      return Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: widget.onTap,
          borderRadius: const BorderRadius.vertical(
            top: Radius.circular(56),
            bottom: Radius.circular(14),
          ),
          child: AnimatedScale(
            duration: const Duration(milliseconds: 220),
            scale: widget.isNewlyUnlocked ? 1.0 + 0.03 * pulse : 1.0,
            child: Container(
              decoration: BoxDecoration(
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(56),
                  bottom: Radius.circular(14),
                ),
                boxShadow: [
                  if (_shouldAnimate)
                    BoxShadow(
                      color: w.accentColor.withValues(alpha: 0.55 * pulse + 0.2),
                      blurRadius: 18 + pulse * 8,
                      spreadRadius: 1.5,
                    )
                  else if (widget.isCompleted)
                    BoxShadow(
                      color: w.diamondGlowColor.withValues(alpha: 0.30),
                      blurRadius: 10,
                    ),
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.50),
                    blurRadius: 10,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: CustomPaint(
                painter: _CastleDoorPainter(
                  world: w,
                  isUnlocked: widget.isUnlocked,
                  isCompleted: widget.isCompleted,
                  isMilestone: isMilestone,
                  glowPulse: pulse,
                ),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(8, 12, 8, 8),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      // Üst süsleme / masal tacı rozeti
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          if (isMilestone)
                            Icon(
                              Icons.auto_stories_rounded,
                              size: 16,
                              color: widget.isUnlocked
                                  ? w.accentColor
                                  : Colors.white30,
                            )
                          else
                            Icon(
                              widget.isCompleted
                                  ? Icons.auto_awesome
                                  : (widget.isUnlocked
                                      ? Icons.vpn_key_rounded
                                      : Icons.lock_rounded),
                              size: 15,
                              color: widget.isUnlocked
                                  ? w.accentColor
                                  : Colors.white38,
                            ),
                        ],
                      ),

                      // Orta alan: Kilit ikonu veya açık parlak kapı kolu / taç
                      Expanded(
                        child: Center(
                          child: widget.isUnlocked
                              ? Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 5,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.black.withValues(alpha: 0.38),
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: w.accentColor.withValues(alpha: 0.85),
                                      width: 1.2,
                                    ),
                                  ),
                                  child: Text(
                                    'Level ${widget.levelNumber}',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w800,
                                      fontSize: 13.5,
                                      letterSpacing: 0.3,
                                      shadows: [
                                        Shadow(
                                          color: w.primaryColor,
                                          blurRadius: 8,
                                        ),
                                      ],
                                    ),
                                  ),
                                )
                              : Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Container(
                                      width: 34,
                                      height: 34,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        color: Colors.black.withValues(alpha: 0.50),
                                        border: Border.all(
                                          color: Colors.white24,
                                          width: 1.2,
                                        ),
                                      ),
                                      child: const Icon(
                                        Icons.lock_rounded,
                                        color: Colors.white54,
                                        size: 19,
                                      ),
                                    ),
                                    const SizedBox(height: 5),
                                    Text(
                                      'Level ${widget.levelNumber}',
                                      style: const TextStyle(
                                        color: Colors.white54,
                                        fontWeight: FontWeight.w700,
                                        fontSize: 12.5,
                                      ),
                                    ),
                                  ],
                                ),
                        ),
                      ),

                      // Alt alan: Yıldızlar veya "Açık!" / "Kilitli" etiketi
                      if (widget.isCompleted)
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: List.generate(3, (i) {
                            final earned = i < widget.stars;
                            return Icon(
                              Icons.star_rounded,
                              size: 16,
                              color: earned
                                  ? const Color(0xFFFFD864)
                                  : Colors.white24,
                            );
                          }),
                        )
                      else if (widget.isUnlocked)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: w.accentColor.withValues(alpha: 0.25),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: w.accentColor.withValues(alpha: 0.7),
                              width: 0.9,
                            ),
                          ),
                          child: Text(
                            widget.isNewlyUnlocked ? 'YENİ AÇILDI' : 'OYNA',
                            style: TextStyle(
                              color: w.accentColor,
                              fontSize: 9.5,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.6,
                            ),
                          ),
                        )
                      else
                        const Text(
                          'KİLİTLİ',
                          style: TextStyle(
                            color: Colors.white30,
                            fontSize: 9.5,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.8,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }

    if (_glowController == null) {
      return buildDoor(0);
    }
    return AnimatedBuilder(
      animation: _glowController!,
      builder: (_, _) => buildDoor(_glowController!.value),
    );
  }
}

class _CastleDoorPainter extends CustomPainter {
  const _CastleDoorPainter({
    required this.world,
    required this.isUnlocked,
    required this.isCompleted,
    required this.isMilestone,
    required this.glowPulse,
  });

  final WorldThemeData world;
  final bool isUnlocked;
  final bool isCompleted;
  final bool isMilestone;
  final double glowPulse;

  @override
  void paint(Canvas canvas, Size size) {
    final outerPath = _archPath(Rect.fromLTWH(0, 0, size.width, size.height));
    final innerRect = Rect.fromLTWH(5, 5, size.width - 10, size.height - 9);
    final innerPath = _archPath(innerRect);

    // 1. Dış taş/altın kemer çerçevesi
    final framePaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: isUnlocked
            ? [
                world.doorAccentColor,
                world.wallMidColor,
                world.wallBottomColor,
              ]
            : const [
                Color(0xFF4A475C),
                Color(0xFF2D2A3A),
                Color(0xFF1A1824),
              ],
      ).createShader(Offset.zero & size);
    canvas.drawPath(outerPath, framePaint);

    // 2. Kapı kanadı yüzeyi (açık/tamamlanmışsa sıcak büyülü ışık, kilitliyse loş)
    final doorGradientColors = isUnlocked
        ? (isCompleted
            ? [
                world.doorAccentColor.withValues(alpha: 0.92),
                world.doorPrimaryColor,
                world.wallBottomColor,
              ]
            : [
                world.doorPrimaryColor,
                world.wallMidColor,
                world.wallBottomColor,
              ])
        : const [
            Color(0xFF2B2838),
            Color(0xFF1D1A28),
            Color(0xFF12101A),
          ];

    final doorPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: doorGradientColors,
      ).createShader(innerRect);
    canvas.drawPath(innerPath, doorPaint);

    // 3. Kapı ahşap/kristal dikey çizgileri ve orta pervaz
    canvas.save();
    canvas.clipPath(innerPath);
    final plankPaint = Paint()
      ..color = Colors.black.withValues(alpha: isUnlocked ? 0.18 : 0.30)
      ..strokeWidth = 1.2;
    for (int i = 1; i <= 3; i++) {
      final x = innerRect.left + innerRect.width * (i / 4);
      canvas.drawLine(
        Offset(x, innerRect.top),
        Offset(x, innerRect.bottom),
        plankPaint,
      );
    }

    // Yatay ferforje şeritler
    final bandPaint = Paint()
      ..color = (isUnlocked ? world.doorAccentColor : Colors.white24)
          .withValues(alpha: isUnlocked ? 0.32 : 0.12)
      ..strokeWidth = 2.0;
    canvas.drawLine(
      Offset(innerRect.left, innerRect.top + innerRect.height * 0.30),
      Offset(innerRect.right, innerRect.top + innerRect.height * 0.30),
      bandPaint,
    );
    canvas.drawLine(
      Offset(innerRect.left, innerRect.top + innerRect.height * 0.78),
      Offset(innerRect.right, innerRect.top + innerRect.height * 0.78),
      bandPaint,
    );

    // Açık kapıda içeriden sızan sihirli ışık
    if (isUnlocked) {
      final glowPaint = Paint()
        ..shader = RadialGradient(
          center: const Alignment(0, -0.25),
          radius: 0.85,
          colors: [
            world.doorAccentColor.withValues(alpha: 0.32 + glowPulse * 0.25),
            Colors.transparent,
          ],
        ).createShader(innerRect);
      canvas.drawRect(innerRect, glowPaint);
    }

    // Sağ tarafta küçük altın kapı halkası/tokmağı
    final knobCenter = Offset(
      innerRect.right - 13,
      innerRect.top + innerRect.height * 0.56,
    );
    canvas.drawCircle(
      knobCenter,
      3.4,
      Paint()
        ..color = isUnlocked
            ? world.doorAccentColor
            : Colors.white24,
    );

    canvas.restore();

    // 4. Dış parıltılı kenarlık (milestone kapılarda daha parlak)
    final borderPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = isMilestone && isUnlocked ? 2.2 : 1.4
      ..color = isUnlocked
          ? world.doorAccentColor.withValues(alpha: 0.75 + glowPulse * 0.25)
          : Colors.white24;
    canvas.drawPath(outerPath, borderPaint);
  }

  Path _archPath(Rect rect) {
    final archHeight = math.min(rect.height * 0.42, rect.width * 0.52);
    return Path()
      ..moveTo(rect.left, rect.bottom - 10)
      ..lineTo(rect.left, rect.top + archHeight)
      ..quadraticBezierTo(
        rect.left,
        rect.top,
        rect.center.dx,
        rect.top,
      )
      ..quadraticBezierTo(
        rect.right,
        rect.top,
        rect.right,
        rect.top + archHeight,
      )
      ..lineTo(rect.right, rect.bottom - 10)
      ..quadraticBezierTo(
        rect.right,
        rect.bottom,
        rect.right - 10,
        rect.bottom,
      )
      ..lineTo(rect.left + 10, rect.bottom)
      ..quadraticBezierTo(
        rect.left,
        rect.bottom,
        rect.left,
        rect.bottom - 10,
      )
      ..close();
  }

  @override
  bool shouldRepaint(covariant _CastleDoorPainter oldDelegate) {
    return oldDelegate.isUnlocked != isUnlocked ||
        oldDelegate.isCompleted != isCompleted ||
        oldDelegate.glowPulse != glowPulse ||
        oldDelegate.world.id != world.id;
  }
}
