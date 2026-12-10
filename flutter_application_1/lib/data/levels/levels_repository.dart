import 'dart:collection';
import 'dart:math' as math;

import '../../models/level_data.dart';
import '../../models/world_theme_data.dart';
import '../../themes/app_themes.dart';

/// 40 bölümün tamamını sabit tohumla (deterministik) ve %100 çözülebilirlik
/// garantisiyle üreten bölüm deposu.
class LevelsRepository {
  LevelsRepository._();

  static final List<LevelData> _cachedLevels = List<LevelData>.generate(
    40,
    (index) => _generateLevel(index + 1),
    growable: false,
  );

  static List<LevelData> get allLevels => _cachedLevels;

  static LevelData getLevel(int levelNumber) {
    return _cachedLevels[(levelNumber - 1).clamp(0, 39)];
  }

  static List<LevelData> levelsForWorld(WorldId worldId) {
    return _cachedLevels.where((l) => l.worldId == worldId).toList();
  }

  /// İki kare arasındaki en kısa yolu BFS ile bulur (Peri Işığı ipucu ve
  /// çözülebilirlik doğrulaması için).
  static List<GridPos> findShortestPath(
    LevelData level,
    GridPos from,
    GridPos to, {
    bool avoidHazards = true,
  }) {
    return _bfsPath(
      grid: level.grid,
      rows: level.rows,
      cols: level.cols,
      from: from,
      to: to,
      avoidHazards: avoidHazards,
    );
  }

