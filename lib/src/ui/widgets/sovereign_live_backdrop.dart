import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:exofront_core/exofront_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../../config/app_config.dart';
import '../../game/exofront_flame_game.dart';
import '../../game/render3d/render3d.dart';

enum ShowcaseCameraMode {
  heroVanguard,
  panoramicClash,
}

/// Immutable art-direction & atmospheric grading specification for each of the 6 Sovereigns.
class SovereignBiomeTheme {
  final FactionId faction;
  final String atmosphereTitle;
  final List<Color> terrainGradient;
  final Color gladeOuter;
  final Color gladeInner;
  final Color zenithRayPrimary;
  final Color zenithRaySecondary;
  final Color particlePrimary;
  final Color particleSecondary;
  final Color vignetteVoid;
  final double particleUpwardDrift;

  const SovereignBiomeTheme({
    required this.faction,
    required this.atmosphereTitle,
    required this.terrainGradient,
    required this.gladeOuter,
    required this.gladeInner,
    required this.zenithRayPrimary,
    required this.zenithRaySecondary,
    required this.particlePrimary,
    required this.particleSecondary,
    required this.vignetteVoid,
    this.particleUpwardDrift = 0.0,
  });

  /// Direct `O(1)` lookup indexed by `FactionId.index`.
  static const List<SovereignBiomeTheme> byFactionIndex = <SovereignBiomeTheme>[
    // 0: solarHuman — Aurélio Vance
    SovereignBiomeTheme(
      faction: FactionId.solarHuman,
      atmosphereTitle: 'Alvorada Helioprisma',
      terrainGradient: <Color>[
        Color(0xFF0F362C),
        Color(0xFF174B38),
        Color(0xFF10393C),
        Color(0xFF0A242B),
      ],
      gladeOuter: Color(0x36FACC15),
      gladeInner: Color(0x2800E5FF),
      zenithRayPrimary: Color(0x22FACC15),
      zenithRaySecondary: Color(0x1C00E5FF),
      particlePrimary: Color(0xCCFDE047),
      particleSecondary: Color(0xB867F3FF),
      vignetteVoid: Color(0xFF040C16),
      particleUpwardDrift: -8.0,
    ),
    // 1: axiomMachine — AXIOM-0
    SovereignBiomeTheme(
      faction: FactionId.axiomMachine,
      atmosphereTitle: 'Singularidade Ciano-Titânio',
      terrainGradient: <Color>[
        Color(0xFF071A28),
        Color(0xFF0B273A),
        Color(0xFF092030),
        Color(0xFF05121E),
      ],
      gladeOuter: Color(0x3038BDF8),
      gladeInner: Color(0x2400E5FF),
      zenithRayPrimary: Color(0x2038BDF8),
      zenithRaySecondary: Color(0x18E2E8F0),
      particlePrimary: Color(0xCC38BDF8),
      particleSecondary: Color(0xB8E2E8F0),
      vignetteVoid: Color(0xFF030913),
      particleUpwardDrift: -14.0,
    ),
    // 2: chromeCyborg — Valéria Kross
    SovereignBiomeTheme(
      faction: FactionId.chromeCyborg,
      atmosphereTitle: 'Forja Termo-Valquíria',
      terrainGradient: <Color>[
        Color(0xFF211419),
        Color(0xFF2B1B1D),
        Color(0xFF192622),
        Color(0xFF12121B),
      ],
      gladeOuter: Color(0x34FB923C),
      gladeInner: Color(0x26FF3D71),
      zenithRayPrimary: Color(0x24FB923C),
      zenithRaySecondary: Color(0x1CFF3D71),
      particlePrimary: Color(0xDDFF6B35),
      particleSecondary: Color(0xCCFDE047),
      vignetteVoid: Color(0xFF09060C),
      particleUpwardDrift: -22.0,
    ),
    // 3: astralAlien — Zha'Kael
    SovereignBiomeTheme(
      faction: FactionId.astralAlien,
      atmosphereTitle: 'Nebulosa Dimensional de Veyr',
      terrainGradient: <Color>[
        Color(0xFF150E2D),
        Color(0xFF1F1540),
        Color(0xFF12263C),
        Color(0xFF090B1F),
      ],
      gladeOuter: Color(0x36A855F7),
      gladeInner: Color(0x2822D3EE),
      zenithRayPrimary: Color(0x24A855F7),
      zenithRaySecondary: Color(0x1E22D3EE),
      particlePrimary: Color(0xCCA855F7),
      particleSecondary: Color(0xCC22D3EE),
      vignetteVoid: Color(0xFF050412),
      particleUpwardDrift: -6.0,
    ),
    // 4: gaiaMonster — Krag'Mora
    SovereignBiomeTheme(
      faction: FactionId.gaiaMonster,
      atmosphereTitle: 'Selva Bioluminescente Primordial',
      terrainGradient: <Color>[
        Color(0xFF09311D),
        Color(0xFF124B2B),
        Color(0xFF164126),
        Color(0xFF082619),
      ],
      gladeOuter: Color(0x3A10B981),
      gladeInner: Color(0x2A84CC16),
      zenithRayPrimary: Color(0x2210B981),
      zenithRaySecondary: Color(0x1E84CC16),
      particlePrimary: Color(0xCC34D399),
      particleSecondary: Color(0xCCBEF264),
      vignetteVoid: Color(0xFF030D08),
      particleUpwardDrift: -10.0,
    ),
    // 5: phageVirus — Nyx-Phage
    SovereignBiomeTheme(
      faction: FactionId.phageVirus,
      atmosphereTitle: 'Eclipse Bio-Quântico Phage-Ω',
      terrainGradient: <Color>[
        Color(0xFF1C0C24),
        Color(0xFF261130),
        Color(0xFF0F2D2E),
        Color(0xFF0A0918),
      ],
      gladeOuter: Color(0x36EC4899),
      gladeInner: Color(0x2814B8A6),
      zenithRayPrimary: Color(0x24EC4899),
      zenithRaySecondary: Color(0x1E14B8A6),
      particlePrimary: Color(0xCCEC4899),
      particleSecondary: Color(0xCC2DD4BF),
      vignetteVoid: Color(0xFF07040F),
      particleUpwardDrift: -12.0,
    ),
    // 6: neutral fallback
    SovereignBiomeTheme(
      faction: FactionId.neutral,
      atmosphereTitle: 'Vale da Singularidade Viva',
      terrainGradient: <Color>[
        Color(0xFF0E2C23),
        Color(0xFF143E2F),
        Color(0xFF113732),
        Color(0xFF0D2A29),
      ],
      gladeOuter: Color(0x381D6344),
      gladeInner: Color(0x28228B57),
      zenithRayPrimary: Color(0x1C00E5FF),
      zenithRaySecondary: Color(0x1810B981),
      particlePrimary: Color(0xAA67F3FF),
      particleSecondary: Color(0xAAFDE047),
      vignetteVoid: Color(0xFF050B12),
      particleUpwardDrift: -8.0,
    ),
  ];

  static SovereignBiomeTheme of(FactionId faction) =>
      byFactionIndex[faction.index];
}

/// Live climax simulation & VFX state for one Sovereign's showcase theater.
class SovereignShowcaseSession {
  final GameCatalog catalog;
  final FactionId sovereignFaction;
  FactionId rivalFaction;
  late SimulationWorld world;
  int generation;

  final List<VolumetricVfxInstance> volumetricVfxs = <VolumetricVfxInstance>[];
  final List<OrderPing> pings = <OrderPing>[];
  final List<CombatLightningAlert> combatAlerts = <CombatLightningAlert>[];
  final GroundCraterRingBuffer groundCraters =
      GroundCraterRingBuffer(capacity: 64);
  final WindFieldDP windField = WindFieldDP();

  // Zero-GC client-side 20Hz -> 60-144 FPS sub-tick interpolation buffers (never touches SimulationWorld!)
  final Float64List prevPosX = Float64List(SimulationWorld.maxEntities);
  final Float64List prevPosY = Float64List(SimulationWorld.maxEntities);
  final Float64List prevYaw = Float64List(SimulationWorld.maxEntities);
  final Int32List trackedEntityId = Int32List(SimulationWorld.maxEntities);

  double camWorldX = 128.0;
  double camWorldY = 84.0;

  SovereignShowcaseSession({
    required this.catalog,
    required this.sovereignFaction,
    required this.rivalFaction,
    this.generation = 0,
  }) {
    _spawnFreshWorld();
  }

  void capturePreTickSnapshot() {
    final maxSlot = world.activeHighWaterSlot;
    for (var i = 0; i <= maxSlot; i++) {
      if (world.active[i] == 0) {
        trackedEntityId[i] = 0;
        continue;
      }
      trackedEntityId[i] = world.entityIds[i];
      prevPosX[i] = Fix32.fromRaw(world.posXRaw[i]).toDouble();
      prevPosY[i] = Fix32.fromRaw(world.posYRaw[i]).toDouble();
      prevYaw[i] = math.atan2(
        Fix32.fromRaw(world.facingYRaw[i]).toDouble(),
        Fix32.fromRaw(world.facingXRaw[i]).toDouble(),
      );
    }
  }

  double interpolatedWorldX(int slot, double alpha) {
    final cur = Fix32.fromRaw(world.posXRaw[slot]).toDouble();
    if (trackedEntityId[slot] != world.entityIds[slot] || alpha >= 0.999) {
      return cur;
    }
    final prev = prevPosX[slot];
    if ((cur - prev).abs() > 3.0) return cur;
    return prev + (cur - prev) * alpha;
  }

  double interpolatedWorldY(int slot, double alpha) {
    final cur = Fix32.fromRaw(world.posYRaw[slot]).toDouble();
    if (trackedEntityId[slot] != world.entityIds[slot] || alpha >= 0.999) {
      return cur;
    }
    final prev = prevPosY[slot];
    if ((cur - prev).abs() > 3.0) return cur;
    return prev + (cur - prev) * alpha;
  }

  double interpolatedYaw(int slot, double alpha) {
    final cur = math.atan2(
      Fix32.fromRaw(world.facingYRaw[slot]).toDouble(),
      Fix32.fromRaw(world.facingXRaw[slot]).toDouble(),
    );
    if (trackedEntityId[slot] != world.entityIds[slot] || alpha >= 0.999) {
      return cur;
    }
    final prev = prevYaw[slot];
    final delta = SolarDpKinematics.shortestAngleDelta(prev, cur);
    return prev + delta * alpha;
  }

  void _spawnFreshWorld() {
    volumetricVfxs.clear();
    pings.clear();
    combatAlerts.clear();
    groundCraters.clear();
    windField.clear();
    trackedEntityId.fillRange(0, trackedEntityId.length, 0);
    final seed = 302150 + sovereignFaction.index * 131 + generation * 37;
    world = SimulationWorld.forSovereignShowcase(
      catalog: catalog,
      sovereignFaction: sovereignFaction,
      rivalFaction: rivalFaction,
      seed: seed,
    );
    camWorldX = world.mapWidth * 0.5 - 1.0;
    camWorldY = world.mapHeight * 0.5;
    capturePreTickSnapshot();
    consumeRecentSimEvents(cellSizeHint: 28.0);
  }

