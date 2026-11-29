import 'package:exofront_core/exofront_core.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import '../../config/app_config.dart';
import '../../game/exofront_flame_game.dart';

/// Interactive Tactical Minimap Radar.
/// Renders live Fog of War, mineral/plasma nodes, structures/squads, and camera viewport.
/// Tap/drag pans camera; right-click on Web dispatches direct squad movement to that sector.
class TacticalMinimap extends StatelessWidget {
  final ExoFrontFlameGame game;
  final double width;
  final double height;

  const TacticalMinimap({
    super.key,
    required this.game,
    this.width = 162,
    this.height = 108,
  });

  Offset _localToWorldCell(Offset local) {
    final wx = (local.dx / width).clamp(0.0, 1.0) * game.simWorld.mapWidth;
    final wy = (local.dy / height).clamp(0.0, 1.0) * game.simWorld.mapHeight;
    return Offset(wx, wy);
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: const Color(0xEE040914),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: AppConfig.cyanTactical.withValues(alpha: 0.45),
          width: 1.4,
        ),
        boxShadow: const [
          BoxShadow(color: Colors.black54, blurRadius: 10),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Listener(
        onPointerDown: (event) {
          final worldCell = _localToWorldCell(event.localPosition);
          if ((event.buttons & kSecondaryMouseButton) != 0) {
            game.issueOrderAtWorldCell(worldCell, forceAttackMove: false);
          } else {
            game.centerCameraOnWorldCell(worldCell.dx, worldCell.dy);
          }
        },
        onPointerMove: (event) {
          if ((event.buttons & kSecondaryMouseButton) == 0) {
            final worldCell = _localToWorldCell(event.localPosition);
            game.centerCameraOnWorldCell(worldCell.dx, worldCell.dy);
          }
        },
        child: ValueListenableBuilder<HudTelemetry>(
          valueListenable: game.hudNotifier,
          builder: (context, _, _) {
            return CustomPaint(
              size: Size(width, height),
              painter: _MinimapPainter(game: game),
            );
          },
        ),
      ),
    );
  }
}

class _MinimapPainter extends CustomPainter {
  final ExoFrontFlameGame game;

  _MinimapPainter({required this.game});

  @override
  void paint(Canvas canvas, Size size) {
    final sim = game.simWorld;
    final sx = size.width / sim.mapWidth;
    final sy = size.height / sim.mapHeight;

    // 1. Fog of war background cells (sampled at 2x2 step for ultra-low CPU cost)
    final exploredPaint = Paint()..color = const Color(0xFF0F1B2E);
    final visiblePaint = Paint()..color = const Color(0xFF172B46);

    for (var cy = 0; cy < sim.mapHeight; cy += 2) {
      for (var cx = 0; cx < sim.mapWidth; cx += 2) {
        final fog = game.revealAllFog
            ? SimulationWorld.fogVisible
            : sim.cellFogState(game.localTeam, cx, cy);
        if (fog == SimulationWorld.fogUnexplored) continue;
        canvas.drawRect(
          Rect.fromLTWH(cx * sx, cy * sy, sx * 2.2, sy * 2.2),
          fog == SimulationWorld.fogVisible ? visiblePaint : exploredPaint,
        );
      }
    }

    // 2. Blips for resources, obstacles, structures & visible units
    final vanguardPaint = Paint()..color = AppConfig.cyanTactical;
    final synapsePaint = Paint()..color = AppConfig.synapseCrimson;
    final crystalPaint = Paint()..color = const Color(0xFF38BDF8);
    final plasmaPaint = Paint()..color = AppConfig.emeraldOk;
    final rockPaint = Paint()..color = const Color(0xFF475569);

    for (var i = 0; i < SimulationWorld.maxEntities; i++) {
      if (sim.active[i] == 0) continue;
      if (!game.revealAllFog && !sim.isSlotVisibleToTeam(i, game.localTeam)) {
        continue;
      }
      final spec = game.catalog.byIndex(sim.specIndices[i]);
      final px = Fix32.fromRaw(sim.posXRaw[i]).toDouble() * sx;
      final py = Fix32.fromRaw(sim.posYRaw[i]).toDouble() * sy;

      if (spec.isObstacle) {
        canvas.drawRect(
          Rect.fromCenter(center: Offset(px, py), width: 3.0, height: 3.0),
          rockPaint,
        );
      } else if (spec.isResource) {
        canvas.drawCircle(
          Offset(px, py),
          2.0,
          spec.id == 'res_plasma_geyser' ? plasmaPaint : crystalPaint,
        );
      } else {
        final p = sim.teamIds[i] == SimulationWorld.teamVanguard
            ? vanguardPaint
            : synapsePaint;
        final sz = spec.isStructure ? 4.4 : 2.4;
        canvas.drawRect(
          Rect.fromCenter(center: Offset(px, py), width: sz, height: sz),
          p,
        );
      }
    }

    // 3. Camera viewport indicator box
    final vp = game.viewportWorldCells;
    final vpRect = Rect.fromLTRB(
      (vp.left * sx).clamp(0.0, size.width),
      (vp.top * sy).clamp(0.0, size.height),
      (vp.right * sx).clamp(0.0, size.width),
      (vp.bottom * sy).clamp(0.0, size.height),
    );
    canvas.drawRect(
      vpRect,
      Paint()
        ..color = Colors.white70
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );
  }

  @override
  bool shouldRepaint(covariant _MinimapPainter oldDelegate) => true;
}
