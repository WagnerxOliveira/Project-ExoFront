import 'dart:typed_data';

import '../math/fix32.dart';

/// Zero-GC typed-data scratch workspace for [FlowFieldGrid.compute].
/// Shared across all flow fields belonging to a single `SimulationWorld` so zero
/// mutable global `static` arrays are used while keeping `0` heap allocations per tick.
class FlowFieldScratch {
  Int32List queue;
  Int32List inQueueStamp;
  Int32List integration;
  int stampGen = 0;

  FlowFieldScratch({int initialCells = 2688})
      : queue = Int32List(_nextPow2(initialCells * 2, 4096)),
        inQueueStamp = Int32List(initialCells < 256 ? 256 : initialCells),
        integration = Int32List(initialCells < 256 ? 256 : initialCells);

  static int _nextPow2(int minCap, int floorCap) {
    var cap = floorCap;
    while (cap < minCap) {
      cap <<= 1;
    }
    return cap;
  }

  int nextStampFor(int totalCells) {
    if (queue.length < totalCells * 2) {
      queue = Int32List(_nextPow2(totalCells * 2, 4096));
    }
    if (inQueueStamp.length < totalCells) {
      inQueueStamp = Int32List(totalCells);
    }
    if (integration.length < totalCells) {
      integration = Int32List(totalCells);
    }
    stampGen = (stampGen + 1) & 0x3FFFFFFF;
    if (stampGen == 0) {
      inQueueStamp.fillRange(0, inQueueStamp.length, 0);
      stampGen = 1;
    }
    return stampGen;
  }
}

/// Deterministic grid-based Flow Field pathfinder.
/// Computes an Integration Field from a goal cell and derives fixed-point
/// movement vectors shared by entire squads in O(1) lookup time per unit.
class FlowFieldGrid {
  static const int impassableCost = 255;
  static const int unreachableIntegration = 0x3FFFFFFF;

  /// Precomputed 1 / sqrt(2) in Q16.16 (46341 / 65536 = 0.7071075).
  static const int diagRaw = 46341;

  static final Int32List _dx8 =
      Int32List.fromList(const <int>[0, 1, 0, -1, 1, 1, -1, -1]);
  static final Int32List _dy8 =
      Int32List.fromList(const <int>[-1, 0, 1, 0, -1, 1, 1, -1]);
  static final Int32List _stepCost8 =
      Int32List.fromList(const <int>[10, 10, 10, 10, 14, 14, 14, 14]);
  static final Int32List _emptyDirs = Int32List(0);

  final int width;
  final int height;
  final Uint8List costs;
  Int32List dirXRaw = _emptyDirs;
  Int32List dirYRaw = _emptyDirs;
  final FlowFieldScratch _scratch;

  int rawGoalCellX = -1;
  int rawGoalCellY = -1;
  int targetCellX = -1;
  int targetCellY = -1;

  FlowFieldGrid({
    required this.width,
    required this.height,
    Uint8List? sharedCosts,
    FlowFieldScratch? sharedScratch,
  })  : costs = sharedCosts ??
            (Uint8List(width * height)..fillRange(0, width * height, 1)),
        _scratch =
            sharedScratch ?? FlowFieldScratch(initialCells: width * height);

  bool inBounds(int cx, int cy) =>
      cx >= 0 && cx < width && cy >= 0 && cy < height;

  int index(int cx, int cy) => cy * width + cx;

  bool isBlocked(int cx, int cy) =>
      !inBounds(cx, cy) || costs[index(cx, cy)] == impassableCost;

  void setBlockedRect(int minX, int minY, int maxX, int maxY,
      {bool blocked = true}) {
    final x0 = minX < 0 ? 0 : minX;
    final y0 = minY < 0 ? 0 : minY;
    final x1 = maxX >= width ? width - 1 : maxX;
    final y1 = maxY >= height ? height - 1 : maxY;
    final value = blocked ? impassableCost : 1;
    for (var y = y0; y <= y1; y++) {
      for (var x = x0; x <= x1; x++) {
        costs[index(x, y)] = value;
      }
    }
  }

  /// Finds the nearest passable cell around `(goalX, goalY)` if the target itself is blocked.
  (int, int) _resolvePassableGoal(int goalX, int goalY) {
    final gx = goalX.clamp(0, width - 1);
    final gy = goalY.clamp(0, height - 1);
    if (!isBlocked(gx, gy)) return (gx, gy);

    for (var radius = 1; radius <= 6; radius++) {
      for (var dy = -radius; dy <= radius; dy++) {
        for (var dx = -radius; dx <= radius; dx++) {
          final nx = gx + dx;
          final ny = gy + dy;
          if (!isBlocked(nx, ny)) return (nx, ny);
        }
      }
    }
    return (gx, gy);
  }