  void regenerate({FactionId? newRival}) {
    if (newRival != null && newRival.isPlayable) {
      rivalFaction = newRival;
    }
    generation++;
    _spawnFreshWorld();
  }

  void advanceVisualTimers(double dt, double visualTime) {
    windField.stepFrame(dt, visualTime);
    groundCraters.stepThermalCoolingDP(dt);
    for (var i = pings.length - 1; i >= 0; i--) {
      pings[i].ttl -= dt;
      if (pings[i].ttl <= 0) pings.removeAt(i);
    }
    for (var i = volumetricVfxs.length - 1; i >= 0; i--) {
      volumetricVfxs[i].ttl -= dt;
      if (volumetricVfxs[i].ttl <= 0) volumetricVfxs.removeAt(i);
    }
    for (var i = combatAlerts.length - 1; i >= 0; i--) {
      combatAlerts[i].ttl -= dt;
      if (combatAlerts[i].ttl <= 0) combatAlerts.removeAt(i);
    }
  }

  void updateSmartCamera(
    double dt,
    double visualTime,
    ShowcaseCameraMode mode,
  ) {
    final centerMapX = world.mapWidth * 0.5;
    final centerMapY = world.mapHeight * 0.5;
    double targetX = centerMapX + math.sin(visualTime * 0.28) * 5.2;
    double targetY = centerMapY + math.cos(visualTime * 0.22) * 2.4;

    if (mode == ShowcaseCameraMode.heroVanguard) {
      double? heroX;
      double? heroY;
      var combatSumX = 0.0;
      var combatSumY = 0.0;
      var combatCount = 0;

      final maxSlot = world.activeHighWaterSlot;
      for (var i = 0; i <= maxSlot; i++) {
        if (world.active[i] == 0) continue;
        final spec = catalog.byIndex(world.specIndices[i]);
        final wx = Fix32.fromRaw(world.posXRaw[i]).toDouble();
        final wy = Fix32.fromRaw(world.posYRaw[i]).toDouble();
        if (world.teamIds[i] == SimulationWorld.team0 && spec.isCommander) {
          heroX = wx;
          heroY = wy;
        } else if (spec.isMobile && !spec.isHarvester) {
          combatSumX += wx;
          combatSumY += wy;
          combatCount++;
        }
      }

      final centroidX = combatCount > 0 ? combatSumX / combatCount : centerMapX;
      final centroidY = combatCount > 0 ? combatSumY / combatCount : centerMapY;
      if (heroX != null && heroY != null) {
        targetX = heroX * 0.54 + centroidX * 0.46;
        targetY = heroY * 0.54 + centroidY * 0.46;
      } else {
        targetX = centroidX;
        targetY = centroidY;
      }
      // Smooth panoramic perimeter sweep so heroes, aircraft & powers shine around the centered console
      targetX += math.sin(visualTime * 0.42) * 5.6;
      targetY += math.cos(visualTime * 0.31) * 3.2;
    }

    targetX = targetX.clamp(14.0, world.mapWidth - 14.0);
    targetY = targetY.clamp(10.0, world.mapHeight - 10.0);

    final alpha = (1.0 - math.exp(-dt * 3.4)).clamp(0.0, 1.0);
    camWorldX += (targetX - camWorldX) * alpha;
    camWorldY += (targetY - camWorldY) * alpha;
  }

  bool _isHydroCanyonOrWater(double wx, double wy) {
    final cx = wx.floor();
    final cy = wy.floor();
    if (world.hasWaterObstacleAtCell(cx, cy)) return true;
    final sx = world.mapWidth / 64.0;
    final sy = world.mapHeight / 42.0;
    final nx = wx / sx;
    final ny = wy / sy;
    return nx >= 28.8 &&
        nx <= 35.2 &&
        ny >= 8.0 &&
        ny <= 34.0 &&
        (ny < 18.8 || ny > 23.2);
  }

  void consumeRecentSimEvents({double cellSizeHint = 28.0}) {
    for (final ev in world.recentEvents) {
      final pos = Offset(ev.x.toDouble(), ev.y.toDouble());
      switch (ev.type) {
        case SimEventType.unitUnderAttack:
        case SimEventType.baseUnderAttack:
          _registerAlert(
            pos,
            isBase: ev.type == SimEventType.baseUnderAttack,
            victimTeam: ev.teamId,
          );
        case SimEventType.explosion:
          final radCells = ev.radius.toDouble();
          windField.injectExplosionGust(
            worldX: pos.dx,
            worldY: pos.dy,
            radiusCells: radCells,
            impulse: radCells >= 2.0 ? 1.25 : 0.75,
          );
          groundCraters.recordImpact(
            kind: _isHydroCanyonOrWater(pos.dx, pos.dy)
                ? GroundScarKind.waterImpactRipple
                : (radCells >= 2.2
                    ? GroundScarKind.quantumVeinCrater
                    : GroundScarKind.ballisticCrater),
            wx: pos.dx,
            wy: pos.dy,
            radius: (radCells * 0.72).clamp(0.65, 2.4),
            faction: world.factionOfTeam(ev.teamId),
          );
          if (radCells >= 1.6) {
            if (volumetricVfxs.length >= 20) volumetricVfxs.removeAt(0);
            volumetricVfxs.add(
              VolumetricVfxInstance(
                kind: VolumetricVfxKind.mushroomExplosion,
                worldCell: pos,
                maxRadiusCells: radCells,
                primary: const Color(0xFFF97316),
                accent: const Color(0xFFFEF08A),
                totalTtl: 0.92,
              ),
            );
          } else {
            if (pings.length >= 24) pings.removeAt(0);
            pings.add(
              OrderPing(
                worldCell: pos,
                color: const Color(0xFFF97316),
                maxRadiusPx: radCells * cellSizeHint,
                totalTtl: 0.46,
              ),
            );
          }
        case SimEventType.abilityPulse:
          final fac = world.factionOfTeam(ev.teamId);
          final aRad = ev.radius.toDouble();
          windField.injectExplosionGust(
            worldX: pos.dx,
            worldY: pos.dy,
            radiusCells: aRad,
            impulse: 1.5,
          );
          groundCraters.recordImpact(
            kind: _isHydroCanyonOrWater(pos.dx, pos.dy)
                ? GroundScarKind.waterImpactRipple
                : GroundScarKind.quantumVeinCrater,
            wx: pos.dx,
            wy: pos.dy,
            radius: (aRad * 0.44).clamp(1.05, 2.5),
            faction: fac,
          );
          if (volumetricVfxs.length >= 20) volumetricVfxs.removeAt(0);
          volumetricVfxs.add(
            Vfx3DModels.fromAbilityPulse(
              abilityId: ev.specId,
              faction: fac,
              worldCell: pos,
              radiusCells: aRad,
              primary: AppConfig.factionPrimaryColor(fac),
              accent: AppConfig.factionAccentColor(fac),
            ),
          );
        case SimEventType.entityDestroyed:
          final dRad = ev.radius.toDouble();
          final vFac = world.factionOfTeam(ev.teamId);
          windField.injectExplosionGust(
            worldX: pos.dx,
            worldY: pos.dy,
            radiusCells: dRad * 1.2,
            impulse: dRad >= 1.6 ? 1.35 : 0.65,
          );
          GroundScarKind? destroyScar;
          if (ev.specId == 'obs_techno_tree') {
            destroyScar = GroundScarKind.treeStumpRuin;
          } else if (ev.specId == 'obs_habitat_dome_3021') {
            destroyScar = GroundScarKind.domeRubbleRuin;
          } else if (ev.specId == 'obs_tech_arch_3021') {
            destroyScar = GroundScarKind.archPylonRuin;
          } else if (ev.specId.startsWith('str_crystal_')) {
            destroyScar = GroundScarKind.crystalSocketDischarge;
          } else if (catalog.containsId(ev.specId) &&
              catalog.byId(ev.specId).isStructure) {
            destroyScar = GroundScarKind.structureFoundationRuin;
          } else if (_isHydroCanyonOrWater(pos.dx, pos.dy)) {
            destroyScar = GroundScarKind.waterImpactRipple;
          } else if (dRad >= 1.4) {
            destroyScar = GroundScarKind.ballisticCrater;
          }
          if (destroyScar != null) {
            groundCraters.recordImpact(
              kind: destroyScar,
              wx: pos.dx,
              wy: pos.dy,
              radius: (dRad * 0.72).clamp(0.85, 2.2),
              faction: vFac,
              coalesceNearby: destroyScar == GroundScarKind.ballisticCrater ||
                  destroyScar == GroundScarKind.waterImpactRipple,
            );
          }
          if (dRad >= 1.5) {
            if (volumetricVfxs.length >= 20) volumetricVfxs.removeAt(0);
            volumetricVfxs.add(
              VolumetricVfxInstance(
                kind: VolumetricVfxKind.mushroomExplosion,
                worldCell: pos,
                maxRadiusCells: dRad * 1.12,
                primary: const Color(0xFFFF3D71),
                accent: const Color(0xFFFEF08A),
                totalTtl: 1.0,
              ),
            );
          }
        case SimEventType.structureCompleted:
        case SimEventType.ultimateForged:
        case SimEventType.nuclearLockStart:
        case SimEventType.nuclearMissileLaunch:
          if (pings.length >= 24) pings.removeAt(0);
          pings.add(
            OrderPing(
              worldCell: pos,
              color: ev.type == SimEventType.nuclearLockStart
                  ? const Color(0xFFFF1744)
                  : (ev.type == SimEventType.ultimateForged ||
                          ev.type == SimEventType.nuclearMissileLaunch
                      ? const Color(0xFFFACC15)
                      : const Color(0xFF10B981)),
              maxRadiusPx: 44.0,
              totalTtl: 0.85,
            ),
          );
        case SimEventType.citadelVoltaicArc:
          if (volumetricVfxs.length >= 20) volumetricVfxs.removeAt(0);
          volumetricVfxs.add(
            VolumetricVfxInstance(
              kind: VolumetricVfxKind.empSparkRing,
              worldCell: pos,
              maxRadiusCells: ev.isCritical ? 1.35 : 0.95,
              primary: const Color(0xFF00E5FF),
              accent: ev.isCritical
                  ? const Color(0xFFFACC15)
                  : const Color(0xFFFFFFFF),
              totalTtl: 0.34,
            ),
          );
        case SimEventType.orbitalLaserStrike:
        case SimEventType.radialBombBarrage:
        case SimEventType.nuclearCataclysmImpact:
          final vRad = ev.radius.toDouble().clamp(1.2, 6.5);
          if (volumetricVfxs.length >= 20) volumetricVfxs.removeAt(0);
          volumetricVfxs.add(
            VolumetricVfxInstance(
              kind: VolumetricVfxKind.mushroomExplosion,
              worldCell: pos,
              maxRadiusCells: vRad,
              primary: ev.type == SimEventType.orbitalLaserStrike
                  ? const Color(0xFF00E5FF)
                  : const Color(0xFFF97316),
              accent: const Color(0xFFFEF08A),
              totalTtl: ev.type == SimEventType.nuclearCataclysmImpact ? 1.4 : 0.85,
            ),
          );
        case SimEventType.troopTacticalAbility:
          if (volumetricVfxs.length >= 20) volumetricVfxs.removeAt(0);
          volumetricVfxs.add(
            Vfx3DModels.fromTroopAbilityTag(
              vfxTag: ev.specId,
              worldCell: pos,
              radiusCells: ev.radius.toDouble(),
            ),
          );
        case SimEventType.weaponShot:
        case SimEventType.unitTrained:
          break;
      }
    }
  }

