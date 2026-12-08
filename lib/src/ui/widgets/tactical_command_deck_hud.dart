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

/// Compact Chamfered Holographic Battle Console (`v5.5.0+32`):
/// `[ Left Wing: Top [A][S][B]|[1..6] + [Q] Power + Sovereign + HP/Shield + Bottom ATK|ARMOR|RANGE | Center Core: Tactical Minimap (X = 50%) + G1..G4 | Right Wing: Top 6 HD Troop Squares + [W][E][R] 1..4 + Troop Header + HP/Shield + Bottom ATK|ARMOR|RANGE ]`
///
/// Guarantees:
/// - Interactive command/build/forge/squad tiles sit at the **TOP** of the console (away from bottom screen edge);
/// - Exact horizontal symmetry (`minimapCenter.dx == screenWidth * 0.50` across all landscape viewports);
/// - Compact desktop footprint (`maxWidth: 980px`, freeing bottom-left, bottom-right, and top-left corners);
/// - Zero-GC `60–144 FPS` live portraits & 6 HD troop mini-squares via `CustomPainter(repaint: game.portraitPhaseNotifier)` inside `RepaintBoundary` (zero `setState` per frame);
/// - Zero `RenderFlex` overflow across `1920×1080` down to `800×360` (even under `TextScaler 2.0x`).
class TacticalCommandDeckHud extends StatelessWidget {
  static const double maxConsoleWidth = 980.0;
  static const List<String> buildHotkeys = <String>['Z', 'X', 'C', 'V', 'G', 'N', 'J'];
  static int get frameCacheHits => _CommandDeckFramePainter._cacheHits;

  /// Computes in `O(1)` the exact screen-space bounding rectangle occupied by the bottom-center
  /// `TacticalCommandDeckHud` (including optional 2-row `_BuildStructuresPopover` height and [inflatePx] safety margin)
  /// so `BattleScreen._updateMouseEdgePan` suppresses accidental downward edge-scroll over the HUD!
  static Rect computeHudSafeZoneRect(
    Size screenSize, {
    required bool showBuildMenu,
    double inflatePx = 10.0,
  }) {
    final screenW = screenSize.width;
    final screenH = screenSize.height;
    final isCompactLandscape = screenH < 460;
    final compact = screenH < 460 || screenW < 920;
    final totalWidth =
        math.min(maxConsoleWidth, math.max(280.0, screenW - 12.0));
    final deckHeight = compact ? 112.0 : 154.0;
    final popoverExtra = showBuildMenu ? (compact ? 68.0 : 88.0) : 0.0;
    final bottomPad = isCompactLandscape ? 3.0 : 6.0;
    final totalH = deckHeight + popoverExtra + bottomPad;
    final left = (screenW - totalWidth) * 0.5;
    final top = screenH - totalH;
    return Rect.fromLTWH(left, top, totalWidth, totalH).inflate(inflatePx);
  }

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
    final deckHeight = compact ? 112.0 : 154.0;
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
                          vertical: compact ? 4.0 : 6.5,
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
                          vertical: compact ? 4.0 : 6.5,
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

class _ProducerTroopQueueCard extends StatelessWidget {
  final int hotkeyNumber;
  final GameObjectSpec unitSpec;
  final ExoFrontFlameGame game;
  final HudTelemetry hud;
  final int structureEntityId;
  final int queuedCount;
  final bool isActivelyTraining;
  final double trainingProgress;
  final bool compact;

  const _ProducerTroopQueueCard({
    super.key,
    required this.hotkeyNumber,
    required this.unitSpec,
    required this.game,
    required this.hud,
    required this.structureEntityId,
    required this.queuedCount,
    required this.isActivelyTraining,
    required this.trainingProgress,
    required this.compact,
  });