  static LevelData _generateLevel(int levelNumber) {
    final world = AppThemes.worldForLevel(levelNumber);
    final withinWorld = (levelNumber - 1) % 10; // 0..9
    final rng = math.Random(104729 * levelNumber + 7919 * world.worldNumber);

    // Dikey (portrait) ekrana tam oturan, dünya ve bölümle büyüyen tek sayılı matrisler
    final (int rows, int cols) = _dimensionsForLevel(levelNumber);
    final grid = List<List<MazeCellType>>.generate(
      rows,
      (_) => List<MazeCellType>.filled(cols, MazeCellType.wall),
    );

    // 1. Recursive Backtracker ile temel mükemmel labirent
    const start = GridPos(1, 1);
    final visited = <GridPos>{start};
    final stack = <GridPos>[start];
    grid[start.row][start.col] = MazeCellType.path;

    const stepDirs = <GridPos>[
      GridPos(-2, 0),
      GridPos(2, 0),
      GridPos(0, -2),
      GridPos(0, 2),
    ];

    while (stack.isNotEmpty) {
      final current = stack.last;
      final neighbors = <GridPos>[];
      for (final d in stepDirs) {
        final nr = current.row + d.row;
        final nc = current.col + d.col;
        if (nr > 0 && nr < rows - 1 && nc > 0 && nc < cols - 1) {
          final next = GridPos(nr, nc);
          if (!visited.contains(next)) {
            neighbors.add(next);
          }
        }
      }
      if (neighbors.isEmpty) {
        stack.removeLast();
      } else {
        final chosen = neighbors[rng.nextInt(neighbors.length)];
        final wallRow = (current.row + chosen.row) ~/ 2;
        final wallCol = (current.col + chosen.col) ~/ 2;
        grid[wallRow][wallCol] = MazeCellType.path;
        grid[chosen.row][chosen.col] = MazeCellType.path;
        visited.add(chosen);
        stack.add(chosen);
      }
    }

    // 2. Kontrollü döngü (braiding) açma: devriye gölgelerden kaçış yolları sağlar
    final braidRate = 0.16 + (world.worldNumber - 1) * 0.025;
    for (int r = 1; r < rows - 1; r += 2) {
      for (int c = 1; c < cols - 1; c += 2) {
        int openDirs = 0;
        final closedWalls = <GridPos>[];
        for (final d in const [
          GridPos(-1, 0),
          GridPos(1, 0),
          GridPos(0, -1),
          GridPos(0, 1),
        ]) {
          final wr = r + d.row;
          final wc = c + d.col;
          final nr = r + d.row * 2;
          final nc = c + d.col * 2;
          if (nr <= 0 || nr >= rows - 1 || nc <= 0 || nc >= cols - 1) {
            continue;
          }
          if (grid[wr][wc] == MazeCellType.path) {
            openDirs++;
          } else {
            closedWalls.add(GridPos(wr, wc));
          }
        }
        if (openDirs == 1 && closedWalls.isNotEmpty && rng.nextDouble() < braidRate) {
          final wall = closedWalls[rng.nextInt(closedWalls.length)];
          grid[wall.row][wall.col] = MazeCellType.path;
        }
      }
    }

    // 3. BFS mesafe haritası ile Prenses (çıkış) konumunu en uzak köşeye yerleştir
    final distances = _bfsDistances(grid, rows, cols, start);
    GridPos exitPrincess = GridPos(rows - 2, cols - 2);
    int bestExitDist = -1;
    for (final entry in distances.entries) {
      final p = entry.key;
      if (p == start) continue;
      // Tercihen alt yarıda ve en uzak odalardan biri
      final score = entry.value * 2 + p.row + p.col;
      if (p.row.isOdd && p.col.isOdd && score > bestExitDist) {
        bestExitDist = score;
        exitPrincess = p;
      }
    }

    grid[start.row][start.col] = MazeCellType.start;
    grid[exitPrincess.row][exitPrincess.col] = MazeCellType.exitPrincess;

    // 4. Labirentin 3 farklı köşesine tam 3 adet elmas yerleştir
    final candidates = distances.keys
        .where((p) => p != start && p != exitPrincess && p.manhattanTo(start) >= 3)
        .toList();
    final diamonds = <GridPos>[];
    final anchors = <GridPos>[start, exitPrincess];

    for (int dIndex = 0; dIndex < 3; dIndex++) {
      GridPos? bestDiamond;
      int bestScore = -1;
      for (final p in candidates) {
        if (diamonds.contains(p)) continue;
        int minDistToAnchor = 9999;
        for (final a in anchors) {
          final dist = p.manhattanTo(a);
          if (dist < minDistToAnchor) minDistToAnchor = dist;
        }
        final bfsD = distances[p] ?? 0;
        final score = minDistToAnchor * 4 + (bfsD % 9) + (p.row.isOdd && p.col.isOdd ? 2 : 0);
        if (score > bestScore) {
          bestScore = score;
          bestDiamond = p;
        }
      }
      if (bestDiamond != null) {
        diamonds.add(bestDiamond);
        anchors.add(bestDiamond);
      }
    }

    // Güvenlik ağı: herhangi bir uç durumda daima tam 3 elmas garanti edilir
    if (diamonds.length < 3) {
      for (final p in distances.keys) {
        if (p != start && p != exitPrincess && !diamonds.contains(p)) {
          diamonds.add(p);
          if (diamonds.length == 3) break;
        }
      }
    }

    // 5. Tehlikeli büyülü alanlar (hazard tiles): yalnızca tüm hedeflere güvenli
    // ulaşım bozulmuyorsa yerleştirilir.
    final targetHazards = _hazardCountForLevel(world.worldNumber, withinWorld);
    final hazardCandidates = distances.keys
        .where(
          (p) =>
              p != start &&
              p != exitPrincess &&
              !diamonds.contains(p) &&
              p.manhattanTo(start) >= 3 &&
              p.manhattanTo(exitPrincess) >= 2,
        )
        .toList()
      ..shuffle(rng);

    int placedHazards = 0;
    for (final p in hazardCandidates) {
      if (placedHazards >= targetHazards) break;
      grid[p.row][p.col] = MazeCellType.hazardTile;
      if (_allObjectivesSafelyReachable(
        grid: grid,
        rows: rows,
        cols: cols,
        start: start,
        exitPrincess: exitPrincess,
        diamonds: diamonds,
      )) {
        placedHazards++;
      } else {
        grid[p.row][p.col] = MazeCellType.path;
      }
    }

    // 6. Koridorlarda devriye gezen gölge muhafızları
    final targetGuards = _guardCountForLevel(world.worldNumber, withinWorld);
    final patrolGuards = _buildPatrolGuards(
      grid: grid,
      rows: rows,
      cols: cols,
      start: start,
      exitPrincess: exitPrincess,
      worldNumber: world.worldNumber,
      withinWorld: withinWorld,
      targetCount: targetGuards,
      rng: rng,
    );

    final guardBusyCells = <GridPos>{
      for (final g in patrolGuards) ...g.waypoints,
    };

    // 7. Açılıp kapanan zemin dikenleri / büyülü bariyerler
    final targetSpikes = _spikeCountForLevel(world.worldNumber, withinWorld);
    final spikeCandidates = distances.keys
        .where(
          (p) =>
              grid[p.row][p.col] == MazeCellType.path &&
              p != start &&
              p != exitPrincess &&
              !diamonds.contains(p) &&
              !guardBusyCells.contains(p) &&
              p.manhattanTo(start) >= 2,
        )
        .toList()
      ..shuffle(rng);

    final spikeTraps = <SpikeTrapData>[];
    final basePeriod = (3.1 - (world.worldNumber - 1) * 0.28 - withinWorld * 0.03)
        .clamp(1.95, 3.2);
    final activeRatio = (0.35 + (world.worldNumber - 1) * 0.03).clamp(0.34, 0.46);

    for (final p in spikeCandidates) {
      if (spikeTraps.length >= targetSpikes) break;
      final tooClose = spikeTraps.any((s) => s.pos.manhattanTo(p) < 2);
      if (tooClose) continue;
      spikeTraps.add(
        SpikeTrapData(
          pos: p,
          periodSeconds: basePeriod + rng.nextDouble() * 0.55,
          activeRatio: activeRatio,
          phaseOffset: rng.nextDouble() * basePeriod,
        ),
      );
    }

    return LevelData(
      levelNumber: levelNumber,
      worldId: world.id,
      rows: rows,
      cols: cols,
      grid: grid,
      start: start,
      exitPrincess: exitPrincess,
      diamonds: List<GridPos>.unmodifiable(diamonds),
      spikeTraps: List<SpikeTrapData>.unmodifiable(spikeTraps),
      patrolGuards: List<PatrolGuardData>.unmodifiable(patrolGuards),
      timeLimitSeconds: world.timeLimitSeconds,
    );
  }