  void _registerAlert(
    Offset pos, {
    required bool isBase,
    required int victimTeam,
  }) {
    for (final existing in combatAlerts) {
      if (existing.isBase == isBase &&
          existing.victimTeam == victimTeam &&
          (existing.worldCell - pos).distance <= 3.5) {
        existing.worldCell = pos;
        existing.ttl = 2.4;
        return;
      }
    }
    if (combatAlerts.length >= 12) combatAlerts.removeAt(0);
    combatAlerts.add(
      CombatLightningAlert(
        worldCell: pos,
        isBase: isBase,
        victimTeam: victimTeam,
        ttl: 2.4,
      ),
    );
  }
}

/// `O(1)` Indexed Pool Controller driving the 6 Sovereign Live Gameplay Theaters
/// and a synchronized Zero-GC 3D turntable phase without rebuilding widget trees.
class SovereignShowcaseController extends ChangeNotifier {
  static const double _fixedStepSec = 1.0 / SimulationWorld.ticksPerSecond;
  static const double _transitionDurationSec = 0.32;

  final GameCatalog catalog;
  final List<SovereignShowcaseSession?> _sessions =
      List<SovereignShowcaseSession?>.filled(
        FactionId.values.length,
        null,
        growable: false,
      );
  final List<ui.Picture?> _biomePictures = List<ui.Picture?>.filled(
    FactionId.values.length,
    null,
    growable: false,
  );
  int _cachedBiomeMapW = -1;
  int _cachedBiomeMapH = -1;
  ui.Picture? _veinGroovesPicture;
  int _cachedVeinMapW = -1;
  int _cachedVeinMapH = -1;

  /// Shared zero-GC turntable phase for 3D Sovereign/Unit portraits on the Command Deck.
  final ValueNotifier<double> turntablePhase = ValueNotifier<double>(0.65);

  late SovereignShowcaseSession _activeSession;
  SovereignShowcaseSession? _previousSession;

  double _visualTime = 0.0;
  double _accumulator = 0.0;
  double _transitionProgress = 1.0;
  ShowcaseCameraMode _cameraMode = ShowcaseCameraMode.heroVanguard;
  bool _isTickerRunning = false;
  int _switchCount = 0;

  SovereignShowcaseController({
    required this.catalog,
    FactionId initialFaction = FactionId.solarHuman,
  }) {
    final startFac =
        initialFaction.isPlayable ? initialFaction : FactionId.solarHuman;
    _activeSession = _getOrCreateSession(startFac);
  }

  SovereignShowcaseSession get activeSession => _activeSession;
  SovereignShowcaseSession? get previousSession => _previousSession;
  FactionId get activeFaction => _activeSession.sovereignFaction;
  FactionId get activeRivalFaction => _activeSession.rivalFaction;
  double get visualTime => _visualTime;
  double get subTickAlpha => (_accumulator / _fixedStepSec).clamp(0.0, 1.0);
  double get transitionProgress => _transitionProgress;
  ShowcaseCameraMode get cameraMode => _cameraMode;
  bool get isTickerRunning => _isTickerRunning;
  int get switchCount => _switchCount;

  SovereignShowcaseSession? sessionForLoadedFaction(FactionId faction) =>
      _sessions[faction.index];

  SovereignShowcaseSession _getOrCreateSession(
    FactionId faction, {
    FactionId? rivalOverride,
  }) {
    final idx = faction.index;
    var existing = _sessions[idx];
    final desiredRival = (rivalOverride != null && rivalOverride.isPlayable)
        ? rivalOverride
        : SimulationWorld.defaultRivalFor(faction);
    if (existing == null) {
      existing = SovereignShowcaseSession(
        catalog: catalog,
        sovereignFaction: faction,
        rivalFaction: desiredRival,
      );
      _sessions[idx] = existing;
    } else if (rivalOverride != null &&
        rivalOverride.isPlayable &&
        existing.rivalFaction != rivalOverride) {
      existing.regenerate(newRival: rivalOverride);
    }
    return existing;
  }

  /// Switches the live gameplay theater to [faction] in strict `O(1)` time.
  void selectFaction(FactionId faction, {FactionId? rivalOverride}) {
    if (!faction.isPlayable) return;
    final next = _getOrCreateSession(faction, rivalOverride: rivalOverride);
    if (identical(next, _activeSession)) {
      notifyListeners();
      return;
    }
    _previousSession = _activeSession;
    _activeSession = next;
    _transitionProgress = 0.0;
    _switchCount++;
    notifyListeners();
  }

  void toggleCameraMode() {
    _cameraMode = _cameraMode == ShowcaseCameraMode.heroVanguard
        ? ShowcaseCameraMode.panoramicClash
        : ShowcaseCameraMode.heroVanguard;
    notifyListeners();
  }

  void resetActiveTheater() {
    _activeSession.regenerate();
    _transitionProgress = 0.25;
    notifyListeners();
  }

  void _setTickerRunning(bool running) {
    _isTickerRunning = running;
  }

  /// Advances ONLY the currently visible Sovereign theater (`O(1)` active simulation budget).
  void advanceFrame(double rawDt) {
    final dt = rawDt.clamp(0.0, 0.1);
    _visualTime += dt;
    turntablePhase.value = 0.65 + _visualTime * 1.15;

    if (_transitionProgress < 1.0) {
      _transitionProgress =
          (_transitionProgress + dt / _transitionDurationSec).clamp(0.0, 1.0);
      if (_transitionProgress >= 1.0) {
        _previousSession = null;
      }
    }

    _activeSession.advanceVisualTimers(dt, _visualTime);

    _accumulator += dt;
    while (_accumulator >= _fixedStepSec) {
      _accumulator -= _fixedStepSec;
      _stepSession(_activeSession);
    }

    _activeSession.updateSmartCamera(dt, _visualTime, _cameraMode);

    notifyListeners();
  }

  void _stepSession(SovereignShowcaseSession session) {
    session.capturePreTickSnapshot();
    session.world.stepTick();
    session.consumeRecentSimEvents();
    if (session.world.matchStatus != MatchStatus.ongoing ||
        session.world.currentTick > 3200) {
      session.regenerate();
    }
  }

  ui.Picture ensureBiomeGroundPicture(FactionId faction, int mapW, int mapH) {
    if (_cachedBiomeMapW != mapW || _cachedBiomeMapH != mapH) {
      for (var i = 0; i < _biomePictures.length; i++) {
        _biomePictures[i]?.dispose();
        _biomePictures[i] = null;
      }
      _cachedBiomeMapW = mapW;
      _cachedBiomeMapH = mapH;
    }
    final idx = faction.index;
    final cached = _biomePictures[idx];
    if (cached != null) return cached;

    const refCell = SovereignLiveBackdropPainter.refCellSize;
    final refW = mapW * refCell;
    final refH = mapH * refCell;
    final sxScale = mapW / Earth3021MapLayout.continentalWidth.toDouble();
    final syScale = mapH / Earth3021MapLayout.continentalHeight.toDouble();
    final srScale = math.max(0.45, math.min(sxScale, syScale));
    final mapRect = Rect.fromLTWH(0, 0, refW, refH);
    final theme = SovereignBiomeTheme.of(faction);
    final factionPrimary = AppConfig.factionPrimaryColor(faction);

    final rec = ui.PictureRecorder();
    final c = Canvas(rec, mapRect);

    final baseShader = LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: theme.terrainGradient,
    ).createShader(mapRect);
    c.drawRect(mapRect, Paint()..shader = baseShader);

    final outerPaint = Paint()..color = theme.gladeOuter;
    final innerPaint = Paint()..color = theme.gladeInner;
    for (final glade in const <(double, double, double)>[
      (48, 168, 36.0),
      (464, 168, 36.0),
      (256, 168, 34.0),
      (256, 104, 24.0),
      (256, 232, 24.0),
      (196, 168, 22.0),
      (316, 168, 22.0),
      (222, 104, 20.0),
      (290, 232, 20.0),
    ]) {
      final center =
          Offset(glade.$1 * sxScale * refCell, glade.$2 * syScale * refCell);
      c.drawCircle(center, glade.$3 * srScale * refCell, outerPaint);
      c.drawCircle(center, glade.$3 * srScale * refCell * 0.58, innerPaint);
    }

    // 1A. Point-reflection symmetric Compacted Dirt Roads & Tire-Track Ruts (`512×336`)
    final roadShoulder = Paint()
      ..color = const Color(0x883F3124)
      ..style = PaintingStyle.stroke
      ..strokeWidth = refCell * 2.4 * srScale
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final roadCrown = Paint()
      ..color = Color.lerp(const Color(0x9965503A), factionPrimary, 0.08)!
      ..style = PaintingStyle.stroke
      ..strokeWidth = refCell * 1.65 * srScale
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final roadTrack = Paint()
      ..color = const Color(0x5A302419)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round;
    const roadPolylines = <List<(double, double)>>[
      <(double, double)>[(48.0, 168.0), (196.0, 168.0), (242.0, 168.0)],
      <(double, double)>[(464.0, 168.0), (316.0, 168.0), (270.0, 168.0)],
      <(double, double)>[(196.0, 168.0), (222.0, 104.0), (244.0, 104.0)],
      <(double, double)>[(196.0, 168.0), (222.0, 232.0), (244.0, 232.0)],
      <(double, double)>[(316.0, 168.0), (290.0, 104.0), (268.0, 104.0)],
      <(double, double)>[(316.0, 168.0), (290.0, 232.0), (268.0, 232.0)],
    ];
    final roadPath = Path();
    for (final poly in roadPolylines) {
      roadPath
        ..reset()
        ..moveTo(
          poly.first.$1 * sxScale * refCell,
          poly.first.$2 * syScale * refCell,
        );
      for (var i = 1; i < poly.length; i++) {
        roadPath.lineTo(
          poly[i].$1 * sxScale * refCell,
          poly[i].$2 * syScale * refCell,
        );
      }
      c.drawPath(roadPath, roadShoulder);
      c.drawPath(roadPath, roadCrown);
      for (final rutOff in const <double>[-3.0, 3.0]) {
        c.save();
        c.translate(rutOff * srScale, rutOff * 0.5 * srScale);
        c.drawPath(roadPath, roadTrack);
        c.restore();
      }
    }

