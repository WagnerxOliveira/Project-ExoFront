import 'dart:math' as math;

import 'package:exofront_core/exofront_core.dart';
import 'package:flutter/material.dart';

import '../../config/app_config.dart';
import '../../game/exofront_flame_game.dart';
import '../../game/render3d/render3d.dart';

/// Bespoke High-Craft 3D/HD Miniature Structure Icon for `[B]` Build Menu (`v5.7.0+34`).
/// Renders each Sovereign's exact architectural silhouette (Citadel, Crystal, Usina, Turret,
/// Unique Wall `wal_*`, Barracks, Factory, Hangar) inside a beveled holographic frame!
class BespokeStructureIconWidget extends StatelessWidget {
  final GameObjectSpec spec;
  final double size;
  final bool locked;

  const BespokeStructureIconWidget({
    super.key,
    required this.spec,
    this.size = 34.0,
    this.locked = false,
  });

  @override
  Widget build(BuildContext context) {
    final primary = AppConfig.factionPrimaryColor(spec.faction);
    final accent = AppConfig.factionAccentColor(spec.faction);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: RadialGradient(
          center: const Alignment(0.0, -0.2),
          radius: 0.95,
          colors: <Color>[
            Color.lerp(const Color(0xFF132C42), primary, locked ? 0.08 : 0.28)!,
            const Color(0xFF06101C),
          ],
        ),
        borderRadius: BorderRadius.circular(6.0),
        border: Border.all(
          color: (locked ? Colors.white24 : primary).withValues(alpha: 0.78),
          width: 1.0,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: RepaintBoundary(
        child: CustomPaint(
          size: Size.square(size),
          painter: _BespokeStructureIconPainter(
            spec: spec,
            primary: primary,
            accent: accent,
          ),
        ),
      ),
    );
  }
}

class _BespokeStructureIconPainter extends CustomPainter {
  final GameObjectSpec spec;
  final Color primary;
  final Color accent;