  static (int rows, int cols) _dimensionsForLevel(int levelNumber) {
    if (levelNumber <= 2) return (11, 9);
    if (levelNumber <= 6) return (13, 9);
    if (levelNumber <= 10) return (13, 11);
    if (levelNumber <= 14) return (15, 11);
    if (levelNumber <= 20) return (15, 13);
    if (levelNumber <= 25) return (17, 13);
    if (levelNumber <= 30) return (17, 15);
    if (levelNumber <= 35) return (19, 15);
    return (21, 15);
  }

  static int _spikeCountForLevel(int worldNumber, int withinWorld) {
    switch (worldNumber) {
      case 1:
        return withinWorld == 0 ? 1 : 2 + (withinWorld ~/ 3); // 1..5
      case 2:
        return 4 + (withinWorld ~/ 2); // 4..8
      case 3:
        return 6 + (withinWorld ~/ 2); // 6..10
      default:
        return 8 + (withinWorld ~/ 2); // 8..12
    }
  }

  static int _guardCountForLevel(int worldNumber, int withinWorld) {
    switch (worldNumber) {
      case 1:
        return withinWorld == 0 ? 0 : (withinWorld < 6 ? 1 : 2);
      case 2:
        return withinWorld < 5 ? 2 : 3;
      case 3:
        return withinWorld < 5 ? 3 : 4;
      default:
        return withinWorld < 5 ? 4 : 5;
    }
  }

  static int _hazardCountForLevel(int worldNumber, int withinWorld) {
    switch (worldNumber) {
      case 1:
        return withinWorld < 3 ? 0 : (withinWorld < 7 ? 1 : 2);
      case 2:
        return 2 + (withinWorld ~/ 4);
      case 3:
        return 3 + (withinWorld ~/ 4);
      default:
        return 4 + (withinWorld ~/ 3);
    }
  }

  static List<PatrolGuardData> _buildPatrolGuards({
    required List<List<MazeCellType>> grid,
    required int rows,
    required int cols,
    required GridPos start,
    required GridPos exitPrincess,
    required int worldNumber,
    required int withinWorld,
    required int targetCount,
    required math.Random rng,
  }) {
    if (targetCount <= 0) return const [];

    final segments = <List<GridPos>>[];

    bool isGuardSafe(int r, int c) {
      if (r <= 0 || r >= rows - 1 || c <= 0 || c >= cols - 1) return false;
      final cell = grid[r][c];
      if (cell != MazeCellType.path) return false;
      final pos = GridPos(r, c);
      if (pos.manhattanTo(start) <= 2) return false;
      if (pos == exitPrincess) return false;
      return true;
    }

    // Yatay koridor segmentleri
    for (int r = 1; r < rows - 1; r++) {
      int c = 1;
      while (c < cols - 1) {
        if (isGuardSafe(r, c)) {
          final seg = <GridPos>[];
          while (c < cols - 1 && isGuardSafe(r, c) && seg.length < 5) {
            seg.add(GridPos(r, c));
            c++;
          }
          if (seg.length >= 3) segments.add(seg);
        } else {
          c++;
        }
      }
    }

    // Dikey koridor segmentleri
    for (int c = 1; c < cols - 1; c++) {
      int r = 1;
      while (r < rows - 1) {
        if (isGuardSafe(r, c)) {
          final seg = <GridPos>[];
          while (r < rows - 1 && isGuardSafe(r, c) && seg.length < 5) {
            seg.add(GridPos(r, c));
            r++;
          }
          if (seg.length >= 3) segments.add(seg);
        } else {
          r++;
        }
      }
    }

    segments.shuffle(rng);

    final chosen = <PatrolGuardData>[];
    final usedCells = <GridPos>{};
    final baseSpeed = 1.35 + (worldNumber - 1) * 0.32 + withinWorld * 0.04;

    for (final seg in segments) {
      if (chosen.length >= targetCount) break;
      final overlaps = seg.any((p) => usedCells.contains(p));
      if (overlaps) continue;
      usedCells.addAll(seg);
      chosen.add(
        PatrolGuardData(
          waypoints: List<GridPos>.unmodifiable(seg),
          speedCellsPerSec: baseSpeed + rng.nextDouble() * 0.25,
          initialPhase: rng.nextDouble(),
        ),
      );
    }

    return chosen;
  }