  @override
  Widget build(BuildContext context) {
    final unlocked = game.simWorld.isSpecUnlockedForTeam(
      game.localTeam,
      unitSpec,
    );
    final canAfford = hud.mana >= unitSpec.manaCost;
    final hasSupply = hud.supplyUsed + unitSpec.supplyCost <= hud.supplyCap;
    final canQueue = unlocked && canAfford && hasSupply;
    final primary = AppConfig.factionPrimaryColor(unitSpec.faction);
    final borderCol = queuedCount > 0
        ? AppConfig.amberCore
        : (canQueue ? AppConfig.cyanTactical : Colors.white24);

    return Tooltip(
      message: unlocked
          ? '[Tecla $hotkeyNumber] ${unitSpec.name} • ${unitSpec.manaCost} Mana • ${unitSpec.roleSummary}'
          : 'Bloqueado: requer ${unitSpec.requiredCrystals} Cristal(is) plugado(s) (${unitSpec.name})',
      child: Opacity(
        opacity: unlocked ? (canQueue ? 1.0 : 0.72) : 0.42,
        child: GestureDetector(
          onTap: canQueue
              ? () {
                  game.pulseHotkeyFlash('$hotkeyNumber');
                  game.queueUnitProductionOnStructure(
                    structureEntityId,
                    unitSpec.id,
                  );
                }
              : null,
          onSecondaryTap: queuedCount > 0 ? game.cancelSelectedProduction : null,
          child: Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: <Color>[
                  Color.lerp(const Color(0xFF0E2136), primary, 0.20)!,
                  const Color(0xFF07121F),
                ],
              ),
              borderRadius: BorderRadius.circular(5.0),
              border: Border.all(
                color: borderCol.withValues(alpha: queuedCount > 0 ? 0.95 : 0.72),
                width: queuedCount > 0 ? 1.25 : 0.95,
              ),
            ),
            clipBehavior: Clip.antiAlias,
            child: Stack(
              fit: StackFit.expand,
              children: [
                RepaintBoundary(
                  child: CustomPaint(
                    painter: _SquadMiniHoloPainter(
                      spec: unitSpec,
                      slotIndex: hotkeyNumber - 1,
                      item: HudSquadCardItem(
                        entityId: structureEntityId,
                        specId: unitSpec.id,
                        hpRatio: 1.0,
                        shieldRatio: 1.0,
                        isFocused: queuedCount > 0,
                        isSelected: true,
                      ),
                      phaseListenable: game.portraitPhaseNotifier,
                    ),
                  ),
                ),
                // Top-left Keyboard Shortcut Badge (`1`..`6`)
                Positioned(
                  top: 1.5,
                  left: 2.0,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 3.0,
                      vertical: 0.5,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xD8020617),
                      borderRadius: BorderRadius.circular(3.0),
                      border: Border.all(
                        color: borderCol.withValues(alpha: 0.75),
                        width: 0.65,
                      ),
                    ),
                    child: Text(
                      '$hotkeyNumber',
                      style: AppConfig.monoStyle(
                        fontSize: compact ? 6.8 : 7.8,
                        fontWeight: FontWeight.w800,
                        height: 1.0,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
                // Top-right Live FIFO Queued Count Badge (`×N`)
                if (queuedCount > 0)
                  Positioned(
                    top: 1.5,
                    right: 2.0,
                    child: Container(
                      key: Key('producer_queue_count_${unitSpec.id}'),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 3.2,
                        vertical: 0.5,
                      ),
                      decoration: BoxDecoration(
                        color: AppConfig.amberCore,
                        borderRadius: BorderRadius.circular(3.0),
                      ),
                      child: Text(
                        '×$queuedCount',
                        style: AppConfig.monoStyle(
                          fontSize: compact ? 6.6 : 7.6,
                          fontWeight: FontWeight.w900,
                          height: 1.0,
                          color: const Color(0xFF020617),
                        ),
                      ),
                    ),
                  )
                else if (!unlocked)
                  Positioned(
                    top: 1.5,
                    right: 2.0,
                    child: Text(
                      '${unitSpec.requiredCrystals}💎',
                      style: AppConfig.monoStyle(
                        fontSize: compact ? 6.0 : 7.0,
                        fontWeight: FontWeight.w800,
                        color: AppConfig.amberCore,
                      ),
                    ),
                  ),
                // Bottom Mana Cost Label + Active Training Progress Bar
                Positioned(
                  left: 1.5,
                  right: 1.5,
                  bottom: 1.5,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 2.5,
                          vertical: 0.5,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xCC020617),
                          borderRadius: BorderRadius.circular(2.5),
                        ),
                        child: Text(
                          '${unitSpec.manaCost}M',
                          maxLines: 1,
                          style: AppConfig.monoStyle(
                            fontSize: compact ? 6.2 : 7.2,
                            fontWeight: FontWeight.w700,
                            height: 1.0,
                            color: canAfford
                                ? AppConfig.cyanTactical
                                : AppConfig.synapseCrimson,
                          ),
                        ),
                      ),
                      if (isActivelyTraining) ...[
                        const SizedBox(height: 1.0),
                        SizedBox(
                          height: 2.4,
                          child: FractionallySizedBox(
                            alignment: Alignment.centerLeft,
                            widthFactor: trainingProgress.clamp(0.05, 1.0),
                            child: Container(color: AppConfig.amberCore),
                          ),
                        ),
                      ],
                    ],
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

  static ui.Picture _ensureFramePicture(
    Size size,
    FactionId faction,
    double chamfer,
  ) {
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

/// Two-row Tactical Arsenal & Construction Popover opened by `[B]` for ALL 6 Sovereigns:
/// - Row 1: All 7 Faction Structures (`Z, X, C, V, G, N, J` — including the 3 Crystal-Tier Producer Buildings!)
/// - Row 2: Full Sovereign Troop & Weapon Arsenal (`allTrainableArsenalIds`) for 1-click recruitment!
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
    final fSpec = catalog.factionById(hud.localFaction);
    final arsenalIds = fSpec.allTrainableArsenalIds;

    return Container(
      key: const Key('tactical_build_popover'),
      constraints: BoxConstraints(maxWidth: maxWidth),
      margin: const EdgeInsets.only(bottom: 4.0),
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 7.0 : 10.0,
        vertical: compact ? 4.0 : 6.0,
      ),
      decoration: BoxDecoration(
        color: const Color(0xF60A1828),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: AppConfig.emeraldOk.withValues(alpha: 0.65),
          width: 1.2,
        ),
        boxShadow: const [
          BoxShadow(color: Colors.black54, blurRadius: 12),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Row 1: All 7 Buildable Structures (`Z, X, C, V, G, N, J`)
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Padding(
                  padding: const EdgeInsets.only(right: 6.0),
                  child: Text(
                    'CONSTRUIR:',
                    style: AppConfig.displayStyle(
                      fontSize: compact ? 8.2 : 9.2,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.6,
                      color: AppConfig.emeraldOk,
                    ),
                  ),
                ),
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
                      final hotkey =
                          idx < TacticalCommandDeckHud.buildHotkeys.length
                              ? TacticalCommandDeckHud.buildHotkeys[idx]
                              : '';
                      final borderCol = sSpec.isEnergyCrystal
                          ? AppConfig.amberCore
                          : AppConfig.emeraldOk;
                      return Padding(
                        padding: const EdgeInsets.only(right: 5.0),
                        child: Opacity(
                          opacity: enabled ? 1.0 : 0.50,
                          child: InkWell(
                            key: Key('build_menu_struct_$sId'),
                            borderRadius: BorderRadius.circular(7),
                            onTap: enabled ? () => onSelectStructure(sId) : null,
                            child: Container(
                              padding: EdgeInsets.symmetric(
                                horizontal: compact ? 5.5 : 7.5,
                                vertical: compact ? 3.0 : 4.5,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFF102338),
                                borderRadius: BorderRadius.circular(7),
                                border: Border.all(
                                  color: borderCol.withValues(
                                    alpha: enabled ? 0.78 : 0.35,
                                  ),
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  if (hotkey.isNotEmpty) ...[
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 3.5,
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
                                          fontSize: compact ? 8.0 : 9.0,
                                          fontWeight: FontWeight.w700,
                                          color: borderCol,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 4.0),
                                  ],
                                  TerraVeinIcon(
                                    kind: sSpec.isEnergyCrystal
                                        ? TerraVeinIconKind.energyCrystal
                                        : TerraVeinIconKind.citadelReactor,
                                    size: compact ? 11.0 : 12.5,
                                    color: enabled
                                        ? borderCol
                                        : AppConfig.textMuted,
                                  ),
                                  const SizedBox(width: 4.0),
                                  Text(
                                    unlocked
                                        ? '${sSpec.name} (${sSpec.manaCost}M)'
                                        : '🔒 ${sSpec.name}$reqTag',
                                    style: AppConfig.uiStyle(
                                      fontSize: compact ? 9.6 : 10.8,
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
          SizedBox(height: compact ? 3.5 : 5.0),
          // Row 2: Full Sovereign Troop & Weapon Arsenal (`allTrainableArsenalIds`)
          SingleChildScrollView(
            key: const Key('tactical_build_troop_arsenal_row'),
            scrollDirection: Axis.horizontal,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Padding(
                  padding: const EdgeInsets.only(right: 6.0),
                  child: Text(
                    'TROPAS (${fSpec.name.split(' ').first.toUpperCase()}):',
                    style: AppConfig.displayStyle(
                      fontSize: compact ? 8.2 : 9.2,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.6,
                      color: AppConfig.cyanTactical,
                    ),
                  ),
                ),
                for (var tIdx = 0; tIdx < arsenalIds.length; tIdx++) ...[
                  Builder(
                    builder: (_) {
                      final uId = arsenalIds[tIdx];
                      final uSpec = catalog.byId(uId);
                      final unlocked = game.simWorld.isSpecUnlockedForTeam(
                        game.localTeam,
                        uSpec,
                      );
                      final canAfford = hud.mana >= uSpec.manaCost;
                      final hasSup =
                          hud.supplyUsed + uSpec.supplyCost <= hud.supplyCap;
                      final enabled = unlocked && canAfford && hasSup;
                      final borderCol = uSpec.isUltimateWeapon
                          ? const Color(0xFFC084FC)
                          : AppConfig.cyanTactical;
                      final reqTag = uSpec.requiredCrystals > 0
                          ? ' [${uSpec.requiredCrystals}💎]'
                          : '';
                      return Padding(
                        padding: const EdgeInsets.only(right: 5.0),
                        child: Opacity(
                          opacity: enabled ? 1.0 : 0.48,
                          child: InkWell(
                            key: Key('build_menu_troop_$uId'),
                            borderRadius: BorderRadius.circular(7),
                            onTap: enabled
                                ? () => game.queueUnitProduction(uId)
                                : null,
                            child: Container(
                              padding: EdgeInsets.symmetric(
                                horizontal: compact ? 5.5 : 7.5,
                                vertical: compact ? 3.0 : 4.5,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFF0D2036),
                                borderRadius: BorderRadius.circular(7),
                                border: Border.all(
                                  color: borderCol.withValues(
                                    alpha: enabled ? 0.78 : 0.32,
                                  ),
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    unlocked
                                        ? '${uSpec.name} (${uSpec.manaCost}M)'
                                        : '🔒 ${uSpec.name}$reqTag',
                                    style: AppConfig.uiStyle(
                                      fontSize: compact ? 9.5 : 10.6,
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
        ],
      ),
    );
  }
}

/// Central Core of the Compact Deck (`X = 50%` exact bottom-center):
/// Chamfered Sci-Fi Minimap Radar + `G1..G4` Control Group Pills.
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

/// Left Wing of the Compact Deck (`v5.5.0+32` Vertical Ergonomic Order — Top to Bottom):
/// 1. Top Row: `[A] ATACAR` • `[S] PARAR` • `[B] Construir (B)` | `[1] MNT` • `[2] CONSTR` • `[3] MON` • `[4] TANK` • `[5] AIR` • `[6] ULT ❖`
/// 2. 2nd Row: Illuminated Golden `[Q]` Sovereign Active Power Bar + Radiant Faction Medallion + `⚡`
/// 3. 3rd Row: `SOBERANO: <NOME> [H]` + `ESTADO: ...` + Radiant Vector Passive Skill Emblem (right)
/// 4. 4th Row: Live Rectangular Green `VIDA` & Cyan `ESCUDO` Bars
/// 5. Bottom Row: Sculpted Holographic `TacticalCombatStatsBar` (`ATK / DMG` | `ARMOR` | `RANGE`)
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
    final portraitH = compact ? 104.0 : 141.0;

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
              // 1. TOP ROW: Square/Chamfered Command & Forge Keys (`[A][S][B] | [1..6]`)
              SizedBox(
                key: const Key('left_wing_top_command_row'),
                height: compact ? 19.0 : 27.0,
                child: ultraNarrow
                    ? SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: _buildCommandAndForgeRow(useFlex: false),
                      )
                    : _buildCommandAndForgeRow(useFlex: true),
              ),

              // 2. 2ND ROW: Illuminated Golden Active Power Bar (`[Q]`)
              _GoldenSovereignPowerBar(
                key: const Key('sovereign_active_power_button'),
                faction: hud.localFaction,
                abilityName: hud.commanderAbilityName ?? 'Poder Soberano',
                cooldownTicks: hud.commanderCooldownTicks,
                maxCooldownTicks: hud.commanderMaxCooldownTicks,
                heroAlive: hud.commanderEntityId != null,
                compact: compact,
                phaseListenable: game.portraitPhaseNotifier,
                hotkeyFlashListenable: game.activeHotkeyFlashNotifier,
                onTrigger: game.triggerCommanderAbility,
              ),

              // 3. 3RD ROW: Sovereign Header `[H]` + State Subtitle + Radiant Vector Passive Emblem
              SizedBox(
                height: compact ? 21.0 : 27.0,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SizedBox(
                            height: compact ? 11.0 : 14.5,
                            child: Row(
                              children: [
                                Flexible(
                                  child: GestureDetector(
                                    onTap: () => game.selectSovereignHero(
                                      centerCamera: true,
                                    ),
                                    child: Text(
                                      'SOBERANO: $heroName',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: AppConfig.displayStyle(
                                        fontSize: compact ? 8.3 : 10.2,
                                        fontWeight: FontWeight.w900,
                                        letterSpacing: 0.55,
                                        height: 1.05,
                                        color: AppConfig.textPrimary,
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 4.0),
                                ValueListenableBuilder<String?>(
                                  valueListenable:
                                      game.activeHotkeyFlashNotifier,
                                  builder: (_, flashKey, _) {
                                    final flashed = flashKey == 'H';
                                    return GestureDetector(
                                      onTap: () => game.selectSovereignHero(
                                        centerCamera: true,
                                      ),
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 3.8,
                                          vertical: 1.0,
                                        ),
                                        decoration: BoxDecoration(
                                          color: AppConfig.cyanTactical
                                              .withValues(
                                            alpha: flashed ? 0.36 : 0.16,
                                          ),
                                          borderRadius:
                                              BorderRadius.circular(3.5),
                                          border: Border.all(
                                            color: flashed
                                                ? Colors.white
                                                : AppConfig.cyanTactical
                                                    .withValues(alpha: 0.65),
                                            width: flashed ? 1.1 : 0.8,
                                          ),
                                        ),
                                        child: Text(
                                          '[H]',
                                          style: AppConfig.monoStyle(
                                            fontSize: compact ? 7.4 : 8.5,
                                            fontWeight: FontWeight.w700,
                                            height: 1.0,
                                            color: flashed
                                                ? Colors.white
                                                : AppConfig.cyanTactical,
                                          ),
                                        ),
                                      ),
                                    );
                                  },
                                ),
                              ],
                            ),
                          ),
                          SizedBox(
                            height: compact ? 9.5 : 12.0,
                            child: Align(
                              alignment: Alignment.centerLeft,
                              child: Text(
                                _morphStateLabel(),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppConfig.uiStyle(
                                  fontSize: compact ? 7.8 : 9.4,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 0.35,
                                  height: 1.0,
                                  color: hud.heroHasUltimateWeapon
                                      ? AppConfig.amberCore
                                      : const Color(0xFF94A3B8),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (hud.commanderPassiveName.isNotEmpty && !ultraNarrow) ...[
                      const SizedBox(width: 4.0),
                      Tooltip(
                        message:
                            'Passiva — ${hud.commanderPassiveName}: ${hud.commanderPassiveSummary}',
                        child: RepaintBoundary(
                          child: CustomPaint(
                            key: const Key('sovereign_passive_insignia'),
                            size: Size.square(compact ? 18.0 : 25.0),
                            painter: _SovereignPassiveEmblemPainter(
                              faction: hud.localFaction,
                              phaseListenable: game.portraitPhaseNotifier,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),

              // 4. 4TH ROW: Live Rectangular Green HP & Cyan Shield Bars
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _TacticalVitalBar(
                    height: compact ? 10.5 : 13.5,
                    ratio: hpRatio,
                    fillStart: const Color(0xFF10B981),
                    fillEnd: const Color(0xFF34D399),
                    trackColor: const Color(0xFF071E1A),
                    borderColor: const Color(0xFF10B981),
                    label:
                        'VIDA: ${hud.commanderHp} / ${hud.commanderMaxHp} (+${hud.commanderHpRegenPerSec}/s)',
                    fontSize: compact ? 7.4 : 8.7,
                  ),
                  SizedBox(height: compact ? 1.5 : 2.0),
                  _TacticalVitalBar(
                    height: compact ? 10.5 : 13.5,
                    ratio: shieldRatio,
                    fillStart: const Color(0xFF0284C7),
                    fillEnd: const Color(0xFF38BDF8),
                    trackColor: const Color(0xFF061929),
                    borderColor: const Color(0xFF00E5FF),
                    label:
                        'ESCUDO: ${hud.commanderShield} / ${hud.commanderMaxShield} (+${hud.commanderShieldRegenPerSec}/s)',
                    fontSize: compact ? 7.4 : 8.7,
                  ),
                ],
              ),

              // 5. BOTTOM ROW: AAA Sculpted Combat Stats Bar (`ATK` | `ARMOR` | `RANGE`)
              TacticalCombatStatsBar.combat(
                key: const Key('left_wing_combat_stats_bar'),
                attackDamage: hud.commanderAttackDamage,
                dps: hud.commanderDps,
                splashCells: 0.0,
                armor: hud.commanderArmor,
                rangeCells: hud.commanderRangeCells,
                compact: compact,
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
          key: const Key('deck_cmd_attack_a'),
          keyBadge: 'A',
          subLabel: 'ATACAR',
          compact: compact,
          active: touchMode == TacticalTouchMode.attackMove,
          accentColor: AppConfig.synapseCrimson,
          hotkeyFlashListenable: game.activeHotkeyFlashNotifier,
          onTap: onToggleAttackMove,
        ),
        SizedBox(width: compact ? 2.0 : 2.5),
        _DeckSquareCommandKey(
          key: const Key('deck_cmd_stop_s'),
          keyBadge: 'S',
          subLabel: 'PARAR',
          compact: compact,
          active: false,
          accentColor: AppConfig.cyanTactical,
          hotkeyFlashListenable: game.activeHotkeyFlashNotifier,
          onTap: game.issueStopSelected,
        ),
        SizedBox(width: compact ? 2.0 : 2.5),
        _DeckBuildMenuKey(
          key: const Key('deck_cmd_build_b'),
          compact: compact,
          active: showBuildMenu,
          hotkeyFlashListenable: game.activeHotkeyFlashNotifier,
          onTap: onToggleBuildMenu,
        ),
        Container(
          width: 1.0,
          height: compact ? 13.5 : 19.0,
          margin: EdgeInsets.symmetric(horizontal: compact ? 2.2 : 3.2),
          color: Colors.white24,
        ),
        for (var sIdx = 0; sIdx < craftAndTrainIds.length; sIdx++) ...[
          if (sIdx > 0) SizedBox(width: compact ? 1.6 : 2.0),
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

/// Radiant Zero-GC Vector Passive Emblem matching the golden/faction insignia in the reference HUD.
class _SovereignPassiveEmblemPainter extends CustomPainter {
  static final Paint _stroke = Paint()..style = PaintingStyle.stroke;
  static final Paint _fill = Paint();

  final FactionId faction;
  final ValueListenable<double> phaseListenable;

  _SovereignPassiveEmblemPainter({
    required this.faction,
    required this.phaseListenable,
  }) : super(repaint: phaseListenable);

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width * 0.5;
    final cy = size.height * 0.5;
    final r = size.shortestSide * 0.46;
    final t = phaseListenable.value;
    final primary = AppConfig.factionPrimaryColor(faction);
    final accent = AppConfig.factionAccentColor(faction);
    final starCol = Color.lerp(AppConfig.amberCore, accent, 0.38)!;

    // Subtle outer aura ring
    _fill.color = starCol.withValues(alpha: 0.14);
    canvas.drawCircle(Offset(cx, cy), r, _fill);
    _stroke
      ..color = starCol.withValues(alpha: 0.62)
      ..strokeWidth = 0.9;
    canvas.drawCircle(Offset(cx, cy), r * 0.68, _stroke);

    // Rotating 8-point radiant star rays (matches reference golden sun crest!)
    Iso3D.scratchPath.reset();
    const points = 8;
    final rot = t * 0.45;
    for (var i = 0; i < points * 2; i++) {
      final a = rot + i * (math.pi / points);
      final rad = i.isEven ? r : r * 0.42;
      final px = cx + math.cos(a) * rad;
      final py = cy + math.sin(a) * rad;
      if (i == 0) {
        Iso3D.scratchPath.moveTo(px, py);
      } else {
        Iso3D.scratchPath.lineTo(px, py);
      }
    }
    Iso3D.scratchPath.close();
    _fill.color = starCol.withValues(alpha: 0.88);
    canvas.drawPath(Iso3D.scratchPath, _fill);

    // Luminous inner core jewel
    _fill.color = Color.lerp(Colors.white, primary, 0.25)!;
    canvas.drawCircle(Offset(cx, cy), r * 0.26, _fill);
  }

  @override
  bool shouldRepaint(covariant _SovereignPassiveEmblemPainter oldDelegate) {
    return oldDelegate.faction != faction;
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
          color: borderColor.withValues(alpha: 0.58),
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
  final FactionId faction;
  final String abilityName;
  final int cooldownTicks;
  final int maxCooldownTicks;
  final bool heroAlive;
  final bool compact;
  final ValueListenable<double> phaseListenable;
  final ValueListenable<String?> hotkeyFlashListenable;
  final VoidCallback onTrigger;

  const _GoldenSovereignPowerBar({
    super.key,
    required this.faction,
    required this.abilityName,
    required this.cooldownTicks,
    required this.maxCooldownTicks,
    required this.heroAlive,
    required this.compact,
    required this.phaseListenable,
    required this.hotkeyFlashListenable,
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

    return ValueListenableBuilder<String?>(
      valueListenable: hotkeyFlashListenable,
      builder: (_, flashKey, _) {
        final flashed = flashKey == 'Q';
        return SizedBox(
          height: compact ? 18.0 : 25.0,
          child: Opacity(
            opacity: heroAlive ? 1.0 : 0.45,
            child: InkWell(
              borderRadius: BorderRadius.circular(5.0),
              onTap: ready ? onTrigger : null,
              child: Container(
                padding: EdgeInsets.only(
                  left: compact ? 5.0 : 7.0,
                  right: compact ? 3.5 : 5.0,
                ),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: ready
                        ? const <Color>[
                            Color(0x4CFACC15),
                            Color(0x2CCA8A04),
                            Color(0x54FACC15),
                          ]
                        : const <Color>[
                            Color(0xFF0E1B2B),
                            Color(0xFF132438),
                          ],
                  ),
                  borderRadius: BorderRadius.circular(5.0),
                  border: Border.all(
                    color: flashed
                        ? Colors.white
                        : (ready
                            ? AppConfig.amberCore
                            : AppConfig.amberCore.withValues(alpha: 0.42)),
                    width: flashed ? 1.6 : (ready ? 1.25 : 0.9),
                  ),
                  boxShadow: (ready || flashed)
                      ? <BoxShadow>[
                          BoxShadow(
                            color: AppConfig.amberCore.withValues(
                              alpha: flashed ? 0.50 : 0.25,
                            ),
                            blurRadius: flashed ? 10.0 : 7.0,
                          ),
                        ]
                      : null,
                ),
                child: Row(
                  children: [
                    Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: compact ? 2.5 : 3.5,
                        vertical: 1.0,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0x44000000),
                        borderRadius: BorderRadius.circular(3.0),
                        border: Border.all(
                          color: AppConfig.amberCore.withValues(alpha: 0.70),
                          width: 0.75,
                        ),
                      ),
                      child: Text(
                        '[Q]',
                        style: AppConfig.monoStyle(
                          fontSize: compact ? 7.2 : 8.5,
                          fontWeight: FontWeight.w700,
                          height: 1.0,
                          color: const Color(0xFFFEF08A),
                        ),
                      ),
                    ),
                    SizedBox(width: compact ? 4.0 : 5.5),
                    Expanded(
                      child: Text(
                        displayLabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppConfig.uiStyle(
                          fontSize: compact ? 8.6 : 10.6,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.35,
                          height: 1.05,
                          color: ready
                              ? const Color(0xFFFEF08A)
                              : const Color(0xFFE2E8F0),
                        ),
                      ),
                    ),
                    const SizedBox(width: 4.0),
                    RepaintBoundary(
                      child: CustomPaint(
                        size: Size.square(compact ? 14.0 : 19.5),
                        painter: _GoldenPowerMedallionPainter(
                          faction: faction,
                          phaseListenable: phaseListenable,
                          progress: progress,
                          ready: ready,
                        ),
                      ),
                    ),
                    if (!compact) ...[
                      const SizedBox(width: 3.5),
                      CustomPaint(
                        size: const Size(12.0, 15.0),
                        painter: _GoldenPowerBoltBadgePainter(ready: ready),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _GoldenPowerMedallionPainter extends CustomPainter {
  final FactionId faction;
  final ValueListenable<double> phaseListenable;
  final double progress;
  final bool ready;

  _GoldenPowerMedallionPainter({
    required this.faction,
    required this.phaseListenable,
    required this.progress,
    required this.ready,
  }) : super(repaint: phaseListenable);

  static final Paint _trackPaint = Paint()
    ..color = const Color(0x38FACC15)
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1.5;
  static final Paint _arcPaint = Paint()
    ..color = const Color(0xFFFACC15)
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round
    ..strokeWidth = 2.0;
  static final Paint _fillPaint = Paint();

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width * 0.5, size.height * 0.5);
    final r = size.shortestSide * 0.45;
    _fillPaint.color = const Color(0x440A1420);
    canvas.drawCircle(center, r, _fillPaint);
    canvas.drawCircle(center, r, _trackPaint);

    final t = phaseListenable.value;
    final startAngle = ready ? (t * 2.0) : (-math.pi * 0.5);
    final sweepAngle =
        ready ? (math.pi * 1.50) : (2.0 * math.pi * progress.clamp(0.0, 1.0));
    _arcPaint.color =
        ready ? const Color(0xFFFACC15) : const Color(0xFF38BDF8);
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: r),
      startAngle,
      sweepAngle,
      false,
      _arcPaint,
    );

    // Radiant inner sun/crest medallion matching reference image
    final rayCol = ready
        ? const Color(0xFFFEF08A)
        : AppConfig.factionAccentColor(faction).withValues(alpha: 0.55);
    _fillPaint.color = rayCol;
    Iso3D.scratchPath.reset();
    for (var i = 0; i < 16; i++) {
      final a = -t * 1.1 + i * (math.pi / 8.0);
      final rad = i.isEven ? r * 0.66 : r * 0.30;
      final px = center.dx + math.cos(a) * rad;
      final py = center.dy + math.sin(a) * rad;
      if (i == 0) {
        Iso3D.scratchPath.moveTo(px, py);
      } else {
        Iso3D.scratchPath.lineTo(px, py);
      }
    }
    Iso3D.scratchPath.close();
    canvas.drawPath(Iso3D.scratchPath, _fillPaint);
  }

  @override
  bool shouldRepaint(covariant _GoldenPowerMedallionPainter oldDelegate) {
    return oldDelegate.ready != ready ||
        oldDelegate.faction != faction ||
        (oldDelegate.progress - progress).abs() > 0.01;
  }
}

class _GoldenPowerBoltBadgePainter extends CustomPainter {
  static final Paint _boltPaint = Paint();

  final bool ready;
  const _GoldenPowerBoltBadgePainter({required this.ready});

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width * 0.5;
    final cy = size.height * 0.5;
    final s = size.shortestSide * 0.44;
    Iso3D.scratchPath
      ..reset()
      ..moveTo(cx + s * 0.26, cy - s * 1.08)
      ..lineTo(cx - s * 0.74, cy + s * 0.12)
      ..lineTo(cx - s * 0.06, cy + s * 0.12)
      ..lineTo(cx - s * 0.30, cy + s * 1.08)
      ..lineTo(cx + s * 0.74, cy - s * 0.12)
      ..lineTo(cx + s * 0.06, cy - s * 0.12)
      ..close();
    _boltPaint.color =
        ready ? const Color(0xFFFEF08A) : const Color(0x8894A3B8);
    canvas.drawPath(Iso3D.scratchPath, _boltPaint);
  }

  @override
  bool shouldRepaint(covariant _GoldenPowerBoltBadgePainter oldDelegate) {
    return oldDelegate.ready != ready;
  }
}

class _DeckSquareCommandKey extends StatelessWidget {
  final String keyBadge;
  final String subLabel;
  final bool compact;
  final bool active;
  final Color accentColor;
  final ValueListenable<String?> hotkeyFlashListenable;
  final VoidCallback onTap;

  const _DeckSquareCommandKey({
    super.key,
    required this.keyBadge,
    required this.subLabel,
    required this.compact,
    required this.active,
    required this.accentColor,
    required this.hotkeyFlashListenable,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<String?>(
      valueListenable: hotkeyFlashListenable,
      builder: (_, flashKey, _) {
        final flashed = flashKey == keyBadge;
        final lit = active || flashed;
        return InkWell(
          borderRadius: BorderRadius.circular(4.5),
          onTap: onTap,
          child: Container(
            padding: EdgeInsets.symmetric(
              horizontal: compact ? 3.2 : 4.2,
              vertical: compact ? 1.5 : 2.0,
            ),
            decoration: BoxDecoration(
              color: lit
                  ? accentColor.withValues(alpha: flashed ? 0.36 : 0.24)
                  : const Color(0xFF0D1C2E),
              borderRadius: BorderRadius.circular(4.5),
              border: Border.all(
                color: flashed
                    ? Colors.white
                    : (active
                        ? accentColor
                        : const Color(0xFF475569).withValues(alpha: 0.70)),
                width: lit ? 1.25 : 0.85,
              ),
              boxShadow: flashed
                  ? <BoxShadow>[
                      BoxShadow(
                        color: accentColor.withValues(alpha: 0.45),
                        blurRadius: 6.0,
                      ),
                    ]
                  : null,
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  '[$keyBadge]',
                  style: AppConfig.monoStyle(
                    fontSize: compact ? 7.2 : 8.2,
                    fontWeight: FontWeight.w700,
                    height: 1.0,
                    color: lit ? accentColor : AppConfig.textPrimary,
                  ),
                ),
                if (!compact) ...[
                  const SizedBox(height: 1.5),
                  Text(
                    subLabel,
                    style: AppConfig.uiStyle(
                      fontSize: 6.5,
                      fontWeight: FontWeight.w700,
                      height: 1.0,
                      color: lit ? accentColor : AppConfig.textMuted,
                    ),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}

class _DeckBuildMenuKey extends StatelessWidget {
  final bool compact;
  final bool active;
  final ValueListenable<String?> hotkeyFlashListenable;
  final VoidCallback onTap;

  const _DeckBuildMenuKey({
    super.key,
    required this.compact,
    required this.active,
    required this.hotkeyFlashListenable,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<String?>(
      valueListenable: hotkeyFlashListenable,
      builder: (_, flashKey, _) {
        final flashed = flashKey == 'B';
        final lit = active || flashed;
        return InkWell(
          borderRadius: BorderRadius.circular(4.5),
          onTap: onTap,
          child: Container(
            padding: EdgeInsets.symmetric(
              horizontal: compact ? 3.6 : 4.6,
              vertical: compact ? 1.5 : 2.0,
            ),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: lit
                  ? AppConfig.emeraldOk.withValues(alpha: flashed ? 0.36 : 0.24)
                  : const Color(0xFF0E2233),
              borderRadius: BorderRadius.circular(4.5),
              border: Border.all(
                color: flashed
                    ? Colors.white
                    : (active
                        ? AppConfig.emeraldOk
                        : AppConfig.cyanTactical.withValues(alpha: 0.72)),
                width: lit ? 1.25 : 0.95,
              ),
              boxShadow: lit
                  ? <BoxShadow>[
                      BoxShadow(
                        color: AppConfig.emeraldOk.withValues(alpha: 0.35),
                        blurRadius: 5.5,
                      ),
                    ]
                  : null,
            ),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (!compact) ...[
                    Text(
                      '[B]',
                      style: AppConfig.monoStyle(
                        fontSize: 8.0,
                        fontWeight: FontWeight.w700,
                        height: 1.0,
                        color: lit
                            ? AppConfig.emeraldOk
                            : AppConfig.cyanTactical,
                      ),
                    ),
                    const SizedBox(height: 1.2),
                  ],
                  Text(
                    'Construir (B)',
                    maxLines: 1,
                    style: AppConfig.uiStyle(
                      fontSize: compact ? 7.0 : 6.7,
                      fontWeight: FontWeight.w700,
                      height: 1.0,
                      color: lit ? AppConfig.emeraldOk : AppConfig.textPrimary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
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
    if (spec.isUltimateWeapon) return 'ULT';
    if (spec.isMount) return 'MNT';
    if (spec.isHarvester) return 'CONSTR';
    if (spec.isMonster) return 'MON';
    if (spec.isMachine) return 'TANK';
    if (spec.isAircraft) return 'AIR';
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
          : (unlocked ? const Color(0xFFC084FC) : const Color(0xFF9333EA));
      bgCol = const Color(0xFF23113D);
    } else {
      borderCol = unlocked
          ? (canAfford
              ? AppConfig.cyanTactical.withValues(alpha: 0.58)
              : Colors.white24)
          : Colors.white12;
      bgCol = const Color(0xFF0D1C2E);
    }

    final tooltipMsg = alreadyHasUlt
        ? '${spec.name} (Equipada Ω)'
        : (unlocked
            ? '[$slotNumber] ${spec.name} (${spec.manaCost} Mana)'
            : '[$slotNumber] ${spec.name} — Requer ${spec.requiredCrystals}💎 (${spec.manaCost} Mana)');

    return ValueListenableBuilder<String?>(
      valueListenable: game.activeHotkeyFlashNotifier,
      builder: (_, flashKey, _) {
        final flashed = flashKey == '$slotNumber';
        return Tooltip(
          message: tooltipMsg,
          child: Opacity(
            opacity: (enabled || alreadyHasUlt || flashed) ? 1.0 : 0.52,
            child: InkWell(
              borderRadius: BorderRadius.circular(4.5),
              onTap: enabled ? () => game.queueUnitProduction(spec.id) : null,
              child: Container(
                padding: EdgeInsets.symmetric(
                  horizontal: compact ? 1.5 : 2.0,
                  vertical: compact ? 1.5 : 2.0,
                ),
                decoration: BoxDecoration(
                  color: flashed
                      ? (isUlt
                          ? const Color(0xFF3B1A6B)
                          : AppConfig.cyanTactical.withValues(alpha: 0.28))
                      : bgCol,
                  borderRadius: BorderRadius.circular(4.5),
                  border: Border.all(
                    color: flashed ? Colors.white : borderCol,
                    width: (isUlt || flashed) ? 1.25 : 0.85,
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
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              alreadyHasUlt ? 'ATIVO' : _shortRoleCode(),
                              maxLines: 1,
                              overflow: TextOverflow.clip,
                              style: AppConfig.uiStyle(
                                fontSize: 6.4,
                                fontWeight: FontWeight.w700,
                                height: 1.0,
                                color: isUlt
                                    ? const Color(0xFFD8B4FE)
                                    : AppConfig.textMuted,
                              ),
                            ),
                            if (isUlt && !alreadyHasUlt) ...[
                              const SizedBox(width: 1.8),
                              const CustomPaint(
                                size: Size.square(6.2),
                                painter: _AmethystDiamondPainter(),
                              ),
                            ],
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _AmethystDiamondPainter extends CustomPainter {
  static final Paint _fill = Paint()..color = const Color(0xFFD8B4FE);
  static final Paint _core = Paint()..color = const Color(0xFFF5D0FE);

  const _AmethystDiamondPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width * 0.5;
    final cy = size.height * 0.5;
    final r = size.shortestSide * 0.48;
    Iso3D.scratchPath
      ..reset()
      ..moveTo(cx, cy - r)
      ..lineTo(cx + r, cy)
      ..lineTo(cx, cy + r)
      ..lineTo(cx - r, cy)
      ..close();
    canvas.drawPath(Iso3D.scratchPath, _fill);
    canvas.drawCircle(Offset(cx, cy), r * 0.34, _core);
  }

  @override
  bool shouldRepaint(covariant _AmethystDiamondPainter oldDelegate) => false;
}

/// Right Wing of the Compact Deck (`v5.5.0+32` Mirrored Vertical Order — Top to Bottom):
/// 1. Top Row: Grid of 6 Live Animated HD Troop Squares (`_SquadMiniPortraitCard` + `+N` pagination)
/// 2. 2nd Row: Keyboard-Triggered Troop Abilities (`[W]`, `[E]`, `[R]`) + Group Chips `1 2 3 4`
/// 3. 3rd Row: Troop/Structure Header + `[TAB]`
/// 4. 4th Row: Live Rectangular Green `VIDA` & Cyan `ESCUDO` Bars
/// 5. Bottom Row: Sculpted Holographic `TacticalCombatStatsBar` (`ATK` | `ARMOR` | `RANGE` or Structure Stats)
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

    final countSuffix =
        hud.rightPanelCount > 1 ? ' ×${hud.rightPanelCount}' : '';
    final headerTitle =
        '${(hud.rightPanelName ?? spec.name).toUpperCase()}$countSuffix';

    final ab0 = TroopTacticalAbilitySpec.resolveForSpec(spec, 0);
    final ab1 = TroopTacticalAbilitySpec.resolveForSpec(spec, 1);
    final ab2 = TroopTacticalAbilitySpec.resolveForSpec(spec, 2);

    final portraitW = ultraNarrow ? 38.0 : (compact ? 64.0 : 94.0);
    final portraitH = compact ? 104.0 : 141.0;

    final isNonCombatStructure =
        spec.isStructure && (!spec.canAttack || hud.rightPanelUnderConstruction);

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
              // 1. TOP ROW:
              // - When a Producer Structure (`Cidadela Noosférica Lumina`, `bas_*`, `rea_*`, `bar_*`,
              //   `fac_*`, `hng_*`) is selected, render interactive trainable troop cards with HD art,
              //   keyboard hotkey `[1..6]`, Mana cost, and live FIFO queue count badge (`×N`)!
              // - Otherwise, render the 6 Live Animated HD Troop Squad Squares (`_SquadMiniPortraitCard`).
              SizedBox(
                key: const Key('right_wing_top_squad_grid'),
                height: compact ? 30.0 : 43.0,
                child: Builder(
                  builder: (_) {
                    final showProducerDeck = spec.isStructure &&
                        spec.producesIds.isNotEmpty &&
                        !hud.rightPanelUnderConstruction &&
                        hud.rightPanelEntityId != null;
                    if (showProducerDeck) {
                      final prodIds = spec.producesIds;
                      final structEid = hud.rightPanelEntityId!;
                      return Row(
                        key: const Key('producer_troop_queue_deck'),
                        children: [
                          for (var slot = 0; slot < 6; slot++) ...[
                            if (slot > 0) SizedBox(width: compact ? 2.5 : 4.0),
                            Expanded(
                              child: slot < prodIds.length
                                  ? _ProducerTroopQueueCard(
                                      key: Key('producer_troop_card_$slot'),
                                      hotkeyNumber: slot + 1,
                                      unitSpec: catalog.byId(prodIds[slot]),
                                      game: game,
                                      hud: hud,
                                      structureEntityId: structEid,
                                      queuedCount: hud.rightPanelProdQueueBySpecId[
                                              prodIds[slot]] ??
                                          0,
                                      isActivelyTraining:
                                          hud.rightPanelProducingSpecId ==
                                              prodIds[slot],
                                      trainingProgress: hud.rightPanelProdProgress,
                                      compact: compact,
                                    )
                                  : Container(
                                      decoration: BoxDecoration(
                                        color: const Color(0x6606101B),
                                        borderRadius: BorderRadius.circular(4.5),
                                        border: Border.all(
                                          color: Colors.white
                                              .withValues(alpha: 0.10),
                                          width: 0.75,
                                        ),
                                      ),
                                    ),
                            ),
                          ],
                        ],
                      );
                    }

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
                                    slotIndex: slot,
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
                                            Colors.white.withValues(alpha: 0.10),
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

              // 2. 2ND ROW: Keyboard-Triggered Tactical Abilities (`[W]`, `[E]`, `[R]`) + Group Chips `1..4`
              SizedBox(
                height: compact ? 16.0 : 21.0,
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
                          hotkeyFlashListenable: game.activeHotkeyFlashNotifier,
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
                          hotkeyFlashListenable: game.activeHotkeyFlashNotifier,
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
                          hotkeyFlashListenable: game.activeHotkeyFlashNotifier,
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

              // 3. 3RD ROW: Troop/Structure Header + [TAB] Subgroup/Sovereign Switcher
              SizedBox(
                height: compact ? 12.5 : 16.0,
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        headerTitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppConfig.displayStyle(
                          fontSize: compact ? 8.2 : 10.2,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 0.55,
                          height: 1.05,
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
                              fontSize: compact ? 7.0 : 8.2,
                              fontWeight: FontWeight.w700,
                              height: 1.0,
                              color: AppConfig.synapseCrimson,
                            ),
                          ),
                        ),
                      ),
                    ] else if (hud.rightPanelIsEscortPreview &&
                        !ultraNarrow) ...[
                      const SizedBox(width: 3.0),
                      GestureDetector(
                        onTap: game.selectAllCombatUnits,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 4.5,
                            vertical: 1.0,
                          ),
                          decoration: BoxDecoration(
                            color: AppConfig.emeraldOk.withValues(alpha: 0.16),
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
                              fontSize: compact ? 7.0 : 8.4,
                              fontWeight: FontWeight.w700,
                              height: 1.0,
                              color: AppConfig.emeraldOk,
                            ),
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(width: 3.5),
                    ValueListenableBuilder<String?>(
                      valueListenable: game.activeHotkeyFlashNotifier,
                      builder: (_, flashKey, _) {
                        final flashed = flashKey == 'TAB';
                        return GestureDetector(
                          key: const Key('troop_subgroup_tab_button'),
                          onTap: game.cycleSelectedSubgroup,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 4.0,
                              vertical: 1.0,
                            ),
                            decoration: BoxDecoration(
                              color: AppConfig.cyanTactical.withValues(
                                alpha: flashed ? 0.36 : 0.16,
                              ),
                              borderRadius: BorderRadius.circular(3.5),
                              border: Border.all(
                                color: flashed
                                    ? Colors.white
                                    : AppConfig.cyanTactical
                                        .withValues(alpha: 0.60),
                                width: flashed ? 1.1 : 0.8,
                              ),
                            ),
                            child: Text(
                              '[TAB]',
                              style: AppConfig.monoStyle(
                                fontSize: compact ? 7.2 : 8.5,
                                fontWeight: FontWeight.w700,
                                height: 1.0,
                                color: flashed
                                    ? Colors.white
                                    : AppConfig.cyanTactical,
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),

              // 4. 4TH ROW: Live Rectangular Green HP & Cyan Shield Bars
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _TacticalVitalBar(
                    height: compact ? 10.5 : 13.5,
                    ratio: hpRatio,
                    fillStart: const Color(0xFF10B981),
                    fillEnd: const Color(0xFF34D399),
                    trackColor: const Color(0xFF071E1A),
                    borderColor: const Color(0xFF10B981),
                    label:
                        'VIDA: ${hud.rightPanelHp} / ${hud.rightPanelMaxHp}',
                    fontSize: compact ? 7.4 : 8.7,
                  ),
                  SizedBox(height: compact ? 1.5 : 2.0),
                  _TacticalVitalBar(
                    height: compact ? 10.5 : 13.5,
                    ratio: shieldRatio,
                    fillStart: const Color(0xFF0284C7),
                    fillEnd: const Color(0xFF38BDF8),
                    trackColor: const Color(0xFF061929),
                    borderColor: const Color(0xFF00E5FF),
                    label:
                        'ESCUDO: ${hud.rightPanelShield} / ${hud.rightPanelMaxShield}',
                    fontSize: compact ? 7.4 : 8.7,
                  ),
                ],
              ),

              // 5. BOTTOM ROW: AAA Sculpted Combat or Structure Stats Bar
              isNonCombatStructure
                  ? TacticalCombatStatsBar.structure(
                      key: const Key('right_wing_combat_stats_bar'),
                      manaPerSec: hud.rightPanelManaPerSec,
                      supplyProvided: hud.rightPanelSupplyProvided,
                      underConstruction: hud.rightPanelUnderConstruction,
                      constructionPct: hud.rightPanelConstructionPct,
                      prodQueueCount: hud.rightPanelProdQueueCount,
                      compact: compact,
                    )
                  : TacticalCombatStatsBar.combat(
                      key: const Key('right_wing_combat_stats_bar'),
                      attackDamage: hud.rightPanelAttackDamage,
                      dps: hud.rightPanelDps,
                      splashCells: hud.rightPanelSplashCells,
                      armor: hud.rightPanelArmor,
                      rangeCells: hud.rightPanelRangeCells,
                      compact: compact,
                    ),
            ],
          ),
        ),
      ],
    );
  }
}

enum _StatIconKind {
  atk,
  armor,
  range,
  mana,
  supply,
  queue,
}

/// Module 4: AAA Sculpted Holographic Combat & Structure Telemetry Capsules (`ATK / DMG / DPS / SPLASH`, `ARMOR`, `RANGE`).
/// Zero-GC vector micro-icons + high-contrast chamfered metallic pills with zero overflow down to `800×360`.
class TacticalCombatStatsBar extends StatelessWidget {
  final bool isStructureMode;
  final int attackDamage;
  final int dps;
  final double splashCells;
  final int armor;
  final double rangeCells;
  final int manaPerSec;
  final int supplyProvided;
  final bool underConstruction;
  final int constructionPct;
  final int prodQueueCount;
  final bool compact;

  const TacticalCombatStatsBar.combat({
    super.key,
    required this.attackDamage,
    required this.dps,
    required this.splashCells,
    required this.armor,
    required this.rangeCells,
    required this.compact,
  })  : isStructureMode = false,
        manaPerSec = 0,
        supplyProvided = 0,
        underConstruction = false,
        constructionPct = 100,
        prodQueueCount = 0;

  const TacticalCombatStatsBar.structure({
    super.key,
    required this.manaPerSec,
    required this.supplyProvided,
    required this.underConstruction,
    required this.constructionPct,
    required this.prodQueueCount,
    required this.compact,
  })  : isStructureMode = true,
        attackDamage = 0,
        dps = 0,
        splashCells = 0.0,
        armor = 0,
        rangeCells = 0.0;

  @override
  Widget build(BuildContext context) {
    final h = compact ? 15.5 : 21.0;

    if (isStructureMode) {
      final stateValue = underConstruction
          ? '$constructionPct%'
          : '$prodQueueCount';
      final stateLabel = underConstruction ? 'OBRA' : 'FILA';
      return SizedBox(
        height: h,
        child: Row(
          children: [
            Expanded(
              flex: 4,
              child: _StatHoloCapsule(
                iconKind: _StatIconKind.mana,
                accentColor: AppConfig.amberCore,
                label: 'MANA',
                primaryValue: '+$manaPerSec/s',
                compact: compact,
              ),
            ),
            SizedBox(width: compact ? 2.5 : 3.5),
            Expanded(
              flex: 3,
              child: _StatHoloCapsule(
                iconKind: _StatIconKind.supply,
                accentColor: AppConfig.emeraldOk,
                label: 'SUP',
                primaryValue: '+$supplyProvided',
                compact: compact,
              ),
            ),
            SizedBox(width: compact ? 2.5 : 3.5),
            Expanded(
              flex: 3,
              child: _StatHoloCapsule(
                iconKind: _StatIconKind.queue,
                accentColor: const Color(0xFF38BDF8),
                label: stateLabel,
                primaryValue: stateValue,
                compact: compact,
              ),
            ),
          ],
        ),
      );
    }

    final hasSplash = splashCells > 0.05;
    final subBadgeText = hasSplash
        ? 'SPLASH ${splashCells.toStringAsFixed(1)}'
        : '$dps DPS';
    final subBadgeColor =
        hasSplash ? const Color(0xFFFB923C) : const Color(0xFFFDE047);

    return SizedBox(
      height: h,
      child: Row(
        children: [
          Expanded(
            flex: 6,
            child: _StatHoloCapsule(
              iconKind: _StatIconKind.atk,
              accentColor: const Color(0xFFFACC15),
              label: 'ATK',
              primaryValue: '$attackDamage DMG',
              subPillText: subBadgeText,
              subPillColor: subBadgeColor,
              compact: compact,
            ),
          ),
          SizedBox(width: compact ? 2.5 : 3.5),
          Expanded(
            flex: 3,
            child: _StatHoloCapsule(
              iconKind: _StatIconKind.armor,
              accentColor: const Color(0xFF38BDF8),
              label: 'ARMOR',
              primaryValue: '$armor',
              compact: compact,
            ),
          ),
          SizedBox(width: compact ? 2.5 : 3.5),
          Expanded(
            flex: 3,
            child: _StatHoloCapsule(
              iconKind: _StatIconKind.range,
              accentColor: const Color(0xFF2DD4BF),
              label: 'RANGE',
              primaryValue: rangeCells.toStringAsFixed(1),
              compact: compact,
            ),
          ),
        ],
      ),
    );
  }
}

class _StatHoloCapsule extends StatelessWidget {
  final _StatIconKind iconKind;
  final Color accentColor;
  final String label;
  final String primaryValue;
  final String? subPillText;
  final Color? subPillColor;
  final bool compact;

  const _StatHoloCapsule({
    required this.iconKind,
    required this.accentColor,
    required this.label,
    required this.primaryValue,
    this.subPillText,
    this.subPillColor,
    required this.compact,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 3.5 : 5.0,
        vertical: compact ? 1.0 : 1.8,
      ),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[
            accentColor.withValues(alpha: 0.16),
            const Color(0xFF091625),
          ],
        ),
        borderRadius: BorderRadius.circular(4.0),
        border: Border.all(
          color: accentColor.withValues(alpha: 0.55),
          width: 0.85,
        ),
      ),
      alignment: Alignment.centerLeft,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerLeft,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            CustomPaint(
              size: Size.square(compact ? 8.0 : 10.0),
              painter: _StatMicroIconPainter(
                kind: iconKind,
                color: accentColor,
              ),
            ),
            SizedBox(width: compact ? 2.5 : 3.5),
            Text(
              '$label:',
              style: AppConfig.uiStyle(
                fontSize: compact ? 7.2 : 8.5,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.3,
                height: 1.0,
                color: accentColor,
              ),
            ),
            SizedBox(width: compact ? 2.0 : 3.0),
            Text(
              primaryValue,
              style: AppConfig.monoStyle(
                fontSize: compact ? 7.6 : 9.2,
                fontWeight: FontWeight.w700,
                height: 1.0,
                color: Colors.white,
              ),
            ),
            if (subPillText != null && subPillColor != null) ...[
              SizedBox(width: compact ? 2.5 : 3.5),
              Container(
                padding: EdgeInsets.symmetric(
                  horizontal: compact ? 2.5 : 3.5,
                  vertical: 1.0,
                ),
                decoration: BoxDecoration(
                  color: subPillColor!.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(3.0),
                  border: Border.all(
                    color: subPillColor!.withValues(alpha: 0.55),
                    width: 0.7,
                  ),
                ),
                child: Text(
                  subPillText!,
                  style: AppConfig.monoStyle(
                    fontSize: compact ? 6.6 : 7.8,
                    fontWeight: FontWeight.w700,
                    height: 1.0,
                    color: subPillColor!,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _StatMicroIconPainter extends CustomPainter {
  static final Paint _fill = Paint();
  static final Paint _stroke = Paint()
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;

  final _StatIconKind kind;
  final Color color;

  const _StatMicroIconPainter({
    required this.kind,
    required this.color,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width * 0.5;
    final cy = size.height * 0.5;
    final r = size.shortestSide * 0.44;
    _fill.color = color;
    _stroke
      ..color = color
      ..strokeWidth = 1.25;

    switch (kind) {
      case _StatIconKind.atk:
        // Precision Diagonal Impact Blade + Spark Crossbar
        Iso3D.scratchPath
          ..reset()
          ..moveTo(cx + r * 0.92, cy - r * 0.92)
          ..lineTo(cx + r * 0.22, cy - r * 0.68)
          ..lineTo(cx - r * 0.65, cy + r * 0.20)
          ..lineTo(cx - r * 0.20, cy + r * 0.65)
          ..lineTo(cx + r * 0.68, cy - r * 0.22)
          ..close();
        canvas.drawPath(Iso3D.scratchPath, _fill);
        canvas.drawLine(
          Offset(cx - r * 0.88, cy + r * 0.88),
          Offset(cx - r * 0.35, cy + r * 0.35),
          _stroke,
        );

      case _StatIconKind.armor:
        // Sculpted Sci-Fi Armored Crest Shield
        Iso3D.scratchPath
          ..reset()
          ..moveTo(cx, cy - r * 0.96)
          ..lineTo(cx + r * 0.84, cy - r * 0.54)
          ..lineTo(cx + r * 0.68, cy + r * 0.32)
          ..lineTo(cx, cy + r * 0.96)
          ..lineTo(cx - r * 0.68, cy + r * 0.32)
          ..lineTo(cx - r * 0.84, cy - r * 0.54)
          ..close();
        canvas.drawPath(Iso3D.scratchPath, _stroke);
        canvas.drawCircle(Offset(cx, cy - r * 0.05), r * 0.30, _fill);

      case _StatIconKind.range:
        // Radar Target Reticle + 4 Cardinal Notches
        canvas.drawCircle(Offset(cx, cy), r * 0.72, _stroke);
        canvas.drawCircle(Offset(cx, cy), r * 0.22, _fill);
        canvas.drawLine(Offset(cx - r, cy), Offset(cx - r * 0.45, cy), _stroke);
        canvas.drawLine(Offset(cx + r * 0.45, cy), Offset(cx + r, cy), _stroke);
        canvas.drawLine(Offset(cx, cy - r), Offset(cx, cy - r * 0.45), _stroke);
        canvas.drawLine(Offset(cx, cy + r * 0.45), Offset(cx, cy + r), _stroke);

      case _StatIconKind.mana:
        // Faceted Energy Crystal Diamond
        Iso3D.scratchPath
          ..reset()
          ..moveTo(cx, cy - r)
          ..lineTo(cx + r * 0.76, cy)
          ..lineTo(cx, cy + r)
          ..lineTo(cx - r * 0.76, cy)
          ..close();
        canvas.drawPath(Iso3D.scratchPath, _fill);

      case _StatIconKind.supply:
        // Dual Chevron Squad Emblem
        Iso3D.scratchPath
          ..reset()
          ..moveTo(cx - r * 0.75, cy + r * 0.15)
          ..lineTo(cx, cy - r * 0.72)
          ..lineTo(cx + r * 0.75, cy + r * 0.15)
          ..moveTo(cx - r * 0.75, cy + r * 0.78)
          ..lineTo(cx, cy - r * 0.08)
          ..lineTo(cx + r * 0.75, cy + r * 0.78);
        canvas.drawPath(Iso3D.scratchPath, _stroke);

      case _StatIconKind.queue:
        // Build / Production Gear Ring
        canvas.drawCircle(Offset(cx, cy), r * 0.74, _stroke);
        canvas.drawLine(Offset(cx, cy), Offset(cx, cy - r * 0.48), _stroke);
        canvas.drawLine(Offset(cx, cy), Offset(cx + r * 0.42, cy), _stroke);
    }
  }

  @override
  bool shouldRepaint(covariant _StatMicroIconPainter oldDelegate) {
    return oldDelegate.kind != kind || oldDelegate.color != color;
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
  final ValueListenable<String?> hotkeyFlashListenable;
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
    required this.hotkeyFlashListenable,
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

    return ValueListenableBuilder<String?>(
      valueListenable: hotkeyFlashListenable,
      builder: (_, flashKey, _) {
        final flashed = flashKey == spec.keyLabel;
        return Tooltip(
          message:
              '[${spec.keyLabel}] ${spec.fullTitlePtBr}: ${spec.summaryPtBr}',
          child: Opacity(
            opacity: (hasTargetEntity || flashed) ? 1.0 : 0.45,
            child: InkWell(
              borderRadius: BorderRadius.circular(4.0),
              onTap: ready ? onTap : null,
              child: Container(
                decoration: BoxDecoration(
                  color: const Color(0xFF0A1727),
                  borderRadius: BorderRadius.circular(4.0),
                  border: Border.all(
                    color: flashed
                        ? Colors.white
                        : (buffActive
                            ? AppConfig.amberCore
                            : (ready
                                ? accent.withValues(alpha: 0.72)
                                : Colors.white24)),
                    width: (buffActive || flashed) ? 1.3 : 0.85,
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
                    else if (ready || flashed)
                      ColoredBox(
                        color: accent.withValues(
                          alpha: flashed ? 0.36 : (buffActive ? 0.26 : 0.12),
                        ),
                      ),
                    Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: compact ? 1.8 : 2.8,
                      ),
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
                                  color: (ready || flashed)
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
      },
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
  final int slotIndex;
  final HudSquadCardItem item;
  final GameObjectSpec spec;
  final ValueListenable<double> phaseListenable;
  final bool compact;
  final int overflowCount;
  final VoidCallback onOverflowTap;
  final VoidCallback onTap;

  const _SquadMiniPortraitCard({
    super.key,
    required this.slotIndex,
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
            ? AppConfig.emeraldOk.withValues(alpha: 0.62)
            : Colors.white30);

    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: <Color>[
              Color(0xFF0C2136),
              Color(0xFF071322),
            ],
          ),
          borderRadius: BorderRadius.circular(4.5),
          border: Border.all(
            color: borderCol,
            width: item.isFocused ? 1.3 : 0.85,
          ),
          boxShadow: item.isFocused
              ? <BoxShadow>[
                  BoxShadow(
                    color: AppConfig.cyanTactical.withValues(alpha: 0.22),
                    blurRadius: 5.0,
                  ),
                ]
              : null,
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
                        slotIndex: slotIndex,
                        spec: spec,
                        item: item,
                        phaseListenable: phaseListenable,
                      ),
                    ),
                  ),
                ),
                // Dual Vital Mini-Bars matching reference image (Emerald HP + Cyan Shield)
                Container(
                  height: compact ? 2.4 : 3.0,
                  color: const Color(0xFF061B17),
                  alignment: Alignment.centerLeft,
                  child: FractionallySizedBox(
                    widthFactor: item.hpRatio.clamp(0.0, 1.0),
                    child: const ColoredBox(color: Color(0xFF34D399)),
                  ),
                ),
                Container(
                  height: compact ? 2.0 : 2.4,
                  color: const Color(0xFF051523),
                  alignment: Alignment.centerLeft,
                  child: FractionallySizedBox(
                    widthFactor: item.shieldRatio.clamp(0.0, 1.0),
                    child: const ColoredBox(color: Color(0xFF38BDF8)),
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
  static final Paint _ringPaint = Paint()..style = PaintingStyle.stroke;

  final int slotIndex;
  final GameObjectSpec spec;
  final HudSquadCardItem item;
  final ValueListenable<double> phaseListenable;

  _SquadMiniHoloPainter({
    required this.slotIndex,
    required this.spec,
    required this.item,
    required this.phaseListenable,
  }) : super(repaint: phaseListenable);

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 4 || size.height <= 4) return;
    // Individualized phase per square (`visualTime + slot * 0.55`) so every troop animates distinctly!
    final t = phaseListenable.value +
        slotIndex * 0.55 +
        (item.entityId & 3) * 0.21;
    final primary = AppConfig.factionPrimaryColor(spec.faction);
    final accent = AppConfig.factionAccentColor(spec.faction);

    // Subtle miniature holo-emitter base ring
    _ringPaint
      ..color = primary.withValues(alpha: item.isFocused ? 0.42 : 0.22)
      ..strokeWidth = 0.85;
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(size.width * 0.5, size.height * 0.80),
        width: size.width * 0.74,
        height: size.width * 0.24,
      ),
      _ringPaint,
    );

    // 1. Primary path: Bespoke Animated HD Troop Art from Faction Atlas (`O(1)` Zero-GC 4×4 DP mesh!)
    final drewHd =
        HdIsometricAtlasRenderer.instance.renderTroopPortraitDeformed(
      canvas,
      spec: spec,
      faction: spec.faction,
      boxWidth: size.width,
      boxHeight: size.height,
      visualTime: t,
      hpRatio: item.hpRatio,
      miniCard: true,
    );
    if (drewHd) return;

    // 2. Fallback path (isolated headless unit tests without loaded PNG atlases): Procedural 3D Rig
    final cx = size.width * 0.5;
    final cy = size.height * (spec.isFlying ? 0.76 : 0.70);
    final radius = size.shortestSide * 0.25;
    final yaw = math.pi * 0.22 + math.sin(t * 0.95) * 0.32;
    final turretYaw = spec.isMachine ? yaw + math.sin(t * 1.85) * 0.48 : yaw;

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
        oldDelegate.slotIndex != slotIndex ||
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
    this.height = 141.0,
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
      final figCy = size.height * (isFlyingMount ? 0.78 : 0.74) + breathBob;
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
    final headCx =
        size.width * 0.50 + math.sin(t * 1.55) * (size.width * 0.015);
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
      _fillPaint.color = (i.isEven ? primary : accent)
          .withValues(alpha: alpha.clamp(0.0, 1.0));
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
    final critPulse =
        hpRatio < 0.32 ? (0.28 + 0.22 * math.sin(t * 8.0).abs()) : 0.0;
    final redIntensity = math.max(damageFlash, critPulse).clamp(0.0, 1.0);
    if (redIntensity > 0.02) {
      _strokePaint
        ..color = AppConfig.synapseCrimson
            .withValues(alpha: (0.65 * redIntensity).clamp(0.0, 0.85))
        ..strokeWidth = 3.5;
      canvas.drawPath(_clipPathScratch, _strokePaint);
    }

    canvas.restore();

    // Outer Chamfered Portrait Bezel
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
        for (var ring = 0; ring < 2; ring++) {
          canvas.save();
          canvas.translate(cx, cy + 2.0);
          canvas.rotate(
            (ring == 0 ? 1 : -1) * (0.35 + math.sin(t * 1.5) * 0.28),
          );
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

/// Real-Time `60–144 FPS` Zero-GC *Holo-Lit HD* Troop / Structure Chamber (`RepaintBoundary` + `CustomPainter`).
/// Renders the sculpted HD articulated troop/structure sprite (`HdIsometricAtlasRenderer.renderTroopPortraitDeformed`,
/// with 3D procedural fallback) over a gently rotating isometric **`N • E • S • W` compass ring**,
/// holographic blueprint callout leader lines, active `[W]`/`[E]` buff rings, and sci-fi scanlines.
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
    this.height = 141.0,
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
    center: Alignment(0.0, 0.12),
    radius: 0.92,
    colors: <Color>[
      Color(0xFF10324C),
      Color(0xFF08192A),
      Color(0xFF050D18),
    ],
    stops: <double>[0.0, 0.62, 1.0],
  ).createShader(_unitRect);

  static final Paint _bgPaint = Paint();
  static final Paint _strokePaint = Paint()..style = PaintingStyle.stroke;
  static final Paint _fillPaint = Paint();
  static final Paint _letterPaint = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1.05
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;

  /// Draws razor-sharp Zero-GC vector glyphs for `N` (`0`), `E` (`1`), `S` (`2`), `W` (`3`)
  /// independent of font-loading state (`0` Ahem boxes, `0` TextPainter allocations).
  static void _drawVectorCardinalLetter(
    Canvas canvas,
    int cardinalIdx,
    Offset center,
    double halfH,
    Color color,
  ) {
    final hw = halfH * 0.76;
    final l = center.dx - hw;
    final r = center.dx + hw;
    final t = center.dy - halfH;
    final b = center.dy + halfH;
    final m = center.dy;
    _letterPaint.color = color;
    Iso3D.scratchPath.reset();
    switch (cardinalIdx) {
      case 0: // N
        Iso3D.scratchPath
          ..moveTo(l, b)
          ..lineTo(l, t)
          ..lineTo(r, b)
          ..lineTo(r, t);
      case 1: // E
        Iso3D.scratchPath
          ..moveTo(r, t)
          ..lineTo(l, t)
          ..lineTo(l, b)
          ..lineTo(r, b)
          ..moveTo(l, m)
          ..lineTo(r - hw * 0.25, m);
      case 2: // S
        Iso3D.scratchPath
          ..moveTo(r, t)
          ..lineTo(l, t)
          ..lineTo(l, m)
          ..lineTo(r, m)
          ..lineTo(r, b)
          ..lineTo(l, b);
      default: // W
        Iso3D.scratchPath
          ..moveTo(l - hw * 0.15, t)
          ..lineTo(center.dx - hw * 0.45, b)
          ..lineTo(center.dx, m - halfH * 0.12)
          ..lineTo(center.dx + hw * 0.45, b)
          ..lineTo(r + hw * 0.15, t);
    }
    canvas.drawPath(Iso3D.scratchPath, _letterPaint);
  }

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

  static void _drawHoloIsometricCompass(
    Canvas canvas,
    Size size, {
    required Offset center,
    required double rx,
    required double ry,
    required double rotAngle,
    required Color holoCyan,
    required Color holoPrimary,
  }) {
    final outerRect =
        Rect.fromCenter(center: center, width: rx * 2.0, height: ry * 2.0);
    final innerRect = Rect.fromCenter(
      center: center,
      width: rx * 1.44,
      height: ry * 1.44,
    );

    _strokePaint
      ..color = holoPrimary.withValues(alpha: 0.44)
      ..strokeWidth = 1.05;
    canvas.drawOval(outerRect, _strokePaint);

    _strokePaint
      ..color = holoCyan.withValues(alpha: 0.24)
      ..strokeWidth = 0.75;
    canvas.drawOval(innerRect, _strokePaint);

    // Sweeping outer telemetry arcs
    _strokePaint
      ..color = holoCyan.withValues(alpha: 0.78)
      ..strokeWidth = 1.45;
    canvas.drawArc(
      outerRect,
      rotAngle * 1.6,
      math.pi * 0.52,
      false,
      _strokePaint,
    );
    canvas.drawArc(
      outerRect,
      rotAngle * 1.6 + math.pi,
      math.pi * 0.52,
      false,
      _strokePaint,
    );

    // 16 perimeter degree tick marks + 4 rotating N-E-S-W cardinal axes
    _strokePaint.strokeWidth = 0.85;
    for (var k = 0; k < 16; k++) {
      final a = rotAngle + k * (math.pi / 8.0);
      final isCardinal = (k & 3) == 0;
      final r0 = isCardinal ? 0.80 : 0.90;
      final r1 = isCardinal ? 1.05 : 1.00;
      _strokePaint.color = holoCyan.withValues(alpha: isCardinal ? 0.75 : 0.35);
      canvas.drawLine(
        Offset(center.dx + math.cos(a) * rx * r0, center.dy + math.sin(a) * ry * r0),
        Offset(center.dx + math.cos(a) * rx * r1, center.dy + math.sin(a) * ry * r1),
        _strokePaint,
      );
    }

    // Subtle crosshair inside compass floor
    _strokePaint
      ..color = holoCyan.withValues(alpha: 0.18)
      ..strokeWidth = 0.7;
    canvas.drawLine(
      Offset(center.dx - rx * 0.65, center.dy),
      Offset(center.dx + rx * 0.65, center.dy),
      _strokePaint,
    );
    canvas.drawLine(
      Offset(center.dx, center.dy - ry * 0.65),
      Offset(center.dx, center.dy + ry * 0.65),
      _strokePaint,
    );

    // Crisp Vector N • E • S • W labels around compass perimeter (drawn when chamber width >= 56px)
    if (size.width >= 56.0) {
      const baseAngles = <double>[
        -math.pi * 0.5, // N (top)
        0.0, // E (right)
        math.pi * 0.5, // S (bottom)
        math.pi, // W (left)
      ];
      final glyphCol = holoCyan.withValues(alpha: 0.84);
      for (var cIdx = 0; cIdx < 4; cIdx++) {
        final a = baseAngles[cIdx] + math.sin(rotAngle) * 0.22;
        final lx = center.dx + math.cos(a) * (rx * 1.14);
        final ly = center.dy + math.sin(a) * (ry * 1.22);
        _drawVectorCardinalLetter(canvas, cIdx, Offset(lx, ly), 2.35, glyphCol);
      }
    }
  }

  static void _drawHoloTechnicalCallouts(
    Canvas canvas,
    Size size,
    Color holoCyan,
  ) {
    if (size.width < 56.0) return;
    // Top-left micro telemetry spec bars (matching reference hologram corner!)
    _fillPaint.color = holoCyan.withValues(alpha: 0.36);
    canvas.drawRect(Rect.fromLTWH(6.0, 6.5, size.width * 0.22, 1.4), _fillPaint);
    _fillPaint.color = holoCyan.withValues(alpha: 0.22);
    canvas.drawRect(Rect.fromLTWH(6.0, 9.5, size.width * 0.15, 1.1), _fillPaint);

    // Upper-right 45° elbow callout line pointing to unit turret/crown
    final pTarget = Offset(size.width * 0.60, size.height * 0.30);
    final pElbow = Offset(size.width * 0.72, size.height * 0.18);
    final pEnd = Offset(size.width * 0.90, size.height * 0.18);
    _strokePaint
      ..color = holoCyan.withValues(alpha: 0.46)
      ..strokeWidth = 0.85;
    canvas.drawLine(pTarget, pElbow, _strokePaint);
    canvas.drawLine(pElbow, pEnd, _strokePaint);
    _fillPaint.color = holoCyan.withValues(alpha: 0.82);
    canvas.drawCircle(pTarget, 1.5, _fillPaint);
  }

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

    // 2. Rotating Isometric `N • E • S • W` Holographic Compass Floor + Holo-Cone
    final platCenter = Offset(size.width * 0.5, size.height * 0.74);
    final rx = size.width * 0.38;
    final ry = rx * Iso3D.tiltY * 0.72;
    Iso3D.scratchPath
      ..reset()
      ..moveTo(platCenter.dx - rx, platCenter.dy)
      ..lineTo(size.width * 0.16, size.height * 0.10)
      ..lineTo(size.width * 0.84, size.height * 0.10)
      ..lineTo(platCenter.dx + rx, platCenter.dy)
      ..close();
    Iso3D.fillPath(canvas, Iso3D.scratchPath, const Color(0x1200E5FF));

    _drawHoloIsometricCompass(
      canvas,
      size,
      center: platCenter,
      rx: rx,
      ry: ry,
      rotAngle: t * 0.55,
      holoCyan: holoCyan,
      holoPrimary: holoPrimary,
    );

    // Active Tactical Buff Rings (`[W]` Burst Fire / `[E]` Overdrive)
    if (fireBuffActive || speedBuffActive) {
      _strokePaint
        ..color = (fireBuffActive ? AppConfig.amberCore : holoCyan)
            .withValues(alpha: 0.85)
        ..strokeWidth = 1.85;
      canvas.drawOval(
        Rect.fromCenter(
          center: platCenter,
          width: rx * 2.15,
          height: ry * 2.15,
        ),
        _strokePaint,
      );
    }

    // 3. Technical Callout Leader Lines
    _drawHoloTechnicalCallouts(canvas, size, holoCyan);

    // 4. Primary HD Skinned-Atlas Articulated Troop/Structure (`60–144 FPS`), with Procedural 3D fallback
    final drewHd =
        HdIsometricAtlasRenderer.instance.renderTroopPortraitDeformed(
      canvas,
      spec: spec,
      faction: spec.faction,
      boxWidth: size.width,
      boxHeight: size.height * 0.96,
      visualTime: t,
      hpRatio: hpRatio,
      underConstruction: underConstruction,
      constructionProgress: constructionProgress,
      miniCard: false,
    );

    if (!drewHd) {
      final yaw = math.pi * 0.22 + math.sin(t * 1.12) * 0.45;
      final turretYaw = (spec.isMachine || spec.canAttack)
          ? yaw + math.sin(t * 2.15) * 0.62
          : yaw;
      final cx = size.width * 0.50;
      final isAir = spec.isFlying;
      final radius = size.width * (spec.isStructure ? 0.28 : 0.285);
      final cy = isAir
          ? (size.height * 0.50 + 9.0 + math.sin(t * 2.6) * 2.2)
              .clamp(size.height * 0.50, size.height * 0.76)
          : size.height * (spec.isStructure ? 0.66 : 0.60);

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
    }

    // 5. Holo-Lit Scanlines & Sweeping Projection Beam
    _strokePaint
      ..color = const Color(0x1A00E5FF)
      ..strokeWidth = 0.8;
    final scanOffset = (t * 18.0) % 3.5;
    for (var sy = scanOffset; sy < size.height; sy += 3.5) {
      canvas.drawLine(Offset(0, sy), Offset(size.width, sy), _strokePaint);
    }
    final sweepY = size.height * ((1.0 - (t * 0.35) % 1.0));
    _strokePaint
      ..color = holoCyan.withValues(alpha: 0.24)
      ..strokeWidth = 1.3;
    canvas.drawLine(
      Offset(0, sweepY),
      Offset(size.width, sweepY),
      _strokePaint,
    );

    canvas.restore();

    // Outer Holo-Frame Border + Corner Brackets
    _strokePaint
      ..color = (fireBuffActive ? AppConfig.amberCore : holoCyan)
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
