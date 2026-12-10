import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import '../models/level_data.dart';
import '../models/world_theme_data.dart';

/// Elmas toplama, kapı açılma ve tuzak hasarı için parçacık patlaması modeli.
class MazeBurstParticle {
  MazeBurstParticle({
    required this.x,
    required this.y,
    required this.vx,
    required this.vy,
    required this.life,
    required this.maxLife,
    required this.size,
    required this.color,
  });

  double x; // grid koordinatı
  double y; // grid koordinatı
  double vx;
  double vy;
  double life;
  final double maxLife;
  final double size;
  final Color color;
}

/// Devriye gezen muhafızın anlık konumu.
class GuardRuntimePose {
  const GuardRuntimePose({
    required this.x,
    required this.y,
    required this.facingX,
  });

  final double x;
  final double y;
  final double facingX;
}

/// 3D hisli temalı duvarlar, canlı prenses/elmas görselleri, tuzaklar, devriye
/// gölgeler, kahraman, peri ışığı ipucu ve parçacık patlamalarını 60 FPS çizen
/// `CustomPainter`.
class MazeCanvasPainter extends CustomPainter {
  const MazeCanvasPainter({
    required this.level,
    required this.world,
    required this.elapsedSeconds,
    required this.playerX,
    required this.playerY,
    required this.facingAngle,
    required this.isMoving,
    required this.invulnerableSeconds,
    required this.collectedDiamonds,
    required this.guards,
    required this.particles,
    required this.hintPath,
    required this.trailPoints,
    this.diamondImage,
    this.princessImage,
  });

  final LevelData level;
  final WorldThemeData world;
  final double elapsedSeconds;
  final double playerX;
  final double playerY;
  final double facingAngle;
  final bool isMoving;
  final double invulnerableSeconds;
  final Set<GridPos> collectedDiamonds;
  final List<GuardRuntimePose> guards;
  final List<MazeBurstParticle> particles;
  final List<GridPos> hintPath;
  final List<Offset> trailPoints;
  final ui.Image? diamondImage;
  final ui.Image? princessImage;

  bool get _allDiamondsCollected => collectedDiamonds.length >= 3;

  @override
  void paint(Canvas canvas, Size size) {
    final cellSize = math.min(
      size.width / level.cols,
      size.height / level.rows,
    );
    final boardWidth = cellSize * level.cols;
    final boardHeight = cellSize * level.rows;
    final originX = (size.width - boardWidth) / 2;
    final originY = (size.height - boardHeight) / 2;

    canvas.save();
    canvas.translate(originX, originY);

    // Dış şato çerçeve gölgesi ve büyülü parıltı
    final boardRect = Rect.fromLTWH(0, 0, boardWidth, boardHeight);
    final boardRRect = RRect.fromRectAndRadius(
      boardRect,
      const Radius.circular(16),
    );
    canvas.drawRRect(
      boardRRect.inflate(3),
      Paint()
        ..color = world.accentColor.withValues(alpha: 0.35)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12),
    );
    canvas.drawRRect(
      boardRRect,
      Paint()..color = world.vignetteColor.withValues(alpha: 0.58),
    );

    canvas.save();
    canvas.clipRRect(boardRRect);

    // 1. Zemin karoları ve yürüyüş izleri
    _paintFloors(canvas, cellSize);

    // 2. Peri Işığı İpucu yolu (aktifse)
    if (hintPath.length >= 2) {
      _paintHintPath(canvas, cellSize);
    }

    // 3. Tehlikeli büyülü zemin alanları (hazard tiles)
    _paintHazardTiles(canvas, cellSize);

    // 4. Açılıp kapanan zemin dikenleri / büyülü bariyerler
    _paintSpikeTraps(canvas, cellSize);

    // 5. Temalı 3D hisli labirent duvarları (gölge + gradyan + üst ışık kenarlığı)
    _paint3DWalls(canvas, cellSize);

    // 6. Gerçek elmas görselleri (yukarı-aşağı süzülen, kendi renginde shimmer/glow)
    _paintDiamonds(canvas, cellSize);

