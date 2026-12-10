import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../data/levels/levels_repository.dart';
import '../data/stories/stories_data.dart';
import '../models/level_data.dart';
import '../models/world_theme_data.dart';
import '../services/app_services.dart';
import '../themes/app_themes.dart';
import '../widgets/audio_toggle_button.dart';
import '../widgets/glowing_diamond_badge.dart';
import '../widgets/living_princess_widget.dart';
import '../widgets/magical_background.dart';
import '../widgets/maze_canvas_painter.dart';
import '../widgets/virtual_controls.dart';

/// 60 FPS `Ticker` tabanlı 2D Şato Labirenti oyun ekranı.
class MazeGameScreen extends StatefulWidget {
  const MazeGameScreen({
    super.key,
    required this.levelNumber,
    required this.services,
    required this.onOpenLevel,
    required this.onOpenStory,
  });

  final int levelNumber;
  final AppServices services;
  final ValueChanged<int> onOpenLevel;
  final ValueChanged<StoryData> onOpenStory;

  @override
  State<MazeGameScreen> createState() => _MazeGameScreenState();
}

class _MazeGameScreenState extends State<MazeGameScreen>
    with SingleTickerProviderStateMixin {
  late final LevelData _level;
  late final WorldThemeData _world;
  late final Ticker _ticker;
  final FocusNode _keyboardFocusNode = FocusNode();
  final math.Random _rng = math.Random();

  Duration? _lastTickTime;
  double _elapsedSeconds = 0.0;
  late double _remainingSeconds;
  late int _hearts;

  late double _playerX;
  late double _playerY;
  late GridPos _lastSafeCell;
  double _facingAngle = 0.0;
  double _invulnerableSeconds = 0.0;
  double _shakeSeconds = 0.0;
  double _damageFlashSeconds = 0.0;

  // Giriş vektörleri (Joystick/D-Pad + Swipe + Klavye)
  Offset _touchInput = Offset.zero;
  Offset _swipeInput = Offset.zero;
  final Set<LogicalKeyboardKey> _pressedKeys = {};

  final Set<GridPos> _collectedDiamonds = {};
  final List<MazeBurstParticle> _particles = [];
  final List<Offset> _trailPoints = [];
  double _trailTimer = 0.0;

  List<GridPos> _hintPath = const [];
  double _hintTimer = 0.0;

  // Uyarı / bilgi banner durumu
  String? _bannerText;
  Color _bannerColor = Colors.amber;
  double _bannerTimer = 0.0;
  double _lockedWarningCooldown = 0.0;

  bool _isPaused = false;
  bool _isFinished = false;

  ui.Image? _diamondImage;
  ui.Image? _princessImage;

  @override
  void initState() {
    super.initState();
    _level = LevelsRepository.getLevel(widget.levelNumber);
    _world = AppThemes.worldForLevel(widget.levelNumber);
    _resetStateValues();

    _ticker = createTicker(_onTick)..start();
    _loadCanvasImages();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      widget.services.audio.playWorldMusic(_world.id);
      _keyboardFocusNode.requestFocus();
    });
  }

  void _resetStateValues() {
    _lastTickTime = null;
    _elapsedSeconds = 0.0;
    _remainingSeconds = _level.timeLimitSeconds.toDouble();
    _hearts = _level.maxHearts;
    _playerX = _level.start.col + 0.5;
    _playerY = _level.start.row + 0.5;
    _lastSafeCell = _level.start;
    _facingAngle = 0.0;
    _invulnerableSeconds = 0.0;
    _shakeSeconds = 0.0;
    _damageFlashSeconds = 0.0;
    _touchInput = Offset.zero;
    _swipeInput = Offset.zero;
    _collectedDiamonds.clear();
    _particles.clear();
    _trailPoints.clear();
    _trailTimer = 0.0;
    _hintPath = const [];
    _hintTimer = 0.0;
    _bannerText = null;
    _bannerTimer = 0.0;
    _lockedWarningCooldown = 0.0;
    _isPaused = false;
    _isFinished = false;
  }

  void _restartLevel() {
    setState(_resetStateValues);
  }

  Future<void> _loadCanvasImages() async {
    final diamond = await _decodeAssetImage(_world.diamondAsset);
    final princess = await _decodeAssetImage(_world.princessAsset);
    if (!mounted) {
      diamond?.dispose();
      princess?.dispose();
      return;
    }
    setState(() {
      _diamondImage = diamond;
      _princessImage = princess;
    });
  }

  Future<ui.Image?> _decodeAssetImage(String assetPath) async {
    try {
      final data = await rootBundle.load(assetPath);
      final codec = await ui.instantiateImageCodec(
        data.buffer.asUint8List(),
        targetWidth: 128,
      );
      final frame = await codec.getNextFrame();
      return frame.image;
    } catch (_) {
      return null;
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    _keyboardFocusNode.dispose();
    _diamondImage?.dispose();
    _princessImage?.dispose();
    super.dispose();
  }

  Offset _currentMoveVector() {
    // 1. Klavye önceliği (masaüstü / harici klavye)
    double kx = 0;
    double ky = 0;
    if (_pressedKeys.contains(LogicalKeyboardKey.arrowLeft) ||
        _pressedKeys.contains(LogicalKeyboardKey.keyA)) {
      kx -= 1;
    }
    if (_pressedKeys.contains(LogicalKeyboardKey.arrowRight) ||
        _pressedKeys.contains(LogicalKeyboardKey.keyD)) {
      kx += 1;
    }
    if (_pressedKeys.contains(LogicalKeyboardKey.arrowUp) ||
        _pressedKeys.contains(LogicalKeyboardKey.keyW)) {
      ky -= 1;
    }
    if (_pressedKeys.contains(LogicalKeyboardKey.arrowDown) ||
        _pressedKeys.contains(LogicalKeyboardKey.keyS)) {
      ky += 1;
    }
    if (kx != 0 || ky != 0) {
      final vec = Offset(kx, ky);
      return vec / vec.distance;
    }

    // 2. Sanal Joystick / D-Pad
    if (_touchInput.distance > 0.05) {
      return _touchInput;
    }

    // 3. Labirent üzeri kaydırma (Swipe) akışı
    return _swipeInput;
  }

  void _onTick(Duration elapsed) {
    if (_lastTickTime == null) {
      _lastTickTime = elapsed;
      return;
    }
    final dt = ((elapsed - _lastTickTime!).inMicroseconds / 1000000.0)
        .clamp(0.0, 0.05);
    _lastTickTime = elapsed;

    if (_isPaused || _isFinished) return;

    _elapsedSeconds += dt;
    _remainingSeconds = math.max(0.0, _remainingSeconds - dt);

    if (_invulnerableSeconds > 0) {
      _invulnerableSeconds = math.max(0.0, _invulnerableSeconds - dt);
    }
    if (_shakeSeconds > 0) {
      _shakeSeconds = math.max(0.0, _shakeSeconds - dt);
    }
    if (_damageFlashSeconds > 0) {
      _damageFlashSeconds = math.max(0.0, _damageFlashSeconds - dt);
    }
    if (_lockedWarningCooldown > 0) {
      _lockedWarningCooldown = math.max(0.0, _lockedWarningCooldown - dt);
    }
    if (_bannerTimer > 0) {
      _bannerTimer = math.max(0.0, _bannerTimer - dt);
      if (_bannerTimer == 0) _bannerText = null;
    }
    if (_hintTimer > 0) {
      _hintTimer = math.max(0.0, _hintTimer - dt);
      if (_hintTimer == 0) _hintPath = const [];
    }

    // Süre kontrolü
    if (_remainingSeconds <= 0.0) {
      _triggerGameOver(
        title: 'Süre Doldu!',
        message:
            'Zaman hızla akıp gitti ama vazgeçme! ${_world.princessName} seni bekliyor.',
      );
      return;
    }

    // Oyuncu hareketi (köşe kaydırmalı akıcı fizik)
    final input = _currentMoveVector();
    final speed = 4.65; // kare / saniye
    if (input.distance > 0.05) {
      _facingAngle = math.atan2(input.dy, input.dx);
      final moved = _movePlayerSmoothly(input.dx * speed * dt, input.dy * speed * dt);
      // Kaydırma (swipe) ile duvara dayanırsa otomatik durdur
      if (!moved && _touchInput == Offset.zero && _pressedKeys.isEmpty) {
        _swipeInput = Offset.zero;
      }

      _trailTimer += dt;
      if (_trailTimer >= 0.055) {
        _trailTimer = 0.0;
        _trailPoints.add(Offset(_playerX, _playerY));
        if (_trailPoints.length > 10) _trailPoints.removeAt(0);
      }
    }

    // Güvenli kare takibi (hasar alındığında geri dönüş için)
    final curCell = GridPos(_playerY.floor(), _playerX.floor());
    if (_isCellSafeAnchor(curCell)) {
      _lastSafeCell = curCell;
    }

    // Elmas toplama kontrolü
    _checkDiamondPickup();

    // Çıkış kapısı & Prenses kurtarma kontrolü
    _checkPrincessGoal();

    // Devriye gölgeler, zemin dikenleri ve tehlikeli alan çarpışma kontrolü
    final guardPoses = _computeGuardPoses();
    if (!_isFinished && _invulnerableSeconds <= 0) {
      _checkHazardCollisions(guardPoses);
    }

    // Parçacıkları güncelle
    _updateParticles(dt);

    if (mounted) {
      setState(() {});
    }
  }

  bool _movePlayerSmoothly(double dx, double dy) {
    const double radius = 0.28;
    bool moved = false;

    // X ekseni hareketi + dikey köşe kaydırma (corner assist)
    if (dx.abs() > 0.00001) {
      final candidateX = _playerX + dx;
      if (_canStandAt(candidateX, _playerY, radius)) {
        _playerX = candidateX;
        moved = true;
      } else {
        // Yakın koridor merkezine yumuşak hizalama
        final centerY = _playerY.floor() + 0.5;
        final offsetY = centerY - _playerY;
        if (offsetY.abs() > 0.02 && offsetY.abs() < 0.42) {
          final nudge = offsetY.sign * math.min(offsetY.abs(), dx.abs() * 0.9);
          if (_canStandAt(_playerX, _playerY + nudge, radius)) {
            _playerY += nudge;
            if (_canStandAt(candidateX, _playerY, radius)) {
              _playerX = candidateX;
              moved = true;
            }
          }
        }
      }
    }

    // Y ekseni hareketi + yatay köşe kaydırma (corner assist)
    if (dy.abs() > 0.00001) {
      final candidateY = _playerY + dy;
      if (_canStandAt(_playerX, candidateY, radius)) {
        _playerY = candidateY;
        moved = true;
      } else {
        final centerX = _playerX.floor() + 0.5;
        final offsetX = centerX - _playerX;
        if (offsetX.abs() > 0.02 && offsetX.abs() < 0.42) {
          final nudge = offsetX.sign * math.min(offsetX.abs(), dy.abs() * 0.9);
          if (_canStandAt(_playerX + nudge, _playerY, radius)) {
            _playerX += nudge;
            if (_canStandAt(_playerX, candidateY, radius)) {
              _playerY = candidateY;
              moved = true;
            }
          }
        }
      }
    }

    return moved;
  }

  bool _canStandAt(double x, double y, double radius) {
    final checks = [
      (x - radius, y - radius),
      (x + radius, y - radius),
      (x - radius, y + radius),
      (x + radius, y + radius),
    ];
    for (final (cx, cy) in checks) {
      final r = cy.floor();
      final c = cx.floor();
      if (!_level.isWalkable(r, c)) return false;
      // 3 elmas toplanmadıysa çıkış karesi kilitli kapı gibi durdurur ve uyarı verir
      if (_collectedDiamonds.length < 3 &&
          r == _level.exitPrincess.row &&
          c == _level.exitPrincess.col) {
        _notifyLockedDoor();
        return false;
      }
    }
    return true;
  }

  bool _isCellSafeAnchor(GridPos pos) {
    if (!_level.isWalkable(pos.row, pos.col)) return false;
    if (_level.isHazardTile(pos.row, pos.col)) return false;
    if (pos == _level.exitPrincess) return false;
    final hasSpike = _level.spikeTraps.any((s) => s.pos == pos);
    if (hasSpike) return false;
    final nearGuard = _level.patrolGuards.any((g) => g.waypoints.contains(pos));
    if (nearGuard) return false;
    return true;
  }

  void _notifyLockedDoor() {
    if (_lockedWarningCooldown > 0) return;
    _lockedWarningCooldown = 2.0;
    _swipeInput = Offset.zero;
    _showBanner(
      'Çıkmak için 3 elması da bulmalısın!',
      color: const Color(0xFFFFB74D),
      duration: 2.4,
    );
  }

  void _checkDiamondPickup() {
    for (final d in _level.diamonds) {
      if (_collectedDiamonds.contains(d)) continue;
      final dx = _playerX - (d.col + 0.5);
      final dy = _playerY - (d.row + 0.5);
      if (dx * dx + dy * dy <= 0.48 * 0.48) {
        _collectedDiamonds.add(d);
        widget.services.audio.playDiamondSfx();
        _spawnBurst(
          d.col + 0.5,
          d.row + 0.5,
          count: 24,
          primary: _world.diamondGlowColor,
          secondary: _world.accentColor,
        );

        if (_collectedDiamonds.length == 3) {
          // 3 elmas da toplandı -> çıkış kapısı parıltıyla açılır!
          _spawnBurst(
            _level.exitPrincess.col + 0.5,
            _level.exitPrincess.row + 0.5,
            count: 34,
            primary: _world.accentColor,
            secondary: Colors.white,
          );
          _showBanner(
            '3/3 Elmas Tamamlandı! Şato kapısı açıldı, ${_world.princessName} seni bekliyor!',
            color: _world.accentColor,
            duration: 3.2,
          );
        } else {
          _showBanner(
            'Elmas bulundu! (${_collectedDiamonds.length}/3)',
            color: _world.diamondGlowColor,
            duration: 1.5,
          );
        }

        // Aktif ipucu varsa yeni hedefe göre tazele
        if (_hintTimer > 0) {
          _activateFairyHint();
        }
      }
    }
  }

  void _checkPrincessGoal() {
    final dx = _playerX - (_level.exitPrincess.col + 0.5);
    final dy = _playerY - (_level.exitPrincess.row + 0.5);
    final distSq = dx * dx + dy * dy;

    if (_collectedDiamonds.length < 3) {
      if (distSq <= 0.92 * 0.92) {
        _notifyLockedDoor();
      }
      return;
    }

    if (distSq <= 0.52 * 0.52) {
      _handleLevelVictory();
    }
  }

  List<GuardRuntimePose> _computeGuardPoses() {
    final poses = <GuardRuntimePose>[];
    for (final g in _level.patrolGuards) {
      final pts = g.waypoints;
      if (pts.length < 2) continue;
      final segCount = pts.length - 1;
      final cycleLen = segCount * 2.0;
      final raw =
          (_elapsedSeconds * g.speedCellsPerSec + g.initialPhase * cycleLen) %
          cycleLen;
      final forward = raw <= segCount;
      final posOnPath = forward ? raw : (cycleLen - raw);
      final idx = posOnPath.floor().clamp(0, segCount - 1);
      final frac = posOnPath - idx;

      final a = pts[idx];
      final b = pts[idx + 1];
      final x = a.col + (b.col - a.col) * frac + 0.5;
      final y = a.row + (b.row - a.row) * frac + 0.5;
      final dirX = forward ? (b.col - a.col).toDouble() : (a.col - b.col).toDouble();

      poses.add(GuardRuntimePose(x: x, y: y, facingX: dirX.sign));
    }
    return poses;
  }

  void _checkHazardCollisions(List<GuardRuntimePose> guardPoses) {
    final curRow = _playerY.floor();
    final curCol = _playerX.floor();

    // 1. Tehlikeli büyülü alan karosu
    if (_level.isHazardTile(curRow, curCol)) {
      final dx = _playerX - (curCol + 0.5);
      final dy = _playerY - (curRow + 0.5);
      if (dx * dx + dy * dy <= 0.36 * 0.36) {
        _applyTrapDamage('Büyülü tuzağa bastın!');
        return;
      }
    }

    // 2. Aktif zemin dikenleri / büyülü bariyerler
    for (final trap in _level.spikeTraps) {
      if (!trap.isActiveAt(_elapsedSeconds)) continue;
      final dx = _playerX - (trap.pos.col + 0.5);
      final dy = _playerY - (trap.pos.row + 0.5);
      if (dx * dx + dy * dy <= 0.36 * 0.36) {
        _applyTrapDamage('Zemin dikenlerine takıldın!');
        return;
      }
    }

    // 3. Devriye gezen gölge muhafızlar
    for (final g in guardPoses) {
      final dx = _playerX - g.x;
      final dy = _playerY - g.y;
      if (dx * dx + dy * dy <= 0.46 * 0.46) {
        _applyTrapDamage('Gölge muhafıza yakalandın!');
        return;
      }
    }
  }

  void _applyTrapDamage(String reason) {
    widget.services.audio.playTrapDamageSfx();
    _hearts = math.max(0, _hearts - 1);
    _shakeSeconds = 0.34;
    _damageFlashSeconds = 0.32;
    _swipeInput = Offset.zero;

    _spawnBurst(
      _playerX,
      _playerY,
      count: 20,
      primary: _world.trapColor,
      secondary: const Color(0xFFFFD180),
    );

    if (_hearts <= 0) {
      _triggerGameOver(
        title: 'Canın Tükendi!',
        message: '$reason Tekrar dene ve tuzakları aşarak prensese ulaş!',
      );
      return;
    }

    // Güvenli noktaya geri al + 1.6 sn koruma kalkanı
    _playerX = _lastSafeCell.col + 0.5;
    _playerY = _lastSafeCell.row + 0.5;
    _invulnerableSeconds = 1.65;
    _showBanner(
      '$reason Kalan can: $_hearts',
      color: const Color(0xFFFF6E7F),
      duration: 2.0,
    );
  }

  Future<void> _handleLevelVictory() async {
    _isFinished = true;
    _touchInput = Offset.zero;
    _swipeInput = Offset.zero;

    widget.services.audio.playLevelCompleteSfx();
    _spawnBurst(
      _level.exitPrincess.col + 0.5,
      _level.exitPrincess.row + 0.5,
      count: 42,
      primary: _world.accentColor,
      secondary: _world.diamondGlowColor,
    );

    final stars = _level.calculateStars(
      remainingSeconds: _remainingSeconds,
      heartsLeft: _hearts,
    );
    await widget.services.progress.completeLevel(_level.levelNumber, stars);

    if (!mounted) return;

    // 10., 20., 30. veya 40. bölüm sonuysa doğrudan Sesli Masal Ekranına geç!
    final milestoneStory = StoriesData.storyForLevel(_level.levelNumber);
    if (milestoneStory != null) {
      await Future<void>.delayed(const Duration(milliseconds: 520));
      if (!mounted) return;
      widget.onOpenStory(milestoneStory);
      return;
    }

    _showVictoryDialog(stars);
  }

  void _triggerGameOver({required String title, required String message}) {
    _isFinished = true;
    _touchInput = Offset.zero;
    _swipeInput = Offset.zero;
    setState(() {});

    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.transparent,
        child: Container(
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                _world.vignetteColor.withValues(alpha: 0.96),
                const Color(0xF61B0E24),
              ],
            ),
            borderRadius: BorderRadius.circular(28),
            border: Border.all(
              color: const Color(0xFFFF6E7F).withValues(alpha: 0.85),
              width: 2.0,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.6),
                blurRadius: 24,
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 62,
                height: 62,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: const Color(0xFFFF5252).withValues(alpha: 0.22),
                  border: Border.all(color: const Color(0xFFFF7979), width: 2),
                ),
                child: const Icon(
                  Icons.hourglass_disabled_rounded,
                  color: Color(0xFFFF8A80),
                  size: 34,
                ),
              ),
              const SizedBox(height: 14),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                message,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white70,
                  fontSize: 13.5,
                  height: 1.45,
                ),
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () {
                        Navigator.of(ctx).pop();
                        Navigator.of(context).pop();
                      },
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.white,
                        side: const BorderSide(color: Colors.white38),
                        padding: const EdgeInsets.symmetric(vertical: 13),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(18),
                        ),
                      ),
                      child: const Text('Kapılar'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 2,
                    child: ElevatedButton.icon(
                      onPressed: () {
                        Navigator.of(ctx).pop();
                        _restartLevel();
                      },
                      icon: const Icon(Icons.replay_rounded),
                      label: const Text(
                        'Tekrar Dene',
                        style: TextStyle(fontWeight: FontWeight.w800),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _world.primaryColor,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 13),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(18),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showVictoryDialog(int stars) {
    final hasNext = _level.levelNumber < 40;
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.transparent,
        child: Container(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                _world.vignetteColor.withValues(alpha: 0.96),
                _world.primaryColor.withValues(alpha: 0.45),
                const Color(0xF6170E2B),
              ],
            ),
            borderRadius: BorderRadius.circular(30),
            border: Border.all(color: _world.accentColor, width: 2.2),
            boxShadow: [
              BoxShadow(
                color: _world.accentColor.withValues(alpha: 0.35),
                blurRadius: 26,
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Level ${_level.levelNumber} Tamamlandı!',
                style: TextStyle(
                  color: _world.accentColor,
                  fontSize: 13.5,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.6,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '${_world.princessName} Kurtarıldı!',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 21,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 10),
              LivingPrincessWidget(
                world: _world,
                width: 112,
                height: 146,
                showNameBadge: false,
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(3, (i) {
                  final earned = i < stars;
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: Icon(
                      Icons.star_rounded,
                      size: 36,
                      color: earned
                          ? const Color(0xFFFFD864)
                          : Colors.white24,
                    ),
                  );
                }),
              ),
              const SizedBox(height: 6),
              Text(
                'Kalan Süre: ${_remainingSeconds.ceil()} sn  •  3/3 Elmas',
                style: const TextStyle(
                  color: Colors.white70,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 18),
              if (hasNext)
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: () {
                      Navigator.of(ctx).pop();
                      widget.onOpenLevel(_level.levelNumber + 1);
                    },
                    icon: const Icon(Icons.arrow_forward_rounded),
                    label: Text(
                      'Sonraki Kapı • Level ${_level.levelNumber + 1}',
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 15,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _world.primaryColor,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(18),
                      ),
                    ),
                  ),
                ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () {
                        Navigator.of(ctx).pop();
                        _restartLevel();
                      },
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.white,
                        side: const BorderSide(color: Colors.white38),
                        padding: const EdgeInsets.symmetric(vertical: 11),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      child: const Text('Tekrar Oyna'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () {
                        Navigator.of(ctx).pop();
                        Navigator.of(context).pop();
                      },
                      style: OutlinedButton.styleFrom(
                        foregroundColor: _world.accentColor,
                        side: BorderSide(
                          color: _world.accentColor.withValues(alpha: 0.7),
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 11),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      child: const Text('Şato Kapıları'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _activateFairyHint() {
    final curPos = GridPos(_playerY.floor(), _playerX.floor());
    GridPos target;
    if (_collectedDiamonds.length < 3) {
      final remaining = _level.diamonds
          .where((d) => !_collectedDiamonds.contains(d))
          .toList();
      remaining.sort(
        (a, b) => curPos.manhattanTo(a).compareTo(curPos.manhattanTo(b)),
      );
      target = remaining.first;
    } else {
      target = _level.exitPrincess;
    }

    final path = LevelsRepository.findShortestPath(
      _level,
      curPos,
      target,
      avoidHazards: true,
    );
    if (path.isNotEmpty) {
      setState(() {
        _hintPath = path;
        _hintTimer = 4.5;
      });
    }
  }

  void _spawnBurst(
    double gx,
    double gy, {
    required int count,
    required Color primary,
    required Color secondary,
  }) {
    for (int i = 0; i < count; i++) {
      final angle = _rng.nextDouble() * 2.0 * math.pi;
      final speed = 1.2 + _rng.nextDouble() * 3.4;
      final life = 0.35 + _rng.nextDouble() * 0.45;
      _particles.add(
        MazeBurstParticle(
          x: gx,
          y: gy,
          vx: math.cos(angle) * speed,
          vy: math.sin(angle) * speed,
          life: life,
          maxLife: life,
          size: 2.5 + _rng.nextDouble() * 3.8,
          color: i.isEven ? primary : secondary,
        ),
      );
    }
  }

  void _updateParticles(double dt) {
    for (int i = _particles.length - 1; i >= 0; i--) {
      final p = _particles[i];
      p.life -= dt;
      if (p.life <= 0) {
        _particles.removeAt(i);
      } else {
        p.x += p.vx * dt;
        p.y += p.vy * dt;
        p.vx *= 0.94;
        p.vy *= 0.94;
      }
    }
  }

  void _showBanner(
    String text, {
    required Color color,
    double duration = 2.0,
  }) {
    setState(() {
      _bannerText = text;
      _bannerColor = color;
      _bannerTimer = duration;
    });
  }

  void _handleSwipeEnd(DragEndDetails details) {
    final v = details.velocity.pixelsPerSecond;
    if (v.distance < 110) return;
    if (v.dx.abs() > v.dy.abs()) {
      _swipeInput = Offset(v.dx > 0 ? 1.0 : -1.0, 0.0);
    } else {
      _swipeInput = Offset(0.0, v.dy > 0 ? 1.0 : -1.0);
    }
  }

  @override
  Widget build(BuildContext context) {
    final guardPoses = _computeGuardPoses();
    final lowTime = _remainingSeconds <= 10.0;
    final shakeX = _shakeSeconds > 0
        ? math.sin(_elapsedSeconds * 55) * 6.0 * (_shakeSeconds / 0.34)
        : 0.0;
    final shakeY = _shakeSeconds > 0
        ? math.cos(_elapsedSeconds * 48) * 5.0 * (_shakeSeconds / 0.34)
        : 0.0;

    return KeyboardListener(
      focusNode: _keyboardFocusNode,
      autofocus: true,
      onKeyEvent: (event) {
        if (event is KeyDownEvent) {
          widget.services.audio.handleUserInteraction();
          _pressedKeys.add(event.logicalKey);
          _swipeInput = Offset.zero;
        } else if (event is KeyUpEvent) {
          _pressedKeys.remove(event.logicalKey);
        }
      },
      child: Scaffold(
        body: MagicalBackground(
          world: _world,
          forGameplay: true,
          ambientIntensity: 0.72,
          child: SafeArea(
            child: Stack(
              children: [
                Column(
                  children: [
                    // ÜST HUD ÇUBUĞU: Geri, Level, Canlar, Süre, Elmas Sayacı (0/3..3/3), Ses Butonu
                    _buildHudBar(lowTime),

                    // Ana 2D Labirent Sahnesi
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(10, 4, 10, 4),
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onPanEnd: _handleSwipeEnd,
                          child: Transform.translate(
                            offset: Offset(shakeX, shakeY),
                            child: CustomPaint(
                              painter: MazeCanvasPainter(
                                level: _level,
                                world: _world,
                                elapsedSeconds: _elapsedSeconds,
                                playerX: _playerX,
                                playerY: _playerY,
                                facingAngle: _facingAngle,
                                isMoving: _currentMoveVector().distance > 0.05,
                                invulnerableSeconds: _invulnerableSeconds,
                                collectedDiamonds: _collectedDiamonds,
                                guards: guardPoses,
                                particles: _particles,
                                hintPath: _hintPath,
                                trailPoints: _trailPoints,
                                diamondImage: _diamondImage,
                                princessImage: _princessImage,
                              ),
                              size: Size.infinite,
                            ),
                          ),
                        ),
                      ),
                    ),

                    // ALT HİBRİT KONTROL PANELİ (Sanal Joystick / Yön Tuşları + Peri Işığı)
                    ListenableBuilder(
                      listenable: widget.services.progress,
                      builder: (context, _) {
                        return MazeControlPanel(
                          world: _world,
                          useJoystick: widget.services.progress.useJoystick,
                          hintActive: _hintTimer > 0,
                          onDirectionChanged: (dir) {
                            _touchInput = dir;
                            if (dir != Offset.zero) _swipeInput = Offset.zero;
                          },
                          onToggleControlMode: () {
                            widget.services.progress.setUseJoystick(
                              !widget.services.progress.useJoystick,
                            );
                          },
                          onHintPressed: _activateFairyHint,
                          onRestartPressed: _restartLevel,
                        );
                      },
                    ),
                  ],
                ),

                // Hasar kırmızı kenar parlaması
                if (_damageFlashSeconds > 0)
                  IgnorePointer(
                    child: Container(
                      decoration: BoxDecoration(
                        border: Border.all(
                          color: Colors.redAccent.withValues(
                            alpha: (_damageFlashSeconds / 0.32).clamp(0.0, 0.7),
                          ),
                          width: 10,
                        ),
                      ),
                    ),
                  ),

                // Animasyonlu üst bilgi / kilit uyarısı bannerı
                if (_bannerText != null)
                  Positioned(
                    top: 66,
                    left: 18,
                    right: 18,
                    child: IgnorePointer(
                      child: AnimatedOpacity(
                        duration: const Duration(milliseconds: 220),
                        opacity: _bannerText != null ? 1.0 : 0.0,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xEA1B102E),
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(color: _bannerColor, width: 1.8),
                            boxShadow: [
                              BoxShadow(
                                color: _bannerColor.withValues(alpha: 0.45),
                                blurRadius: 16,
                              ),
                            ],
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.auto_awesome,
                                color: _bannerColor,
                                size: 18,
                              ),
                              const SizedBox(width: 8),
                              Flexible(
                                child: Text(
                                  _bannerText!,
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w800,
                                    fontSize: 13,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHudBar(bool lowTime) {
    final diamondsCount = _collectedDiamonds.length;
    return Padding(
      padding: const EdgeInsets.fromLTRB(10, 8, 10, 4),
      child: Row(
        children: [
          // Geri butonu
          Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: () => Navigator.of(context).pop(),
              borderRadius: BorderRadius.circular(20),
              child: Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.black.withValues(alpha: 0.48),
                  border: Border.all(
                    color: _world.accentColor.withValues(alpha: 0.7),
                  ),
                ),
                child: const Icon(
                  Icons.arrow_back_rounded,
                  color: Colors.white,
                  size: 20,
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),

          // Orta HUD kapsülü: Level + Canlar + Süre + 3 Elmas Sayacı
          Expanded(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.50),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: _world.accentColor.withValues(alpha: 0.65),
                  width: 1.2,
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  // Level & Canlar
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Level ${_level.levelNumber}',
                        style: TextStyle(
                          color: _world.accentColor,
                          fontWeight: FontWeight.w900,
                          fontSize: 12.5,
                        ),
                      ),
                      Row(
                        children: List.generate(_level.maxHearts, (i) {
                          return Icon(
                            i < _hearts
                                ? Icons.favorite_rounded
                                : Icons.favorite_border_rounded,
                            size: 14,
                            color: i < _hearts
                                ? const Color(0xFFFF5C8A)
                                : Colors.white30,
                          );
                        }),
                      ),
                    ],
                  ),

                  // Geri Sayım Süre Sayacı
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: lowTime
                          ? Colors.redAccent.withValues(alpha: 0.35)
                          : Colors.white.withValues(alpha: 0.09),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: lowTime ? Colors.redAccent : Colors.white24,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.timer_rounded,
                          size: 15,
                          color: lowTime
                              ? const Color(0xFFFF8A80)
                              : _world.accentColor,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          '${_remainingSeconds.ceil()}s',
                          style: TextStyle(
                            color: lowTime
                                ? const Color(0xFFFF8A80)
                                : Colors.white,
                            fontWeight: FontWeight.w900,
                            fontSize: 13.5,
                          ),
                        ),
                      ],
                    ),
                  ),

                  // 3 Elmas Sayacı (0/3 .. 3/3 o dünyanın elmas rengi ve görseliyle)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: _world.diamondGlowColor.withValues(
                        alpha: diamondsCount == 3 ? 0.34 : 0.16,
                      ),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: _world.diamondGlowColor.withValues(alpha: 0.9),
                        width: 1.3,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        GlowingDiamondBadge(
                          world: _world,
                          size: 22,
                          animate: diamondsCount == 3,
                        ),
                        const SizedBox(width: 5),
                        Text(
                          '$diamondsCount/3',
                          style: TextStyle(
                            color: diamondsCount == 3
                                ? _world.accentColor
                                : Colors.white,
                            fontWeight: FontWeight.w900,
                            fontSize: 13.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(width: 8),

          // Sağ üstte Müzik / Ses Aç-Kapat Butonu
          AudioToggleButton(
            services: widget.services,
            accentColor: _world.accentColor,
          ),
        ],
      ),
    );
  }
}
