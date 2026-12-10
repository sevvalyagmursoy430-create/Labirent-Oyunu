import 'world_theme_data.dart';

/// Labirent matrisindeki tek bir kare koordinatı.
class GridPos {
  const GridPos(this.row, this.col);

  final int row;
  final int col;

  int manhattanTo(GridPos other) =>
      (row - other.row).abs() + (col - other.col).abs();

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is GridPos && row == other.row && col == other.col;

  @override
  int get hashCode => Object.hash(row, col);

  @override
  String toString() => 'GridPos($row, $col)';
}

/// Labirent karesi tipleri.
enum MazeCellType {
  wall,
  path,
  start,
  exitPrincess,
  hazardTile,
}

/// Belirli aralıklarla açılıp kapanan zemin dikenleri / büyülü bariyerler.
class SpikeTrapData {
  const SpikeTrapData({
    required this.pos,
    required this.periodSeconds,
    required this.activeRatio,
    required this.phaseOffset,
  });

  final GridPos pos;
  final double periodSeconds;
  final double activeRatio;
  final double phaseOffset;

  /// Verilen zaman için faz değeri [0.0, 1.0).
  double phaseAt(double elapsedSeconds) {
    final raw = ((elapsedSeconds + phaseOffset) % periodSeconds) / periodSeconds;
    return raw < 0 ? raw + 1.0 : raw;
  }

  /// Diken/bariyer şu anda hasar verici aktif durumda mı?
  bool isActiveAt(double elapsedSeconds) {
    return phaseAt(elapsedSeconds) < activeRatio;
  }

  /// Açılmadan hemen önce uyarı parıltısı veriyor mu?
  bool isWarningAt(double elapsedSeconds) {
    final p = phaseAt(elapsedSeconds);
    return p >= 0.80 && p < 1.0;
  }
}

/// Koridorlarda devriye gezen tehlikeli gölge / kara şövalye muhafızı.
class PatrolGuardData {
  const PatrolGuardData({
    required this.waypoints,
    required this.speedCellsPerSec,
    required this.initialPhase,
  });

  /// Gidip geldiği koridor noktaları (en az 2 nokta).
  final List<GridPos> waypoints;
  final double speedCellsPerSec;
  final double initialPhase;
}

/// Tek bir oyun bölümünün (Level 1..40) tam veri tanımı.
class LevelData {
  const LevelData({
    required this.levelNumber,
    required this.worldId,
    required this.rows,
    required this.cols,
    required this.grid,
    required this.start,
    required this.exitPrincess,
    required this.diamonds,
    required this.spikeTraps,
    required this.patrolGuards,
    required this.timeLimitSeconds,
    this.maxHearts = 3,
  });

  final int levelNumber;
  final WorldId worldId;
  final int rows;
  final int cols;
  final List<List<MazeCellType>> grid;
  final GridPos start;
  final GridPos exitPrincess;

  /// Her bölümde toplanması zorunlu tam 3 elmas konumu.
  final List<GridPos> diamonds;
  final List<SpikeTrapData> spikeTraps;
  final List<PatrolGuardData> patrolGuards;
  final int timeLimitSeconds;
  final int maxHearts;

  bool isWalkable(int row, int col) {
    if (row < 0 || row >= rows || col < 0 || col >= cols) return false;
    return grid[row][col] != MazeCellType.wall;
  }

  bool isHazardTile(int row, int col) {
    if (row < 0 || row >= rows || col < 0 || col >= cols) return false;
    return grid[row][col] == MazeCellType.hazardTile;
  }

  /// Kalan süre ve cana göre 1..3 yıldız puanını hesaplar.
  int calculateStars({required double remainingSeconds, required int heartsLeft}) {
    final ratio = remainingSeconds / timeLimitSeconds;
    if (ratio >= 0.45 && heartsLeft >= maxHearts) {
      return 3;
    }
    if (ratio >= 0.22 && heartsLeft >= 2) {
      return 2;
    }
    return 1;
  }
}
