import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:exofront_core/exofront_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../config/app_config.dart';
import '../../game/exofront_flame_game.dart';
import '../../game/render3d/render3d.dart';
import 'tactical_minimap.dart';
import 'terravein_icons.dart';

/// Compact Chamfered Holographic Battle Console (`v5.4.0+31`):
/// `[ Left Wing (width W): Permanent Live Sovereign | Center Core: Tactical Minimap + G1..G4 | Right Wing (width W): Live Troop Holo-3D + [E][R][T] + 6 Squad Mini-Portraits ]`
///
/// Guarantees:
/// - Exact horizontal symmetry (`minimapCenter.dx == screenWidth * 0.50` across all landscape viewports);
/// - Compact desktop footprint (`maxWidth: 980px`, freeing bottom-left, bottom-right, and top-left corners);
/// - Zero-GC `60–144 FPS` live portraits via `CustomPainter(repaint: game.portraitPhaseNotifier)` inside `RepaintBoundary` (zero `setState` per frame);
/// - Zero `RenderFlex` overflow across `1920×1080` down to `800×360` (even under `TextScaler 2.0x`).
class TacticalCommandDeckHud extends StatelessWidget {
  static const double maxConsoleWidth = 980.0;
  static const List<String> buildHotkeys = <String>['Z', 'C', 'V', 'G'];
  static int get frameCacheHits => _CommandDeckFramePainter._cacheHits;

  final ExoFrontFlameGame game;
  final GameCatalog catalog;
  final HudTelemetry hud;
  final TacticalTouchMode touchMode;
  final bool showBuildMenu;
  final List<String> factionBuildStructures;
  final List<String> factionCraftAndTrainIds;
  final VoidCallback onToggleAttackMove;
  final VoidCallback onToggleBuildMenu;
  final ValueChanged<String> onSelectBuildStructure;

  const TacticalCommandDeckHud({
    super.key,
    required this.game,
    required this.catalog,
    required this.hud,
    required this.touchMode,
    required this.showBuildMenu,
    required this.factionBuildStructures,
    required this.factionCraftAndTrainIds,
    required this.onToggleAttackMove,
    required this.onToggleBuildMenu,
    required this.onSelectBuildStructure,
  });

  @override
  Widget build(BuildContext context) {
    final screenSize = MediaQuery.sizeOf(context);
    final screenW = screenSize.width;
    final screenH = screenSize.height;
    final ultraNarrow = screenW < 620;
    final compact = screenH < 460 || screenW < 920;

    final totalWidth =
        math.min(maxConsoleWidth, math.max(280.0, screenW - 12.0));
    final deckHeight = compact ? 110.0 : 152.0;
    final centerWidth = ultraNarrow ? 88.0 : (compact ? 118.0 : 156.0);
    final wingWidth = math.max(80.0, (totalWidth - centerWidth - 2.0) * 0.5);

    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.0,
      child: SizedBox(
        key: const Key('tactical_command_deck_hud'),
        width: totalWidth,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (showBuildMenu)
              _BuildStructuresPopover(
                game: game,
                catalog: catalog,
                hud: hud,
                compact: compact,
                maxWidth: totalWidth,
                structureIds: factionBuildStructures,
                onSelectStructure: onSelectBuildStructure,
              ),
            SizedBox(
              width: totalWidth,
              height: deckHeight,
              child: CustomPaint(
                painter: _CommandDeckFramePainter(
                  faction: hud.localFaction,
                  chamfer: compact ? 10.0 : 14.0,
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SizedBox(
                      width: wingWidth,
                      child: Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: compact ? 5.0 : 8.0,
                          vertical: compact ? 4.0 : 7.0,
                        ),
                        child: _LeftSovereignWing(
                          game: game,
                          catalog: catalog,
                          hud: hud,
                          compact: compact,
                          ultraNarrow: ultraNarrow,
                          touchMode: touchMode,
                          showBuildMenu: showBuildMenu,
                          craftAndTrainIds: factionCraftAndTrainIds,
                          onToggleAttackMove: onToggleAttackMove,
                          onToggleBuildMenu: onToggleBuildMenu,
                        ),
                      ),
                    ),
                    const _DeckVerticalDivider(),
                    SizedBox(
                      width: centerWidth,
                      child: _CenterMinimapCore(
                        game: game,
                        hud: hud,
                        compact: compact,
                        ultraNarrow: ultraNarrow,
                      ),
                    ),
                    const _DeckVerticalDivider(),
                    SizedBox(
                      width: wingWidth,
                      child: Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: compact ? 5.0 : 8.0,
                          vertical: compact ? 4.0 : 7.0,
                        ),
                        child: _RightTroopSquadWing(
                          game: game,
                          catalog: catalog,
                          hud: hud,
                          compact: compact,
                          ultraNarrow: ultraNarrow,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DeckVerticalDivider extends StatelessWidget {
  const _DeckVerticalDivider();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 1.0,
      margin: const EdgeInsets.symmetric(vertical: 8.0),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: <Color>[
            Color(0x0800E5FF),
            Color(0x5200E5FF),
            Color(0x3894A3B8),
            Color(0x5200E5FF),
            Color(0x0800E5FF),
          ],
        ),
      ),
    );
  }
}

/// `O(1)` `ui.Picture`-cached dark-metallic chamfered console frame (`#091320` → `#0F2034`).
class _CommandDeckFramePainter extends CustomPainter {
  static final Map<int, ui.Picture> _frameCache = <int, ui.Picture>{};
  static int _cacheHits = 0;

  final FactionId faction;
  final double chamfer;

  const _CommandDeckFramePainter({
    required this.faction,
    required this.chamfer,
  });

  static void _fillOctPath(Path dst, Rect r, double c) {
    final cut = math.min(c, math.min(r.width, r.height) * 0.42);
    dst
      ..reset()
      ..moveTo(r.left + cut, r.top)
      ..lineTo(r.right - cut, r.top)
      ..lineTo(r.right, r.top + cut)
      ..lineTo(r.right, r.bottom - cut)
      ..lineTo(r.right - cut, r.bottom)
      ..lineTo(r.left + cut, r.bottom)
      ..lineTo(r.left, r.bottom - cut)
      ..lineTo(r.left, r.top + cut)
      ..close();
  }

  static Path _octPath(Rect r, double c) {
    final p = Path();
    _fillOctPath(p, r, c);
    return p;
  }

  static ui.Picture _ensureFramePicture(Size size, FactionId faction, double chamfer) {
    final wQ = size.width.round().clamp(32, 2047);
    final hQ = size.height.round().clamp(32, 511);
    final cQ = (chamfer * 2.0).round().clamp(4, 63);
    final key = (((wQ * 512 + hQ) * 64 + cQ) * 8) + faction.index;
    final hit = _frameCache[key];
    if (hit != null) {
      _cacheHits++;
      return hit;
    }
    if (_frameCache.length >= 32) {
      for (final p in _frameCache.values) {
        p.dispose();
      }
      _frameCache.clear();
    }

    final w = wQ.toDouble();
    final h = hQ.toDouble();
    final cut = cQ * 0.5;
    final rect = Rect.fromLTWH(0, 0, w, h);
    final primary = AppConfig.factionPrimaryColor(faction);
    final accent = AppConfig.factionAccentColor(faction);

    final rec = ui.PictureRecorder();
    final c = Canvas(rec, rect);
    final outer = _octPath(rect.deflate(0.7), cut);

    c.drawPath(
      outer,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: <Color>[
            Color(0xF60F2034),
            Color(0xF80A1625),
            Color(0xFA07101C),
          ],
          stops: <double>[0.0, 0.46, 1.0],
        ).createShader(rect),
    );

    // Subtle metallic top sheen
    final topBand = Rect.fromLTWH(0, 0, w, h * 0.34);
    c.save();
    c.clipPath(outer);
    c.drawRect(
      topBand,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: <Color>[
            Color.lerp(const Color(0xFF1B3552), primary, 0.20)!
                .withValues(alpha: 0.32),
            const Color(0x00091320),
          ],
        ).createShader(topBand),
    );
    c.restore();

    // Outer cyan/steel rim + inner double hairline bevel
    c.drawPath(
      outer,
      Paint()
        ..color = Color.lerp(AppConfig.cyanTactical, primary, 0.35)!
            .withValues(alpha: 0.72)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.45,
    );
    final inner = _octPath(rect.deflate(3.2), math.max(3.0, cut - 2.2));
    c.drawPath(
      inner,
      Paint()
        ..color = const Color(0xFF64748B).withValues(alpha: 0.28)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.85,
    );

    // Luminous top specular fillet
    final filletMargin = cut + 18.0;
    if (w > filletMargin * 2 + 24.0) {
      final fRect = Rect.fromLTWH(filletMargin, 0, w - filletMargin * 2, 2.0);
      c.drawLine(
        Offset(filletMargin, 0.9),
        Offset(w - filletMargin, 0.9),
        Paint()
          ..shader = LinearGradient(
            colors: <Color>[
              primary.withValues(alpha: 0.0),
              AppConfig.cyanTactical.withValues(alpha: 0.85),
              accent.withValues(alpha: 0.90),
              AppConfig.cyanTactical.withValues(alpha: 0.85),
              primary.withValues(alpha: 0.0),
            ],
            stops: const <double>[0.0, 0.25, 0.50, 0.75, 1.0],
          ).createShader(fRect)
          ..strokeWidth = 1.8,
      );
    }

    final pic = rec.endRecording();
    _frameCache[key] = pic;
    return pic;
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 4 || size.height <= 4) return;
    final wQ = size.width.round().clamp(32, 2047);
    final hQ = size.height.round().clamp(32, 511);
    final pic = _ensureFramePicture(size, faction, chamfer);
    final sx = size.width / wQ;
    final sy = size.height / hQ;
    if ((sx - 1.0).abs() <= 0.003 && (sy - 1.0).abs() <= 0.003) {
      canvas.drawPicture(pic);
    } else {
      canvas.save();
      canvas.scale(sx, sy);
      canvas.drawPicture(pic);
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _CommandDeckFramePainter oldDelegate) {
    return oldDelegate.faction != faction || oldDelegate.chamfer != chamfer;
  }
}

/// Compact popover anchored directly above the Left Wing listing the 4 faction structures
/// with keyboard shortcuts `Z`, `C`, `V`, `G` and direct click placement.
class _BuildStructuresPopover extends StatelessWidget {
  final ExoFrontFlameGame game;
  final GameCatalog catalog;
  final HudTelemetry hud;
  final bool compact;
  final double maxWidth;
  final List<String> structureIds;
  final ValueChanged<String> onSelectStructure;