    // 1B. Interlocking Beveled Dark-Basalt Cobblestone Plazas (`tijolo_pedra_chao.png`)
    final mortarPaint = Paint()..color = const Color(0xC8141820);
    final cobbleStonePaint = Paint();
    final cobbleBorderPaint = Paint()
      ..color = Color.lerp(const Color(0x88475569), factionPrimary, 0.22)!
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4;
    final cobbleBevelPaint = Paint()
      ..color = const Color(0x70525E70)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.85;
    const cobbleShades = <Color>[
      Color(0xD8262C35),
      Color(0xD82F3742),
      Color(0xD837404D),
      Color(0xD8222830),
    ];
    void drawCobblePlaza(
      double cxCell,
      double cyCell,
      double halfWCell,
      double halfHCell,
    ) {
      final pRect = Rect.fromCenter(
        center: Offset(cxCell * sxScale * refCell, cyCell * syScale * refCell),
        width: halfWCell * 2.0 * sxScale * refCell,
        height: halfHCell * 2.0 * syScale * refCell,
      );
      c.drawRRect(
        RRect.fromRectAndRadius(pRect, const Radius.circular(8)),
        mortarPaint,
      );
      const stoneH = 6.5;
      const stoneW = 10.5;
      var row = 0;
      for (var y = pRect.top + 2.0; y < pRect.bottom - 3.5; y += stoneH) {
        final rowShift = row.isOdd ? stoneW * 0.5 : 0.0;
        var col = 0;
        for (var x = pRect.left + 2.0 + rowShift;
            x < pRect.right - 5.0;
            x += stoneW) {
          final hMix = (row * 31 + col * 17) & 3;
          final wVar = stoneW - 1.4 - (hMix == 2 ? 1.2 : 0.0);
          if (x + wVar > pRect.right - 1.5) break;
          final sRect = Rect.fromLTWH(x, y, wVar, stoneH - 1.2);
          cobbleStonePaint.color = cobbleShades[hMix];
          c.drawRRect(
            RRect.fromRectAndRadius(sRect, const Radius.circular(1.4)),
            cobbleStonePaint,
          );
          c.drawLine(
            Offset(sRect.left + 0.8, sRect.top + 0.6),
            Offset(sRect.right - 0.8, sRect.top + 0.6),
            cobbleBevelPaint,
          );
          col++;
        }
        row++;
      }
      c.drawRRect(
        RRect.fromRectAndRadius(pRect, const Radius.circular(8)),
        cobbleBorderPaint,
      );
    }

    drawCobblePlaza(240.0, 168.0, 4.2, 5.2);
    drawCobblePlaza(272.0, 168.0, 4.2, 5.2);
    drawCobblePlaza(242.0, 104.0, 3.4, 3.6);
    drawCobblePlaza(270.0, 232.0, 3.4, 3.6);

    // 1B-2. Continuous Bioluminescent Hydro-Canyon, Retaining Walls & Double Staircases (`512×336`)
    Structures3DModels.recordValleyCanyonAndTerracesOnGround(
      c,
      mapW: mapW,
      mapH: mapH,
      refCell: refCell,
      factionTint: factionPrimary,
    );

    // 1C. Meadow Field Stones & Wildflowers restricted to the live showcase corridor around Cor-Nexus (O(1) fast!)
    final stoneShadow = Paint()..color = const Color(0x50060D14);
    final stoneDark = Paint()..color = const Color(0xC6333B45);
    final stoneMid = Paint()..color = const Color(0xD64B5563);
    final stoneLight = Paint()..color = const Color(0xD66B7280);
    final flowerPetal = Paint()..color = const Color(0xC8F8FAFC);
    final flowerCore = Paint()..color = const Color(0xD8FACC15);
    final stonePath = Path();
    final riverMinX = (234.0 * sxScale).floor();
    final riverMaxX = (278.0 * sxScale).ceil();
    final showcaseMinX = math.max(4, (mapW ~/ 2) - 46);
    final showcaseMaxX = math.min(mapW - 5, (mapW ~/ 2) + 46);
    final showcaseMinY = math.max(4, (mapH ~/ 2) - 34);
    final showcaseMaxY = math.min(mapH - 5, (mapH ~/ 2) + 34);
    for (var gy = showcaseMinY; gy <= showcaseMaxY; gy += 3) {
      for (var gx = showcaseMinX; gx <= showcaseMaxX; gx += 3) {
        if (gx >= riverMinX && gx <= riverMaxX) continue;
        final h = ((gx * 92837111) ^ (gy * 689287499)) & 0xFFFF;
        if (h % 5 == 0) {
          final sx = (gx + ((h & 0xFF) / 255.0 - 0.5) * 1.4) * refCell;
          final sy = (gy + (((h >> 8) & 0xFF) / 255.0 - 0.5) * 1.4) * refCell;
          final sr = 2.5 + (h % 3) * 1.05;
          c.drawOval(
            Rect.fromCenter(
              center: Offset(sx + 1.3, sy + 1.1),
              width: sr * 2.2,
              height: sr * 1.35,
            ),
            stoneShadow,
          );
          stonePath
            ..reset()
            ..moveTo(sx - sr, sy + sr * 0.2)
            ..lineTo(sx - sr * 0.35, sy - sr * 0.85)
            ..lineTo(sx + sr * 0.65, sy - sr * 0.65)
            ..lineTo(sx + sr, sy + sr * 0.15)
            ..lineTo(sx + sr * 0.25, sy + sr * 0.68)
            ..close();
          c.drawPath(stonePath, stoneDark);
          stonePath
            ..reset()
            ..moveTo(sx - sr, sy + sr * 0.2)
            ..lineTo(sx - sr * 0.35, sy - sr * 0.85)
            ..lineTo(sx + sr * 0.25, sy - sr * 0.15)
            ..close();
          c.drawPath(stonePath, stoneLight);
          stonePath
            ..reset()
            ..moveTo(sx - sr * 0.35, sy - sr * 0.85)
            ..lineTo(sx + sr * 0.65, sy - sr * 0.65)
            ..lineTo(sx + sr * 0.25, sy - sr * 0.15)
            ..close();
          c.drawPath(stonePath, stoneMid);
        } else if (h % 7 == 0) {
          final fx = (gx + ((h & 0x7F) / 127.0 - 0.5) * 1.3) * refCell;
          final fy = (gy + (((h >> 7) & 0x7F) / 127.0 - 0.5) * 1.3) * refCell;
          for (final off in const <(double, double)>[
            (-2.0, -1.0),
            (2.2, -0.6),
            (0.2, 1.8),
          ]) {
            final p = Offset(fx + off.$1, fy + off.$2);
            c.drawCircle(p, 1.2, flowerPetal);
            c.drawCircle(p, 0.52, flowerCore);
          }
        }
      }
    }

    final postPaint = Paint()
      ..color = const Color(0xFF1E293B)
      ..strokeWidth = 2.1
      ..strokeCap = StrokeCap.round;
    final lampBeamPaint = Paint()
      ..color = const Color(0xEEFEF08A)
      ..strokeWidth = 1.35
      ..strokeCap = StrokeCap.round;
    final lampHaloPaint = Paint()..color = const Color(0x24FACC15);
    for (final lamp in const <(double, double)>[
      (236.0, 160.0),
      (276.0, 176.0),
      (236.0, 176.0),
      (276.0, 160.0),
      (222.0, 104.0),
      (290.0, 232.0),
    ]) {
      final lx = lamp.$1 * sxScale * refCell;
      final ly = lamp.$2 * syScale * refCell;
      c.drawCircle(Offset(lx, ly), 7.0, lampHaloPaint);
      c.drawLine(Offset(lx, ly), Offset(lx, ly - 10.0), postPaint);
      c.drawLine(Offset(lx, ly - 5.2), Offset(lx, ly - 10.0), lampBeamPaint);
    }

    // Faction-tinted tactical sub-grid inside showcase corridor (`O(1)` fast!)
    final gridCol = factionPrimary.withValues(
      alpha: faction == FactionId.axiomMachine ? 0.11 : 0.06,
    );
    final gridPaint = Paint()
      ..color = gridCol
      ..strokeWidth = 0.85;
    final gxStart = showcaseMinX & ~1;
    final gyStart = showcaseMinY & ~1;
    final gridTopPx = gyStart * refCell;
    final gridBotPx = showcaseMaxY * refCell;
    final gridLeftPx = gxStart * refCell;
    final gridRightPx = showcaseMaxX * refCell;
    for (var x = gxStart; x <= showcaseMaxX; x += 2) {
      final px = x * refCell;
      c.drawLine(Offset(px, gridTopPx), Offset(px, gridBotPx), gridPaint);
    }
    for (var y = gyStart; y <= showcaseMaxY; y += 2) {
      final py = y * refCell;
      c.drawLine(Offset(gridLeftPx, py), Offset(gridRightPx, py), gridPaint);
    }

