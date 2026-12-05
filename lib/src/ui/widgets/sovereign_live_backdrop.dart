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

  double camWorldX = 31.0;
  double camWorldY = 21.0;

  SovereignShowcaseSession({
    required this.catalog,
    required this.sovereignFaction,
    required this.rivalFaction,
    this.generation = 0,
  }) {
    _spawnFreshWorld();
  }

  void _spawnFreshWorld() {
    volumetricVfxs.clear();
    pings.clear();
    combatAlerts.clear();
    final seed = 302150 + sovereignFaction.index * 131 + generation * 37;
    world = SimulationWorld.forSovereignShowcase(
      catalog: catalog,
      sovereignFaction: sovereignFaction,
      rivalFaction: rivalFaction,
      seed: seed,
    );
    camWorldX = 30.5;
    camWorldY = 21.0;
    consumeRecentSimEvents(cellSizeHint: 28.0);
  }

  void regenerate({FactionId? newRival}) {
    if (newRival != null && newRival.isPlayable) {
      rivalFaction = newRival;
    }
    generation++;
    _spawnFreshWorld();
  }

  void advanceVisualTimers(double dt) {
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
    double targetX = 32.0 + math.sin(visualTime * 0.28) * 5.2;
    double targetY = 21.0 + math.cos(visualTime * 0.22) * 2.4;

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

      final centroidX = combatCount > 0 ? combatSumX / combatCount : 32.0;
      final centroidY = combatCount > 0 ? combatSumY / combatCount : 21.0;
      if (heroX != null && heroY != null) {
        targetX = heroX * 0.58 + centroidX * 0.42;
        targetY = heroY * 0.58 + centroidY * 0.42;
      } else {
        targetX = centroidX;
        targetY = centroidY;
      }
      targetX += math.sin(visualTime * 0.36) * 1.6;
      targetY += math.cos(visualTime * 0.29) * 0.9;
    }

    targetX = targetX.clamp(14.0, world.mapWidth - 14.0);
    targetY = targetY.clamp(10.0, world.mapHeight - 10.0);

    final alpha = (1.0 - math.exp(-dt * 3.4)).clamp(0.0, 1.0);
    camWorldX += (targetX - camWorldX) * alpha;
    camWorldY += (targetY - camWorldY) * alpha;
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
          if (volumetricVfxs.length >= 20) volumetricVfxs.removeAt(0);
          volumetricVfxs.add(
            Vfx3DModels.fromAbilityPulse(
              abilityId: ev.specId,
              faction: fac,
              worldCell: pos,
              radiusCells: ev.radius.toDouble(),
              primary: AppConfig.factionPrimaryColor(fac),
              accent: AppConfig.factionAccentColor(fac),
            ),
          );
        case SimEventType.entityDestroyed:
          final dRad = ev.radius.toDouble();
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
          if (pings.length >= 24) pings.removeAt(0);
          pings.add(
            OrderPing(
              worldCell: pos,
              color: ev.type == SimEventType.ultimateForged
                  ? const Color(0xFFFACC15)
                  : const Color(0xFF10B981),
              maxRadiusPx: 44.0,
              totalTtl: 0.85,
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
  ui.Picture? _veinGroovesPicture;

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

    _activeSession.advanceVisualTimers(dt);

    _accumulator += dt;
    while (_accumulator >= _fixedStepSec) {
      _accumulator -= _fixedStepSec;
      _stepSession(_activeSession);
    }

    _activeSession.updateSmartCamera(dt, _visualTime, _cameraMode);

    notifyListeners();
  }

  void _stepSession(SovereignShowcaseSession session) {
    session.world.stepTick();
    session.consumeRecentSimEvents();
    if (session.world.matchStatus != MatchStatus.ongoing ||
        session.world.currentTick > 3200) {
      session.regenerate();
    }
  }

  ui.Picture ensureBiomeGroundPicture(FactionId faction, int mapW, int mapH) {
    final idx = faction.index;
    final cached = _biomePictures[idx];
    if (cached != null) return cached;

    const refCell = SovereignLiveBackdropPainter.refCellSize;
    final refW = mapW * refCell;
    final refH = mapH * refCell;
    final mapRect = Rect.fromLTWH(0, 0, refW, refH);
    final theme = SovereignBiomeTheme.of(faction);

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
      (15, 21, 9.8),
      (49, 21, 9.8),
      (32, 21, 9.0),
      (16, 10, 6.4),
      (16, 33, 6.4),
      (48, 10, 6.4),
      (48, 33, 6.4),
    ]) {
      final center = Offset(glade.$1 * refCell, glade.$2 * refCell);
      c.drawCircle(center, glade.$3 * refCell, outerPaint);
      c.drawCircle(center, glade.$3 * refCell * 0.58, innerPaint);
    }

    // Faction-tinted tactical sub-grid
    final gridCol = AppConfig.factionPrimaryColor(faction).withValues(
      alpha: faction == FactionId.axiomMachine ? 0.11 : 0.06,
    );
    final gridPaint = Paint()
      ..color = gridCol
      ..strokeWidth = 0.85;
    for (var x = 0; x <= mapW; x += 2) {
      final px = x * refCell;
      c.drawLine(Offset(px, 0), Offset(px, refH), gridPaint);
    }
    for (var y = 0; y <= mapH; y += 2) {
      final py = y * refCell;
      c.drawLine(Offset(0, py), Offset(refW, py), gridPaint);
    }

    final pic = rec.endRecording();
    _biomePictures[idx] = pic;
    return pic;
  }

  ui.Picture ensureVeinGroovesPicture(int mapW, int mapH) {
    if (_veinGroovesPicture != null) return _veinGroovesPicture!;
    const refCell = SovereignLiveBackdropPainter.refCellSize;
    final mapRect = Rect.fromLTWH(0, 0, mapW * refCell, mapH * refCell);
    final rec = ui.PictureRecorder();
    final c = Canvas(rec, mapRect);

    final groovePaint = Paint()
      ..color = const Color(0x5A05101A)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4.6
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final glowPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.9
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final path = Path();

    for (final seg in Earth3021MapLayout.veinSegments) {
      final pts = seg.waypoints;
      if (pts.length < 2) continue;
      glowPaint.color = switch (seg.channel) {
        VeinCurrentChannel.cyanNoosphere => const Color(0x3800E5FF),
        VeinCurrentChannel.emeraldBiogenesis => const Color(0x3810B981),
        VeinCurrentChannel.solarMatter => const Color(0x38FACC15),
      };
      path
        ..reset()
        ..moveTo(pts.first.$1 * refCell, pts.first.$2 * refCell);
      for (var i = 1; i < pts.length; i++) {
        path.lineTo(pts[i].$1 * refCell, pts[i].$2 * refCell);
      }
      c.drawPath(path, groovePaint);
      c.drawPath(path, glowPaint);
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
    _veinGroovesPicture?.dispose();
    _veinGroovesPicture = null;
    turntablePhase.dispose();
    super.dispose();
  }
}

