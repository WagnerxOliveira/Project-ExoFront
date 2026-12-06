import 'dart:typed_data';

import '../math/fix32.dart';

/// Deterministic grid-based Flow Field pathfinder.
/// Computes an Integration Field from a goal cell and derives fixed-point
/// movement vectors shared by entire squads in O(1) lookup time per unit.
class FlowFieldGrid {
  static const int impassableCost = 255;
  static const int unreachableIntegration = 0x3FFFFFFF;

  /// Precomputed 1 / sqrt(2) in Q16.16 (46341 / 65536 = 0.7071075).
  static const int diagRaw = 46341;

  static const List<int> _dx8 = [0, 1, 0, -1, 1, 1, -1, -1];
  static const List<int> _dy8 = [-1, 0, 1, 0, -1, 1, 1, -1];
  static const List<int> _stepCost8 = [10, 10, 10, 10, 14, 14, 14, 14];

  static Int32List _sharedQueue = Int32List(16384);
  static Int32List _inQueueStamp = Int32List(4096);
  static int _stampGen = 0;

  final int width;
  final int height;
  final Uint8List costs;
  final Int32List integration;
  final Int32List dirXRaw;
  final Int32List dirYRaw;

  int targetCellX = -1;
  int targetCellY = -1;

  FlowFieldGrid({
    required this.width,
    required this.height,
    Uint8List? sharedCosts,
  })  : costs = sharedCosts ??
            (Uint8List(width * height)..fillRange(0, width * height, 1)),
        integration = Int32List(width * height),
        dirXRaw = Int32List(width * height),
        dirYRaw = Int32List(width * height);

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
    final (gx, gy) = _resolvePassableGoal(rawGoalX, rawGoalY);
    targetCellX = gx;
    targetCellY = gy;

    final total = width * height;
    integration.fillRange(0, total, unreachableIntegration);
    dirXRaw.fillRange(0, total, 0);
    dirYRaw.fillRange(0, total, 0);

    if (isBlocked(gx, gy)) return;

    if (_sharedQueue.length < total * 2) {
      var cap = 16384;
      while (cap < total * 2) {
        cap <<= 1;
      }
      _sharedQueue = Int32List(cap);
    }
    if (_inQueueStamp.length < total) {
      _inQueueStamp = Int32List(total);
    }
    _stampGen = (_stampGen + 1) & 0x3FFFFFFF;
    if (_stampGen == 0) {
      _inQueueStamp.fillRange(0, _inQueueStamp.length, 0);
      _stampGen = 1;
    }
    final stamp = _stampGen;
    final queue = _sharedQueue;
    final qLen = queue.length;

    final goalIdx = index(gx, gy);
    integration[goalIdx] = 0;

    var head = 0;
    var tail = 0;
    queue[tail++] = goalIdx;
    _inQueueStamp[goalIdx] = stamp;

    while (head < tail) {
      final current = queue[head % qLen];
      head++;
      _inQueueStamp[current] = 0;
      final cx = current % width;
      final cy = current ~/ width;
      final baseScore = integration[current];

      for (var dir = 0; dir < 8; dir++) {
        final nx = cx + _dx8[dir];
        final ny = cy + _dy8[dir];
        if (!inBounds(nx, ny)) continue;

        final nIdx = index(nx, ny);
        final terrainCost = costs[nIdx];
        if (terrainCost == impassableCost) continue;

        // Prevent diagonal corner cutting around solid obstacles
        if (dir >= 4) {
          if (isBlocked(cx + _dx8[dir], cy) || isBlocked(cx, cy + _dy8[dir])) {
            continue;
          }
        }

        final candidate = baseScore + terrainCost * _stepCost8[dir];
        if (candidate < integration[nIdx]) {
          integration[nIdx] = candidate;
          if (_inQueueStamp[nIdx] != stamp) {
            _inQueueStamp[nIdx] = stamp;
            queue[tail % qLen] = nIdx;
            tail++;
          }
        }
      }
    }

    // Build flow direction vectors toward the lowest-integration neighbor
    for (var cy = 0; cy < height; cy++) {
      for (var cx = 0; cx < width; cx++) {
        final idx = index(cx, cy);
        final myScore = integration[idx];
        if (myScore == 0 || myScore == unreachableIntegration) continue;

        var bestScore = myScore;
        var bestDir = -1;
        for (var dir = 0; dir < 8; dir++) {
          final nx = cx + _dx8[dir];
          final ny = cy + _dy8[dir];
          if (!inBounds(nx, ny)) continue;
          if (dir >= 4 &&
              (isBlocked(cx + _dx8[dir], cy) ||
                  isBlocked(cx, cy + _dy8[dir]))) {
            continue;
          }
          final nScore = integration[index(nx, ny)];
          if (nScore < bestScore) {
            bestScore = nScore;
            bestDir = dir;
          }
        }

        if (bestDir >= 0) {
          final dx = _dx8[bestDir];
          final dy = _dy8[bestDir];
          if (dx != 0 && dy != 0) {
            dirXRaw[idx] = dx * diagRaw;
            dirYRaw[idx] = dy * diagRaw;
          } else {
            dirXRaw[idx] = dx * Fix32.scaleFactor;
            dirYRaw[idx] = dy * Fix32.scaleFactor;
          }
        }
      }
    }
  }

  /// Looks up the flow vector at world fixed-point position `(worldX, worldY)`.
  FixVec2 lookupDirection(Fix32 worldX, Fix32 worldY) {
    final cx = worldX.toIntFloor().clamp(0, width - 1);
    final cy = worldY.toIntFloor().clamp(0, height - 1);
    final idx = index(cx, cy);
    return FixVec2.fromRaw(dirXRaw[idx], dirYRaw[idx]);
  }
}
