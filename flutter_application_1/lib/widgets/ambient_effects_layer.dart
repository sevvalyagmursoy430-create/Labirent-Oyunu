import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../models/world_theme_data.dart';

/// 4 dünyanın her birine özgü 60 FPS akıcı çevre animasyonları katmanı.
class AmbientEffectsLayer extends StatefulWidget {
  const AmbientEffectsLayer({
    super.key,
    required this.worldId,
    this.intensity = 1.0,
  });

  final WorldId worldId;
  final double intensity;

  @override
  State<AmbientEffectsLayer> createState() => _AmbientEffectsLayerState();
}

class _AmbientEffectsLayerState extends State<AmbientEffectsLayer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 24),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: RepaintBoundary(
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, _) {
            return CustomPaint(
              painter: _AmbientPainter(
                worldId: widget.worldId,
                progress: _controller.value,
                intensity: widget.intensity,
              ),
              size: Size.infinite,
            );
          },
        ),
      ),
    );
  }
}

class _AmbientPainter extends CustomPainter {
  const _AmbientPainter({
    required this.worldId,
    required this.progress,
    required this.intensity,
  });

  final WorldId worldId;
  final double progress;
  final double intensity;

  @override
  void paint(Canvas canvas, Size size) {
    final t = progress * 2.0 * math.pi;
    switch (worldId) {
      case WorldId.rainbowCastle:
        _paintRainbowCloudsAndStardust(canvas, size, t);
      case WorldId.nightPalace:
        _paintNightFirefliesAndLanterns(canvas, size, t);
      case WorldId.emeraldForest:
        _paintEmeraldFairiesLeavesSunbeams(canvas, size, t);
      case WorldId.goldenAurora:
        _paintGoldenAuroraAndSparks(canvas, size, t);
    }
  }

