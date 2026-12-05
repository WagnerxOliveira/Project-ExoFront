import 'package:exofront_core/exofront_core.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import '../../config/app_config.dart';
import '../../game/exofront_flame_game.dart';

/// Interactive Tactical Minimap Radar for TERRAVEIN: SOVEREIGNS OF 3021.
/// Renders Earth 3021 Fog of War, TerraVein Crystal Sockets, faction structures/squads,
/// camera viewport, and flashing Lightning Bolt (`⚡`) alerts wherever forces/bases are attacked.
class TacticalMinimap extends StatelessWidget {
  final ExoFrontFlameGame game;
  final double width;
  final double height;

  const TacticalMinimap({
    super.key,
    required this.game,
    this.width = 164,
    this.height = 110,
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
        color: const Color(0xEE061414),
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

    // 1. Earth 3021 explored & visible emerald terrain cells
    final exploredPaint = Paint()..color = const Color(0xFF0E2922);
    final visiblePaint = Paint()..color = const Color(0xFF184235);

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

    // 2. Subtle TerraVein traces on radar
    for (final seg in Earth3021MapLayout.veinSegments) {
      if (seg.waypoints.length < 2) continue;
      final c = switch (seg.channel) {
        VeinCurrentChannel.cyanNoosphere => const Color(0x3800E5FF),
        VeinCurrentChannel.emeraldBiogenesis => const Color(0x3810B981),
        VeinCurrentChannel.solarMatter => const Color(0x38FACC15),
      };
      final p = Path()
        ..moveTo(seg.waypoints.first.$1 * sx, seg.waypoints.first.$2 * sy);
      for (var i = 1; i < seg.waypoints.length; i++) {
        p.lineTo(seg.waypoints[i].$1 * sx, seg.waypoints[i].$2 * sy);
      }
      canvas.drawPath(
        p,
        Paint()
          ..color = c
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.9,
      );
    }

    // 3. Blips for sockets, terrain features, structures & Sovereign squads
    final team0Paint = Paint()
      ..color = AppConfig.factionPrimaryColor(sim.team0Faction);
    final team1Paint = Paint()
      ..color = AppConfig.factionPrimaryColor(sim.team1Faction);
    final socketPaint = Paint()..color = const Color(0xFFFACC15);
    final waterPaint = Paint()..color = const Color(0xFF0EA5E9);
    final obstaclePaint = Paint()..color = const Color(0xFF059669);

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
          Rect.fromCenter(center: Offset(px, py), width: 2.6, height: 2.6),
          spec.id == 'obs_crystal_water' ? waterPaint : obstaclePaint,
        );
      } else if (spec.isResource) {
        canvas.drawCircle(Offset(px, py), 2.1, socketPaint);
      } else {
        final p = sim.teamIds[i] == SimulationWorld.team0 ? team0Paint : team1Paint;
        final sz = spec.isStructure ? 4.6 : (spec.isCommander ? 3.8 : 2.5);
        canvas.drawRect(
          Rect.fromCenter(center: Offset(px, py), width: sz, height: sz),
          p,
        );
      }
    }

    // 4. Flashing Lightning Bolt (`⚡`) Combat Alerts on Minimap Radar!
    final flashOn = ((game.visualTime * 10.0).floor()).isEven;
    for (final alert in game.combatAlerts) {
      final ax = alert.worldCell.dx * sx;
      final ay = alert.worldCell.dy * sy;
      canvas.drawCircle(
        Offset(ax, ay),
        alert.isBase ? 7.5 : 5.5,
        Paint()
          ..color = (alert.isBase
                  ? const Color(0xFFFF3D71)
                  : const Color(0xFFFACC15))
              .withValues(alpha: flashOn ? 0.90 : 0.25)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6,
      );
      if (flashOn) {
        final miniBolt = Path()
          ..moveTo(ax + 1.4, ay - 4.5)
          ..lineTo(ax - 2.4, ay + 0.3)
          ..lineTo(ax + 0.3, ay + 0.3)
          ..lineTo(ax - 1.4, ay + 4.5)
          ..lineTo(ax + 2.6, ay - 0.5)
          ..lineTo(ax + 0.1, ay - 0.5)
          ..close();
        canvas.drawPath(
          miniBolt,
          Paint()..color = const Color(0xFFFEF08A),
        );
      }
    }

    // 5. Camera viewport indicator box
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