  const _BuildStructuresPopover({
    required this.game,
    required this.catalog,
    required this.hud,
    required this.compact,
    required this.maxWidth,
    required this.structureIds,
    required this.onSelectStructure,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const Key('tactical_build_popover'),
      constraints: BoxConstraints(maxWidth: maxWidth),
      margin: const EdgeInsets.only(bottom: 4.0),
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 7.0 : 10.0,
        vertical: compact ? 4.0 : 6.0,
      ),
      decoration: BoxDecoration(
        color: const Color(0xF50A1828),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: AppConfig.emeraldOk.withValues(alpha: 0.62),
          width: 1.2,
        ),
        boxShadow: const [
          BoxShadow(color: Colors.black54, blurRadius: 10),
        ],
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var idx = 0; idx < structureIds.length; idx++) ...[
              Builder(
                builder: (_) {
                  final sId = structureIds[idx];
                  final sSpec = catalog.byId(sId);
                  final unlocked = game.simWorld.isSpecUnlockedForTeam(
                    game.localTeam,
                    sSpec,
                  );
                  final canAfford = hud.mana >= sSpec.manaCost;
                  final enabled = unlocked && canAfford;
                  final reqTag = sSpec.requiredCrystals > 0
                      ? ' [${sSpec.requiredCrystals}💎]'
                      : '';
                  final hotkey = idx < TacticalCommandDeckHud.buildHotkeys.length
                      ? TacticalCommandDeckHud.buildHotkeys[idx]
                      : '';
                  final borderCol = sSpec.isEnergyCrystal
                      ? AppConfig.amberCore
                      : AppConfig.emeraldOk;
                  return Padding(
                    padding: const EdgeInsets.only(right: 6.0),
                    child: Opacity(
                      opacity: enabled ? 1.0 : 0.48,
                      child: InkWell(
                        borderRadius: BorderRadius.circular(8),
                        onTap: enabled ? () => onSelectStructure(sId) : null,
                        child: Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: compact ? 6.0 : 8.0,
                            vertical: compact ? 3.5 : 5.0,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFF102338),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: borderCol.withValues(
                                alpha: enabled ? 0.75 : 0.35,
                              ),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (hotkey.isNotEmpty) ...[
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 4.0,
                                    vertical: 1.0,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.black38,
                                    borderRadius: BorderRadius.circular(4),
                                    border: Border.all(
                                      color: borderCol.withValues(alpha: 0.55),
                                    ),
                                  ),
                                  child: Text(
                                    hotkey,
                                    style: AppConfig.monoStyle(
                                      fontSize: compact ? 8.5 : 9.5,
                                      fontWeight: FontWeight.w700,
                                      color: borderCol,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 5.0),
                              ],
                              TerraVeinIcon(
                                kind: sSpec.isEnergyCrystal
                                    ? TerraVeinIconKind.energyCrystal
                                    : TerraVeinIconKind.citadelReactor,
                                size: compact ? 12.0 : 13.5,
                                color: enabled
                                    ? borderCol
                                    : AppConfig.textMuted,
                              ),
                              const SizedBox(width: 4.5),
                              Text(
                                unlocked
                                    ? '${sSpec.name} (${sSpec.manaCost} Mana)'
                                    : '🔒 ${sSpec.name}$reqTag',
                                style: AppConfig.uiStyle(
                                  fontSize: compact ? 10.4 : 11.5,
                                  fontWeight: FontWeight.w600,
                                  color: enabled
                                      ? AppConfig.textPrimary
                                      : AppConfig.textMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Central Core of the Compact Deck: Chamfered Sci-Fi Minimap Radar + `G1..G4` Control Group Pills.
class _CenterMinimapCore extends StatelessWidget {
  final ExoFrontFlameGame game;
  final HudTelemetry hud;
  final bool compact;
  final bool ultraNarrow;

  const _CenterMinimapCore({
    required this.game,
    required this.hud,
    required this.compact,
    this.ultraNarrow = false,
  });

  @override
  Widget build(BuildContext context) {
    final mapW = ultraNarrow ? 80.0 : (compact ? 108.0 : 144.0);
    final mapH = ultraNarrow ? 58.0 : (compact ? 74.0 : 96.0);

    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 4.0 : 6.0,
        vertical: compact ? 4.0 : 6.0,
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          if (!compact)
            SizedBox(
              height: 13.0,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 5.0,
                    height: 5.0,
                    decoration: const BoxDecoration(
                      color: AppConfig.cyanTactical,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 4.5),
                  Text(
                    'RADAR TÁTICO',
                    style: AppConfig.displayStyle(
                      fontSize: 8.6,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.1,
                      height: 1.0,
                      color: AppConfig.cyanTactical,
                    ),
                  ),
                ],
              ),
            ),
          Center(
            child: TacticalMinimap(
              game: game,
              width: mapW,
              height: mapH,
            ),
          ),
          if (!hud.isReplay)
            SizedBox(
              height: compact ? 18.0 : 21.0,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (final g in const <int>[1, 2, 3, 4])
                    Expanded(
                      child: Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: compact ? 1.0 : 1.5,
                        ),
                        child: GestureDetector(
                          key: Key('minimap_control_group_G$g'),
                          onTap: () {
                            final ctrlHeld = HardwareKeyboard
                                    .instance.isControlPressed ||
                                HardwareKeyboard.instance.isShiftPressed;
                            final count = hud.controlGroupCounts[g] ?? 0;
                            if (!ctrlHeld && count > 0) {
                              game.selectControlGroup(g);
                            } else {
                              game.assignControlGroup(g);
                            }
                          },
                          onLongPress: () => game.assignControlGroup(g),
                          child: Container(
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: (hud.controlGroupCounts[g] ?? 0) > 0
                                  ? AppConfig.cyanTactical
                                      .withValues(alpha: 0.18)
                                  : const Color(0xFF0A1624),
                              borderRadius: BorderRadius.circular(4.5),
                              border: Border.all(
                                color: (hud.controlGroupCounts[g] ?? 0) > 0
                                    ? AppConfig.cyanTactical
                                        .withValues(alpha: 0.72)
                                    : Colors.white12,
                                width: 0.9,
                              ),
                            ),
                            child: Text(
                              compact
                                  ? 'G$g'
                                  : 'G$g:${hud.controlGroupCounts[g] ?? 0}',
                              maxLines: 1,
                              overflow: TextOverflow.clip,
                              style: AppConfig.monoStyle(
                                fontSize: compact ? 7.8 : 8.6,
                                fontWeight: FontWeight.w700,
                                height: 1.0,
                                color: (hud.controlGroupCounts[g] ?? 0) > 0
                                    ? AppConfig.cyanTactical
                                    : AppConfig.textMuted,
                              ),
                            ),
                          ),
                        ),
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

/// Left Wing of the Compact Deck: Permanent Live Sovereign Monitor, HP/Shield/Stats,
/// Golden `[Q]` Active Power Bar, and Square Command/Forge Keys (`[F][X][B] | [1..6]`).
class _LeftSovereignWing extends StatelessWidget {
  final ExoFrontFlameGame game;
  final GameCatalog catalog;
  final HudTelemetry hud;
  final bool compact;
  final bool ultraNarrow;
  final TacticalTouchMode touchMode;
  final bool showBuildMenu;
  final List<String> craftAndTrainIds;
  final VoidCallback onToggleAttackMove;
  final VoidCallback onToggleBuildMenu;

  const _LeftSovereignWing({
    required this.game,
    required this.catalog,
    required this.hud,
    required this.compact,
    this.ultraNarrow = false,
    required this.touchMode,
    required this.showBuildMenu,
    required this.craftAndTrainIds,
    required this.onToggleAttackMove,
    required this.onToggleBuildMenu,
  });

  String _morphStateLabel() {
    if (hud.commanderEntityId == null) return 'ESTADO: ABATIDO';
    if (hud.heroMounted && hud.heroHasUltimateWeapon) {
      return 'ESTADO: MONTADO + SUPREMO Ω';
    }
    if (hud.heroHasUltimateWeapon) return 'ESTADO: SUPREMO Ω';
    if (hud.heroMounted) return 'ESTADO: MONTADO';
    return 'ESTADO: SOLO';
  }

  @override
  Widget build(BuildContext context) {
    final fSpec = catalog.factionById(hud.localFaction);
    final heroSpec = catalog.byId(hud.commanderSpecId ?? fSpec.heroSpecId);
    final heroName = (hud.commanderName ?? heroSpec.name).toUpperCase();
    final hpRatio = hud.commanderMaxHp > 0
        ? (hud.commanderHp / hud.commanderMaxHp).clamp(0.0, 1.0)
        : 0.0;
    final shieldRatio = hud.commanderMaxShield > 0
        ? (hud.commanderShield / hud.commanderMaxShield).clamp(0.0, 1.0)
        : 0.0;

    final portraitW = ultraNarrow ? 40.0 : (compact ? 66.0 : 94.0);
    final portraitH = compact ? 102.0 : 138.0;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LiveSovereignPortraitWidget(
          key: const Key('live_sovereign_portrait'),
          heroSpec: heroSpec,
          width: portraitW,
          height: portraitH,
          phase: hud.visualTime,
          phaseListenable: game.portraitPhaseNotifier,
          heroMounted: hud.heroMounted,
          heroHasUltimate: hud.heroHasUltimateWeapon,
          hpRatio: hpRatio,
          shieldRatio: shieldRatio,
          damageFlash: hud.commanderDamageFlash,
          onTap: () => game.selectSovereignHero(centerCamera: false),
          onDoubleTap: () => game.selectSovereignHero(centerCamera: true),
        ),
        SizedBox(width: compact ? 5.0 : 7.5),
        Expanded(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // 1. Sovereign Header + [H] Key Badge
              SizedBox(
                height: compact ? 13.0 : 16.0,
                child: Row(
                  children: [
                    Expanded(
                      child: GestureDetector(
                        onTap: () =>
                            game.selectSovereignHero(centerCamera: true),
                        child: Text(
                          'SOBERANO: $heroName',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppConfig.displayStyle(
                            fontSize: compact ? 8.5 : 10.4,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 0.6,
                            height: 1.1,
                            color: AppConfig.textPrimary,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 4.0),
                    GestureDetector(
                      onTap: () => game.selectSovereignHero(centerCamera: true),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 4.0,
                          vertical: 1.0,
                        ),
                        decoration: BoxDecoration(
                          color: AppConfig.cyanTactical.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(3.5),
                          border: Border.all(
                            color:
                                AppConfig.cyanTactical.withValues(alpha: 0.60),
                            width: 0.8,
                          ),
                        ),
                        child: Text(
                          '[H]',
                          style: AppConfig.monoStyle(
                            fontSize: compact ? 7.6 : 8.8,
                            fontWeight: FontWeight.w700,
                            height: 1.0,
                            color: AppConfig.cyanTactical,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // 2. Dynamic Morphological State + Passive Ability Tooltip Badge
              SizedBox(
                height: compact ? 11.5 : 13.5,
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        _morphStateLabel(),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppConfig.uiStyle(
                          fontSize: compact ? 8.0 : 9.6,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.35,
                          height: 1.05,
                          color: hud.heroHasUltimateWeapon
                              ? AppConfig.amberCore
                              : const Color(0xFF94A3B8),
                        ),
                      ),
                    ),
                    if (hud.commanderPassiveName.isNotEmpty && !ultraNarrow)
                      ConstrainedBox(
                        constraints: BoxConstraints(
                          maxWidth: compact ? 96.0 : 124.0,
                        ),
                        child: Tooltip(
                        message:
                            'Passiva — ${hud.commanderPassiveName}: ${hud.commanderPassiveSummary}',
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 4.5,
                            vertical: 1.0,
                          ),
                          decoration: BoxDecoration(
                            color: AppConfig.factionPrimaryColor(
                              hud.localFaction,
                            ).withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(3.5),
                            border: Border.all(
                              color: AppConfig.factionPrimaryColor(
                                hud.localFaction,
                              ).withValues(alpha: 0.55),
                              width: 0.75,
                            ),
                          ),
                          child: Text(
                            hud.commanderPassiveName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppConfig.uiStyle(
                              fontSize: compact ? 7.2 : 8.4,
                              fontWeight: FontWeight.w700,
                              height: 1.0,
                              color: AppConfig.factionPrimaryColor(
                                hud.localFaction,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // 3. Live Rectangular Green HP Bar
              _TacticalVitalBar(
                height: compact ? 11.5 : 14.5,
                ratio: hpRatio,
                fillStart: const Color(0xFF10B981),
                fillEnd: const Color(0xFF34D399),
                trackColor: const Color(0xFF071E1A),
                borderColor: const Color(0xFF10B981),
                label:
                    'VIDA: ${hud.commanderHp} / ${hud.commanderMaxHp} (+${hud.commanderHpRegenPerSec}/s)',
                fontSize: compact ? 7.6 : 8.9,
              ),

              // 4. Live Rectangular Cyan Shield Bar
              _TacticalVitalBar(
                height: compact ? 11.5 : 14.5,
                ratio: shieldRatio,
                fillStart: const Color(0xFF0284C7),
                fillEnd: const Color(0xFF38BDF8),
                trackColor: const Color(0xFF061929),
                borderColor: const Color(0xFF00E5FF),
                label:
                    'ESCUDO: ${hud.commanderShield} / ${hud.commanderMaxShield} (+${hud.commanderShieldRegenPerSec}/s)',
                fontSize: compact ? 7.6 : 8.9,
              ),

              // 5. Sovereign Real-Time Combat Stats Row
              SizedBox(
                height: compact ? 11.0 : 13.5,
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'DANO: ${hud.commanderAttackDamage} (${hud.commanderDps} DPS)  |  BLIND: ${hud.commanderArmor}  |  ALC: ${hud.commanderRangeCells.toStringAsFixed(1)}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppConfig.monoStyle(
                      fontSize: compact ? 7.4 : 8.8,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.25,
                      height: 1.05,
                      color: const Color(0xFFCBD5E1),
                    ),
                  ),
                ),
              ),

              // 6. Illuminated Golden Active Power Bar (`[Q]`)
              _GoldenSovereignPowerBar(
                key: const Key('sovereign_active_power_button'),
                abilityName: hud.commanderAbilityName ?? 'Poder Soberano',
                cooldownTicks: hud.commanderCooldownTicks,
                maxCooldownTicks: hud.commanderMaxCooldownTicks,
                heroAlive: hud.commanderEntityId != null,
                compact: compact,
                phaseListenable: game.portraitPhaseNotifier,
                onTrigger: game.triggerCommanderAbility,
              ),

              // 7. Compact Row of Square/Chamfered Command & Forge Keys (`[F][X][B] | [1..6]`)
              SizedBox(
                height: compact ? 19.0 : 27.0,
                child: ultraNarrow
                    ? SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: _buildCommandAndForgeRow(useFlex: false),
                      )
                    : _buildCommandAndForgeRow(useFlex: true),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildCommandAndForgeRow({required bool useFlex}) {
    return Row(
      mainAxisSize: useFlex ? MainAxisSize.max : MainAxisSize.min,
      children: [
        _DeckSquareCommandKey(
          key: const Key('deck_cmd_attack_f'),
          keyBadge: 'F',
          subLabel: 'ATAC',
          compact: compact,
          active: touchMode == TacticalTouchMode.attackMove,
          accentColor: AppConfig.synapseCrimson,
          onTap: onToggleAttackMove,
        ),
        SizedBox(width: compact ? 2.0 : 2.5),
        _DeckSquareCommandKey(
          key: const Key('deck_cmd_stop_x'),
          keyBadge: 'X',
          subLabel: 'PARAR',
          compact: compact,
          active: false,
          accentColor: AppConfig.cyanTactical,
          onTap: game.issueStopSelected,
        ),
        SizedBox(width: compact ? 2.0 : 2.5),
        _DeckBuildMenuKey(
          key: const Key('deck_cmd_build_b'),
          compact: compact,
          active: showBuildMenu,
          onTap: onToggleBuildMenu,
        ),
        Container(
          width: 1.0,
          height: compact ? 13.5 : 19.0,
          margin: EdgeInsets.symmetric(horizontal: compact ? 2.5 : 3.5),
          color: Colors.white24,
        ),
        for (var sIdx = 0; sIdx < craftAndTrainIds.length; sIdx++) ...[
          if (sIdx > 0) SizedBox(width: compact ? 1.8 : 2.2),
          if (useFlex)
            Expanded(
              child: _DeckForgeSlotKey(
                key: Key('deck_forge_slot_${sIdx + 1}'),
                slotNumber: sIdx + 1,
                spec: catalog.byId(craftAndTrainIds[sIdx]),
                game: game,
                hud: hud,
                compact: compact,
              ),
            )
          else
            _DeckForgeSlotKey(
              key: Key('deck_forge_slot_${sIdx + 1}'),
              slotNumber: sIdx + 1,
              spec: catalog.byId(craftAndTrainIds[sIdx]),
              game: game,
              hud: hud,
              compact: compact,
            ),
        ],
      ],
    );
  }
}

class _TacticalVitalBar extends StatelessWidget {
  final double height;
  final double ratio;
  final Color fillStart;
  final Color fillEnd;
  final Color trackColor;
  final Color borderColor;
  final String label;
  final double fontSize;

  const _TacticalVitalBar({
    required this.height,
    required this.ratio,
    required this.fillStart,
    required this.fillEnd,
    required this.trackColor,
    required this.borderColor,
    required this.label,
    required this.fontSize,
  });

  @override
  Widget build(BuildContext context) {
    final clamped = ratio.clamp(0.0, 1.0);
    return Container(
      height: height,
      decoration: BoxDecoration(
        color: trackColor,
        borderRadius: BorderRadius.circular(3.0),
        border: Border.all(
          color: borderColor.withValues(alpha: 0.55),
          width: 0.8,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        fit: StackFit.expand,
        children: [
          FractionallySizedBox(
            alignment: Alignment.centerLeft,
            widthFactor: clamped,
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: <Color>[fillStart, fillEnd],
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 5.0),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppConfig.monoStyle(
                  fontSize: fontSize,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.25,
                  height: 1.0,
                  color: Colors.white,
                ).copyWith(
                  shadows: const <Shadow>[
                    Shadow(color: Color(0xE6020617), blurRadius: 3.0),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _GoldenSovereignPowerBar extends StatelessWidget {
  final String abilityName;
  final int cooldownTicks;
  final int maxCooldownTicks;
  final bool heroAlive;
  final bool compact;
  final ValueListenable<double> phaseListenable;
  final VoidCallback onTrigger;

  const _GoldenSovereignPowerBar({
    super.key,
    required this.abilityName,
    required this.cooldownTicks,
    required this.maxCooldownTicks,
    required this.heroAlive,
    required this.compact,
    required this.phaseListenable,
    required this.onTrigger,
  });

  @override
  Widget build(BuildContext context) {
    final ready = heroAlive && cooldownTicks <= 0;
    final remSec = (cooldownTicks / SimulationWorld.ticksPerSecond).ceil();
    final progress = !heroAlive
        ? 0.0
        : (ready
            ? 1.0
            : (1.0 - cooldownTicks / math.max(1, maxCooldownTicks))
                .clamp(0.0, 1.0));
    final displayLabel = ready
        ? '⚡ $abilityName (Q)'
        : (heroAlive ? 'Poder ${remSec}s' : 'Soberano Abatido');

    return SizedBox(
      height: compact ? 18.0 : 25.0,
      child: Opacity(
        opacity: heroAlive ? 1.0 : 0.45,
        child: InkWell(
          borderRadius: BorderRadius.circular(5.0),
          onTap: ready ? onTrigger : null,
          child: Container(
            padding: EdgeInsets.symmetric(horizontal: compact ? 6.0 : 8.5),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: ready
                    ? const <Color>[
                        Color(0x42FACC15),
                        Color(0x26CA8A04),
                        Color(0x48FACC15),
                      ]
                    : const <Color>[
                        Color(0xFF0E1B2B),
                        Color(0xFF132438),
                      ],
              ),
              borderRadius: BorderRadius.circular(5.0),
              border: Border.all(
                color: ready
                    ? AppConfig.amberCore
                    : AppConfig.amberCore.withValues(alpha: 0.42),
                width: ready ? 1.25 : 0.9,
              ),
              boxShadow: ready
                  ? <BoxShadow>[
                      BoxShadow(
                        color: AppConfig.amberCore.withValues(alpha: 0.22),
                        blurRadius: 7.0,
                      ),
                    ]
                  : null,
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    displayLabel,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppConfig.uiStyle(
                      fontSize: compact ? 8.8 : 10.8,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.35,
                      height: 1.05,
                      color: ready
                          ? const Color(0xFFFEF08A)
                          : const Color(0xFFE2E8F0),
                    ),
                  ),
                ),
                const SizedBox(width: 5.0),
                RepaintBoundary(
                  child: CustomPaint(
                    size: Size.square(compact ? 13.5 : 18.5),
                    painter: _GoldenPowerRingPainter(
                      phaseListenable: phaseListenable,
                      progress: progress,
                      ready: ready,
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
}

class _GoldenPowerRingPainter extends CustomPainter {
  final ValueListenable<double> phaseListenable;
  final double progress;
  final bool ready;

  _GoldenPowerRingPainter({
    required this.phaseListenable,
    required this.progress,
    required this.ready,
  }) : super(repaint: phaseListenable);

  static final Paint _trackPaint = Paint()
    ..color = const Color(0x38FACC15)
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1.6;
  static final Paint _arcPaint = Paint()
    ..color = const Color(0xFFFACC15)
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round
    ..strokeWidth = 2.0;
  static final Paint _boltPaint = Paint()..color = const Color(0xFFFEF08A);

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width * 0.5, size.height * 0.5);
    final r = size.shortestSide * 0.44;
    canvas.drawCircle(center, r, _trackPaint);

    final t = phaseListenable.value;
    final startAngle = ready ? (t * 2.1) : (-math.pi * 0.5);
    final sweepAngle =
        ready ? (math.pi * 1.45) : (2.0 * math.pi * progress.clamp(0.0, 1.0));
    _arcPaint.color = ready ? const Color(0xFFFACC15) : const Color(0xFF38BDF8);
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: r),
      startAngle,
      sweepAngle,
      false,
      _arcPaint,
    );

    // Crisp inner lightning bolt vector
    final s = size.shortestSide * 0.24;
    Iso3D.scratchPath
      ..reset()
      ..moveTo(center.dx + s * 0.25, center.dy - s * 1.05)
      ..lineTo(center.dx - s * 0.72, center.dy + s * 0.12)
      ..lineTo(center.dx - s * 0.05, center.dy + s * 0.12)
      ..lineTo(center.dx - s * 0.30, center.dy + s * 1.05)
      ..lineTo(center.dx + s * 0.72, center.dy - s * 0.12)
      ..lineTo(center.dx + s * 0.05, center.dy - s * 0.12)
      ..close();
    _boltPaint.color =
        ready ? const Color(0xFFFEF08A) : const Color(0x99CBD5E1);
    canvas.drawPath(Iso3D.scratchPath, _boltPaint);
  }

  @override
  bool shouldRepaint(covariant _GoldenPowerRingPainter oldDelegate) {
    return oldDelegate.ready != ready ||
        (oldDelegate.progress - progress).abs() > 0.01;
  }
}

class _DeckSquareCommandKey extends StatelessWidget {
  final String keyBadge;
  final String subLabel;
  final bool compact;
  final bool active;
  final Color accentColor;
  final VoidCallback onTap;

  const _DeckSquareCommandKey({
    super.key,
    required this.keyBadge,
    required this.subLabel,
    required this.compact,
    required this.active,
    required this.accentColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(4.5),
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: compact ? 3.5 : 4.5,
          vertical: compact ? 1.5 : 2.0,
        ),
        decoration: BoxDecoration(
          color: active
              ? accentColor.withValues(alpha: 0.24)
              : const Color(0xFF0D1C2E),
          borderRadius: BorderRadius.circular(4.5),
          border: Border.all(
            color: active
                ? accentColor
                : const Color(0xFF475569).withValues(alpha: 0.65),
            width: active ? 1.2 : 0.85,
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              '[$keyBadge]',
              style: AppConfig.monoStyle(
                fontSize: compact ? 7.2 : 8.4,
                fontWeight: FontWeight.w700,
                height: 1.0,
                color: active ? accentColor : AppConfig.textPrimary,
              ),
            ),
            if (!compact) ...[
              const SizedBox(height: 1.5),
              Text(
                subLabel,
                style: AppConfig.uiStyle(
                  fontSize: 6.8,
                  fontWeight: FontWeight.w700,
                  height: 1.0,
                  color: active ? accentColor : AppConfig.textMuted,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _DeckBuildMenuKey extends StatelessWidget {
  final bool compact;
  final bool active;
  final VoidCallback onTap;

  const _DeckBuildMenuKey({
    super.key,
    required this.compact,
    required this.active,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(4.5),
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: compact ? 4.0 : 5.0,
          vertical: compact ? 2.0 : 3.0,
        ),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: active
              ? AppConfig.emeraldOk.withValues(alpha: 0.24)
              : const Color(0xFF0D1C2E),
          borderRadius: BorderRadius.circular(4.5),
          border: Border.all(
            color: active
                ? AppConfig.emeraldOk
                : AppConfig.emeraldOk.withValues(alpha: 0.55),
            width: active ? 1.2 : 0.85,
          ),
        ),
        child: Text(
          'Construir (B)',
          maxLines: 1,
          style: AppConfig.uiStyle(
            fontSize: compact ? 7.1 : 8.0,
            fontWeight: FontWeight.w700,
            height: 1.0,
            color: active ? AppConfig.emeraldOk : AppConfig.textPrimary,
          ),
        ),
      ),
    );
  }
}

class _DeckForgeSlotKey extends StatelessWidget {
  final int slotNumber;
  final GameObjectSpec spec;
  final ExoFrontFlameGame game;
  final HudTelemetry hud;
  final bool compact;

  const _DeckForgeSlotKey({
    super.key,
    required this.slotNumber,
    required this.spec,
    required this.game,
    required this.hud,
    required this.compact,
  });

  String _shortRoleCode() {
    if (spec.isUltimateWeapon) return 'SUP Ω';
    if (spec.isMount) return 'MNT';
    if (spec.isHarvester) return 'OBR';
    if (spec.isMonster) return 'MON';
    if (spec.isMachine) return 'TANK';
    if (spec.isAircraft) return 'NAVE';
    return 'UND';
  }

  @override
  Widget build(BuildContext context) {
    final isUlt = spec.isUltimateWeapon;
    final alreadyHasUlt =
        isUlt && game.simWorld.teamHasUltimateWeaponOrQueued(game.localTeam);
    final unlocked = game.simWorld.isSpecUnlockedForTeam(game.localTeam, spec);
    final canAfford = hud.mana >= spec.manaCost;
    final enabled = unlocked && canAfford && !alreadyHasUlt;

    final Color borderCol;
    final Color bgCol;
    if (isUlt) {
      borderCol = alreadyHasUlt
          ? AppConfig.emeraldOk
          : (unlocked ? const Color(0xFFC084FC) : const Color(0xFF7E22CE));
      bgCol = const Color(0xFF1F1235);
    } else {
      borderCol = unlocked
          ? (canAfford
              ? AppConfig.cyanTactical.withValues(alpha: 0.55)
              : Colors.white24)
          : Colors.white12;
      bgCol = const Color(0xFF0D1C2E);
    }

    final tooltipMsg = alreadyHasUlt
        ? '${spec.name} (Equipada Ω)'
        : (unlocked
            ? '[$slotNumber] ${spec.name} (${spec.manaCost} Mana)'
            : '[$slotNumber] ${spec.name} — Requer ${spec.requiredCrystals}💎 (${spec.manaCost} Mana)');

    return Tooltip(
      message: tooltipMsg,
      child: Opacity(
        opacity: (enabled || alreadyHasUlt) ? 1.0 : 0.50,
        child: InkWell(
          borderRadius: BorderRadius.circular(4.5),
          onTap: enabled ? () => game.queueUnitProduction(spec.id) : null,
          child: Container(
            padding: EdgeInsets.symmetric(
              horizontal: compact ? 1.5 : 2.0,
              vertical: compact ? 1.5 : 2.0,
            ),
            decoration: BoxDecoration(
              color: bgCol,
              borderRadius: BorderRadius.circular(4.5),
              border: Border.all(
                color: borderCol,
                width: isUlt ? 1.2 : 0.85,
              ),
            ),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    '[$slotNumber]',
                    maxLines: 1,
                    style: AppConfig.monoStyle(
                      fontSize: compact ? 6.8 : 7.8,
                      fontWeight: FontWeight.w700,
                      height: 1.0,
                      color: isUlt
                          ? const Color(0xFFE9D5FF)
                          : (unlocked
                              ? AppConfig.textPrimary
                              : AppConfig.amberCore),
                    ),
                  ),
                  if (!compact) ...[
                    const SizedBox(height: 1.5),
                    Text(
                      alreadyHasUlt ? 'ATIVO' : _shortRoleCode(),
                      maxLines: 1,
                      overflow: TextOverflow.clip,
                      style: AppConfig.uiStyle(
                        fontSize: 6.5,
                        fontWeight: FontWeight.w700,
                        height: 1.0,
                        color: isUlt
                            ? AppConfig.amberCore
                            : AppConfig.textMuted,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Right Wing of the Compact Deck: Live Holo-3D Troop/Structure Portrait, HP/Shield/Technical Stats,
/// Keyboard-Triggered Tactical Abilities (`[E]`, `[R]`, `[T]`) + Group Chips `1..4`,
/// and 6-Slot Live Squad Mini-Portrait Grid.
class _RightTroopSquadWing extends StatelessWidget {
  final ExoFrontFlameGame game;
  final GameCatalog catalog;
  final HudTelemetry hud;
  final bool compact;
  final bool ultraNarrow;

  const _RightTroopSquadWing({
    required this.game,
    required this.catalog,
    required this.hud,
    required this.compact,
    this.ultraNarrow = false,
  });

  String _technicalStatsLine(GameObjectSpec spec) {
    if (spec.isStructure && (!spec.canAttack || hud.rightPanelUnderConstruction)) {
      final stateTag = hud.rightPanelUnderConstruction
          ? 'OBRA ${hud.rightPanelConstructionPct}%'
          : 'FILA: ${hud.rightPanelProdQueueCount}';
      return '+${hud.rightPanelManaPerSec} MANA/S  |  SUPR: +${hud.rightPanelSupplyProvided}  |  $stateTag';
    }
    final dmgDetail = hud.rightPanelSplashCells > 0.05
        ? 'SPLASH ${hud.rightPanelSplashCells.toStringAsFixed(1)}'
        : '${hud.rightPanelDps} DPS';
    return 'DANO: ${hud.rightPanelAttackDamage} ($dmgDetail)  |  BLIND: ${hud.rightPanelArmor}  |  ALC: ${hud.rightPanelRangeCells.toStringAsFixed(1)}';
  }

  @override
  Widget build(BuildContext context) {
    final fSpec = catalog.factionById(hud.localFaction);
    final effectiveSpecId = hud.rightPanelSpecId ?? fSpec.machineSpecId;
    final spec = catalog.byId(effectiveSpecId);

    final hpRatio = hud.rightPanelMaxHp > 0
        ? (hud.rightPanelHp / hud.rightPanelMaxHp).clamp(0.0, 1.0)
        : 1.0;
    final shieldRatio = hud.rightPanelMaxShield > 0
        ? (hud.rightPanelShield / hud.rightPanelMaxShield).clamp(0.0, 1.0)
        : 0.0;

    final countSuffix = hud.rightPanelCount > 1 ? ' ×${hud.rightPanelCount}' : '';
    final headerTitle = '${(hud.rightPanelName ?? spec.name).toUpperCase()}$countSuffix';

    final ab0 = TroopTacticalAbilitySpec.resolveForSpec(spec, 0);
    final ab1 = TroopTacticalAbilitySpec.resolveForSpec(spec, 1);
    final ab2 = TroopTacticalAbilitySpec.resolveForSpec(spec, 2);

    final portraitW = ultraNarrow ? 38.0 : (compact ? 64.0 : 94.0);
    final portraitH = compact ? 102.0 : 138.0;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LiveTroopHoloPortraitWidget(
          key: const Key('live_troop_holo_portrait'),
          spec: spec,
          width: portraitW,
          height: portraitH,
          phase: hud.visualTime,
          phaseListenable: game.portraitPhaseNotifier,
          hpRatio: hpRatio,
          shieldRatio: shieldRatio,
          underConstruction: hud.rightPanelUnderConstruction,
          constructionProgress: hud.rightPanelConstructionPct / 100.0,
          fireBuffActive: hud.rightFireBuffActive,
          speedBuffActive: hud.rightSpeedBuffActive,
          onTap: () {
            final eid = hud.rightPanelEntityId;
            if (eid != null) {
              game.focusOrSelectSquadUnit(
                eid,
                removeFromSelection: false,
                centerCamera: !hud.rightPanelIsEscortPreview,
              );
            }
          },
        ),
        SizedBox(width: compact ? 5.0 : 7.5),
        Expanded(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // 1. Troop/Structure Header + [TAB] Subgroup Switcher + Quick Action
              SizedBox(
                height: compact ? 13.0 : 16.0,
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        headerTitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppConfig.displayStyle(
                          fontSize: compact ? 8.3 : 10.2,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 0.55,
                          height: 1.1,
                          color: AppConfig.textPrimary,
                        ),
                      ),
                    ),
                    if (hud.selectedProdQueueCount > 0 && spec.isStructure) ...[
                      const SizedBox(width: 3.0),
                      GestureDetector(
                        onTap: game.cancelSelectedProduction,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 4.0,
                            vertical: 1.0,
                          ),
                          decoration: BoxDecoration(
                            color: AppConfig.synapseCrimson
                                .withValues(alpha: 0.20),
                            borderRadius: BorderRadius.circular(3.5),
                            border: Border.all(
                              color: AppConfig.synapseCrimson
                                  .withValues(alpha: 0.70),
                              width: 0.75,
                            ),
                          ),
                          child: Text(
                            'Fila (${hud.selectedProdQueueCount}) ×',
                            style: AppConfig.uiStyle(
                              fontSize: compact ? 7.2 : 8.2,
                              fontWeight: FontWeight.w700,
                              height: 1.0,
                              color: AppConfig.synapseCrimson,
                            ),
                          ),
                        ),
                      ),
                    ] else if (hud.rightPanelIsEscortPreview && !ultraNarrow) ...[
                      const SizedBox(width: 3.0),
                      GestureDetector(
                        onTap: game.selectAllCombatUnits,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 4.5,
                            vertical: 1.0,
                          ),
                          decoration: BoxDecoration(
                            color:
                                AppConfig.emeraldOk.withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(3.5),
                            border: Border.all(
                              color:
                                  AppConfig.emeraldOk.withValues(alpha: 0.55),
                              width: 0.75,
                            ),
                          ),
                          child: Text(
                            'Exército',
                            style: AppConfig.uiStyle(
                              fontSize: compact ? 7.2 : 8.4,
                              fontWeight: FontWeight.w700,
                              height: 1.0,
                              color: AppConfig.emeraldOk,
                            ),
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(width: 3.5),
                    GestureDetector(
                      key: const Key('troop_subgroup_tab_button'),
                      onTap: game.cycleSelectedSubgroup,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 4.0,
                          vertical: 1.0,
                        ),
                        decoration: BoxDecoration(
                          color: AppConfig.cyanTactical.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(3.5),
                          border: Border.all(
                            color:
                                AppConfig.cyanTactical.withValues(alpha: 0.60),
                            width: 0.8,
                          ),
                        ),
                        child: Text(
                          '[TAB]',
                          style: AppConfig.monoStyle(
                            fontSize: compact ? 7.4 : 8.6,
                            fontWeight: FontWeight.w700,
                            height: 1.0,
                            color: AppConfig.cyanTactical,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // 2. Live Rectangular Green HP Bar
              _TacticalVitalBar(
                height: compact ? 11.0 : 13.5,
                ratio: hpRatio,
                fillStart: const Color(0xFF10B981),
                fillEnd: const Color(0xFF34D399),
                trackColor: const Color(0xFF071E1A),
                borderColor: const Color(0xFF10B981),
                label: 'VIDA: ${hud.rightPanelHp} / ${hud.rightPanelMaxHp}',
                fontSize: compact ? 7.5 : 8.7,
              ),

              // 3. Live Rectangular Cyan Shield Bar
              _TacticalVitalBar(
                height: compact ? 11.0 : 13.5,
                ratio: shieldRatio,
                fillStart: const Color(0xFF0284C7),
                fillEnd: const Color(0xFF38BDF8),
                trackColor: const Color(0xFF061929),
                borderColor: const Color(0xFF00E5FF),
                label:
                    'ESCUDO: ${hud.rightPanelShield} / ${hud.rightPanelMaxShield}',
                fontSize: compact ? 7.5 : 8.7,
              ),

              // 4. Technical Line (Damage/Splash/Armor/Range or Structure Telemetry)
              SizedBox(
                height: compact ? 11.0 : 13.5,
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    _technicalStatsLine(spec),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppConfig.monoStyle(
                      fontSize: compact ? 7.3 : 8.6,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.22,
                      height: 1.05,
                      color: const Color(0xFFCBD5E1),
                    ),
                  ),
                ),
              ),

              // 5. Keyboard-Triggered Tactical Abilities (`[E]`, `[R]`, `[T]`) + Group Chips `1..4`
              SizedBox(
                height: compact ? 16.5 : 21.0,
                child: Row(
                  children: [
                    if (ab0 != null)
                      Expanded(
                        child: _TroopAbilityButton(
                          key: const Key('troop_ability_btn_0'),
                          spec: ab0,
                          cooldownLeft: hud.rightAbilityCd0,
                          maxCooldown: hud.rightAbilityMaxCd0,
                          buffActive: hud.rightFireBuffActive &&
                              ab0.fireBuffTicks > 0,
                          hasTargetEntity: hud.rightPanelEntityId != null &&
                              !hud.rightPanelUnderConstruction,
                          compact: compact,
                          ultraNarrow: ultraNarrow,
                          onTap: () => game.triggerSelectedTroopAbility(0),
                        ),
                      ),
                    if (ab1 != null) ...[
                      SizedBox(width: compact ? 2.5 : 3.5),
                      Expanded(
                        child: _TroopAbilityButton(
                          key: const Key('troop_ability_btn_1'),
                          spec: ab1,
                          cooldownLeft: hud.rightAbilityCd1,
                          maxCooldown: hud.rightAbilityMaxCd1,
                          buffActive: hud.rightSpeedBuffActive &&
                              ab1.speedBuffTicks > 0,
                          hasTargetEntity: hud.rightPanelEntityId != null &&
                              !hud.rightPanelUnderConstruction,
                          compact: compact,
                          ultraNarrow: ultraNarrow,
                          onTap: () => game.triggerSelectedTroopAbility(1),
                        ),
                      ),
                    ],
                    if (ab2 != null) ...[
                      SizedBox(width: compact ? 2.5 : 3.5),
                      Expanded(
                        child: _TroopAbilityButton(
                          key: const Key('troop_ability_btn_2'),
                          spec: ab2,
                          cooldownLeft: hud.rightAbilityCd2,
                          maxCooldown: hud.rightAbilityMaxCd2,
                          buffActive: false,
                          hasTargetEntity: hud.rightPanelEntityId != null &&
                              !hud.rightPanelUnderConstruction,
                          compact: compact,
                          ultraNarrow: ultraNarrow,
                          onTap: () => game.triggerSelectedTroopAbility(2),
                        ),
                      ),
                    ],
                    if (!compact) ...[
                      const SizedBox(width: 3.0),
                      for (final g in const <int>[1, 2, 3, 4])
                        Padding(
                          padding: const EdgeInsets.only(left: 1.8),
                          child: GestureDetector(
                            key: Key('right_wing_group_chip_$g'),
                            onTap: () {
                              final reassign = HardwareKeyboard
                                      .instance.isControlPressed ||
                                  HardwareKeyboard.instance.isShiftPressed;
                              final count = hud.controlGroupCounts[g] ?? 0;
                              if (!reassign && count > 0) {
                                game.selectControlGroup(g);
                              } else {
                                game.assignControlGroup(g);
                              }
                            },
                            onLongPress: () => game.assignControlGroup(g),
                            child: Container(
                              width: 14.5,
                              height: 18.0,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: (hud.controlGroupCounts[g] ?? 0) > 0
                                    ? AppConfig.amberCore
                                        .withValues(alpha: 0.22)
                                    : const Color(0xFF0A1624),
                                borderRadius: BorderRadius.circular(3.5),
                                border: Border.all(
                                  color: (hud.controlGroupCounts[g] ?? 0) > 0
                                      ? AppConfig.amberCore
                                      : Colors.white24,
                                  width: 0.8,
                                ),
                              ),
                              child: Text(
                                '$g',
                                style: AppConfig.monoStyle(
                                  fontSize: 8.0,
                                  fontWeight: FontWeight.w700,
                                  height: 1.0,
                                  color: (hud.controlGroupCounts[g] ?? 0) > 0
                                      ? AppConfig.amberCore
                                      : AppConfig.textMuted,
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ],
                ),
              ),

              // 6. Bottom Grid of 6 Live Squad Mini-Portraits
              SizedBox(
                height: compact ? 30.0 : 42.0,
                child: Builder(
                  builder: (_) {
                    final badgeSlot = hud.squadCards.isEmpty
                        ? -1
                        : math.min(5, hud.squadCards.length - 1);
                    return Row(
                      children: [
                        for (var slot = 0; slot < 6; slot++) ...[
                          if (slot > 0) SizedBox(width: compact ? 2.5 : 4.0),
                          Expanded(
                            child: slot < hud.squadCards.length
                                ? _SquadMiniPortraitCard(
                                    key: Key('squad_mini_card_$slot'),
                                    item: hud.squadCards[slot],
                                    spec: catalog
                                        .byId(hud.squadCards[slot].specId),
                                    phaseListenable: game.portraitPhaseNotifier,
                                    compact: compact,
                                    overflowCount: slot == badgeSlot
                                        ? hud.squadOverflowCount
                                        : 0,
                                    onOverflowTap: game.cycleSquadPage,
                                    onTap: () {
                                      final card = hud.squadCards[slot];
                                      final shift = HardwareKeyboard
                                          .instance.isShiftPressed;
                                      game.focusOrSelectSquadUnit(
                                        card.entityId,
                                        removeFromSelection: shift,
                                      );
                                    },
                                  )
                                : Container(
                                    decoration: BoxDecoration(
                                      color: const Color(0x6606101B),
                                      borderRadius: BorderRadius.circular(4.5),
                                      border: Border.all(
                                        color:
                                            Colors.white.withValues(alpha: 0.08),
                                        width: 0.75,
                                      ),
                                    ),
                                  ),
                          ),
                        ],
                      ],
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _TroopAbilityButton extends StatelessWidget {
  final TroopTacticalAbilitySpec spec;
  final int cooldownLeft;
  final int maxCooldown;
  final bool buffActive;
  final bool hasTargetEntity;
  final bool compact;
  final bool ultraNarrow;
  final VoidCallback onTap;

  const _TroopAbilityButton({
    super.key,
    required this.spec,
    required this.cooldownLeft,
    required this.maxCooldown,
    required this.buffActive,
    required this.hasTargetEntity,
    required this.compact,
    this.ultraNarrow = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final ready = hasTargetEntity && cooldownLeft <= 0;
    final remSec = (cooldownLeft / SimulationWorld.ticksPerSecond).ceil();
    final cdProgress = maxCooldown > 0 && cooldownLeft > 0
        ? (1.0 - cooldownLeft / maxCooldown).clamp(0.0, 1.0)
        : (ready ? 1.0 : 0.0);

    final accent = switch (spec.vfxTag) {
      'troop_burst' => AppConfig.amberCore,
      'troop_repair' => AppConfig.emeraldOk,
      _ => AppConfig.cyanTactical,
    };

    return Tooltip(
      message: '[${spec.keyLabel}] ${spec.fullTitlePtBr}: ${spec.summaryPtBr}',
      child: Opacity(
        opacity: hasTargetEntity ? 1.0 : 0.45,
        child: InkWell(
          borderRadius: BorderRadius.circular(4.0),
          onTap: ready ? onTap : null,
          child: Container(
            decoration: BoxDecoration(
              color: const Color(0xFF0A1727),
              borderRadius: BorderRadius.circular(4.0),
              border: Border.all(
                color: buffActive
                    ? AppConfig.amberCore
                    : (ready
                        ? accent.withValues(alpha: 0.72)
                        : Colors.white24),
                width: buffActive ? 1.25 : 0.85,
              ),
            ),
            clipBehavior: Clip.antiAlias,
            child: Stack(
              fit: StackFit.expand,
              children: [
                if (cooldownLeft > 0)
                  FractionallySizedBox(
                    alignment: Alignment.centerLeft,
                    widthFactor: cdProgress,
                    child: ColoredBox(
                      color: accent.withValues(alpha: 0.22),
                    ),
                  )
                else if (ready)
                  ColoredBox(
                    color: accent.withValues(alpha: buffActive ? 0.26 : 0.12),
                  ),
                Padding(
                  padding:
                      EdgeInsets.symmetric(horizontal: compact ? 1.8 : 2.8),
                  child: Center(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (!compact && !ultraNarrow) ...[
                            CustomPaint(
                              size: const Size.square(8.0),
                              painter: _TroopAbilityVectorIconPainter(
                                vfxTag: spec.vfxTag,
                                color: ready ? accent : AppConfig.textMuted,
                              ),
                            ),
                            const SizedBox(width: 2.2),
                          ],
                          Text(
                            cooldownLeft > 0
                                ? '[${spec.keyLabel}] ${remSec}s'
                                : (ultraNarrow
                                    ? spec.keyLabel
                                    : '[${spec.keyLabel}] ${spec.shortNamePtBr.toUpperCase()}'),
                            maxLines: 1,
                            style: AppConfig.uiStyle(
                              fontSize: compact ? 7.1 : 7.8,
                              fontWeight: FontWeight.w700,
                              height: 1.0,
                              color: ready
                                  ? AppConfig.textPrimary
                                  : AppConfig.textMuted,
                            ),
                          ),
                        ],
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
}

class _TroopAbilityVectorIconPainter extends CustomPainter {
  static final Paint _iconPaint = Paint();

  final String vfxTag;
  final Color color;

  const _TroopAbilityVectorIconPainter({
    required this.vfxTag,
    required this.color,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width * 0.5;
    final cy = size.height * 0.5;
    final r = size.shortestSide * 0.45;

    switch (vfxTag) {
      case 'troop_burst':
        // Tactical lightning / salvo burst vector
        Iso3D.scratchPath
          ..reset()
          ..moveTo(cx + r * 0.22, cy - r)
          ..lineTo(cx - r * 0.72, cy + r * 0.12)
          ..lineTo(cx - r * 0.06, cy + r * 0.12)
          ..lineTo(cx - r * 0.28, cy + r)
          ..lineTo(cx + r * 0.72, cy - r * 0.12)
          ..lineTo(cx + r * 0.06, cy - r * 0.12)
          ..close();
        _iconPaint
          ..style = PaintingStyle.fill
          ..color = color;
        canvas.drawPath(Iso3D.scratchPath, _iconPaint);

      case 'troop_repair':
        // Nano-repair crisp tactical cross vector
        final arm = r * 0.36;
        Iso3D.scratchPath
          ..reset()
          ..moveTo(cx - arm, cy - r)
          ..lineTo(cx + arm, cy - r)
          ..lineTo(cx + arm, cy - arm)
          ..lineTo(cx + r, cy - arm)
          ..lineTo(cx + r, cy + arm)
          ..lineTo(cx + arm, cy + arm)
          ..lineTo(cx + arm, cy + r)
          ..lineTo(cx - arm, cy + r)
          ..lineTo(cx - arm, cy + arm)
          ..lineTo(cx - r, cy + arm)
          ..lineTo(cx - r, cy - arm)
          ..lineTo(cx - arm, cy - arm)
          ..close();
        _iconPaint
          ..style = PaintingStyle.fill
          ..color = color;
        canvas.drawPath(Iso3D.scratchPath, _iconPaint);

      default:
        // Overdrive / reactive shield double-chevron vector
        Iso3D.scratchPath
          ..reset()
          ..moveTo(cx - r * 0.78, cy - r * 0.72)
          ..lineTo(cx - r * 0.08, cy)
          ..lineTo(cx - r * 0.78, cy + r * 0.72)
          ..moveTo(cx + r * 0.04, cy - r * 0.72)
          ..lineTo(cx + r * 0.78, cy)
          ..lineTo(cx + r * 0.04, cy + r * 0.72);
        _iconPaint
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.35
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round
          ..color = color;
        canvas.drawPath(Iso3D.scratchPath, _iconPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _TroopAbilityVectorIconPainter oldDelegate) {
    return oldDelegate.vfxTag != vfxTag || oldDelegate.color != color;
  }
}

class _SquadMiniPortraitCard extends StatelessWidget {
  final HudSquadCardItem item;
  final GameObjectSpec spec;
  final ValueListenable<double> phaseListenable;
  final bool compact;
  final int overflowCount;
  final VoidCallback onOverflowTap;
  final VoidCallback onTap;

  const _SquadMiniPortraitCard({
    super.key,
    required this.item,
    required this.spec,
    required this.phaseListenable,
    required this.compact,
    required this.overflowCount,
    required this.onOverflowTap,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final borderCol = item.isFocused
        ? AppConfig.cyanTactical
        : (item.isSelected
            ? AppConfig.emeraldOk.withValues(alpha: 0.60)
            : Colors.white24);

    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: const Color(0xFF071525),
          borderRadius: BorderRadius.circular(4.5),
          border: Border.all(
            color: borderCol,
            width: item.isFocused ? 1.25 : 0.8,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: RepaintBoundary(
                    child: CustomPaint(
                      painter: _SquadMiniHoloPainter(
                        spec: spec,
                        item: item,
                        phaseListenable: phaseListenable,
                      ),
                    ),
                  ),
                ),
                // Mini Cyan Shield Bar
                SizedBox(
                  height: compact ? 2.0 : 2.5,
                  child: FractionallySizedBox(
                    alignment: Alignment.centerLeft,
                    widthFactor: item.shieldRatio.clamp(0.0, 1.0),
                    child: const ColoredBox(color: Color(0xFF38BDF8)),
                  ),
                ),
                // Mini Green HP Bar
                SizedBox(
                  height: compact ? 2.5 : 3.0,
                  child: FractionallySizedBox(
                    alignment: Alignment.centerLeft,
                    widthFactor: item.hpRatio.clamp(0.0, 1.0),
                    child: const ColoredBox(color: Color(0xFF22C55E)),
                  ),
                ),
              ],
            ),
            if (overflowCount > 0)
              Positioned(
                right: 1.0,
                top: 1.0,
                child: GestureDetector(
                  key: const Key('squad_overflow_page_badge'),
                  behavior: HitTestBehavior.opaque,
                  onTap: () {
                    if (HardwareKeyboard.instance.isShiftPressed) {
                      onTap();
                    } else {
                      onOverflowTap();
                    }
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 3.5,
                      vertical: 1.5,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xF0061322),
                      borderRadius: BorderRadius.circular(3.0),
                      border: Border.all(
                        color: AppConfig.amberCore,
                        width: 0.75,
                      ),
                    ),
                    child: Text(
                      '+$overflowCount',
                      style: AppConfig.monoStyle(
                        fontSize: compact ? 6.8 : 7.6,
                        fontWeight: FontWeight.w700,
                        height: 1.0,
                        color: AppConfig.amberCore,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _SquadMiniHoloPainter extends CustomPainter {
  final GameObjectSpec spec;
  final HudSquadCardItem item;
  final ValueListenable<double> phaseListenable;

  _SquadMiniHoloPainter({
    required this.spec,
    required this.item,
    required this.phaseListenable,
  }) : super(repaint: phaseListenable);

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 4 || size.height <= 4) return;
    final t = phaseListenable.value + (item.entityId & 7) * 0.37;
    final primary = AppConfig.factionPrimaryColor(spec.faction);
    final accent = AppConfig.factionAccentColor(spec.faction);
    final cx = size.width * 0.5;
    final cy = size.height * (spec.isFlying ? 0.78 : 0.70);
    final radius = size.shortestSide * 0.25;
    final yaw = math.pi * 0.22 + math.sin(t * 0.95) * 0.32;
    final turretYaw =
        spec.isMachine ? yaw + math.sin(t * 1.85) * 0.48 : yaw;

    if (spec.isStructure) {
      Structures3DModels.renderFactionStructure3D(
        canvas,
        spec: spec,
        faction: spec.faction,
        cx: cx,
        cy: size.height * 0.74,
        radius: radius,
        turretYaw: turretYaw,
        primary: primary,
        accent: accent,
        visualTime: t,
        hpRatio: item.hpRatio,
      );
      return;
    }

    Units3DModels.renderUnitOrWeapon3D(
      canvas,
      spec: spec,
      faction: spec.faction,
      cx: cx,
      cy: cy,
      radius: radius,
      yaw: yaw,
      turretYaw: turretYaw,
      primary: primary,
      accent: accent,
      visualTime: t,
      isMoving: true,
      heroMounted: item.heroMounted,
      heroHasUltimate: item.heroHasUltimate,
      abilityReady: true,
      hpRatio: item.hpRatio,
      shieldRatio: item.shieldRatio,
      drawGroundShadow: false,
    );
  }

  @override
  bool shouldRepaint(covariant _SquadMiniHoloPainter oldDelegate) {
    return oldDelegate.spec.id != spec.id ||
        oldDelegate.item.entityId != item.entityId ||
        (oldDelegate.item.hpRatio - item.hpRatio).abs() > 0.02 ||
        (oldDelegate.item.shieldRatio - item.shieldRatio).abs() > 0.02;
  }
}

/// Real-Time `60–144 FPS` Zero-GC Animated Sovereign Portrait (`RepaintBoundary` + `CustomPainter`).
/// Combines HD sculpted atlas deformation (`HdIsometricAtlasRenderer`) or 3D procedural fallback
/// (`Units3DModels`) with faction-bespoke orbiting 3D Halo / 4D Tesseract / Gyroscopic Quasar Rings,
/// rising energy motes, shield shimmer, and crimson Regicide damage pulse.
class LiveSovereignPortraitWidget extends StatefulWidget {
  final GameObjectSpec heroSpec;
  final double width;
  final double height;
  final double phase;
  final ValueListenable<double>? phaseListenable;
  final bool heroMounted;
  final bool heroHasUltimate;
  final double hpRatio;
  final double shieldRatio;
  final double damageFlash;
  final VoidCallback? onTap;
  final VoidCallback? onDoubleTap;

  const LiveSovereignPortraitWidget({
    super.key,
    required this.heroSpec,
    this.width = 94.0,
    this.height = 138.0,
    this.phase = 0.0,
    this.phaseListenable,
    this.heroMounted = false,
    this.heroHasUltimate = false,
    this.hpRatio = 1.0,
    this.shieldRatio = 1.0,
    this.damageFlash = 0.0,
    this.onTap,
    this.onDoubleTap,
  });

  @override
  State<LiveSovereignPortraitWidget> createState() =>
      _LiveSovereignPortraitWidgetState();
}

class _LiveSovereignPortraitWidgetState
    extends State<LiveSovereignPortraitWidget> {
  int _lastTapEpochMs = 0;

  void _handleZeroLatencyTap() {
    final now = DateTime.now().millisecondsSinceEpoch;
    final isDouble =
        widget.onDoubleTap != null && (now - _lastTapEpochMs) <= 320;
    if (isDouble) {
      _lastTapEpochMs = 0;
      widget.onDoubleTap!.call();
    } else {
      _lastTapEpochMs = now;
      widget.onTap?.call();
    }
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: (widget.onTap != null || widget.onDoubleTap != null)
          ? _handleZeroLatencyTap
          : null,
      child: SizedBox(
        width: widget.width,
        height: widget.height,
        child: RepaintBoundary(
          child: CustomPaint(
            size: Size(widget.width, widget.height),
            painter: _LiveSovereignPortraitPainter(
              heroSpec: widget.heroSpec,
              phase: widget.phase,
              phaseListenable: widget.phaseListenable,
              heroMounted: widget.heroMounted,
              heroHasUltimate: widget.heroHasUltimate,
              hpRatio: widget.hpRatio,
              shieldRatio: widget.shieldRatio,
              damageFlash: widget.damageFlash,
            ),
          ),
        ),
      ),
    );
  }
}

class _LiveSovereignPortraitPainter extends CustomPainter {
  static final List<Shader?> _chamberShaders =
      List<Shader?>.filled(FactionId.values.length, null, growable: false);
  static const Rect _unitRect = Rect.fromLTWH(0, 0, 100, 140);
  static final Path _clipPathScratch = Path();
  static final Path _shieldRimScratch = Path();
  static final Paint _bgPaint = Paint();
  static final Paint _strokePaint = Paint()..style = PaintingStyle.stroke;
  static final Paint _fillPaint = Paint();

  final GameObjectSpec heroSpec;
  final double phase;
  final ValueListenable<double>? phaseListenable;
  final bool heroMounted;
  final bool heroHasUltimate;
  final double hpRatio;
  final double shieldRatio;
  final double damageFlash;

  _LiveSovereignPortraitPainter({
    required this.heroSpec,
    required this.phase,
    this.phaseListenable,
    required this.heroMounted,
    required this.heroHasUltimate,
    required this.hpRatio,
    required this.shieldRatio,
    required this.damageFlash,
  }) : super(repaint: phaseListenable);

  static Shader _ensureChamberShader(FactionId faction) {
    final existing = _chamberShaders[faction.index];
    if (existing != null) return existing;
    final primary = AppConfig.factionPrimaryColor(faction);
    final created = RadialGradient(
      center: const Alignment(0.0, -0.28),
      radius: 0.96,
      colors: <Color>[
        Color.lerp(const Color(0xFF15324A), primary, 0.28)!,
        const Color(0xFF091624),
        const Color(0xFF050B14),
      ],
      stops: const <double>[0.0, 0.58, 1.0],
    ).createShader(_unitRect);
    _chamberShaders[faction.index] = created;
    return created;
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 4 || size.height <= 4) return;
    final t = phaseListenable?.value ?? phase;
    final faction = heroSpec.faction;
    final primary = AppConfig.factionPrimaryColor(faction);
    final accent = AppConfig.factionAccentColor(faction);
    final rect = Offset.zero & size;
    final chamfer = math.min(9.0, size.shortestSide * 0.12);
    _CommandDeckFramePainter._fillOctPath(
      _clipPathScratch,
      rect.deflate(0.6),
      chamfer,
    );

    canvas.save();
    canvas.clipPath(_clipPathScratch);

    // 1. O(1) Cached Volumetric Portrait Chamber Backdrop
    canvas.save();
    canvas.scale(size.width / 100.0, size.height / 140.0);
    _bgPaint.shader = _ensureChamberShader(faction);
    canvas.drawRect(_unitRect, _bgPaint);
    canvas.restore();

    // 2. Animated 60–144 FPS Sovereign Figure (Dedicated Portrait HD Skinned Atlas DP mesh or Procedural 3D Rig)
    final hdCrownY =
        HdIsometricAtlasRenderer.instance.renderSovereignPortraitDeformed(
      canvas,
      spec: heroSpec,
      faction: faction,
      boxWidth: size.width,
      boxHeight: size.height,
      visualTime: t,
      heroMounted: heroMounted,
      heroHasUltimate: heroHasUltimate,
      hpRatio: hpRatio,
    );

    final double headCy;
    if (hdCrownY > 0.0) {
      headCy = hdCrownY;
    } else {
      final breathBob = math.sin(t * 2.35) * (size.height * 0.014);
      final yaw = math.pi * 0.18 + math.sin(t * 1.15) * 0.34;
      final isFlyingMount = heroMounted &&
          (faction == FactionId.solarHuman ||
              faction == FactionId.axiomMachine ||
              faction == FactionId.astralAlien ||
              faction == FactionId.phageVirus);
      final figCx = size.width * (heroHasUltimate ? 0.48 : 0.50);
      final figCy =
          size.height * (isFlyingMount ? 0.78 : 0.74) + breathBob;
      final figRadius =
          size.width * (heroMounted || heroHasUltimate ? 0.24 : 0.27);
      headCy = size.height * 0.20 + math.sin(t * 2.2) * 1.5;

      Units3DModels.renderUnitOrWeapon3D(
        canvas,
        spec: heroSpec,
        faction: faction,
        cx: figCx,
        cy: figCy,
        radius: figRadius,
        yaw: yaw,
        turretYaw: yaw,
        primary: primary,
        accent: accent,
        visualTime: t,
        isMoving: true,
        heroMounted: heroMounted,
        heroHasUltimate: heroHasUltimate,
        abilityReady: true,
        hpRatio: hpRatio,
        shieldRatio: 0.0,
        drawGroundShadow: !isFlyingMount,
      );
    }

    // 3. Bespoke Faction Orbital Halo / 4D Tesseract / Quasar Rings directly above Sovereign's Crown
    final headCx = size.width * 0.50 + math.sin(t * 1.55) * (size.width * 0.015);
    _drawSovereignHeadCrownOrbits(
      canvas,
      faction: faction,
      cx: headCx,
      cy: headCy,
      radius: size.width * 0.28,
      t: t,
      primary: primary,
      accent: accent,
    );

    // 4. Rising Faction Energy Motes (8 analytical Zero-GC particles)
    for (var i = 0; i < 8; i++) {
      final speed = 0.22 + (i % 3) * 0.09;
      final prog = ((i * 0.137 + t * speed) % 1.0);
      final py = size.height * (1.0 - prog);
      final px = size.width * (0.14 + ((i * 37) % 72) / 100.0) +
          math.sin(t * 2.6 + i * 1.3) * 3.5;
      final alpha = math.sin(prog * math.pi) * 0.72;
      _fillPaint.color =
          (i.isEven ? primary : accent).withValues(alpha: alpha.clamp(0.0, 1.0));
      canvas.drawCircle(Offset(px, py), i % 3 == 0 ? 1.6 : 1.1, _fillPaint);
    }

    // 5. Sleek Chamfered Energy Shield Rim & Shimmer Wave when `shieldRatio > 0`
    if (shieldRatio > 0.02) {
      final shimmerY = size.height * ((t * 0.42) % 1.0);
      _CommandDeckFramePainter._fillOctPath(
        _shieldRimScratch,
        rect.deflate(2.6),
        math.max(3.0, chamfer - 1.8),
      );
      _strokePaint
        ..color = AppConfig.cyanTactical
            .withValues(alpha: (0.18 + 0.24 * shieldRatio).clamp(0.0, 0.46))
        ..strokeWidth = 1.25;
      canvas.drawPath(_shieldRimScratch, _strokePaint);
      _strokePaint
        ..color = AppConfig.cyanTactical
            .withValues(alpha: (0.14 + 0.14 * shieldRatio).clamp(0.0, 0.30))
        ..strokeWidth = 1.0;
      canvas.drawLine(
        Offset(4.0, shimmerY),
        Offset(size.width - 4.0, shimmerY),
        _strokePaint,
      );
    }

    // 6. Subtle Holographic Scanlines
    _strokePaint
      ..color = const Color(0x1400E5FF)
      ..strokeWidth = 0.8;
    final scanOffset = (t * 14.0) % 4.0;
    for (var sy = scanOffset; sy < size.height; sy += 4.0) {
      canvas.drawLine(Offset(0, sy), Offset(size.width, sy), _strokePaint);
    }

    // 7. Reactive Crimson Regicide Damage Pulse
    final critPulse = hpRatio < 0.32 ? (0.28 + 0.22 * math.sin(t * 8.0).abs()) : 0.0;
    final redIntensity = math.max(damageFlash, critPulse).clamp(0.0, 1.0);
    if (redIntensity > 0.02) {
      _strokePaint
        ..color = AppConfig.synapseCrimson
            .withValues(alpha: (0.65 * redIntensity).clamp(0.0, 0.85))
        ..strokeWidth = 3.5;
      canvas.drawPath(_clipPathScratch, _strokePaint);
    }

    canvas.restore();

    // Outer Chamfered Portrait Bezel (`_clipPathScratch` re-populated cleanly after any nested `Iso3D` draws)
    _CommandDeckFramePainter._fillOctPath(
      _clipPathScratch,
      rect.deflate(0.6),
      chamfer,
    );
    _strokePaint
      ..color = (redIntensity > 0.15 ? AppConfig.synapseCrimson : primary)
          .withValues(alpha: 0.78)
      ..strokeWidth = 1.3;
    canvas.drawPath(_clipPathScratch, _strokePaint);
  }

  static void _drawSovereignHeadCrownOrbits(
    Canvas canvas, {
    required FactionId faction,
    required double cx,
    required double cy,
    required double radius,
    required double t,
    required Color primary,
    required Color accent,
  }) {
    switch (faction) {
      case FactionId.solarHuman:
        // Luminous Helioprism Halo Ring + Orbiting Photonic Nodes (matches reference image!)
        _strokePaint
          ..color = AppConfig.cyanTactical.withValues(alpha: 0.78)
          ..strokeWidth = 2.0;
        canvas.drawOval(
          Rect.fromCenter(
            center: Offset(cx, cy),
            width: radius * 2.1,
            height: radius * 0.62,
          ),
          _strokePaint,
        );
        for (var k = 0; k < 3; k++) {
          final a = t * 2.4 + k * (2.0 * math.pi / 3.0);
          final mx = cx + math.cos(a) * radius * 1.05;
          final my = cy + math.sin(a) * radius * 0.31;
          _fillPaint.color = k == 0 ? Colors.white : accent;
          canvas.drawCircle(Offset(mx, my), 1.9, _fillPaint);
        }

      case FactionId.axiomMachine:
        // Rotating 4D Tesseract Hypercube Wireframe above AXIOM-0
        final rOut = radius * 0.56;
        final rIn = rOut * 0.52;
        _strokePaint
          ..color = primary.withValues(alpha: 0.72)
          ..strokeWidth = 1.2;
        for (var v = 0; v < 4; v++) {
          final a0 = t * 1.6 + v * (math.pi * 0.5);
          final a1 = a0 + math.pi * 0.5;
          final ox0 = cx + math.cos(a0) * rOut;
          final oy0 = cy + math.sin(a0) * rOut * 0.55;
          final ox1 = cx + math.cos(a1) * rOut;
          final oy1 = cy + math.sin(a1) * rOut * 0.55;
          final ix0 = cx + math.cos(-a0) * rIn;
          final iy0 = cy + math.sin(-a0) * rIn * 0.55;
          canvas.drawLine(Offset(ox0, oy0), Offset(ox1, oy1), _strokePaint);
          canvas.drawLine(Offset(ox0, oy0), Offset(ix0, iy0), _strokePaint);
        }

      case FactionId.chromeCyborg:
        // Sweeping Valkyrie Tactical HUD Arc & Thermal Reactor Glow
        _strokePaint
          ..color = accent.withValues(alpha: 0.72)
          ..strokeWidth = 1.6;
        canvas.drawArc(
          Rect.fromCenter(
            center: Offset(cx, cy + 4.0),
            width: radius * 2.0,
            height: radius * 0.75,
          ),
          t * 1.8,
          math.pi * 0.85,
          false,
          _strokePaint,
        );
        canvas.drawArc(
          Rect.fromCenter(
            center: Offset(cx, cy + 4.0),
            width: radius * 2.0,
            height: radius * 0.75,
          ),
          t * 1.8 + math.pi,
          math.pi * 0.55,
          false,
          _strokePaint,
        );

      case FactionId.astralAlien:
        // Triple Gyroscopic Veyr Quasar Rings
        for (var ring = 0; ring < 2; ring++) {
          canvas.save();
          canvas.translate(cx, cy + 2.0);
          canvas.rotate((ring == 0 ? 1 : -1) * (0.35 + math.sin(t * 1.5) * 0.28));
          _strokePaint
            ..color = (ring == 0 ? accent : primary).withValues(alpha: 0.70)
            ..strokeWidth = 1.3;
          canvas.drawOval(
            Rect.fromCenter(
              center: Offset.zero,
              width: radius * (2.0 - ring * 0.35),
              height: radius * 0.55,
            ),
            _strokePaint,
          );
          canvas.restore();
        }

      case FactionId.gaiaMonster:
        // Pulsing Emerald Bio-Telepathic Crown & Triad Spores
        for (var k = 0; k < 4; k++) {
          final a = t * 1.9 + k * (math.pi * 0.5);
          final sx = cx + math.cos(a) * radius * 0.88;
          final sy = cy + math.sin(a) * radius * 0.32;
          _fillPaint.color =
              (k.isEven ? primary : accent).withValues(alpha: 0.82);
          canvas.drawCircle(Offset(sx, sy), 2.1, _fillPaint);
        }

      case FactionId.phageVirus:
      case FactionId.neutral:
        // Quantum Double-Helix Capsid Orbit
        for (var k = 0; k < 5; k++) {
          final a = t * 2.3 + k * (2.0 * math.pi / 5.0);
          final sx = cx + math.cos(a) * radius * 0.92;
          final sy = cy + math.sin(a * 2.0) * radius * 0.25;
          _fillPaint.color =
              (k.isEven ? primary : accent).withValues(alpha: 0.82);
          canvas.drawCircle(Offset(sx, sy), 1.8, _fillPaint);
        }
    }
  }

  @override
  bool shouldRepaint(covariant _LiveSovereignPortraitPainter oldDelegate) {
    return oldDelegate.heroSpec.id != heroSpec.id ||
        oldDelegate.phaseListenable != phaseListenable ||
        (oldDelegate.phase - phase).abs() > 0.005 ||
        oldDelegate.heroMounted != heroMounted ||
        oldDelegate.heroHasUltimate != heroHasUltimate ||
        (oldDelegate.hpRatio - hpRatio).abs() > 0.01 ||
        (oldDelegate.shieldRatio - shieldRatio).abs() > 0.01 ||
        (oldDelegate.damageFlash - damageFlash).abs() > 0.02;
  }
}

/// Real-Time `60–144 FPS` Zero-GC *Holo-Lit 3D* Troop / Structure Portrait (`RepaintBoundary` + `CustomPainter`).
/// Renders an articulated 3D isometric unit or structure on an oscillating holographic turntable
/// with independent sweeping turret, rotating tracks/rotors/wings/legs, battle-damage sparks/smoke,
/// active `[E]`/`[R]` tactical buff rings, and sci-fi cyan/faction scanlines.
class LiveTroopHoloPortraitWidget extends StatelessWidget {
  final GameObjectSpec spec;
  final double width;
  final double height;
  final double phase;
  final ValueListenable<double>? phaseListenable;
  final double hpRatio;
  final double shieldRatio;
  final bool underConstruction;
  final double constructionProgress;
  final bool fireBuffActive;
  final bool speedBuffActive;
  final VoidCallback? onTap;

  const LiveTroopHoloPortraitWidget({
    super.key,
    required this.spec,
    this.width = 94.0,
    this.height = 138.0,
    this.phase = 0.0,
    this.phaseListenable,
    this.hpRatio = 1.0,
    this.shieldRatio = 1.0,
    this.underConstruction = false,
    this.constructionProgress = 1.0,
    this.fireBuffActive = false,
    this.speedBuffActive = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: SizedBox(
        width: width,
        height: height,
        child: RepaintBoundary(
          child: CustomPaint(
            size: Size(width, height),
            painter: _LiveTroopHoloPortraitPainter(
              spec: spec,
              phase: phase,
              phaseListenable: phaseListenable,
              hpRatio: hpRatio,
              shieldRatio: shieldRatio,
              underConstruction: underConstruction,
              constructionProgress: constructionProgress,
              fireBuffActive: fireBuffActive,
              speedBuffActive: speedBuffActive,
            ),
          ),
        ),
      ),
    );
  }
}

class _LiveTroopHoloPortraitPainter extends CustomPainter {
  static const Rect _unitRect = Rect.fromLTWH(0, 0, 100, 140);
  static final Shader _holoChamberShader = const RadialGradient(
    center: Alignment(0.0, 0.10),
    radius: 0.92,
    colors: <Color>[
      Color(0xFF10314A),
      Color(0xFF08192A),
      Color(0xFF050D18),
    ],
    stops: <double>[0.0, 0.62, 1.0],
  ).createShader(_unitRect);

  static final Paint _bgPaint = Paint();
  static final Paint _strokePaint = Paint()..style = PaintingStyle.stroke;
  static final List<Color> _holoPrimaryByFaction = List<Color>.generate(
    FactionId.values.length,
    (i) => Color.lerp(
      AppConfig.cyanTactical,
      AppConfig.factionPrimaryColor(FactionId.values[i]),
      0.35,
    )!,
    growable: false,
  );
  static final List<Color> _holoAccentByFaction = List<Color>.generate(
    FactionId.values.length,
    (i) => Color.lerp(
      const Color(0xFF7DD3FC),
      AppConfig.factionAccentColor(FactionId.values[i]),
      0.38,
    )!,
    growable: false,
  );

  final GameObjectSpec spec;
  final double phase;
  final ValueListenable<double>? phaseListenable;
  final double hpRatio;
  final double shieldRatio;
  final bool underConstruction;
  final double constructionProgress;
  final bool fireBuffActive;
  final bool speedBuffActive;

  _LiveTroopHoloPortraitPainter({
    required this.spec,
    required this.phase,
    this.phaseListenable,
    required this.hpRatio,
    required this.shieldRatio,
    required this.underConstruction,
    required this.constructionProgress,
    required this.fireBuffActive,
    required this.speedBuffActive,
  }) : super(repaint: phaseListenable);

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 4 || size.height <= 4) return;
    final t = phaseListenable?.value ?? phase;
    const holoCyan = AppConfig.cyanTactical;
    final holoPrimary = _holoPrimaryByFaction[spec.faction.index];
    final holoAccent = _holoAccentByFaction[spec.faction.index];

    final rect = Offset.zero & size;
    final rrect = RRect.fromRectAndRadius(
      rect.deflate(0.6),
      const Radius.circular(8.0),
    );

    canvas.save();
    canvas.clipRRect(rrect);

    // 1. Holo-Lit Chamber Backdrop
    canvas.save();
    canvas.scale(size.width / 100.0, size.height / 140.0);
    _bgPaint.shader = _holoChamberShader;
    canvas.drawRect(_unitRect, _bgPaint);
    canvas.restore();

    // 2. Rotating Isometric Holographic Turntable Emitter Platform + Holo-Cone
    final platCenter = Offset(size.width * 0.5, size.height * 0.72);
    final platRect = Rect.fromCenter(
      center: platCenter,
      width: size.width * 0.82,
      height: size.width * 0.82 * Iso3D.tiltY * 0.68,
    );
    Iso3D.scratchPath
      ..reset()
      ..moveTo(platRect.left, platCenter.dy)
      ..lineTo(size.width * 0.18, size.height * 0.12)
      ..lineTo(size.width * 0.82, size.height * 0.12)
      ..lineTo(platRect.right, platCenter.dy)
      ..close();
    Iso3D.fillPath(canvas, Iso3D.scratchPath, const Color(0x1400E5FF));

    _strokePaint
      ..color = holoPrimary.withValues(alpha: 0.38)
      ..strokeWidth = 1.15;
    canvas.drawOval(platRect, _strokePaint);

    _strokePaint
      ..color = holoCyan.withValues(alpha: 0.78)
      ..strokeWidth = 1.7;
    canvas.drawArc(platRect, t * 1.45, math.pi * 0.65, false, _strokePaint);
    canvas.drawArc(
      platRect,
      t * 1.45 + math.pi,
      math.pi * 0.65,
      false,
      _strokePaint,
    );

    // Active Tactical Buff Rings on Turntable (`[E]` Burst Fire / `[R]` Overdrive)
    if (fireBuffActive || speedBuffActive) {
      _strokePaint
        ..color = (fireBuffActive ? AppConfig.amberCore : holoCyan)
            .withValues(alpha: 0.82)
        ..strokeWidth = 1.85;
      canvas.drawOval(platRect.inflate(3.0), _strokePaint);
    }

    // 3. Articulated 3D Isometric Model (`60–144 FPS` continuous yaw + turret sweep + skeletal gait)
    final yaw = math.pi * 0.22 + math.sin(t * 1.12) * 0.45;
    final turretYaw = (spec.isMachine || spec.canAttack)
        ? yaw + math.sin(t * 2.15) * 0.62
        : yaw;
    final cx = size.width * 0.50;
    final isAir = spec.isFlying;
    final radius = size.width * (spec.isStructure ? 0.28 : 0.285);
    final cy = isAir
        ? (size.height * 0.52 + 11.0 + math.sin(t * 2.6) * 2.2)
            .clamp(size.height * 0.54, size.height * 0.80)
        : size.height * (spec.isStructure ? 0.68 : 0.62);

    if (spec.isStructure) {
      Structures3DModels.renderFactionStructure3D(
        canvas,
        spec: spec,
        faction: spec.faction,
        cx: cx,
        cy: cy,
        radius: radius,
        turretYaw: turretYaw,
        primary: holoPrimary,
        accent: holoAccent,
        visualTime: t,
        underConstruction: underConstruction,
        constructionProgress: constructionProgress,
        hpRatio: hpRatio,
      );
    } else {
      Units3DModels.renderUnitOrWeapon3D(
        canvas,
        spec: spec,
        faction: spec.faction,
        cx: cx,
        cy: cy,
        radius: radius,
        yaw: yaw,
        turretYaw: turretYaw,
        primary: holoPrimary,
        accent: holoAccent,
        visualTime: t,
        isMoving: true,
        heroMounted: false,
        heroHasUltimate: false,
        abilityReady: true,
        hpRatio: hpRatio,
        shieldRatio: shieldRatio,
        drawGroundShadow: !isAir,
      );
    }

    // 4. Holo-Lit Scanlines & Sweeping Projection Beam
    _strokePaint
      ..color = const Color(0x1C00E5FF)
      ..strokeWidth = 0.85;
    final scanOffset = (t * 18.0) % 3.5;
    for (var sy = scanOffset; sy < size.height; sy += 3.5) {
      canvas.drawLine(Offset(0, sy), Offset(size.width, sy), _strokePaint);
    }
    final sweepY = size.height * ((1.0 - (t * 0.35) % 1.0));
    _strokePaint
      ..color = holoCyan.withValues(alpha: 0.26)
      ..strokeWidth = 1.4;
    canvas.drawLine(Offset(0, sweepY), Offset(size.width, sweepY), _strokePaint);

    canvas.restore();

    // Outer Holo-Frame Border
    _strokePaint
      ..color = (fireBuffActive
              ? AppConfig.amberCore
              : holoCyan)
          .withValues(alpha: 0.62)
      ..strokeWidth = 1.25;
    canvas.drawRRect(rrect, _strokePaint);
  }

  @override
  bool shouldRepaint(covariant _LiveTroopHoloPortraitPainter oldDelegate) {
    return oldDelegate.spec.id != spec.id ||
        oldDelegate.phaseListenable != phaseListenable ||
        (oldDelegate.phase - phase).abs() > 0.005 ||
        (oldDelegate.hpRatio - hpRatio).abs() > 0.01 ||
        (oldDelegate.shieldRatio - shieldRatio).abs() > 0.01 ||
        oldDelegate.underConstruction != underConstruction ||
        oldDelegate.fireBuffActive != fireBuffActive ||
        oldDelegate.speedBuffActive != speedBuffActive;
  }
}