/// Isolated `RepaintBoundary` widget hosting the 60–144 FPS Sovereign Live Gameplay Canvas
/// with automatic `O(1)` hibernation when covered by another route or paused.
class SovereignLiveBackdrop extends StatefulWidget {
  final SovereignShowcaseController controller;
  final bool asymmetricCommandDeck;

  const SovereignLiveBackdrop({
    super.key,
    required this.controller,
    this.asymmetricCommandDeck = true,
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
          asymmetricCommandDeck: widget.asymmetricCommandDeck,
        ),
      ),
    );
  }
}

/// Zero-GC 60–144 FPS 3D Isometric World Painter with `O(V)` Bucket-Insertion Depth Sort,
/// Per-Sovereign Atmospheric Biome Grading, and Cached Optical Vignette Shaders.
class SovereignLiveBackdropPainter extends CustomPainter {
  static const double refCellSize = 28.0;
  static const int _yBuckets = 256;

  // Static zero-GC scratch arrays for `O(V)` Bucket-Insertion Painter's Algorithm
  static final Int32List _groundBucketHead = Int32List(_yBuckets);
  static final Int32List _groundBucketTail = Int32List(_yBuckets);
  static final Int32List _airBucketHead = Int32List(_yBuckets);
  static final Int32List _airBucketTail = Int32List(_yBuckets);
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
  static final Paint _scrimLeftPaint = Paint();
  static final Paint _flashTintPaint = Paint();
  static final Path _particlePathA = Path();
  static final Path _particlePathB = Path();
  static final Path _sparkHeadsPath = Path();

  final SovereignShowcaseController controller;
  final bool asymmetricCommandDeck;

  Size? _cachedShaderSize;
  FactionId? _cachedShaderFaction;
  bool? _cachedAsymmetric;
  Shader? _cachedVignetteShader;
  Shader? _cachedLeftScrimShader;