  const _BespokeStructureIconPainter({
    required this.spec,
    required this.primary,
    required this.accent,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width * 0.50;
    final cy = size.height * (spec.isDefensiveWall ? 0.68 : 0.72);
    final r = size.width * (spec.isDefensiveWall ? 0.30 : (spec.isMainBase ? 0.28 : 0.26));

    // Subtle hex floor grid inside icon frame
    Iso3D.strokeOval(
      canvas,
      Rect.fromCenter(
        center: Offset(cx, cy + 1.5),
        width: size.width * 0.76,
        height: size.width * 0.38,
      ),
      Iso3D.withAlpha(primary, 0.24),
      0.9,
    );

    if (V650SolarCitadelRenderer.instance.isLoaded &&
        V650SolarCitadelRenderer.instance.hasStructure(spec.id)) {
      V650SolarCitadelRenderer.instance.drawIcon(
        canvas,
        bounds: Rect.fromLTWH(1.5, 1.0, size.width - 3.0, size.height - 2.0),
      );
      return;
    }
    if (V640BlenderWorldRenderer.instance.isLoaded &&
        V640BlenderWorldRenderer.instance.hasStructure(spec.id)) {
      V640BlenderWorldRenderer.instance.drawV640StructureIcon(
        canvas,
        specId: spec.id,
        bounds: Rect.fromLTWH(2.0, 1.0, size.width - 4.0, size.height - 2.0),
      );
      return;
    }
    if (V610BlenderProducersRenderer.instance.hasProducer(spec.id)) {
      V610BlenderProducersRenderer.instance.drawProducerIcon(
        canvas,
        specId: spec.id,
        bounds: Rect.fromLTWH(2.0, 1.0, size.width - 4.0, size.height - 2.0),
      );
      return;
    }
    if ((spec.isBimodalArtillery || spec.isUltimateReactor) &&
        V600BlenderArsenalRenderer.instance.hasWeapon(spec.id)) {
      V600BlenderArsenalRenderer.instance.drawArsenalIcon(
        canvas,
        spec.id,
        Rect.fromLTWH(2.0, 1.0, size.width - 4.0, size.height - 2.0),
      );
      return;
    }
    if (spec.isDefensiveWall) {
      SovereignWalls3DRenderer.renderWall3D(
        canvas,
        faction: spec.faction,
        cx: cx,
        cy: cy,
        radius: r,
        primary: primary,
        accent: accent,
        visualTime: 0.8,
        hpRatio: 1.0,
        connectMask: 3, // E+W fortified rampart preview!
      );
      return;
    }

    final hdRendered = HdIsometricAtlasRenderer.instance.renderStructure(
      canvas,
      spec: spec,
      faction: spec.faction,
      cx: cx,
      cy: cy,
      radius: r,
      turretYaw: 0.42,
      primary: primary,
      accent: accent,
      visualTime: 0.8,
      isProducing: false,
      hpRatio: 1.0,
      seedSlot: 0,
      isFiring: false,
      recoilProgress: 0.0,
    );
    if (!hdRendered) {
      Structures3DModels.renderFactionStructure3D(
        canvas,
        spec: spec,
        faction: spec.faction,
        cx: cx,
        cy: cy,
        radius: r,
        turretYaw: 0.42,
        primary: primary,
        accent: accent,
        visualTime: 0.8,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _BespokeStructureIconPainter old) =>
      old.spec.id != spec.id || old.primary != primary;
}

/// Bespoke High-Craft Illustrated Vector Icon for ALL Sovereign Powers (`[Q]`) and
/// ALL Troop Tactical Abilities (`[W]`, `[E]`, `[R]`) (`v5.7.0+34`).
class BespokeAbilityIconWidget extends StatelessWidget {
  final String abilityId;
  final FactionId faction;
  final double size;
  final double cooldownRatio; // 0.0 = ready, 1.0 = full cooldown
  final bool active;

  const BespokeAbilityIconWidget({
    super.key,
    required this.abilityId,
    required this.faction,
    this.size = 22.0,
    this.cooldownRatio = 0.0,
    this.active = true,
  });

  @override
  Widget build(BuildContext context) {
    final primary = AppConfig.factionPrimaryColor(faction);
    final accent = AppConfig.factionAccentColor(faction);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: RadialGradient(
          colors: <Color>[
            Color.lerp(const Color(0xFF10253A), primary, active ? 0.34 : 0.12)!,
            const Color(0xFF06101B),
          ],
        ),
        borderRadius: BorderRadius.circular(4.5),
        border: Border.all(
          color: (active ? accent : Colors.white24).withValues(alpha: 0.85),
          width: 0.9,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: RepaintBoundary(
        child: CustomPaint(
          size: Size.square(size),
          painter: _BespokeAbilityIconPainter(
            abilityId: abilityId,
            faction: faction,
            primary: primary,
            accent: accent,
            cooldownRatio: cooldownRatio,
          ),
        ),
      ),
    );
  }
}

class _BespokeAbilityIconPainter extends CustomPainter {
  final String abilityId;
  final FactionId faction;
  final Color primary;
  final Color accent;
  final double cooldownRatio;

  const _BespokeAbilityIconPainter({
    required this.abilityId,
    required this.faction,
    required this.primary,
    required this.accent,
    required this.cooldownRatio,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width * 0.5;
    final cy = size.height * 0.5;
    final r = size.shortestSide * 0.38;
    final id = abilityId.toLowerCase();

    final strokeMain = Paint()
      ..color = primary
      ..style = PaintingStyle.stroke
      ..strokeWidth = (size.shortestSide * 0.085).clamp(1.1, 2.4)
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final strokeAcc = Paint()
      ..color = accent
      ..style = PaintingStyle.stroke
      ..strokeWidth = (size.shortestSide * 0.075).clamp(1.0, 2.1)
      ..strokeCap = StrokeCap.round;
    final fillMain = Paint()..color = primary.withValues(alpha: 0.32);
    final fillAcc = Paint()..color = accent;

    if (id.contains('helioprism') || id.contains('dome') || id.contains('barreira') || id.contains('shield') || id.contains('aegis') || id.contains('escudo') || id.contains('campo')) {
      // Geodesic Radiant Prism Dome / Energy Aegis
      final hex = Path();
      for (var k = 0; k < 6; k++) {
        final a = -math.pi * 0.5 + k * (math.pi / 3.0);
        final pt = Offset(cx + math.cos(a) * r, cy + math.sin(a) * r);
        if (k == 0) {
          hex.moveTo(pt.dx, pt.dy);
        } else {
          hex.lineTo(pt.dx, pt.dy);
        }
      }
      hex.close();
      canvas.drawPath(hex, fillMain);
      canvas.drawPath(hex, strokeMain);
      canvas.drawCircle(Offset(cx, cy), r * 0.36, fillAcc);
      for (var k = 0; k < 6; k++) {
        final a = -math.pi * 0.5 + k * (math.pi / 3.0);
        canvas.drawLine(
          Offset(cx + math.cos(a) * r * 0.45, cy + math.sin(a) * r * 0.45),
          Offset(cx + math.cos(a) * r * 0.92, cy + math.sin(a) * r * 0.92),
          strokeAcc,
        );
      }
    } else if (id.contains('emp') || id.contains('singularity') || id.contains('tesseract') || id.contains('pulso') || id.contains('chron')) {
      // 4D Tesseract Core + Concentric EMP Arc Waves
      canvas.drawRect(
        Rect.fromCenter(center: Offset(cx, cy), width: r * 1.0, height: r * 1.0),
        fillMain,
      );
      canvas.drawRect(
        Rect.fromCenter(center: Offset(cx, cy), width: r * 1.0, height: r * 1.0),
        strokeMain,
      );
      canvas.drawArc(
        Rect.fromCircle(center: Offset(cx, cy), radius: r * 0.95),
        -0.7,
        1.4,
        false,
        strokeAcc,
      );
      canvas.drawArc(
        Rect.fromCircle(center: Offset(cx, cy), radius: r * 0.95),
        math.pi - 0.7,
        1.4,
        false,
        strokeAcc,
      );
      canvas.drawCircle(Offset(cx, cy), r * 0.24, Paint()..color = Colors.white);
    } else if (id.contains('adrenal') || id.contains('impact') || id.contains('frenesi') || id.contains('salva') || id.contains('burst') || id.contains('rajada') || id.contains('overload') || id.contains('sobrecarga') || id.contains('fogo')) {
      // Crossed Kinetic Warheads / Burst Shockwave Star
      final bolt = Path()
        ..moveTo(cx + r * 0.22, cy - r * 0.95)
        ..lineTo(cx - r * 0.58, cy + r * 0.08)
        ..lineTo(cx + r * 0.04, cy + r * 0.08)
        ..lineTo(cx - r * 0.26, cy + r * 0.95)
        ..lineTo(cx + r * 0.62, cy - r * 0.14)
        ..lineTo(cx + r * 0.02, cy - r * 0.14)
        ..close();
      canvas.drawPath(bolt, fillAcc);
      canvas.drawPath(bolt, strokeMain);
      canvas.drawCircle(Offset(cx, cy), r * 0.88, strokeMain..color = primary.withValues(alpha: 0.45));
    } else if (id.contains('quasar') || id.contains('tempest') || id.contains('warp') || id.contains('phase') || id.contains('dobra') || id.contains('turbo') || id.contains('overdrive') || id.contains('propuls') || id.contains('sprint') || id.contains('veloz')) {
      // Dual Orbital Vortex / Warp Afterburner Wings
      canvas.drawArc(
        Rect.fromCenter(center: Offset(cx, cy), width: r * 2.0, height: r * 1.15),
        -0.3,
        math.pi * 1.35,
        false,
        strokeMain,
      );
      canvas.drawArc(
        Rect.fromCenter(center: Offset(cx, cy), width: r * 1.25, height: r * 1.85),
        1.1,
        math.pi * 1.25,
        false,
        strokeAcc,
      );
      // Forward twin chevron thrust arrows
      final arrow = Path()
        ..moveTo(cx - r * 0.45, cy + r * 0.15)
        ..lineTo(cx, cy - r * 0.55)
        ..lineTo(cx + r * 0.45, cy + r * 0.15);
      canvas.drawPath(arrow, strokeAcc);
      canvas.drawCircle(Offset(cx, cy + r * 0.10), r * 0.22, Paint()..color = Colors.white);
    } else if (id.contains('eruption') || id.contains('gaia') || id.contains('acid') || id.contains('espor') || id.contains('venen') || id.contains('feral')) {
      // Bio-Tectonic Caldera + Emerald Thorny Spores
      canvas.drawCircle(Offset(cx, cy + r * 0.12), r * 0.62, fillMain);
      canvas.drawCircle(Offset(cx, cy + r * 0.12), r * 0.62, strokeMain);
      for (var k = 0; k < 5; k++) {
        final a = -math.pi * 0.90 + k * (math.pi * 0.20);
        canvas.drawLine(
          Offset(cx + math.cos(a) * r * 0.45, cy + math.sin(a) * r * 0.45),
          Offset(cx + math.cos(a) * r * 1.02, cy + math.sin(a) * r * 1.02),
          strokeAcc,
        );
      }
      canvas.drawCircle(Offset(cx, cy + r * 0.12), r * 0.24, fillAcc);
    } else if (id.contains('outbreak') || id.contains('virus') || id.contains('phage') || id.contains('infect') || id.contains('capsid') || id.contains('muta')) {
      // Icosahedral Phage Capsid + Nanoviral Legs
      final cap = Path()
        ..moveTo(cx, cy - r * 0.85)
        ..lineTo(cx + r * 0.62, cy - r * 0.30)
        ..lineTo(cx + r * 0.42, cy + r * 0.30)
        ..lineTo(cx - r * 0.42, cy + r * 0.30)
        ..lineTo(cx - r * 0.62, cy - r * 0.30)
        ..close();
      canvas.drawPath(cap, fillMain);
      canvas.drawPath(cap, strokeMain);
      for (final sx in const <double>[-1.0, 1.0]) {
        canvas.drawLine(
          Offset(cx + sx * r * 0.30, cy + r * 0.30),
          Offset(cx + sx * r * 0.78, cy + r * 0.88),
          strokeAcc,
        );
      }
      canvas.drawCircle(Offset(cx, cy - r * 0.18), r * 0.22, fillAcc);
    } else {
      // Field Repair / Nano-Weld / Fortify Cross + Wrench Halo
      final crossW = r * 0.44;
      final crossL = r * 1.50;
      final pCross = Paint()..color = const Color(0xFF34D399);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset(cx, cy), width: crossL, height: crossW),
          const Radius.circular(2.0),
        ),
        pCross,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset(cx, cy), width: crossW, height: crossL),
          const Radius.circular(2.0),
        ),
        pCross,
      );
      canvas.drawCircle(Offset(cx, cy), r * 0.92, strokeMain);
    }