  static Map<GridPos, int> _bfsDistances(
    List<List<MazeCellType>> grid,
    int rows,
    int cols,
    GridPos start,
  ) {
    final dist = <GridPos, int>{start: 0};
    final queue = Queue<GridPos>()..add(start);

    while (queue.isNotEmpty) {
      final cur = queue.removeFirst();
      final curDist = dist[cur]!;
      for (final d in const [
        GridPos(-1, 0),
        GridPos(1, 0),
        GridPos(0, -1),
        GridPos(0, 1),
      ]) {
        final nr = cur.row + d.row;
        final nc = cur.col + d.col;
        if (nr < 0 || nr >= rows || nc < 0 || nc >= cols) continue;
        if (grid[nr][nc] == MazeCellType.wall) continue;
        final next = GridPos(nr, nc);
        if (!dist.containsKey(next)) {
          dist[next] = curDist + 1;
          queue.add(next);
        }
      }
    }
    return dist;
  }

  static bool _allObjectivesSafelyReachable({
    required List<List<MazeCellType>> grid,
    required int rows,
    required int cols,
    required GridPos start,
    required GridPos exitPrincess,
    required List<GridPos> diamonds,
  }) {
    final visited = <GridPos>{start};
    final queue = Queue<GridPos>()..add(start);

    while (queue.isNotEmpty) {
      final cur = queue.removeFirst();
      for (final d in const [
        GridPos(-1, 0),
        GridPos(1, 0),
        GridPos(0, -1),
        GridPos(0, 1),
      ]) {
        final nr = cur.row + d.row;
        final nc = cur.col + d.col;
        if (nr < 0 || nr >= rows || nc < 0 || nc >= cols) continue;
        final cell = grid[nr][nc];
        if (cell == MazeCellType.wall || cell == MazeCellType.hazardTile) {
          continue;
        }
        final next = GridPos(nr, nc);
        if (visited.add(next)) {
          queue.add(next);
        }
      }
    }

    if (!visited.contains(exitPrincess)) return false;
    for (final d in diamonds) {
      if (!visited.contains(d)) return false;
    }
    return true;
  }

  static List<GridPos> _bfsPath({
    required List<List<MazeCellType>> grid,
    required int rows,
    required int cols,
    required GridPos from,
    required GridPos to,
    required bool avoidHazards,
  }) {
    if (from == to) return [from];
    final parent = <GridPos, GridPos?>{from: null};
    final queue = Queue<GridPos>()..add(from);

    while (queue.isNotEmpty) {
      final cur = queue.removeFirst();
      if (cur == to) {
        final path = <GridPos>[];
        GridPos? node = to;
        while (node != null) {
          path.add(node);
          node = parent[node];
        }
        return path.reversed.toList();
      }
      for (final d in const [
        GridPos(-1, 0),
        GridPos(1, 0),
        GridPos(0, -1),
        GridPos(0, 1),
      ]) {
        final nr = cur.row + d.row;
        final nc = cur.col + d.col;
        if (nr < 0 || nr >= rows || nc < 0 || nc >= cols) continue;
        final cell = grid[nr][nc];
        if (cell == MazeCellType.wall) continue;
        if (avoidHazards && cell == MazeCellType.hazardTile) continue;
        final next = GridPos(nr, nc);
        if (!parent.containsKey(next)) {
          parent[next] = cur;
          queue.add(next);
        }
      }
    }

    return const [];
  }
}