  SovereignLiveBackdropPainter({
    required this.controller,
    required this.asymmetricCommandDeck,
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

    final isWideDeck =
        asymmetricCommandDeck && size.width >= 900 && size.width > size.height;
    final focalScreenX = isWideDeck ? 0.63 : 0.50;
    final focalScreenY = isWideDeck ? 0.46 : 0.44;
    final cellSize = (size.width / (isWideDeck ? 36.0 : 30.0)).clamp(21.0, 38.0);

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

    // Cached `O(1)` Optical Vignette & Asymmetric HUD Readability Mask
    _ensureOpticalShaders(size, faction, isWideDeck);
    _vignettePaint.shader = _cachedVignetteShader;
    canvas.drawRect(Offset.zero & size, _vignettePaint);
    if (isWideDeck && _cachedLeftScrimShader != null) {
      _scrimLeftPaint.shader = _cachedLeftScrimShader;
      canvas.drawRect(Offset.zero & size, _scrimLeftPaint);
    }
  }

  void _ensureOpticalShaders(Size size, FactionId faction, bool wideDeck) {
    if (_cachedShaderSize == size &&
        _cachedShaderFaction == faction &&
        _cachedAsymmetric == wideDeck &&
        _cachedVignetteShader != null) {
      return;
    }
    _cachedShaderSize = size;
    _cachedShaderFaction = faction;
    _cachedAsymmetric = wideDeck;

    final theme = SovereignBiomeTheme.of(faction);
    final primary = AppConfig.factionPrimaryColor(faction);
    final rect = Offset.zero & size;

    _cachedVignetteShader = RadialGradient(
      center: Alignment(wideDeck ? 0.28 : 0.0, -0.08),
      radius: wideDeck ? 1.08 : 0.98,
      colors: <Color>[
        theme.vignetteVoid.withValues(alpha: wideDeck ? 0.14 : 0.28),
        theme.vignetteVoid.withValues(alpha: wideDeck ? 0.56 : 0.68),
        Color.lerp(theme.vignetteVoid, primary, 0.08)!
            .withValues(alpha: 0.90),
      ],
      stops: const <double>[0.0, 0.68, 1.0],
    ).createShader(rect);

    if (wideDeck) {
      _cachedLeftScrimShader = LinearGradient(
        begin: Alignment.centerLeft,
        end: Alignment.centerRight,
        colors: <Color>[
          theme.vignetteVoid.withValues(alpha: 0.86),
          theme.vignetteVoid.withValues(alpha: 0.54),
          theme.vignetteVoid.withValues(alpha: 0.0),
        ],
        stops: const <double>[0.0, 0.38, 0.66],
      ).createShader(rect);
    } else {
      _cachedLeftScrimShader = null;
    }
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

    // 1. Pre-recorded `O(1)` Faction Biome Terrain & Singularity Bridge
    _drawScaledPicture(canvas, groundPic, cellSize);
    Structures3DModels.renderBridge3D(
      canvas,
      cx: 32 * cellSize,
      cy: 21 * cellSize,
      widthPx: 11.5 * cellSize,
      heightPx: 5.2 * cellSize,
      visualTime: visualTime,
    );

    // 2. Frustum-Culled Swaying Flora & Faction-Specific Atmospheric Particles
    _paintFloraAndFactionParticles(
      canvas,
      world,
      biomeTheme,
      cellSize,
      visualTime,
      originX,
      originY,
      size,
    );

    // 3. Pre-recorded `O(1)` TerraVein Conduits + Live Electric Faction Currents
    _drawScaledPicture(canvas, veinPic, cellSize);
    _paintLiveTerraVeinSparks(
      canvas,
      biomeTheme.faction,
      cellSize,
      visualTime,
      cullLeft,
      cullRight,
      cullTop,
      cullBottom,
    );

    // 4. `O(V)` Bucket-Insertion Painter's Algorithm Depth Partition (`0..activeHighWaterSlot`)
    _groundBucketHead.fillRange(0, _yBuckets, -1);
    _airBucketHead.fillRange(0, _yBuckets, -1);
    final invYSpan = 1.0 / math.max(1.0, cullBottom - cullTop);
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
      } else {
        if (_groundBucketHead[b] < 0) {
          _groundBucketHead[b] = i;
          _groundBucketTail[b] = i;
        } else {
          _bucketNext[_groundBucketTail[b]] = i;
          _groundBucketTail[b] = i;
        }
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

    // Exact sub-bucket Y refinement (`O(V)` linear pass over pre-bucketed sequence)
    for (var a = 1; a < groundCount; a++) {
      final keySlot = _sortedGround[a];
      final keyY = world.posYRaw[keySlot];
      var b = a - 1;
      while (b >= 0 && world.posYRaw[_sortedGround[b]] > keyY) {
        _sortedGround[b + 1] = _sortedGround[b];
        b--;
      }
      _sortedGround[b + 1] = keySlot;
    }
    for (var a = 1; a < airCount; a++) {
      final keySlot = _sortedAir[a];
      final keyY = world.posYRaw[keySlot];
      var b = a - 1;
      while (b >= 0 && world.posYRaw[_sortedAir[b]] > keyY) {
        _sortedAir[b + 1] = _sortedAir[b];
        b--;
      }
      _sortedAir[b + 1] = keySlot;
    }

    // 4.1. Airborne `Z = 0` Ground Shadows
    for (var k = 0; k < airCount; k++) {
      final slot = _sortedAir[k];
      final spec = catalog.byIndex(world.specIndices[slot]);
      final px = Fix32.fromRaw(world.posXRaw[slot]).toDouble() * cellSize;
      final py = Fix32.fromRaw(world.posYRaw[slot]).toDouble() * cellSize;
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
  ) {
    final minCx = (originX / cellSize).floor().clamp(1, world.mapWidth - 2);
    final maxCx =
        ((originX + size.width) / cellSize).ceil().clamp(1, world.mapWidth - 2);
    final minCy = (originY / cellSize).floor().clamp(1, world.mapHeight - 2);
    final maxCy = ((originY + size.height) / cellSize)
        .ceil()
        .clamp(1, world.mapHeight - 2);

    for (var w = 0; w < 8; w++) {
      _windSway[w] = math.sin(visualTime * 1.9 + w * 0.785) * 2.3;
    }

    final h = cellSize * 0.23;
    final hB = h * 0.84;
    Iso3D.scratchPath.reset();
    Iso3D.scratchPathB.reset();
    _particlePathA.reset();
    _particlePathB.reset();
    var hasPartA = false;
    var hasPartB = false;

    for (var cy = minCy; cy <= maxCy; cy += 2) {
      for (var cx = minCx; cx <= maxCx; cx += 2) {
        final hash = ((cx * 73856093) ^ (cy * 19349663)) & 0xFFFF;
        if (hash % 3 == 0) continue;
        final gx = (cx + ((hash & 0xFF) / 255.0 - 0.5) * 1.1) * cellSize;
        final gy = (cy + (((hash >> 8) & 0xFF) / 255.0 - 0.5) * 1.1) * cellSize;
        final sway = _windSway[(cx + cy) & 7];

        Iso3D.scratchPath
          ..moveTo(gx, gy)
          ..lineTo(gx - 2.1 + sway, gy - h);
        Iso3D.scratchPathB
          ..moveTo(gx + 2.4, gy + 0.8)
          ..lineTo(gx + 3.8 + sway, gy - hB);

        if (hash % 7 == 0) {
          final cycle =
              ((visualTime * 0.35 + (hash & 31) * 0.07) % 1.0);
          final px = gx + math.sin(visualTime * 1.4 + hash) * 5.0;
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

  static void _paintLiveTerraVeinSparks(
    Canvas canvas,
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
          final ax = pts[i].$1 * cellSize;
          final ay = pts[i].$2 * cellSize;
          final bx = pts[i + 1].$1 * cellSize;
          final by = pts[i + 1].$2 * cellSize;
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
    if (_isSlotAirborne(world, catalog, slot, spec)) {
      return Iso3D.flyingHeroBaseAltitude * Iso3D.zScale;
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
  }) {
    final px = Fix32.fromRaw(world.posXRaw[i]).toDouble() * cellSize;
    final py = Fix32.fromRaw(world.posYRaw[i]).toDouble() * cellSize;
    final radius =
        math.max(7.5, (spec.collisionRadiusMilliCells / 1000.0) * cellSize);

    if (spec.isObstacle || spec.isResource) {
      Structures3DModels.renderNeutralObject3D(
        canvas,
        specId: spec.id,
        cx: px,
        cy: py,
        radius: radius,
        visualTime: visualTime,
      );
      return;
    }

    final team = world.teamIds[i];
    final faction = world.factionOfTeam(team);
    final primary = AppConfig.factionPrimaryColor(faction);
    final accent = AppConfig.factionAccentColor(faction);
    final angle = math.atan2(
      Fix32.fromRaw(world.facingYRaw[i]).toDouble(),
      Fix32.fromRaw(world.facingXRaw[i]).toDouble(),
    );
    final hpRatio =
        (world.hp[i] / math.max(1, world.maxHp[i])).clamp(0.0, 1.0);
    final shieldRatio = world.maxShield[i] > 0
        ? (world.shield[i] / world.maxShield[i]).clamp(0.0, 1.0)
        : 0.0;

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
      );
    } else {
      final order = EntityOrder.values[world.orders[i]];
      final isMoving = order == EntityOrder.move ||
          order == EntityOrder.attackMove ||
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
      );
    }

    if (spec.isCommander || world.hp[i] < world.maxHp[i]) {
      final barW = math.max(22.0, radius * 1.95);
      final barX = px - barW * 0.5;
      final barY = py -
          (isAir
              ? (radius + 25.0)
              : (spec.isStructure ? radius * 1.36 + 7.0 : radius * 1.2 + 8.0));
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
    return oldDelegate.controller != controller ||
        oldDelegate.asymmetricCommandDeck != asymmetricCommandDeck;
  }
}