    // Radial Cooldown Sweep Overlay (`0.0 = ready`, `1.0 = full cooldown`)
    if (cooldownRatio > 0.01) {
      final sweepPaint = Paint()..color = const Color(0xB8020617);
      canvas.drawArc(
        Rect.fromCircle(center: Offset(cx, cy), radius: size.shortestSide * 0.75),
        -math.pi * 0.5,
        2.0 * math.pi * cooldownRatio.clamp(0.0, 1.0),
        true,
        sweepPaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _BespokeAbilityIconPainter old) =>
      old.abilityId != abilityId ||
      old.faction != faction ||
      (old.cooldownRatio - cooldownRatio).abs() > 0.02;
}

/// Non-blocking Floating Tactical Hover Inspector Card (`Zero-GC` isolated via `ValueListenableBuilder`).
/// Displays Name, Description, HP, Shield, ATK/DPS, Armor, Range, Abilities + Bespoke Icons & Live Cooldowns!
class BattlefieldHoverInspectorOverlay extends StatelessWidget {
  final ExoFrontFlameGame game;
  final GameCatalog catalog;

  const BattlefieldHoverInspectorOverlay({
    super.key,
    required this.game,
    required this.catalog,
  });

  @override
  Widget build(BuildContext context) {
    final screenSize = MediaQuery.sizeOf(context);
    return IgnorePointer(
      child: ValueListenableBuilder<HoveredUnitTelemetry?>(
        valueListenable: game.hoveredUnitNotifier,
        builder: (context, info, _) {
          if (info == null) return const SizedBox.shrink();
          final spec = catalog.byId(info.specId);
          final primary = info.isAlly
              ? AppConfig.factionPrimaryColor(info.faction)
              : AppConfig.synapseCrimson;
          final accent = AppConfig.factionAccentColor(info.faction);
          final cardW = math.min(286.0, screenSize.width * 0.44);
          final hpPct =
              info.maxHp > 0 ? (info.hp / info.maxHp).clamp(0.0, 1.0) : 0.0;
          final shPct = info.maxShield > 0
              ? (info.shield / info.maxShield).clamp(0.0, 1.0)
              : 0.0;

          // Position cleanly near cursor without ever overflowing edges or bottom command deck
          var left = info.screenAnchor.dx + 22.0;
          if (left + cardW + 12.0 > screenSize.width) {
            left = info.screenAnchor.dx - cardW - 22.0;
          }
          left = left.clamp(10.0, math.max(10.0, screenSize.width - cardW - 10.0));
          final maxTop = math.max(46.0, screenSize.height - 338.0);
          final top = (info.screenAnchor.dy - 48.0).clamp(46.0, maxTop);

          return Stack(
            children: [
              Positioned(
                left: left,
                top: top,
                width: cardW,
                child: Container(
                  key: const Key('battlefield_hover_inspector_card'),
                  padding: const EdgeInsets.all(9.0),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: <Color>[
                        const Color(0xF0081423),
                        Color.lerp(const Color(0xEE050D18), primary, 0.14)!,
                      ],
                    ),
                    borderRadius: BorderRadius.circular(10.0),
                    border: Border.all(
                      color: primary.withValues(alpha: 0.85),
                      width: 1.25,
                    ),
                    boxShadow: <BoxShadow>[
                      BoxShadow(
                        color: primary.withValues(alpha: 0.24),
                        blurRadius: 16.0,
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Header: Bespoke miniature + Name + Ally/Enemy tag
                      Row(
                        children: [
                          _HoverUnitMiniBadge(
                            spec: spec,
                            primary: primary,
                            accent: accent,
                          ),
                          const SizedBox(width: 8.0),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  info.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppConfig.displayStyle(
                                    fontSize: 11.2,
                                    fontWeight: FontWeight.w800,
                                    color: Colors.white,
                                  ),
                                ),
                                const SizedBox(height: 1.5),
                                Text(
                                  '${info.isCommander ? "SOBERANO PRINCIPAL" : "TROPA TÁTICA"} • ${info.isAlly ? "ALIADO" : "RIVAL"}',
                                  style: AppConfig.monoStyle(
                                    fontSize: 8.2,
                                    fontWeight: FontWeight.w700,
                                    color: info.isAlly
                                        ? primary
                                        : AppConfig.synapseCrimson,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 5.5),
                      // Description
                      Text(
                        info.roleSummary,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppConfig.uiStyle(
                          fontSize: 9.6,
                          height: 1.28,
                          color: const Color(0xFFCBD5E1),
                        ),
                      ),
                      const SizedBox(height: 6.0),
                      // HP & Shield bars
                      _HoverStatBar(
                        label: 'VIDA',
                        valueText: '${info.hp} / ${info.maxHp}',
                        ratio: hpPct,
                        color: const Color(0xFF22C55E),
                      ),
                      if (info.maxShield > 0) ...[
                        const SizedBox(height: 3.0),
                        _HoverStatBar(
                          label: 'ESCUDO',
                          valueText: '${info.shield} / ${info.maxShield}',
                          ratio: shPct,
                          color: const Color(0xFF38BDF8),
                        ),
                      ],
                      const SizedBox(height: 6.0),
                      // ATK / ARMOR / RANGE compact pill row
                      Row(
                        children: [
                          _HoverMetricChip(
                            label: 'DANO',
                            value: info.attackDamage > 0
                                ? '${info.attackDamage} (${info.dps} DPS)'
                                : 'Suporte',
                            color: AppConfig.amberCore,
                          ),
                          const SizedBox(width: 5.0),
                          _HoverMetricChip(
                            label: 'ARM',
                            value: '${info.armor}',
                            color: const Color(0xFF94A3B8),
                          ),
                          const SizedBox(width: 5.0),
                          _HoverMetricChip(
                            label: 'ALC',
                            value: info.rangeCells.toStringAsFixed(1),
                            color: AppConfig.cyanTactical,
                          ),
                        ],
                      ),
                      // Abilities + Bespoke Icons + Live Cooldowns!
                      if (info.abilities.isNotEmpty) ...[
                        const SizedBox(height: 6.5),
                        Container(
                          height: 1.0,
                          color: primary.withValues(alpha: 0.25),
                        ),
                        const SizedBox(height: 5.0),
                        Text(
                          'HABILIDADES & RECARGA',
                          style: AppConfig.monoStyle(
                            fontSize: 8.0,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.7,
                            color: accent,
                          ),
                        ),
                        const SizedBox(height: 4.0),
                        for (final ab in info.abilities) ...[
                          Padding(
                            padding: const EdgeInsets.only(bottom: 3.5),
                            child: Row(
                              children: [
                                BespokeAbilityIconWidget(
                                  abilityId: ab.abilityId,
                                  faction: info.faction,
                                  size: 20.0,
                                  cooldownRatio: ab.cooldownTotalSec > 0
                                      ? (ab.cooldownLeftSec / ab.cooldownTotalSec)
                                          .clamp(0.0, 1.0)
                                      : 0.0,
                                  active: ab.isReady,
                                ),
                                const SizedBox(width: 6.0),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        '[${ab.keyBadge}] ${ab.name}',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: AppConfig.uiStyle(
                                          fontSize: 9.2,
                                          fontWeight: FontWeight.w700,
                                          color: Colors.white,
                                        ),
                                      ),
                                      Text(
                                        ab.summary,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: AppConfig.uiStyle(
                                          fontSize: 8.2,
                                          color: const Color(0xFF94A3B8),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 4.0),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 4.5,
                                    vertical: 1.5,
                                  ),
                                  decoration: BoxDecoration(
                                    color: ab.isReady
                                        ? const Color(0x2810B981)
                                        : const Color(0x38F59E0B),
                                    borderRadius: BorderRadius.circular(4.0),
                                    border: Border.all(
                                      color: ab.isReady
                                          ? const Color(0xAA10B981)
                                          : const Color(0xCCF59E0B),
                                      width: 0.75,
                                    ),
                                  ),
                                  child: Text(
                                    ab.isReady
                                        ? '${ab.cooldownTotalSec.toStringAsFixed(0)}s'
                                        : '${ab.cooldownLeftSec.toStringAsFixed(1)}s',
                                    style: AppConfig.monoStyle(
                                      fontSize: 8.0,
                                      fontWeight: FontWeight.w800,
                                      color: ab.isReady
                                          ? const Color(0xFF34D399)
                                          : AppConfig.amberCore,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// Bespoke High-Craft Troop/Sovereign HD Miniature Badge Widget (`v5.7.0+34`).
class BespokeTroopIconWidget extends StatelessWidget {
  final GameObjectSpec spec;
  final double size;

  const BespokeTroopIconWidget({
    super.key,
    required this.spec,
    this.size = 28.0,
  });

  @override
  Widget build(BuildContext context) {
    final primary = AppConfig.factionPrimaryColor(spec.faction);
    final accent = AppConfig.factionAccentColor(spec.faction);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: RadialGradient(
          colors: <Color>[
            Color.lerp(const Color(0xFF10283E), primary, 0.30)!,
            const Color(0xFF06101B),
          ],
        ),
        borderRadius: BorderRadius.circular(5.5),
        border: Border.all(color: primary.withValues(alpha: 0.78), width: 0.95),
      ),
      clipBehavior: Clip.antiAlias,
      child: RepaintBoundary(
        child: CustomPaint(
          size: Size.square(size),
          painter: _HoverUnitMiniPainter(
            spec: spec,
            primary: primary,
            accent: accent,
          ),
        ),
      ),
    );
  }
}

class _HoverUnitMiniBadge extends StatelessWidget {
  final GameObjectSpec spec;
  final Color primary;
  final Color accent;

  const _HoverUnitMiniBadge({
    required this.spec,
    required this.primary,
    required this.accent,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 34.0,
      height: 34.0,
      decoration: BoxDecoration(
        gradient: RadialGradient(
          colors: <Color>[
            Color.lerp(const Color(0xFF10283E), primary, 0.30)!,
            const Color(0xFF06101B),
          ],
        ),
        borderRadius: BorderRadius.circular(6.0),
        border: Border.all(color: primary.withValues(alpha: 0.78), width: 1.0),
      ),
      clipBehavior: Clip.antiAlias,
      child: CustomPaint(
        painter: _HoverUnitMiniPainter(
          spec: spec,
          primary: primary,
          accent: accent,
        ),
      ),
    );
  }
}

class _HoverUnitMiniPainter extends CustomPainter {
  final GameObjectSpec spec;
  final Color primary;
  final Color accent;

  const _HoverUnitMiniPainter({
    required this.spec,
    required this.primary,
    required this.accent,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width * 0.5;
    final cy = size.height * 0.70;
    final r = size.width * 0.28;
    final hdOk = HdIsometricAtlasRenderer.instance.renderUnitOrWeapon(
      canvas,
      spec: spec,
      faction: spec.faction,
      cx: cx,
      cy: cy,
      radius: r,
      yaw: 0.38,
      turretYaw: 0.38,
      primary: primary,
      accent: accent,
      visualTime: 0.9,
      isMoving: false,
      heroMounted: false,
      heroHasUltimate: false,
      abilityReady: true,
      shieldRatio: 0.5,
      hpRatio: 1.0,
      seedSlot: 0,
      drawGroundShadow: false,
      isFiring: false,
      recoilProgress: 0.0,
    );
    if (!hdOk) {
      Units3DModels.renderUnitOrWeapon3D(
        canvas,
        spec: spec,
        faction: spec.faction,
        cx: cx,
        cy: cy,
        radius: r,
        yaw: 0.38,
        turretYaw: 0.38,
        primary: primary,
        accent: accent,
        visualTime: 0.9,
        isMoving: false,
        drawGroundShadow: false,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _HoverUnitMiniPainter old) =>
      old.spec.id != spec.id;
}

class _HoverStatBar extends StatelessWidget {
  final String label;
  final String valueText;
  final double ratio;
  final Color color;

  const _HoverStatBar({
    required this.label,
    required this.valueText,
    required this.ratio,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 13.0,
      decoration: BoxDecoration(
        color: const Color(0xCC030912),
        borderRadius: BorderRadius.circular(3.5),
        border: Border.all(color: color.withValues(alpha: 0.45), width: 0.7),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        fit: StackFit.expand,
        children: [
          FractionallySizedBox(
            alignment: Alignment.centerLeft,
            widthFactor: ratio.clamp(0.0, 1.0),
            child: Container(color: color.withValues(alpha: 0.72)),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 5.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  label,
                  style: AppConfig.monoStyle(
                    fontSize: 7.6,
                    fontWeight: FontWeight.w900,
                    color: Colors.white,
                  ),
                ),
                Text(
                  valueText,
                  style: AppConfig.monoStyle(
                    fontSize: 7.8,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _HoverMetricChip extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _HoverMetricChip({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 5.0, vertical: 2.0),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(4.0),
        border: Border.all(color: color.withValues(alpha: 0.48), width: 0.75),
      ),
      child: Text(
        '$label $value',
        style: AppConfig.monoStyle(
          fontSize: 8.2,
          fontWeight: FontWeight.w800,
          color: color,
        ),
      ),
    );
  }
}