  /// 1. Dünya: Süzülen yarı saydam bulut katmanları ve parıldayan yıldız tozları.
  void _paintRainbowCloudsAndStardust(Canvas canvas, Size size, double t) {
    final cloudPaint = Paint()..style = PaintingStyle.fill;
    for (int i = 0; i < 6; i++) {
      final speed = 0.25 + (i % 3) * 0.14;
      final rawX = ((progress * speed + i * 0.21) % 1.35) - 0.18;
      final cx = rawX * size.width;
      final cy =
          size.height * (0.10 + (i * 0.14) % 0.72) +
          math.sin(t + i * 1.4) * 8.0;
      final cloudScale = (0.75 + (i % 3) * 0.28) * (size.width / 380.0);
      final alpha = (0.13 + (i % 2) * 0.05) * intensity;

      cloudPaint.color = i.isEven
          ? Color.fromRGBO(255, 232, 246, alpha)
          : Color.fromRGBO(230, 214, 255, alpha);
      cloudPaint.maskFilter = const MaskFilter.blur(BlurStyle.normal, 12);

      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(cx, cy),
          width: 118 * cloudScale,
          height: 36 * cloudScale,
        ),
        cloudPaint,
      );
      canvas.drawCircle(
        Offset(cx - 26 * cloudScale, cy - 8 * cloudScale),
        22 * cloudScale,
        cloudPaint,
      );
      canvas.drawCircle(
        Offset(cx + 22 * cloudScale, cy - 6 * cloudScale),
        19 * cloudScale,
        cloudPaint,
      );
    }

    // Parıldayan yıldız tozları
    for (int i = 0; i < 34; i++) {
      final seed = i * 37.3;
      final x =
          ((math.sin(seed) * 0.5 + 0.5) * size.width +
              math.sin(t * 0.6 + i) * 14.0) %
          size.width;
      final y =
          ((math.cos(seed * 1.3) * 0.5 + 0.5) * size.height -
              progress * 90.0 * (0.5 + (i % 3) * 0.25)) %
          size.height;
      final twinkle = 0.25 + 0.75 * (0.5 + 0.5 * math.sin(t * 2.5 + i * 1.7));
      final r = (1.6 + (i % 4) * 0.85) * twinkle;
      final color = switch (i % 3) {
        0 => Color.fromRGBO(255, 240, 180, 0.85 * twinkle * intensity),
        1 => Color.fromRGBO(255, 175, 226, 0.85 * twinkle * intensity),
        _ => Color.fromRGBO(196, 232, 255, 0.85 * twinkle * intensity),
      };
      _drawSparkleStar(canvas, Offset(x, y), r * 2.2, color);
    }
  }

  /// 2. Dünya: Organik eğrilerle uçuşan altın sarısı ateş böcekleri ve fener parıltıları.
  void _paintNightFirefliesAndLanterns(Canvas canvas, Size size, double t) {
    // Yumuşak fener parıltıları (kenarlarda sıcak altın haleler)
    const lanternPositions = [
      Offset(0.08, 0.22),
      Offset(0.92, 0.28),
      Offset(0.10, 0.78),
      Offset(0.90, 0.74),
    ];
    for (int i = 0; i < lanternPositions.length; i++) {
      final pos = Offset(
        lanternPositions[i].dx * size.width,
        lanternPositions[i].dy * size.height,
      );
      final pulse = 0.65 + 0.35 * math.sin(t * 2.0 + i * 1.9);
      final radius = 48.0 * pulse;
      final paint = Paint()
        ..shader = RadialGradient(
          colors: [
            Color.fromRGBO(255, 214, 110, 0.30 * pulse * intensity),
            Color.fromRGBO(255, 170, 60, 0.0),
          ],
        ).createShader(Rect.fromCircle(center: pos, radius: radius));
      canvas.drawCircle(pos, radius, paint);
    }

    // Altın sarısı ateş böcekleri (organik Lissajous yörüngeleri)
    for (int i = 0; i < 28; i++) {
      final baseX = ((i * 0.193) % 0.88 + 0.06) * size.width;
      final baseY = ((i * 0.271) % 0.86 + 0.07) * size.height;
      final fx = 1.0 + (i % 3);
      final fy = 1.0 + ((i + 1) % 3);
      final dx = math.sin(t * fx * 0.5 + i * 1.3) * (24.0 + (i % 4) * 10.0);
      final dy = math.cos(t * fy * 0.5 + i * 2.1) * (20.0 + (i % 3) * 11.0);
      final center = Offset(
        (baseX + dx).clamp(8.0, size.width - 8.0),
        (baseY + dy).clamp(8.0, size.height - 8.0),
      );

      final blink = math.pow(
        0.5 + 0.5 * math.sin(t * (2.2 + (i % 3) * 0.8) + i * 2.3),
        1.6,
      ).toDouble();
      final glowRadius = (10.0 + (i % 3) * 4.5) * (0.55 + 0.45 * blink);

      final haloPaint = Paint()
        ..shader = RadialGradient(
          colors: [
            Color.fromRGBO(255, 238, 145, (0.75 * blink + 0.12) * intensity),
            Color.fromRGBO(255, 195, 65, 0.28 * blink * intensity),
            const Color.fromRGBO(255, 180, 40, 0.0),
          ],
        ).createShader(Rect.fromCircle(center: center, radius: glowRadius));
      canvas.drawCircle(center, glowRadius, haloPaint);

      final corePaint = Paint()
        ..color = Color.fromRGBO(
          255,
          252,
          215,
          (0.45 + 0.55 * blink) * intensity,
        );
      canvas.drawCircle(center, 2.2 + blink * 1.4, corePaint);
    }
  }

  /// 3. Dünya: Dans eden ışıklı minik periler, süzülen yapraklar ve güneş hüzmeleri.
  void _paintEmeraldFairiesLeavesSunbeams(Canvas canvas, Size size, double t) {
    // Çapraz güneş hüzmeleri
    for (int i = 0; i < 3; i++) {
      final shimmer = 0.5 + 0.5 * math.sin(t * 1.2 + i * 2.1);
      final startX = size.width * (0.12 + i * 0.28);
      final beamPath = Path()
        ..moveTo(startX, 0)
        ..lineTo(startX + 54, 0)
        ..lineTo(startX + 165, size.height * 0.78)
        ..lineTo(startX + 95, size.height * 0.78)
        ..close();
      final beamPaint = Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color.fromRGBO(255, 250, 195, (0.09 + 0.05 * shimmer) * intensity),
            const Color.fromRGBO(185, 255, 195, 0.0),
          ],
        ).createShader(Rect.fromLTWH(startX, 0, 170, size.height * 0.8));
      canvas.drawPath(beamPath, beamPaint);
    }

    // Süzülen zümrüt yapraklar
    for (int i = 0; i < 14; i++) {
      final fall = ((progress * (0.45 + (i % 3) * 0.16) + i * 0.13) % 1.15) - 0.08;
      final y = fall * size.height;
      final x =
          ((i * 0.217) % 0.92 + 0.04) * size.width +
          math.sin(t * 1.5 + i * 1.8) * 26.0;
      final rot = math.sin(t * 2.0 + i) * 0.9 + i * 0.4;

      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(rot);
      final leafPaint = Paint()
        ..color = i.isEven
            ? Color.fromRGBO(116, 224, 146, 0.55 * intensity)
            : Color.fromRGBO(195, 245, 130, 0.50 * intensity);
      final leaf = Path()
        ..moveTo(0, -7)
        ..quadraticBezierTo(6, 0, 0, 7)
        ..quadraticBezierTo(-6, 0, 0, -7);
      canvas.drawPath(leaf, leafPaint);
      canvas.restore();
    }

    // Dans eden ışıklı minik periler (kanat çırpışı + parıltı izi)
    for (int i = 0; i < 12; i++) {
      final cx =
          ((i * 0.29 + 0.12) % 0.82 + 0.09) * size.width +
          math.sin(t * (1.2 + (i % 2) * 0.5) + i * 1.6) * 34.0;
      final cy =
          ((i * 0.23 + 0.15) % 0.78 + 0.10) * size.height +
          math.cos(t * 1.6 + i * 2.2) * 24.0;
      final wingFlap = 0.5 + 0.5 * math.sin(t * 16.0 + i * 3.1);
      final glowColor = i.isEven
          ? Color.fromRGBO(175, 255, 198, 0.75 * intensity)
          : Color.fromRGBO(255, 246, 168, 0.78 * intensity);

      final halo = Paint()
        ..shader = RadialGradient(
          colors: [glowColor, glowColor.withValues(alpha: 0.0)],
        ).createShader(Rect.fromCircle(center: Offset(cx, cy), radius: 15));
      canvas.drawCircle(Offset(cx, cy), 15, halo);

      // Minik kanatlar
      final wingPaint = Paint()
        ..color = Color.fromRGBO(245, 255, 235, 0.65 * intensity);
      final wingSpread = 4.0 + wingFlap * 4.5;
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(cx - wingSpread * 0.55, cy - 2),
          width: wingSpread,
          height: 3.4,
        ),
        wingPaint,
      );
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(cx + wingSpread * 0.55, cy - 2),
          width: wingSpread,
          height: 3.4,
        ),
        wingPaint,
      );
      canvas.drawCircle(
        Offset(cx, cy),
        2.5,
        Paint()..color = Color.fromRGBO(255, 255, 230, 0.92 * intensity),
      );
    }
  }

  /// 4. Dünya: Gökyüzünde dalgalanan kuzey ışıkları (aurora) ve yükselen altın kıvılcımlar.
  void _paintGoldenAuroraAndSparks(Canvas canvas, Size size, double t) {
    // Dalgalanan 3 katmanlı Kuzey Işığı perdesi
    final auroraColors = [
      Color.fromRGBO(110, 245, 198, 0.22 * intensity),
      Color.fromRGBO(176, 110, 255, 0.20 * intensity),
      Color.fromRGBO(255, 212, 102, 0.16 * intensity),
    ];

    for (int band = 0; band < 3; band++) {
      final path = Path();
      final baseY = size.height * (0.09 + band * 0.075);
      path.moveTo(0, baseY);
      const steps = 16;
      for (int s = 0; s <= steps; s++) {
        final frac = s / steps;
        final x = frac * size.width;
        final wave =
            math.sin(frac * math.pi * 2.5 + t * (0.9 + band * 0.25) + band * 1.4) *
                18.0 +
            math.cos(frac * math.pi * 4.0 - t * 0.7) * 9.0;
        path.lineTo(x, baseY + wave);
      }
      path.lineTo(size.width, baseY + 65);
      for (int s = steps; s >= 0; s--) {
        final frac = s / steps;
        final x = frac * size.width;
        final wave =
            math.sin(frac * math.pi * 2.5 + t * (0.9 + band * 0.25) + band * 1.4) *
                14.0;
        path.lineTo(x, baseY + 52 + wave);
      }
      path.close();

      final auroraPaint = Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            auroraColors[band],
            auroraColors[band].withValues(alpha: 0.0),
          ],
        ).createShader(Rect.fromLTWH(0, baseY - 25, size.width, 95))
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 14);
      canvas.drawPath(path, auroraPaint);
    }

    // Yükselen altın kristal kıvılcımları
    for (int i = 0; i < 32; i++) {
      final rise = ((progress * (0.5 + (i % 4) * 0.18) + i * 0.09) % 1.1);
      final y = size.height * (1.05 - rise);
      final x =
          ((i * 0.173) % 0.94 + 0.03) * size.width +
          math.sin(t * 1.4 + i * 1.5) * 16.0;
      final fade = math.sin(rise.clamp(0.0, 1.0) * math.pi);
      final twinkle = 0.55 + 0.45 * math.sin(t * 3.2 + i * 2.1);
      final alpha = (fade * twinkle * 0.88 * intensity).clamp(0.0, 1.0);
      final color = i % 4 == 0
          ? Color.fromRGBO(140, 255, 224, alpha)
          : Color.fromRGBO(255, 220, 118, alpha);
      _drawSparkleStar(canvas, Offset(x, y), 3.4 + (i % 3) * 1.6, color);
    }
  }

  void _drawSparkleStar(Canvas canvas, Offset c, double radius, Color color) {
    final glow = Paint()
      ..color = color.withValues(alpha: (color.a * 0.45).clamp(0.0, 1.0))
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4);
    canvas.drawCircle(c, radius * 0.9, glow);

    final starPaint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;
    final path = Path()
      ..moveTo(c.dx, c.dy - radius)
      ..quadraticBezierTo(c.dx, c.dy, c.dx + radius, c.dy)
      ..quadraticBezierTo(c.dx, c.dy, c.dx, c.dy + radius)
      ..quadraticBezierTo(c.dx, c.dy, c.dx - radius, c.dy)
      ..quadraticBezierTo(c.dx, c.dy, c.dx, c.dy - radius)
      ..close();
    canvas.drawPath(path, starPaint);
  }

  @override
  bool shouldRepaint(covariant _AmbientPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.worldId != worldId ||
        oldDelegate.intensity != intensity;
  }
}