    final pic = rec.endRecording();
    _biomePictures[idx] = pic;
    return pic;
  }

  ui.Picture ensureVeinGroovesPicture(int mapW, int mapH) {
    if (_veinGroovesPicture != null &&
        _cachedVeinMapW == mapW &&
        _cachedVeinMapH == mapH) {
      return _veinGroovesPicture!;
    }
    _veinGroovesPicture?.dispose();
    _cachedVeinMapW = mapW;
    _cachedVeinMapH = mapH;

    const refCell = SovereignLiveBackdropPainter.refCellSize;
    final sxScale = mapW / Earth3021MapLayout.continentalWidth.toDouble();
    final syScale = mapH / Earth3021MapLayout.continentalHeight.toDouble();
    final srScale = math.min(sxScale, syScale);
    final mapRect = Rect.fromLTWH(0, 0, mapW * refCell, mapH * refCell);
    final rec = ui.PictureRecorder();
    final c = Canvas(rec, mapRect);

    final grooveRimPaint = Paint()
      ..color = const Color(0x6C040C16)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6.0
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final groovePaint = Paint()
      ..color = const Color(0x9806131F)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.8
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final glowPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final branchRimPaint = Paint()
      ..color = const Color(0x5A040C16)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round;
    final branchGlowPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1
      ..strokeCap = StrokeCap.round;
    final path = Path();

    for (var segIdx = 0;
        segIdx < Earth3021MapLayout.veinSegments.length;
        segIdx++) {
      final seg = Earth3021MapLayout.veinSegments[segIdx];
      final pts = seg.waypoints;
      if (pts.length < 2) continue;
      final veinCol = switch (seg.channel) {
        VeinCurrentChannel.cyanNoosphere => const Color(0x4600E5FF),
        VeinCurrentChannel.emeraldBiogenesis => const Color(0x4610B981),
        VeinCurrentChannel.solarMatter => const Color(0x46FACC15),
      };
      glowPaint.color = veinCol;
      branchGlowPaint.color = veinCol;
      path
        ..reset()
        ..moveTo(
          pts.first.$1 * sxScale * refCell,
          pts.first.$2 * syScale * refCell,
        );
      for (var i = 1; i < pts.length; i++) {
        path.lineTo(
          pts[i].$1 * sxScale * refCell,
          pts[i].$2 * syScale * refCell,
        );
      }
      c.drawPath(path, grooveRimPaint);
      c.drawPath(path, groovePaint);
      c.drawPath(path, glowPaint);

      for (var i = 0; i < pts.length - 1; i++) {
        final x0 = pts[i].$1 * sxScale * refCell;
        final y0 = pts[i].$2 * syScale * refCell;
        final x1 = pts[i + 1].$1 * sxScale * refCell;
        final y1 = pts[i + 1].$2 * syScale * refCell;
        final dx = x1 - x0;
        final dy = y1 - y0;
        final segLen = math.sqrt(dx * dx + dy * dy);
        if (segLen < refCell * 2.0 * srScale) continue;
        final nx = -dy / segLen;
        final ny = dx / segLen;
        for (var b = 1; b <= 2; b++) {
          final t = b * 0.34;
          final bx = x0 + dx * t;
          final by = y0 + dy * t;
          final sign = (segIdx + i + b).isEven ? 1.0 : -1.0;
          final bLen = refCell * (0.55 + (b & 1) * 0.25) * srScale;
          final ex = bx + (dx / segLen) * bLen * 0.55 + nx * sign * bLen;
          final ey = by + (dy / segLen) * bLen * 0.55 + ny * sign * bLen;
          c.drawLine(Offset(bx, by), Offset(ex, ey), branchRimPaint);
          c.drawLine(Offset(bx, by), Offset(ex, ey), branchGlowPaint);
        }
      }
    }
    _veinGroovesPicture = rec.endRecording();
    return _veinGroovesPicture!;
  }

  @override
  void dispose() {
    for (var i = 0; i < _biomePictures.length; i++) {
      _biomePictures[i]?.dispose();
      _biomePictures[i] = null;
    }
    _cachedBiomeMapW = -1;
    _cachedBiomeMapH = -1;
    _veinGroovesPicture?.dispose();
    _veinGroovesPicture = null;
    _cachedVeinMapW = -1;
    _cachedVeinMapH = -1;
    turntablePhase.dispose();
    super.dispose();
  }
}

/// Isolated `RepaintBoundary` widget hosting the 60–144 FPS Sovereign Live Gameplay Canvas
/// with automatic `O(1)` hibernation when covered by another route or paused.
class SovereignLiveBackdrop extends StatefulWidget {
  final SovereignShowcaseController controller;

  const SovereignLiveBackdrop({
    super.key,
    required this.controller,
  });

  @override
  State<SovereignLiveBackdrop> createState() => _SovereignLiveBackdropState();
}

class _SovereignLiveBackdropState extends State<SovereignLiveBackdrop>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final Ticker _ticker;
  Duration? _lastElapsed;
  bool _appResumed = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _ticker = createTicker(_onTick);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncTickerActiveState();
  }

  @override
  void didUpdateWidget(covariant SovereignLiveBackdrop oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller._setTickerRunning(false);
    }
    _syncTickerActiveState();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _appResumed = state == AppLifecycleState.resumed;
    _syncTickerActiveState();
  }

  void _syncTickerActiveState() {
    if (!mounted) return;
    final routeCurrent = ModalRoute.of(context)?.isCurrent ?? true;
    final tickerEnabled = TickerMode.valuesOf(context).enabled;
    final reducedMotion = MediaQuery.disableAnimationsOf(context);
    final shouldRun =
        routeCurrent && tickerEnabled && _appResumed && !reducedMotion;

    if (shouldRun && !_ticker.isActive) {
      _lastElapsed = null;
      _ticker.start();
      widget.controller._setTickerRunning(true);
    } else if (!shouldRun && _ticker.isActive) {
      _ticker.stop();
      _lastElapsed = null;
      widget.controller._setTickerRunning(false);
    } else {
      widget.controller._setTickerRunning(_ticker.isActive);
    }
  }

  void _onTick(Duration elapsed) {
    final routeCurrent = mounted && (ModalRoute.of(context)?.isCurrent ?? true);
    if (!routeCurrent) {
      _syncTickerActiveState();
      return;
    }
    final prev = _lastElapsed;
    _lastElapsed = elapsed;
    if (prev == null) return;
    final dt = (elapsed - prev).inMicroseconds / 1000000.0;
    widget.controller.advanceFrame(dt);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    widget.controller._setTickerRunning(false);
    _ticker.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: CustomPaint(
        size: Size.infinite,
        painter: SovereignLiveBackdropPainter(
          controller: widget.controller,
        ),
      ),
    );
  }
}

/// Zero-GC 60–144 FPS 3D Isometric World Painter with `O(V)` Bucket-Insertion Depth Sort,
/// Per-Sovereign Atmospheric Biome Grading, and Symmetrical Panoramic Vignette Shader.
class SovereignLiveBackdropPainter extends CustomPainter {
  static const double refCellSize = 28.0;
  static const int _yBuckets = 256;
  static const List<int> _ciuraGaps = <int>[132, 57, 23, 10, 4, 1];

  // Static zero-GC scratch arrays for `O(V)` Bucket + Ciura-Shell Painter's Algorithm
  static final Int32List _groundBucketHead = Int32List(_yBuckets);
  static final Int32List _groundBucketTail = Int32List(_yBuckets);
  static final Int32List _groundBucketCount = Int32List(_yBuckets);
  static final Int32List _airBucketHead = Int32List(_yBuckets);
  static final Int32List _airBucketTail = Int32List(_yBuckets);
  static final Int32List _airBucketCount = Int32List(_yBuckets);
  static final Int32List _bucketNext = Int32List(SimulationWorld.maxEntities);
  static final Int32List _sortedGround = Int32List(SimulationWorld.maxEntities);
  static final Int32List _sortedAir = Int32List(SimulationWorld.maxEntities);
  static final Float64List _windSway = Float64List(8);
  static final Float64List _sparkJitter = Float64List(8);

  // Pre-allocated zero-GC Paints & Paths
  static final Paint _voidPaint = Paint();
  static final Paint _grassPaintA = Paint()
    ..color = const Color(0x7822C55E)
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1.3
    ..strokeCap = StrokeCap.round;
  static final Paint _grassPaintB = Paint()
    ..color = const Color(0x6434D399)
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1.15
    ..strokeCap = StrokeCap.round;
  static final Paint _particlePaintA = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 3.0
    ..strokeCap = StrokeCap.round;
  static final Paint _particlePaintB = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 2.4
    ..strokeCap = StrokeCap.round;
  static final Paint _rayPaint = Paint()..style = PaintingStyle.fill;
  static final Paint _hpBgPaint = Paint()..color = const Color(0xB8020617);
  static final Paint _hpFillPaint = Paint()..color = const Color(0xFF22C55E);
  static final Paint _shieldFillPaint = Paint()..color = const Color(0xFF38BDF8);
  static final Paint _vignettePaint = Paint();
  static final Paint _flashTintPaint = Paint();
  static final Path _particlePathA = Path();
  static final Path _particlePathB = Path();
  static final Path _sparkHeadsPath = Path();

  final SovereignShowcaseController controller;

  Size? _cachedShaderSize;
  FactionId? _cachedShaderFaction;
  Shader? _cachedVignetteShader;