  /// Computes both the Integration Field and 8-way Flow Vectors toward `(rawGoalX, rawGoalY)`.
  void compute(int rawGoalX, int rawGoalY) {
    rawGoalCellX = rawGoalX;
    rawGoalCellY = rawGoalY;
    final (gx, gy) = _resolvePassableGoal(rawGoalX, rawGoalY);
    targetCellX = gx;
    targetCellY = gy;

    final w = width;
    final h = height;
    final total = w * h;
    if (dirXRaw.length < total) {
      dirXRaw = Int32List(total);
      dirYRaw = Int32List(total);
    } else {
      dirXRaw.fillRange(0, total, 0);
      dirYRaw.fillRange(0, total, 0);
    }

    if (isBlocked(gx, gy)) return;

    final localCosts = costs;
    final localDirX = dirXRaw;
    final localDirY = dirYRaw;
    final dx8 = _dx8;
    final dy8 = _dy8;
    final stepCost8 = _stepCost8;

    final stamp = _scratch.nextStampFor(total);
    final integration = _scratch.integration;
    integration.fillRange(0, total, unreachableIntegration);
    final queue = _scratch.queue;
    final inQueueStamp = _scratch.inQueueStamp;
    final qMask = queue.length - 1;

    final goalIdx = gy * w + gx;
    integration[goalIdx] = 0;

    var head = 0;
    var tail = 0;
    queue[tail++] = goalIdx;
    inQueueStamp[goalIdx] = stamp;

    while (head < tail) {
      final current = queue[head & qMask];
      head++;
      inQueueStamp[current] = 0;
      final cy = current ~/ w;
      final cx = current - cy * w;
      final rowOff = cy * w;
      final baseScore = integration[current];

      for (var dir = 0; dir < 8; dir++) {
        final dx = dx8[dir];
        final dy = dy8[dir];
        final nx = cx + dx;
        final ny = cy + dy;
        if (nx < 0 || nx >= w || ny < 0 || ny >= h) continue;

        final nIdx = ny * w + nx;
        final terrainCost = localCosts[nIdx];
        if (terrainCost == impassableCost) continue;

        // Prevent diagonal corner cutting around solid obstacles
        if (dir >= 4) {
          if (localCosts[rowOff + nx] == impassableCost ||
              localCosts[ny * w + cx] == impassableCost) {
            continue;
          }
        }

        final candidate = baseScore + terrainCost * stepCost8[dir];
        if (candidate < integration[nIdx]) {
          integration[nIdx] = candidate;
          if (inQueueStamp[nIdx] != stamp) {
            inQueueStamp[nIdx] = stamp;
            queue[tail & qMask] = nIdx;
            tail++;
          }
        }
      }
    }

    // Build flow direction vectors toward the lowest-integration neighbor
    for (var cy = 0; cy < h; cy++) {
      final rowOff = cy * w;
      for (var cx = 0; cx < w; cx++) {
        final idx = rowOff + cx;
        final myScore = integration[idx];
        if (myScore == 0 || myScore == unreachableIntegration) continue;

        var bestScore = myScore;
        var bestDir = -1;
        for (var dir = 0; dir < 8; dir++) {
          final dx = dx8[dir];
          final dy = dy8[dir];
          final nx = cx + dx;
          final ny = cy + dy;
          if (nx < 0 || nx >= w || ny < 0 || ny >= h) continue;
          if (dir >= 4 &&
              (localCosts[rowOff + nx] == impassableCost ||
                  localCosts[ny * w + cx] == impassableCost)) {
            continue;
          }
          final nScore = integration[ny * w + nx];
          if (nScore < bestScore) {
            bestScore = nScore;
            bestDir = dir;
          }
        }

        if (bestDir >= 0) {
          final dx = dx8[bestDir];
          final dy = dy8[bestDir];
          if (dx != 0 && dy != 0) {
            localDirX[idx] = dx * diagRaw;
            localDirY[idx] = dy * diagRaw;
          } else {
            localDirX[idx] = dx * Fix32.scaleFactor;
            localDirY[idx] = dy * Fix32.scaleFactor;
          }
        }
      }
    }
  }

  /// Looks up the flow vector at world fixed-point position `(worldX, worldY)`.
  FixVec2 lookupDirection(Fix32 worldX, Fix32 worldY) {
    if (dirXRaw.isEmpty) return FixVec2.zero;
    final cx = worldX.toIntFloor().clamp(0, width - 1);
    final cy = worldY.toIntFloor().clamp(0, height - 1);
    final idx = index(cx, cy);
    return FixVec2.fromRaw(dirXRaw[idx], dirYRaw[idx]);
  }
}