    // 7. Çıkış kapısı ve canlı prenses portresi (3 elmas öncesi kilitli, sonra açık!)
    _paintPrincessGoal(canvas, cellSize);

    // 8. Devriye gezen gölge muhafızları
    _paintPatrolGuards(canvas, cellSize);

    // 9. Oyuncu izi ve kahraman karakteri
    _paintHero(canvas, cellSize);

    // 10. Parçacık patlamaları (elmas alımı, kapı açılışı, tuzak çarpışması)
    _paintParticles(canvas, cellSize);

    canvas.restore();

    // Dış altın çerçeve kenarlığı
    canvas.drawRRect(
      boardRRect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2
        ..color = world.accentColor.withValues(alpha: 0.78),
    );

    canvas.restore();
  }

  void _paintFloors(Canvas canvas, double cell) {
    final lightPaint = Paint()..color = world.pathLightColor;
    final darkPaint = Paint()..color = world.pathDarkColor;
    final linePaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.06)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.7;

    for (int r = 0; r < level.rows; r++) {
      for (int c = 0; c < level.cols; c++) {
        if (level.grid[r][c] == MazeCellType.wall) continue;
        final rect = Rect.fromLTWH(c * cell, r * cell, cell, cell);
        canvas.drawRect(rect, (r + c).isEven ? lightPaint : darkPaint);
        canvas.drawRect(rect, linePaint);
      }
    }

    // Başlangıç karesinde yumuşak giriş parıltısı
    final startCenter = Offset(
      (level.start.col + 0.5) * cell,
      (level.start.row + 0.5) * cell,
    );
    canvas.drawCircle(
      startCenter,
      cell * 0.36,
      Paint()
        ..shader = RadialGradient(
          colors: [
            world.accentColor.withValues(alpha: 0.34),
            Colors.transparent,
          ],
        ).createShader(Rect.fromCircle(center: startCenter, radius: cell * 0.38)),
    );
  }

  void _paint3DWalls(Canvas canvas, double cell) {
    final shadowPaint = Paint()
      ..color = world.wallShadowColor.withValues(alpha: 0.58)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4.5);

    // Önce tüm duvarların zemin üstüne düşen yumuşak gölgelerini çiz
    for (int r = 0; r < level.rows; r++) {
      for (int c = 0; c < level.cols; c++) {
        if (level.grid[r][c] != MazeCellType.wall) continue;
        final shadowRect = Rect.fromLTWH(
          c * cell + cell * 0.08,
          r * cell + cell * 0.14,
          cell,
          cell,
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(shadowRect, Radius.circular(cell * 0.18)),
          shadowPaint,
        );
      }
    }

    final bevelStroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(1.1, cell * 0.06);

    // Ardından 3D derinlikli duvar bloklarını çiz
    for (int r = 0; r < level.rows; r++) {
      for (int c = 0; c < level.cols; c++) {
        if (level.grid[r][c] != MazeCellType.wall) continue;

        final rect = Rect.fromLTWH(c * cell, r * cell, cell, cell);
        final inset = rect.deflate(cell * 0.03);
        final rrect = RRect.fromRectAndRadius(
          inset,
          Radius.circular(cell * 0.18),
        );

        // Gövde 3 duraklı derinlik gradyanı
        final bodyPaint = Paint()
          ..shader = LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              world.wallTopColor,
              world.wallMidColor,
              world.wallBottomColor,
            ],
            stops: const [0.0, 0.52, 1.0],
          ).createShader(inset);
        canvas.drawRRect(rrect, bodyPaint);

        // Alt 3D kalınlık yüzeyi (duvar derinliği hissi)
        final bottomLip = Rect.fromLTWH(
          inset.left,
          inset.bottom - cell * 0.22,
          inset.width,
          cell * 0.22,
        );
        canvas.drawRRect(
          RRect.fromRectAndCorners(
            bottomLip,
            bottomLeft: Radius.circular(cell * 0.16),
            bottomRight: Radius.circular(cell * 0.16),
          ),
          Paint()..color = world.wallShadowColor.withValues(alpha: 0.42),
        );

        // Üst-sol ışık kenarlığı (bevel highlight)
        final topHighlight = Rect.fromLTWH(
          inset.left + cell * 0.08,
          inset.top + cell * 0.06,
          inset.width - cell * 0.16,
          cell * 0.14,
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(topHighlight, Radius.circular(cell * 0.08)),
          Paint()..color = world.wallHighlightColor.withValues(alpha: 0.36),
        );

        // İnce kristal / taş kenarlık
        bevelStroke.color = world.wallHighlightColor.withValues(alpha: 0.28);
        canvas.drawRRect(rrect, bevelStroke);

        // Temalı mikro duvar süslemeleri (dünyaya göre yıldız/yaprak/kristal)
        if ((r * 7 + c * 13) % 5 == 0) {
          final cx = inset.center.dx;
          final cy = inset.center.dy - cell * 0.05;
          final shimmer =
              0.35 + 0.35 * math.sin(elapsedSeconds * 2.4 + r + c).abs();
          canvas.drawCircle(
            Offset(cx, cy),
            cell * 0.09,
            Paint()..color = world.accentColor.withValues(alpha: shimmer),
          );
        }
      }
    }
  }

  void _paintHazardTiles(Canvas canvas, double cell) {
    final pulse = 0.65 + 0.35 * math.sin(elapsedSeconds * 4.5);
    for (int r = 0; r < level.rows; r++) {
      for (int c = 0; c < level.cols; c++) {
        if (level.grid[r][c] != MazeCellType.hazardTile) continue;
        final center = Offset((c + 0.5) * cell, (r + 0.5) * cell);
        final radius = cell * 0.42;

        // Dalgalanan tehlikeli büyülü alan
        final aura = Paint()
          ..shader = RadialGradient(
            colors: [
              world.trapColor.withValues(alpha: 0.72 * pulse),
              world.guardColor.withValues(alpha: 0.45),
              Colors.transparent,
            ],
          ).createShader(Rect.fromCircle(center: center, radius: radius));
        canvas.drawCircle(center, radius, aura);

        // Dönen uyarı rünü
        canvas.save();
        canvas.translate(center.dx, center.dy);
        canvas.rotate(elapsedSeconds * 1.8 + r + c);
        final ringPaint = Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = math.max(1.2, cell * 0.06)
          ..color = const Color(0xFFFFB4C8).withValues(alpha: 0.80 * pulse);
        final d = cell * 0.24;
        final diamondPath = Path()
          ..moveTo(0, -d)
          ..lineTo(d, 0)
          ..lineTo(0, d)
          ..lineTo(-d, 0)
          ..close();
        canvas.drawPath(diamondPath, ringPaint);
        canvas.restore();
      }
    }
  }

  void _paintSpikeTraps(Canvas canvas, double cell) {
    for (final trap in level.spikeTraps) {
      final cx = (trap.pos.col + 0.5) * cell;
      final cy = (trap.pos.row + 0.5) * cell;
      final active = trap.isActiveAt(elapsedSeconds);
      final warning = trap.isWarningAt(elapsedSeconds);

      final plateRect = Rect.fromCenter(
        center: Offset(cx, cy),
        width: cell * 0.76,
        height: cell * 0.76,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(plateRect, Radius.circular(cell * 0.14)),
        Paint()
          ..color = active
              ? world.trapColor.withValues(alpha: 0.45)
              : (warning
                  ? const Color(0xFFFFB74D).withValues(alpha: 0.34)
                  : Colors.black.withValues(alpha: 0.32)),
      );

      if (active) {
        // Aktif parlayan zemin dikenleri / büyülü bariyerler
        final glowPaint = Paint()
          ..color = world.trapColor.withValues(alpha: 0.55)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6);
        canvas.drawCircle(Offset(cx, cy), cell * 0.34, glowPaint);

        final spikeOffsets = [
          Offset(-0.18, -0.14),
          Offset(0.18, -0.14),
          Offset(-0.18, 0.18),
          Offset(0.18, 0.18),
          Offset(0.0, 0.02),
        ];
        for (final off in spikeOffsets) {
          final sx = cx + off.dx * cell;
          final sy = cy + off.dy * cell;
          final spikePath = Path()
            ..moveTo(sx, sy - cell * 0.20)
            ..lineTo(sx + cell * 0.10, sy + cell * 0.08)
            ..lineTo(sx - cell * 0.10, sy + cell * 0.08)
            ..close();
          canvas.drawPath(
            spikePath,
            Paint()
              ..shader = LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Colors.white, world.trapColor],
              ).createShader(Rect.fromCircle(center: Offset(sx, sy), radius: cell * 0.2)),
          );
        }
      } else if (warning) {
        // Açılmadan hemen önce yanıp sönen uyarı halkası
        final blink = 0.45 + 0.55 * math.sin(elapsedSeconds * 24).abs();
        canvas.drawCircle(
          Offset(cx, cy),
          cell * 0.26,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.0
            ..color = Color.fromRGBO(255, 200, 75, blink),
        );
      } else {
        // Kapalı / güvenli durum delikleri
        final holePaint = Paint()..color = Colors.black.withValues(alpha: 0.45);
        for (final off in const [
          Offset(-0.16, -0.14),
          Offset(0.16, -0.14),
          Offset(-0.16, 0.14),
          Offset(0.16, 0.14),
        ]) {
          canvas.drawCircle(
            Offset(cx + off.dx * cell, cy + off.dy * cell),
            cell * 0.055,
            holePaint,
          );
        }
      }
    }
  }

  void _paintDiamonds(Canvas canvas, double cell) {
    for (int i = 0; i < level.diamonds.length; i++) {
      final pos = level.diamonds[i];
      if (collectedDiamonds.contains(pos)) continue;

      final bob = math.sin(elapsedSeconds * 3.8 + i * 1.7) * cell * 0.09;
      final shimmer = 0.65 + 0.35 * math.sin(elapsedSeconds * 5.0 + i * 2.1);
      final cx = (pos.col + 0.5) * cell;
      final cy = (pos.row + 0.5) * cell + bob;
      final radius = cell * 0.34;

      // Yumuşak zemin gölgesi
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(cx, (pos.row + 0.80) * cell),
          width: cell * 0.48,
          height: cell * 0.16,
        ),
        Paint()..color = Colors.black.withValues(alpha: 0.35),
      );

      // Elmasın kendi renginde parıltı halesi (shimmer/glow)
      canvas.drawCircle(
        Offset(cx, cy),
        radius * 1.65,
        Paint()
          ..shader = RadialGradient(
            colors: [
              world.diamondGlowColor.withValues(alpha: 0.70 * shimmer),
              world.diamondGlowColor.withValues(alpha: 0.22 * shimmer),
              Colors.transparent,
            ],
          ).createShader(Rect.fromCircle(center: Offset(cx, cy), radius: radius * 1.65)),
      );

      // Gerçek elmas görseli (kristal madalyon maskesi içinde)
      if (diamondImage != null) {
        final dstRect = Rect.fromCircle(center: Offset(cx, cy), radius: radius);
        canvas.save();
        canvas.clipPath(Path()..addOval(dstRect));
        paintImage(
          canvas: canvas,
          rect: dstRect,
          image: diamondImage!,
          fit: BoxFit.cover,
          filterQuality: FilterQuality.medium,
        );
        // Parlak üst cam parlaması
        canvas.drawOval(
          Rect.fromCenter(
            center: Offset(cx - radius * 0.25, cy - radius * 0.30),
            width: radius * 0.72,
            height: radius * 0.34,
          ),
          Paint()..color = Colors.white.withValues(alpha: 0.38 * shimmer),
        );
        canvas.restore();

        canvas.drawCircle(
          Offset(cx, cy),
          radius,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.6
            ..color = Colors.white.withValues(alpha: 0.85),
        );
      } else {
        // Görsel yüklenene kadar elmas silueti
        final dPath = Path()
          ..moveTo(cx, cy - radius)
          ..lineTo(cx + radius * 0.85, cy)
          ..lineTo(cx, cy + radius)
          ..lineTo(cx - radius * 0.85, cy)
          ..close();
        canvas.drawPath(dPath, Paint()..color = world.diamondGlowColor);
      }

      // Köşede küçük dönen yıldız parıltısı
      final spX = cx + radius * 0.75;
      final spY = cy - radius * 0.65;
      final spR = cell * 0.13 * shimmer;
      canvas.drawLine(
        Offset(spX - spR, spY),
        Offset(spX + spR, spY),
        Paint()
          ..color = Colors.white
          ..strokeWidth = 1.5,
      );
      canvas.drawLine(
        Offset(spX, spY - spR),
        Offset(spX, spY + spR),
        Paint()
          ..color = Colors.white
          ..strokeWidth = 1.5,
      );
    }
  }

  void _paintPrincessGoal(Canvas canvas, double cell) {
    final pos = level.exitPrincess;
    final breath = math.sin(elapsedSeconds * 3.0);
    final floatY = breath * cell * 0.06;
    final cx = (pos.col + 0.5) * cell;
    final cy = (pos.row + 0.5) * cell;
    final radius = cell * 0.43 * (1.0 + breath * 0.03);

    // Zemin gölgesi
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(cx, cy + cell * 0.34),
        width: cell * 0.64,
        height: cell * 0.20,
      ),
      Paint()..color = Colors.black.withValues(alpha: 0.48),
    );

    // Büyülü ışık halesi (3 elmas toplanınca altın ışık sütunu güçlenir!)
    final glowRadius = _allDiamondsCollected ? cell * 0.95 : cell * 0.65;
    final glowPulse = 0.65 + 0.35 * math.sin(elapsedSeconds * 4.2);
    canvas.drawCircle(
      Offset(cx, cy + floatY),
      glowRadius,
      Paint()
        ..shader = RadialGradient(
          colors: [
            (_allDiamondsCollected ? world.accentColor : world.primaryColor)
                .withValues(alpha: (_allDiamondsCollected ? 0.78 : 0.40) * glowPulse),
            world.diamondGlowColor.withValues(alpha: 0.22 * glowPulse),
            Colors.transparent,
          ],
        ).createShader(
          Rect.fromCircle(center: Offset(cx, cy + floatY), radius: glowRadius),
        ),
    );

    // Gerçek prenses görseli
    final dstRect = Rect.fromCircle(
      center: Offset(cx, cy + floatY),
      radius: radius,
    );
    if (princessImage != null) {
      canvas.save();
      canvas.clipPath(Path()..addOval(dstRect));
      paintImage(
        canvas: canvas,
        rect: dstRect,
        image: princessImage!,
        fit: BoxFit.cover,
        alignment: Alignment.topCenter,
        filterQuality: FilterQuality.medium,
      );
      if (!_allDiamondsCollected) {
        canvas.drawCircle(
          dstRect.center,
          radius,
          Paint()..color = Colors.black.withValues(alpha: 0.42),
        );
      }
      canvas.restore();
    } else {
      canvas.drawCircle(
        dstRect.center,
        radius,
        Paint()..color = world.primaryColor,
      );
    }

    // Dış taç halkası
    canvas.drawCircle(
      dstRect.center,
      radius,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = _allDiamondsCollected ? 2.6 : 1.8
        ..color = _allDiamondsCollected ? world.accentColor : Colors.white54,
    );

    // 3 elmas toplanmadan önce kilitli şato parmaklığı + kilit sembolü
    if (!_allDiamondsCollected) {
      final barPaint = Paint()
        ..color = Colors.white.withValues(alpha: 0.55)
        ..strokeWidth = 1.5;
      for (final dx in const [-0.18, 0.0, 0.18]) {
        canvas.drawLine(
          Offset(cx + dx * cell, cy - cell * 0.28),
          Offset(cx + dx * cell, cy + cell * 0.28),
          barPaint,
        );
      }
      // Mini kilit gövdesi
      final lockRect = Rect.fromCenter(
        center: Offset(cx, cy + cell * 0.06),
        width: cell * 0.28,
        height: cell * 0.22,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(lockRect, const Radius.circular(3)),
        Paint()..color = const Color(0xFFFFD873),
      );
      canvas.drawArc(
        Rect.fromCenter(
          center: Offset(cx, cy - cell * 0.05),
          width: cell * 0.18,
          height: cell * 0.18,
        ),
        math.pi,
        math.pi,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.0
          ..color = const Color(0xFFFFD873),
      );
    } else {
      // Açık kurtarma halkası nabzı
      final ringScale = 0.9 + 0.35 * ((elapsedSeconds * 1.4) % 1.0);
      final ringAlpha = 1.0 - ((elapsedSeconds * 1.4) % 1.0);
      canvas.drawCircle(
        dstRect.center,
        radius * ringScale * 1.25,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.0
          ..color = world.accentColor.withValues(alpha: ringAlpha * 0.85),
      );
    }
  }

  void _paintPatrolGuards(Canvas canvas, double cell) {
    for (int i = 0; i < guards.length; i++) {
      final g = guards[i];
      final bob = math.sin(elapsedSeconds * 6.0 + i * 2.0) * cell * 0.05;
      final cx = g.x * cell;
      final cy = g.y * cell + bob;
      final r = cell * 0.31;

      // Tehlike aura halkası
      canvas.drawCircle(
        Offset(cx, cy),
        r * 1.45,
        Paint()
          ..shader = RadialGradient(
            colors: [
              world.trapColor.withValues(alpha: 0.42),
              Colors.transparent,
            ],
          ).createShader(Rect.fromCircle(center: Offset(cx, cy), radius: r * 1.45)),
      );

      // Gölge muhafız gövdesi / pelerini
      final cloakPath = Path()
        ..moveTo(cx, cy - r)
        ..quadraticBezierTo(cx + r * 1.05, cy - r * 0.2, cx + r * 0.85, cy + r)
        ..lineTo(cx + r * 0.3, cy + r * 0.72)
        ..lineTo(cx, cy + r)
        ..lineTo(cx - r * 0.3, cy + r * 0.72)
        ..lineTo(cx - r * 0.85, cy + r)
        ..quadraticBezierTo(cx - r * 1.05, cy - r * 0.2, cx, cy - r)
        ..close();

      canvas.drawPath(
        cloakPath,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [world.guardColor, const Color(0xFF0E0818)],
          ).createShader(Rect.fromCircle(center: Offset(cx, cy), radius: r)),
      );
      canvas.drawPath(
        cloakPath,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.3
          ..color = world.trapColor.withValues(alpha: 0.85),
      );

      // Parlayan gözler (gidiş yönüne bakar)
      final eyeShift = g.facingX * r * 0.18;
      final eyePaint = Paint()..color = const Color(0xFFFF5252);
      canvas.drawCircle(
        Offset(cx - r * 0.26 + eyeShift, cy - r * 0.14),
        r * 0.14,
        eyePaint,
      );
      canvas.drawCircle(
        Offset(cx + r * 0.26 + eyeShift, cy - r * 0.14),
        r * 0.14,
        eyePaint,
      );
    }
  }

  void _paintHintPath(Canvas canvas, double cell) {
    final path = Path();
    for (int i = 0; i < hintPath.length; i++) {
      final pt = Offset(
        (hintPath[i].col + 0.5) * cell,
        (hintPath[i].row + 0.5) * cell,
      );
      if (i == 0) {
        path.moveTo(pt.dx, pt.dy);
      } else {
        path.lineTo(pt.dx, pt.dy);
      }
    }

    final pulse = 0.55 + 0.45 * math.sin(elapsedSeconds * 6.0);
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = cell * 0.22
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..color = const Color(0xFFFFEA70).withValues(alpha: 0.30 * pulse)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
    );
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = cell * 0.09
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..color = const Color(0xFFFFF5B5).withValues(alpha: 0.85 * pulse),
    );

    // İpucu yolu boyunca kayan peri ışığı küresi
    final progress = (elapsedSeconds * 0.55) % 1.0;
    final segFloat = progress * (hintPath.length - 1);
    final idx = segFloat.floor().clamp(0, hintPath.length - 2);
    final frac = segFloat - idx;
    final a = hintPath[idx];
    final b = hintPath[idx + 1];
    final orb = Offset(
      ((a.col + (b.col - a.col) * frac) + 0.5) * cell,
      ((a.row + (b.row - a.row) * frac) + 0.5) * cell,
    );
    canvas.drawCircle(
      orb,
      cell * 0.18,
      Paint()
        ..color = const Color(0xFFFFF59D)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
    );
  }

  void _paintHero(Canvas canvas, double cell) {
    // Yumuşak parıltı izi
    for (int i = 0; i < trailPoints.length; i++) {
      final frac = (i + 1) / (trailPoints.length + 1);
      final pt = trailPoints[i];
      canvas.drawCircle(
        Offset(pt.dx * cell, pt.dy * cell),
        cell * 0.10 * frac,
        Paint()..color = world.accentColor.withValues(alpha: 0.30 * frac),
      );
    }

    // Hasar sonrası geçici koruma yanıp sönmesi
    if (invulnerableSeconds > 0 && ((elapsedSeconds * 16).floor().isOdd)) {
      return;
    }

    final walkBob = isMoving
        ? math.sin(elapsedSeconds * 14.0).abs() * cell * 0.08
        : math.sin(elapsedSeconds * 3.2) * cell * 0.03;
    final cx = playerX * cell;
    final cy = playerY * cell - walkBob;
    final r = cell * 0.32;

    // Zemin gölgesi
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(cx, playerY * cell + r * 0.78),
        width: r * 1.55,
        height: r * 0.55,
      ),
      Paint()..color = Colors.black.withValues(alpha: 0.42),
    );

    // Koruma kalkanı halkası (hasar sonrası)
    if (invulnerableSeconds > 0) {
      canvas.drawCircle(
        Offset(cx, cy),
        r * 1.45,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.0
          ..color = Colors.white.withValues(alpha: 0.85),
      );
    }

    // Kahraman pelerini ve zırhı
    canvas.drawCircle(
      Offset(cx, cy + r * 0.15),
      r * 0.96,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.3, -0.35),
          colors: [
            const Color(0xFFFFF4D1),
            world.accentColor,
            world.primaryColor,
          ],
          stops: const [0.0, 0.45, 1.0],
        ).createShader(Rect.fromCircle(center: Offset(cx, cy), radius: r)),
    );

    canvas.drawCircle(
      Offset(cx, cy + r * 0.15),
      r * 0.96,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8
        ..color = Colors.white,
    );

    // Altın taç / miğfer tüyü
    final crown = Path()
      ..moveTo(cx - r * 0.48, cy - r * 0.52)
      ..lineTo(cx - r * 0.25, cy - r * 1.05)
      ..lineTo(cx, cy - r * 0.72)
      ..lineTo(cx + r * 0.25, cy - r * 1.05)
      ..lineTo(cx + r * 0.48, cy - r * 0.52)
      ..close();
    canvas.drawPath(crown, Paint()..color = const Color(0xFFFFE066));

    // Bakış yönünde sevimli gözler
    final lookX = math.cos(facingAngle) * r * 0.22;
    final lookY = math.sin(facingAngle) * r * 0.16;
    final eyePaint = Paint()..color = const Color(0xFF1F1630);
    canvas.drawCircle(
      Offset(cx - r * 0.24 + lookX, cy + r * 0.06 + lookY),
      r * 0.13,
      eyePaint,
    );
    canvas.drawCircle(
      Offset(cx + r * 0.24 + lookX, cy + r * 0.06 + lookY),
      r * 0.13,
      eyePaint,
    );
  }

  void _paintParticles(Canvas canvas, double cell) {
    for (final p in particles) {
      final alpha = (p.life / p.maxLife).clamp(0.0, 1.0);
      canvas.drawCircle(
        Offset(p.x * cell, p.y * cell),
        p.size * alpha,
        Paint()
          ..color = p.color.withValues(alpha: alpha)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.5),
      );
    }
  }

  @override
  bool shouldRepaint(covariant MazeCanvasPainter oldDelegate) => true;
}