  SovereignLiveBackdropPainter({
    required this.controller,
  }) : super(repaint: controller);

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 0 || size.height <= 0) return;
    Iso3D.flushDeferredPictures();

    final session = controller.activeSession;
    final faction = session.sovereignFaction;
    final theme = SovereignBiomeTheme.of(faction);
    final t = controller.visualTime;

    _voidPaint.color = theme.vignetteVoid;
    canvas.drawRect(Offset.zero & size, _voidPaint);

    // Panoramic centered framing (`focalScreenX = 0.50`, wide tactical zoom for 360° perimeter combat)
    const focalScreenX = 0.50;
    const focalScreenY = 0.47;
    final cellSize =
        (size.width / (size.width >= 900 ? 44.0 : 35.0)).clamp(18.5, 31.0);

    paintWorldScene(
      canvas: canvas,
      size: size,
      catalog: controller.catalog,
      world: session.world,
      biomeTheme: theme,
      groundPic: controller.ensureBiomeGroundPicture(
        faction,
        session.world.mapWidth,
        session.world.mapHeight,
      ),
      veinPic: controller.ensureVeinGroovesPicture(
        session.world.mapWidth,
        session.world.mapHeight,
      ),
      camWorldX: session.camWorldX,
      camWorldY: session.camWorldY,
      focalScreenX: focalScreenX,
      focalScreenY: focalScreenY,
      cellSize: cellSize,
      visualTime: t,
      volumetricVfxs: session.volumetricVfxs,
      pings: session.pings,
      combatAlerts: session.combatAlerts,
      groundCraters: session.groundCraters,
      windField: session.windField,
      interpSession: session,
      subTickAlpha: controller.subTickAlpha,
    );

    // Sovereign Atmospheric Zenith Light Rays (`O(1)`, 3 volumetric polygons)
    _paintFactionZenithRays(canvas, size, theme, t);

    // Smooth `320ms` Sovereign-Switch Chromatic Pulse & Atmospheric Crossfade
    final trans = controller.transitionProgress;
    if (trans < 1.0) {
      final pulseAlpha = math.sin(trans * math.pi) * 0.24;
      if (pulseAlpha > 0.005) {
        _flashTintPaint.color =
            AppConfig.factionPrimaryColor(faction).withValues(alpha: pulseAlpha);
        canvas.drawRect(Offset.zero & size, _flashTintPaint);
      }
    }

    // Symmetrical Panoramic Optical Vignette (`O(1)` cached — crisp 360° perimeter gameplay)
    _ensureOpticalShaders(size, faction);
    _vignettePaint.shader = _cachedVignetteShader;
    canvas.drawRect(Offset.zero & size, _vignettePaint);
  }

  void _ensureOpticalShaders(Size size, FactionId faction) {
    if (_cachedShaderSize == size &&
        _cachedShaderFaction == faction &&
        _cachedVignetteShader != null) {
      return;
    }
    _cachedShaderSize = size;
    _cachedShaderFaction = faction;

    final theme = SovereignBiomeTheme.of(faction);
    final primary = AppConfig.factionPrimaryColor(faction);
    final rect = Offset.zero & size;

    _cachedVignetteShader = RadialGradient(
      center: const Alignment(0.0, -0.04),
      radius: 1.08,
      colors: <Color>[
        theme.vignetteVoid.withValues(alpha: 0.10),
        theme.vignetteVoid.withValues(alpha: 0.42),
        Color.lerp(theme.vignetteVoid, primary, 0.08)!
            .withValues(alpha: 0.84),
      ],
      stops: const <double>[0.0, 0.72, 1.0],
    ).createShader(rect);
  }

  static void _paintFactionZenithRays(
    Canvas canvas,
    Size size,
    SovereignBiomeTheme theme,
    double visualTime,
  ) {
    final drift = math.sin(visualTime * 0.45) * size.width * 0.04;
    for (var r = 0; r < 3; r++) {
      final topX = size.width * (0.28 + r * 0.24) + drift * (r.isEven ? 1 : -1);
      final spread = size.width * (0.11 + r * 0.02);
      Iso3D.scratchPath
        ..reset()
        ..moveTo(topX - spread * 0.35, 0)
        ..lineTo(topX + spread * 0.35, 0)
        ..lineTo(topX + spread * 1.35, size.height)
        ..lineTo(topX - spread * 0.55, size.height)
        ..close();
      _rayPaint.color = r.isEven ? theme.zenithRayPrimary : theme.zenithRaySecondary;
      canvas.drawPath(Iso3D.scratchPath, _rayPaint);
    }
  }

  /// Shared zero-GC 3D isometric battle renderer (`O(V)` depth-sorted) usable by both
  /// `SovereignLiveBackdropPainter` and `OpeningIntroScreen`.
  static void paintWorldScene({
    required Canvas canvas,
    required Size size,
    required GameCatalog catalog,
    required SimulationWorld world,
    required SovereignBiomeTheme biomeTheme,
    required ui.Picture groundPic,
    required ui.Picture veinPic,
    required double camWorldX,
    required double camWorldY,
    required double focalScreenX,
    required double focalScreenY,
    required double cellSize,
    required double visualTime,
    List<VolumetricVfxInstance> volumetricVfxs = const <VolumetricVfxInstance>[],
    List<OrderPing> pings = const <OrderPing>[],
    List<CombatLightningAlert> combatAlerts = const <CombatLightningAlert>[],
    GroundCraterRingBuffer? groundCraters,
    WindFieldDP? windField,
    SovereignShowcaseSession? interpSession,
    double subTickAlpha = 1.0,
  }) {
    final originX = camWorldX * cellSize - size.width * focalScreenX;
    final originY = camWorldY * cellSize - size.height * focalScreenY;

    final cullMargin = cellSize * 4.5;
    final cullLeft = originX - cullMargin;
    final cullRight = originX + size.width + cullMargin;
    final cullTop = originY - cullMargin;
    final cullBottom = originY + size.height + cullMargin + 44.0;

    canvas.save();
    canvas.translate(-originX, -originY);

    // 1. Pre-recorded `O(1)` Faction Biome Terrain, Real-Time GPU GLSL Water & Singularity Bridge
    _drawScaledPicture(canvas, groundPic, cellSize);
    WaterShaderRenderer.instance.renderWaterBodies(
      canvas,
      mapW: world.mapWidth,
      mapH: world.mapHeight,
      cellSize: cellSize,
      cullLeft: cullLeft,
      cullRight: cullRight,
      cullTop: cullTop,
      cullBottom: cullBottom,
      visualTime: visualTime,
      windDirX: windField?.prevailingDirX ?? 0.65,
    );
    final sxScale = world.mapWidth / Earth3021MapLayout.continentalWidth.toDouble();
    final syScale = world.mapHeight / Earth3021MapLayout.continentalHeight.toDouble();
    Structures3DModels.renderBridge3D(
      canvas,
      cx: (world.mapWidth * 0.5) * cellSize,
      cy: (world.mapHeight * 0.5) * cellSize,
      widthPx: 22.0 * math.max(0.55, sxScale) * cellSize,
      heightPx: 11.0 * math.max(0.55, syScale) * cellSize,
      visualTime: visualTime,
    );

    // 2. Frustum-Culled Swaying Flora & Faction-Specific Atmospheric Particles (`WindFieldDP` `O(1)`)
    _paintFloraAndFactionParticles(
      canvas,
      world,
      biomeTheme,
      cellSize,
      visualTime,
      originX,
      originY,
      size,
      windField,
    );

    // 3. Pre-recorded `O(1)` TerraVein Conduits + Live Electric Faction Currents + Persistent 3D Ground Craters
    _drawScaledPicture(canvas, veinPic, cellSize);
    _paintLiveTerraVeinSparks(
      canvas,
      world,
      biomeTheme.faction,
      cellSize,
      visualTime,
      cullLeft,
      cullRight,
      cullTop,
      cullBottom,
    );
    if (groundCraters != null && groundCraters.count > 0) {
      Vfx3DModels.renderGroundCraterBuffer3D(
        canvas,
        buffer: groundCraters,
        cellSize: cellSize,
        cullLeft: cullLeft,
        cullRight: cullRight,
        cullTop: cullTop,
        cullBottom: cullBottom,
        visualTime: visualTime,
        windField: windField,
      );
    }

    // 4. `O(V)` 256-Bucket + Ciura-Shell Painter's Algorithm Depth Partition (`0..activeHighWaterSlot`)
    _groundBucketHead.fillRange(0, _yBuckets, -1);
    _groundBucketCount.fillRange(0, _yBuckets, 0);
    _airBucketHead.fillRange(0, _yBuckets, -1);
    _airBucketCount.fillRange(0, _yBuckets, 0);
    final invYSpan = 1.0 / math.max(1.0, cullBottom - cullTop);
    var maxGroundBucket = 0;
    var maxAirBucket = 0;
    final maxSlot = world.activeHighWaterSlot;

    for (var i = 0; i <= maxSlot; i++) {
      if (world.active[i] == 0) continue;
      final px = Fix32.fromRaw(world.posXRaw[i]).toDouble() * cellSize;
      final py = Fix32.fromRaw(world.posYRaw[i]).toDouble() * cellSize;
      if (px < cullLeft || px > cullRight || py < cullTop || py > cullBottom) {
        continue;
      }
      final b =
          (((py - cullTop) * invYSpan) * (_yBuckets - 1)).toInt().clamp(
                0,
                _yBuckets - 1,
              );
      _bucketNext[i] = -1;
      final spec = catalog.byIndex(world.specIndices[i]);
      if (_isSlotAirborne(world, catalog, i, spec)) {
        if (_airBucketHead[b] < 0) {
          _airBucketHead[b] = i;
          _airBucketTail[b] = i;
        } else {
          _bucketNext[_airBucketTail[b]] = i;
          _airBucketTail[b] = i;
        }
        final c = ++_airBucketCount[b];
        if (c > maxAirBucket) maxAirBucket = c;
      } else {
        if (_groundBucketHead[b] < 0) {
          _groundBucketHead[b] = i;
          _groundBucketTail[b] = i;
        } else {
          _bucketNext[_groundBucketTail[b]] = i;
          _groundBucketTail[b] = i;
        }
        final c = ++_groundBucketCount[b];
        if (c > maxGroundBucket) maxGroundBucket = c;
      }
    }

    var groundCount = 0;
    var airCount = 0;
    for (var b = 0; b < _yBuckets; b++) {
      for (var s = _groundBucketHead[b]; s >= 0; s = _bucketNext[s]) {
        _sortedGround[groundCount++] = s;
      }
      for (var s = _airBucketHead[b]; s >= 0; s = _bucketNext[s]) {
        _sortedAir[airCount++] = s;
      }
    }

    // Exact sub-bucket Y + socket-under-crystal refinement (`O(V)` linear when sparse, Ciura-Shell on dense bridge chokes)
    _refinePainterDepthOrder(
      world,
      catalog,
      _sortedGround,
      groundCount,
      maxGroundBucket,
    );
    _refinePainterDepthOrder(
      world,
      catalog,
      _sortedAir,
      airCount,
      maxAirBucket,
    );

    // 4.1. Airborne `Z = 0` Ground Shadows
    for (var k = 0; k < airCount; k++) {
      final slot = _sortedAir[k];
      final spec = catalog.byIndex(world.specIndices[slot]);
      final px = (interpSession != null
              ? interpSession.interpolatedWorldX(slot, subTickAlpha)
              : Fix32.fromRaw(world.posXRaw[slot]).toDouble()) *
          cellSize;
      final py = (interpSession != null
              ? interpSession.interpolatedWorldY(slot, subTickAlpha)
              : Fix32.fromRaw(world.posYRaw[slot]).toDouble()) *
          cellSize;
      final r =
          math.max(7.5, (spec.collisionRadiusMilliCells / 1000.0) * cellSize);
      Units3DModels.renderAirborneGroundShadow3D(
        canvas,
        spec: spec,
        faction: world.factionOfTeam(world.teamIds[slot]),
        cx: px,
        cy: py,
        radius: r,
        visualTime: visualTime,
        heroMounted: world.heroMounted[slot] != 0,
        seedSlot: slot,
      );
    }

    // 4.2. Depth-Sorted Ground 3D Structures & Units
    for (var k = 0; k < groundCount; k++) {
      final slot = _sortedGround[k];
      _paintEntity3D(
        canvas,
        catalog,
        world,
        slot,
        catalog.byIndex(world.specIndices[slot]),
        cellSize: cellSize,
        visualTime: visualTime,
        isAir: false,
        windField: windField,
        interpSession: interpSession,
        subTickAlpha: subTickAlpha,
      );
    }

    // 4.3. Depth-Sorted Airborne 3D Aircraft & Winged Sovereign Heroes
    for (var k = 0; k < airCount; k++) {
      final slot = _sortedAir[k];
      _paintEntity3D(
        canvas,
        catalog,
        world,
        slot,
        catalog.byIndex(world.specIndices[slot]),
        cellSize: cellSize,
        visualTime: visualTime,
        isAir: true,
        windField: windField,
        interpSession: interpSession,
        subTickAlpha: subTickAlpha,
      );
    }

    // 5. 3D Projectiles, Continuous Quasar Beams & Ultimate Volleys (`0..projHighWaterSlot`)
    _paintProjectiles3D(
      canvas,
      catalog,
      world,
      cellSize,
      cullLeft,
      cullRight,
      cullTop,
      cullBottom,
    );

    // 6. Volumetric 3D Powers & Multi-Stage Mushroom Explosions
    for (final vfx in volumetricVfxs) {
      final vx = vfx.worldCell.dx * cellSize;
      final vy = vfx.worldCell.dy * cellSize;
      final vr = vfx.maxRadiusCells * cellSize + 40.0;
      if (vx + vr < cullLeft ||
          vx - vr > cullRight ||
          vy + vr < cullTop ||
          vy - vr > cullBottom) {
        continue;
      }
      Vfx3DModels.renderVolumetricVfx3D(
        canvas,
        vfx: vfx,
        cellSize: cellSize,
        visualTime: visualTime,
      );
    }

    // 7. Shockwave Rings & Flashing Combat Lightning Bolts (`⚡`)
    for (final ping in pings) {
      if (ping.totalTtl <= 1e-6) continue;
      final progress = (1.0 - ping.ttl / ping.totalTtl).clamp(0.0, 1.0);
      Iso3D.strokeCircle(
        canvas,
        Offset(ping.worldCell.dx * cellSize, ping.worldCell.dy * cellSize),
        6.0 + progress * ping.maxRadiusPx,
        Iso3D.withAlpha(ping.color, (1.0 - progress).clamp(0.0, 1.0)),
        2.4,
      );
    }

    if (combatAlerts.isNotEmpty) {
      final flashOn = ((visualTime * 10.0).floor()).isEven;
      for (final alert in combatAlerts) {
        final px = alert.worldCell.dx * cellSize;
        final py =
            alert.worldCell.dy * cellSize - (alert.isBase ? 25.0 : 17.0);
        Iso3D.fillCircle(
          canvas,
          Offset(px, py),
          (alert.isBase ? 13.0 : 9.5) * (flashOn ? 1.12 : 0.86),
          Iso3D.withAlpha(
            alert.isBase ? const Color(0xFFFF3D71) : const Color(0xFFFACC15),
            flashOn ? 0.30 : 0.12,
          ),
        );
      }
    }

    canvas.restore();
  }

  static void _drawScaledPicture(
    Canvas canvas,
    ui.Picture pic,
    double cellSize,
  ) {
    final s = cellSize / refCellSize;
    if ((s - 1.0).abs() <= 1e-4) {
      canvas.drawPicture(pic);
    } else {
      canvas.save();
      canvas.scale(s, s);
      canvas.drawPicture(pic);
      canvas.restore();
    }
  }

  static void _paintFloraAndFactionParticles(
    Canvas canvas,
    SimulationWorld world,
    SovereignBiomeTheme theme,
    double cellSize,
    double visualTime,
    double originX,
    double originY,
    Size size,
    WindFieldDP? windField,
  ) {
    final minCx = (originX / cellSize).floor().clamp(1, world.mapWidth - 2);
    final maxCx =
        ((originX + size.width) / cellSize).ceil().clamp(1, world.mapWidth - 2);
    final minCy = (originY / cellSize).floor().clamp(1, world.mapHeight - 2);
    final maxCy = ((originY + size.height) / cellSize)
        .ceil()
        .clamp(1, world.mapHeight - 2);

    if (windField == null) {
      for (var w = 0; w < 8; w++) {
        _windSway[w] = math.sin(visualTime * 1.9 + w * 0.785) * 2.3;
      }
    }

    final h = cellSize * 0.23;
    final hB = h * 0.84;
    Iso3D.scratchPath.reset();
    Iso3D.scratchPathB.reset();
    _particlePathA.reset();
    _particlePathB.reset();
    var hasPartA = false;
    var hasPartB = false;
    final driftX =
        windField != null ? windField.prevailingDirX * (visualTime * 4.5) : 0.0;

    final sxScale = world.mapWidth / Earth3021MapLayout.continentalWidth.toDouble();
    final canyonMinX = (236.0 * sxScale).floor();
    final canyonMaxX = (276.0 * sxScale).ceil();

    for (var cy = minCy; cy <= maxCy; cy += 2) {
      for (var cx = minCx; cx <= maxCx; cx += 2) {
        final hash = ((cx * 73856093) ^ (cy * 19349663)) & 0xFFFF;
        if (hash % 3 == 0) continue;
        final gx = (cx + ((hash & 0xFF) / 255.0 - 0.5) * 1.1) * cellSize;
        final gy = (cy + (((hash >> 8) & 0xFF) / 255.0 - 0.5) * 1.1) * cellSize;
        final sway = windField != null
            ? windField.sampleSwayPxAtCell(cx, cy)
            : _windSway[(cx + cy) & 7];

        // Never sprout grass blades on top of Hydro-Canyon water or Steel-Photon Bridge decks!
        if (cx < canyonMinX || cx > canyonMaxX) {
          Iso3D.scratchPath
            ..moveTo(gx, gy)
            ..lineTo(gx - 2.1 + sway, gy - h);
          Iso3D.scratchPathB
            ..moveTo(gx + 2.4, gy + 0.8)
            ..lineTo(gx + 3.8 + sway, gy - hB);
        }

        if (hash % 7 == 0) {
          final cycle =
              ((visualTime * 0.35 + (hash & 31) * 0.07) % 1.0);
          final px =
              gx + ((driftX + math.sin(visualTime * 1.4 + hash) * 5.0) % 10.0);
          final py = gy - h + cycle * theme.particleUpwardDrift;
          if (hash.isEven) {
            _particlePathA
              ..moveTo(px, py)
              ..lineTo(px + 0.06, py);
            hasPartA = true;
          } else {
            _particlePathB
              ..moveTo(px, py)
              ..lineTo(px + 0.06, py);
            hasPartB = true;
          }
        }
      }
    }

    canvas.drawPath(Iso3D.scratchPath, _grassPaintA);
    canvas.drawPath(Iso3D.scratchPathB, _grassPaintB);
    if (hasPartA) {
      _particlePaintA.color = theme.particlePrimary;
      canvas.drawPath(_particlePathA, _particlePaintA);
    }
    if (hasPartB) {
      _particlePaintB.color = theme.particleSecondary;
      canvas.drawPath(_particlePathB, _particlePaintB);
    }
  }

  static bool _comesAfterInPainterOrder(
    SimulationWorld world,
    GameCatalog catalog,
    int slotA,
    int slotB,
  ) {
    final yA = world.posYRaw[slotA];
    final yB = world.posYRaw[slotB];
    if (yA != yB) return yA > yB;
    final layerA = catalog.byIndex(world.specIndices[slotA]).isResource ? 0 : 1;
    final layerB = catalog.byIndex(world.specIndices[slotB]).isResource ? 0 : 1;
    if (layerA != layerB) return layerA > layerB;
    return slotA > slotB;
  }

  static void _refinePainterDepthOrder(
    SimulationWorld world,
    GameCatalog catalog,
    Int32List slots,
    int count,
    int maxBucketLen,
  ) {
    if (count <= 1) return;
    final startGapIdx = maxBucketLen > 24 ? 0 : _ciuraGaps.length - 1;
    for (var gIdx = startGapIdx; gIdx < _ciuraGaps.length; gIdx++) {
      final gap = _ciuraGaps[gIdx];
      if (gap >= count) continue;
      for (var a = gap; a < count; a++) {
        final keySlot = slots[a];
        var b = a - gap;
        while (b >= 0 &&
            _comesAfterInPainterOrder(world, catalog, slots[b], keySlot)) {
          slots[b + gap] = slots[b];
          b -= gap;
        }
        slots[b + gap] = keySlot;
      }
    }
  }

  static void _paintLiveTerraVeinSparks(
    Canvas canvas,
    SimulationWorld world,
    FactionId faction,
    double cellSize,
    double visualTime,
    double cullLeft,
    double cullRight,
    double cullTop,
    double cullBottom,
  ) {
    for (var j = 0; j < 8; j++) {
      _sparkJitter[j] = math.sin(visualTime * 14.0 + j * 0.9) * 1.8;
    }
    _sparkHeadsPath.reset();
    var anySparkHeads = false;
    final factionTint = AppConfig.factionPrimaryColor(faction);
    final sxScale = world.mapWidth / Earth3021MapLayout.continentalWidth.toDouble();
    final syScale = world.mapHeight / Earth3021MapLayout.continentalHeight.toDouble();

    for (final channel in VeinCurrentChannel.values) {
      final (Color baseHalo, Color baseCore) = switch (channel) {
        VeinCurrentChannel.cyanNoosphere => (
          const Color(0x4000E5FF),
          const Color(0xBE00E5FF),
        ),
        VeinCurrentChannel.emeraldBiogenesis => (
          const Color(0x4010B981),
          const Color(0xBE10B981),
        ),
        VeinCurrentChannel.solarMatter => (
          const Color(0x40FACC15),
          const Color(0xBEFACC15),
        ),
      };
      final haloCol = Color.lerp(baseHalo, factionTint.withValues(alpha: 0.32), 0.28)!;
      final coreCol = Color.lerp(baseCore, factionTint, 0.25)!;

      Iso3D.scratchPath.reset();
      var hasSparks = false;

      for (var segIdx = 0;
          segIdx < Earth3021MapLayout.veinSegments.length;
          segIdx++) {
        final seg = Earth3021MapLayout.veinSegments[segIdx];
        if (seg.channel != channel) continue;
        final pts = seg.waypoints;
        for (var i = 0; i < pts.length - 1; i++) {
          final ax = pts[i].$1 * sxScale * cellSize;
          final ay = pts[i].$2 * syScale * cellSize;
          final bx = pts[i + 1].$1 * sxScale * cellSize;
          final by = pts[i + 1].$2 * syScale * cellSize;
          if ((ax < cullLeft && bx < cullLeft) ||
              (ax > cullRight && bx > cullRight) ||
              (ay < cullTop && by < cullTop) ||
              (ay > cullBottom && by > cullBottom)) {
            continue;
          }
          final dx = bx - ax;
          final dy = by - ay;
          final lenSq = dx * dx + dy * dy;
          if (lenSq < 1.0) continue;
          final invLen = 1.0 / math.sqrt(lenSq);
          final perpX = -dy * invLen;
          final perpY = dx * invLen;

          for (var pulseIdx = 0; pulseIdx < 2; pulseIdx++) {
            final rawPhase =
                visualTime * 0.46 + i * 0.27 + pulseIdx * 0.5 + segIdx * 0.13;
            final t = rawPhase - rawPhase.floorToDouble();
            final hx = ax + dx * t;
            final hy = ay + dy * t;
            final tailT = (t - 0.15).clamp(0.0, 1.0);
            final tx = ax + dx * tailT;
            final ty = ay + dy * tailT;
            final jit = _sparkJitter[(i + pulseIdx + segIdx) & 7];

            Iso3D.scratchPath
              ..moveTo(tx, ty)
              ..quadraticBezierTo(
                (hx + tx) * 0.5 + perpX * jit,
                (hy + ty) * 0.5 + perpY * jit,
                hx,
                hy,
              );
            _sparkHeadsPath
              ..moveTo(hx, hy)
              ..lineTo(hx + 0.05, hy);
            hasSparks = true;
            anySparkHeads = true;
          }
        }
      }
      if (hasSparks) {
        Iso3D.strokePath(canvas, Iso3D.scratchPath, haloCol, 4.2, round: true);
        Iso3D.strokePath(canvas, Iso3D.scratchPath, coreCol, 1.7, round: true);
      }
    }

    if (anySparkHeads) {
      Iso3D.strokePath(
        canvas,
        _sparkHeadsPath,
        const Color(0xCCFFFFFF),
        4.0,
        round: true,
      );
    }
  }

  static bool _isSlotAirborne(
    SimulationWorld world,
    GameCatalog catalog,
    int slot,
    GameObjectSpec spec,
  ) {
    if (spec.isFlying) return true;
    if (spec.isCommander && world.heroMounted[slot] != 0) {
      final f = world.factionOfTeam(world.teamIds[slot]);
      if (!f.isPlayable) return false;
      final mId = catalog.factionById(f).mountSpecId;
      return catalog.containsId(mId) && catalog.byId(mId).isFlying;
    }
    return false;
  }

  static double _entityLiftPx(
    SimulationWorld world,
    GameCatalog catalog,
    int slot,
    GameObjectSpec spec,
  ) {
    if (spec.isAircraft) return Iso3D.airUnitBaseAltitude * Iso3D.zScale;
    if (spec.isMount && spec.isFlying) {
      return Iso3D.flyingMountBaseAltitude * Iso3D.zScale;
    }
    if (spec.isCommander && world.heroMounted[slot] != 0) {
      return _isSlotAirborne(world, catalog, slot, spec)
          ? Iso3D.flyingHeroBaseAltitude * Iso3D.zScale
          : 6.5 * Iso3D.zScale;
    }
    return 0.0;
  }

  static void _paintEntity3D(
    Canvas canvas,
    GameCatalog catalog,
    SimulationWorld world,
    int i,
    GameObjectSpec spec, {
    required double cellSize,
    required double visualTime,
    required bool isAir,
    WindFieldDP? windField,
    SovereignShowcaseSession? interpSession,
    double subTickAlpha = 1.0,
  }) {
    final wx = spec.isMobile && interpSession != null
        ? interpSession.interpolatedWorldX(i, subTickAlpha)
        : Fix32.fromRaw(world.posXRaw[i]).toDouble();
    final wy = spec.isMobile && interpSession != null
        ? interpSession.interpolatedWorldY(i, subTickAlpha)
        : Fix32.fromRaw(world.posYRaw[i]).toDouble();
    final px = wx * cellSize;
    final py = wy * cellSize;
    final radius =
        math.max(7.5, (spec.collisionRadiusMilliCells / 1000.0) * cellSize);
    final hpRatio =
        (world.hp[i] / math.max(1, world.maxHp[i])).clamp(0.0, 1.0);
    final windQ = windField?.quantizedGustStateAtWorld(wx, wy) ?? 0;

    if (spec.isObstacle || spec.isResource) {
      final pluggedFac = spec.id == 'res_terravein_node'
          ? world.pluggedCrystalFactionAtSocket(wx.round(), wy.round())
          : null;
      Structures3DModels.renderNeutralObject3D(
        canvas,
        specId: spec.id,
        cx: px,
        cy: py,
        radius: radius,
        visualTime: visualTime,
        hpRatio: hpRatio,
        windQ: windQ,
        pluggedFaction: pluggedFac,
      );
      if (spec.isDestructibleObstacle && world.hp[i] < world.maxHp[i]) {
        final barW = math.max(22.0, radius * 1.75);
        final barX = px - barW * 0.5;
        final barY = py - radius * 1.45 - 6.0;
        canvas.drawRect(Rect.fromLTWH(barX, barY, barW, 2.8), _hpBgPaint);
        canvas.drawRect(
          Rect.fromLTWH(barX, barY, barW * hpRatio, 2.8),
          _hpFillPaint,
        );
      }
      return;
    }

    final team = world.teamIds[i];
    final faction = world.factionOfTeam(team);
    final primary = AppConfig.factionPrimaryColor(faction);
    final accent = AppConfig.factionAccentColor(faction);
    final angle = interpSession != null
        ? interpSession.interpolatedYaw(i, subTickAlpha)
        : math.atan2(
            Fix32.fromRaw(world.facingYRaw[i]).toDouble(),
            Fix32.fromRaw(world.facingXRaw[i]).toDouble(),
          );
    final shieldRatio = world.maxShield[i] > 0
        ? (world.shield[i] / world.maxShield[i]).clamp(0.0, 1.0)
        : 0.0;
    final cdLeft = world.cooldownTicks[i];
    final cdTotal = spec.attackCooldownTicks;
    final ticksSinceShot = (cdLeft > 0 && cdTotal > 0)
        ? ((cdTotal - cdLeft) + subTickAlpha)
        : 99.0;
    final recoilProgress =
        ticksSinceShot < 6.0 ? (ticksSinceShot / 6.0).clamp(0.02, 0.99) : 0.0;
    final isFiring = ticksSinceShot < 2.5;

    // Subtle sovereign hero aura ring on Team 0's chosen protagonist
    if (spec.isCommander && team == SimulationWorld.team0) {
      Iso3D.strokeOval(
        canvas,
        Rect.fromCenter(
          center: Offset(px, py),
          width: (radius + 7.5) * 2.0,
          height: (radius + 7.5) * 2.0 * Iso3D.tiltY,
        ),
        Iso3D.withAlpha(primary, 0.65),
        2.1,
      );
    }

    if (spec.isStructure) {
      final building = world.underConstruction[i] != 0;
      final totalBuild = math.max(1, world.constructionTotalTicks[i]);
      final buildPct = building
          ? 1.0 -
              (world.constructionTicksLeft[i] / totalBuild).clamp(0.0, 1.0)
          : 1.0;
      final isSentry = !spec.isMainBase &&
          !spec.isEnergyCrystal &&
          !spec.id.startsWith('rea_');
      final turretYaw = isSentry && world.cooldownTicks[i] == 0
          ? angle + math.sin(visualTime * 1.45 + i * 0.9) * 0.78
          : angle;

      Structures3DModels.renderFactionStructure3D(
        canvas,
        spec: spec,
        faction: faction,
        cx: px,
        cy: py,
        radius: radius,
        turretYaw: turretYaw,
        primary: primary,
        accent: accent,
        visualTime: visualTime,
        underConstruction: building,
        constructionProgress: buildPct,
        isProducing: !building && world.producingSpecIndex[i] >= 0,
        hpRatio: hpRatio,
        seedSlot: i,
        isFiring: isFiring,
        recoilProgress: recoilProgress,
        windQ: windQ,
      );
    } else {
      final order = EntityOrder.values[world.orders[i]];
      final isMoving = order == EntityOrder.move ||
          order == EntityOrder.attackMove ||
          order == EntityOrder.harvestGather ||
          order == EntityOrder.harvestReturn ||
          order == EntityOrder.constructStructure;
      final turretYaw = spec.isMachine && world.cooldownTicks[i] == 0
          ? angle + math.sin(visualTime * 1.65 + i * 1.1) * 0.30
          : angle;

      Units3DModels.renderUnitOrWeapon3D(
        canvas,
        spec: spec,
        faction: faction,
        cx: px,
        cy: py,
        radius: radius,
        yaw: angle,
        turretYaw: turretYaw,
        primary: primary,
        accent: accent,
        visualTime: visualTime,
        isMoving: isMoving,
        heroMounted: world.heroMounted[i] != 0,
        heroHasUltimate: world.heroUltimateEquipped[i] != 0,
        abilityReady: world.abilityCooldownLeft[i] == 0,
        shieldRatio: shieldRatio,
        hpRatio: hpRatio,
        seedSlot: i,
        drawGroundShadow: !isAir,
        isFiring: isFiring,
        recoilProgress: recoilProgress,
      );
    }

    if (spec.isCommander || world.hp[i] < world.maxHp[i]) {
      final barW = math.max(22.0, radius * 1.95);
      final barX = px - barW * 0.5;
      final isGroundMountedHero =
          !isAir && spec.isCommander && world.heroMounted[i] != 0;
      final barY = py -
          (isAir
              ? (spec.isCommander ? radius * 1.80 + 19.0 : radius + 25.0)
              : (spec.isStructure
                  ? radius * 1.36 + 7.0
                  : (isGroundMountedHero
                      ? radius * 2.04 + 12.0
                      : (spec.isCommander
                          ? radius * 1.68 + 9.0
                          : radius * 1.2 + 8.0))));
      if (world.maxShield[i] > 0) {
        canvas.drawRect(Rect.fromLTWH(barX, barY - 3.2, barW, 2.3), _hpBgPaint);
        canvas.drawRect(
          Rect.fromLTWH(barX, barY - 3.2, barW * shieldRatio, 2.3),
          _shieldFillPaint,
        );
      }
      canvas.drawRect(Rect.fromLTWH(barX, barY, barW, 3.0), _hpBgPaint);
      canvas.drawRect(
        Rect.fromLTWH(barX, barY, barW * hpRatio, 3.0),
        _hpFillPaint,
      );
    }
  }

  static void _paintProjectiles3D(
    Canvas canvas,
    GameCatalog catalog,
    SimulationWorld world,
    double cellSize,
    double cullLeft,
    double cullRight,
    double cullTop,
    double cullBottom,
  ) {
    final maxProj = world.projHighWaterSlot;
    for (var p = 0; p <= maxProj; p++) {
      if (world.projActive[p] == 0) continue;
      final sx = Fix32.fromRaw(world.projStartXRaw[p]).toDouble() * cellSize;
      final syBase =
          Fix32.fromRaw(world.projStartYRaw[p]).toDouble() * cellSize;
      final px = Fix32.fromRaw(world.projXRaw[p]).toDouble() * cellSize;
      final pyBase = Fix32.fromRaw(world.projYRaw[p]).toDouble() * cellSize;
      if (math.max(sx, px) < cullLeft ||
          math.min(sx, px) > cullRight ||
          math.max(syBase, pyBase) < cullTop ||
          math.min(syBase, pyBase) > cullBottom) {
        continue;
      }

      final startLift = world.projFromAir[p] != 0
          ? Iso3D.airUnitBaseAltitude * Iso3D.zScale
          : 0.0;
      var targetLift = 0.0;
      final tSlot = world.findSlotByEntityId(world.projTargetEntityId[p]);
      if (tSlot >= 0) {
        targetLift = _entityLiftPx(
          world,
          catalog,
          tSlot,
          catalog.byIndex(world.specIndices[tSlot]),
        );
      }
      final total = math.max(1, world.projTotalTicks[p]);
      final progress =
          ((total - world.projTicksLeft[p]) / total).clamp(0.0, 1.0);
      final curLift = startLift + (targetLift - startLift) * progress;

      final pSpec = catalog.byIndex(world.projSpecIndex[p]);
      final fac = world.factionOfTeam(world.projTeam[p]);
      Vfx3DModels.renderProjectile3D(
        canvas,
        faction: fac,
        isUltimate: pSpec.id.startsWith('prj_ult_'),
        isSplash: world.projSplashMilli[p] > 0,
        startPx: Offset(sx, syBase - startLift),
        currentPx: Offset(px, pyBase - curLift),
        primary: AppConfig.factionPrimaryColor(fac),
        accent: AppConfig.factionAccentColor(fac),
      );
    }
  }

  @override
  bool shouldRepaint(covariant SovereignLiveBackdropPainter oldDelegate) {
    return oldDelegate.controller != controller;
  }
}
