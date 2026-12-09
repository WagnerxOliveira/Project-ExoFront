import 'dart:math' as math;

import 'package:exofront_core/exofront_core.dart';
import 'package:flutter/material.dart';

import '../../config/app_config.dart';
import '../../game/exofront_flame_game.dart';
import '../../game/render3d/render3d.dart';
import 'model_3d_preview_widget.dart';

/// Spacious, symmetrically centered, chamfered Holographic Arsenal & Construction Window (`v6.0.0+38`).
///
/// Replaces the cramped horizontal strip whenever the player:
/// - Presses `[B]` / taps `Construir (B)`
/// - Selects any **Builder (`bld_*`)** (exposing **Walls `wal_*`**, all structures & **both new Weapons**!)
/// - Selects any **Sovereign Hero (`hero_*`)** (exposing structures, **Walls**, **Weapons** & **2 Exclusive Dragons**!)
/// - Selects any **Citadel / Producer Structure** (`bas_*`, `bar_*`, `fac_*`, `hng_*`)
/// - Selects a **Bimodal Automated Artillery** (`wep_*` — shows its 2 auto-skill cards + exact timers!)
/// - Selects an **`ULTIMATE-Ω` Nuclear Reactor** (`ult_*` — shows its manual `[Q]` homing ICBM trigger!)
///
/// Every buildable / trainable card occupies the **exact same uniform rectangle size** and is
/// centered cleanly inside the outer framed panel with zero `RenderFlex` overflow across
/// `1920×1080`, `1366×768`, and `800×360` compact mobile landscape viewports!
class TacticalArsenalWindow extends StatelessWidget {
  final ExoFrontFlameGame game;
  final GameCatalog catalog;
  final HudTelemetry hud;
  final bool compact;
  final double maxWidth;
  final double maxHeight;
  final bool forceBuildMenu;
  final List<String> factionBuildStructures;
  final ValueChanged<String> onSelectBuildStructure;
  final ValueChanged<int> onTriggerManualIcbm;
  final VoidCallback onClose;

  const TacticalArsenalWindow({
    super.key,
    required this.game,
    required this.catalog,
    required this.hud,
    required this.compact,
    required this.maxWidth,
    required this.maxHeight,
    required this.forceBuildMenu,
    required this.factionBuildStructures,
    required this.onSelectBuildStructure,
    required this.onTriggerManualIcbm,
    required this.onClose,
  });

  static const List<String> _buildHotkeys = <String>[
    'Z',
    'X',
    'C',
    'V',
    'G',
    'N',
    'J',
    'K',
    'L',
    'U',
  ];

  @override
  Widget build(BuildContext context) {
    final primary = AppConfig.factionPrimaryColor(hud.localFaction);
    final accent = AppConfig.factionAccentColor(hud.localFaction);
    final selectedSpec = hud.selectedPrimarySpecId != null
        ? catalog.tryById(hud.selectedPrimarySpecId!)
        : null;
    final selectedEid = hud.selectedStructureEntityId ??
        (game.selectedEntityIds.isNotEmpty ? game.selectedEntityIds.first : null);
    final selectedSlot =
        selectedEid != null ? game.simWorld.findSlotByEntityId(selectedEid) : -1;
    final selectedUnderConst =
        selectedSlot >= 0 && game.simWorld.underConstruction[selectedSlot] != 0;

    // 1. Special Case: Selected Bimodal Automated Artillery (`wep_solar_siege_colossus` & 5 counterparts)
    if (!forceBuildMenu &&
        selectedSpec != null &&
        selectedSpec.isBimodalArtillery &&
        !selectedUnderConst) {
      return _buildFrame(
        primary: primary,
        accent: accent,
        title: '${selectedSpec.name.toUpperCase()} • COMUTAÇÃO AUTOMÁTICA BIMODAL',
        subtitle: '2 Habilidades Exclusivas (100% Automáticas por Proximidade)',
        child: _buildBimodalArtilleryPanel(selectedSpec, selectedSlot, primary, accent),
      );
    }

    // 2. Special Case: Selected ULTIMATE-Ω Subterranean Nuclear Superweapon (`1/1 MAX`)
    if (!forceBuildMenu &&
        selectedSpec != null &&
        selectedSpec.isUltimateReactor) {
      return _buildFrame(
        primary: primary,
        accent: accent,
        title: '${selectedSpec.name.toUpperCase()} • 1/1 MAX',
        subtitle: selectedUnderConst
            ? 'Emersão Subterrânea em Progresso (5 Estágios • Poço Blindado)'
            : 'Disparo 100% Manual [Q] • Míssil Teleguiado Infalível • Cratera 5.5 cél. • Tremor Global',
        child: _buildUltimateReactorPanel(
          selectedSpec,
          selectedEid ?? -1,
          selectedSlot,
          selectedUnderConst,
          primary,
          accent,
        ),
      );
    }

    // 3. Unified Spacious Build & Train Grid (Builders, Sovereigns, Citadels, Producers & [B] Menu!)
    final List<String> buildIds;
    final List<String> trainIds;
    final String headerTitle;
    final String headerSub;

    if (forceBuildMenu) {
      buildIds = factionBuildStructures;
      trainIds = catalog.factionById(hud.localFaction).allTrainableArsenalIds;
      headerTitle = 'CONSTRUÇÕES, MUROS, SUPER-ARMAS & ARSENAL [B]';
      headerSub = 'Clique para posicionar ou treinar • Shift+Clique constrói Muros em cadeia';
    } else if (selectedSpec != null &&
        !selectedUnderConst &&
        (selectedSpec.buildsIds.isNotEmpty || selectedSpec.producesIds.isNotEmpty)) {
      buildIds = selectedSpec.buildsIds;
      trainIds = selectedSpec.producesIds;
      headerTitle = selectedSpec.isCommander
          ? '${selectedSpec.name.toUpperCase()} — ARSENAL DO SOBERANO'
          : (selectedSpec.isHarvester
              ? '${selectedSpec.name.toUpperCase()} — ENGENHARIA & MUROS'
              : '${selectedSpec.name.toUpperCase()} — FILA DE PRODUÇÃO');
      headerSub = buildIds.isNotEmpty && trainIds.isNotEmpty
          ? 'Construções, Muros, Super-Armas & Tropas/Dragões Exclusivos'
          : (buildIds.isNotEmpty
              ? 'Selecione uma construção, Muro ou Super-Arma para erguer'
              : 'Clique para enfileirar tropas (FIFO) • Custo em Mana deduzido na hora');
    } else {
      return const SizedBox.shrink();
    }

    final cardW = compact ? 78.0 : 108.0;
    final cardH = compact ? 58.0 : 82.0;
    final gap = compact ? 4.0 : 6.0;

    return _buildFrame(
      primary: primary,
      accent: accent,
      title: headerTitle,
      subtitle: headerSub,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (buildIds.isNotEmpty) ...[
            _sectionLabel(
              'CONSTRUÇÕES, MUROS & ARMAS (${buildIds.length})',
              accent,
            ),
            SizedBox(height: compact ? 3.0 : 5.0),
            Wrap(
              key: const Key('tactical_build_structures_row'),
              alignment: WrapAlignment.center,
              runAlignment: WrapAlignment.center,
              spacing: gap,
              runSpacing: gap,
              children: [
                for (var i = 0; i < buildIds.length; i++)
                  _buildStructureCard(
                    spec: catalog.byId(buildIds[i]),
                    hotkey: i < _buildHotkeys.length ? _buildHotkeys[i] : '',
                    width: cardW,
                    height: cardH,
                    primary: primary,
                    accent: accent,
                  ),
              ],
            ),
          ],
          if (buildIds.isNotEmpty && trainIds.isNotEmpty)
            Padding(
              padding: EdgeInsets.symmetric(vertical: compact ? 4.0 : 7.0),
              child: Container(
                height: 1.0,
                color: primary.withValues(alpha: 0.28),
              ),
            ),
          if (trainIds.isNotEmpty) ...[
            _sectionLabel(
              selectedSpec?.isCommander == true || forceBuildMenu
                  ? 'TROPAS, MONTARIA, DRAGÕES & RELÍQUIA (${trainIds.length})'
                  : 'TROPAS GERÁVEIS (${trainIds.length})',
              const Color(0xFFFACC15),
            ),
            SizedBox(height: compact ? 3.0 : 5.0),
            Wrap(
              key: const Key('tactical_build_troop_arsenal_row'),
              alignment: WrapAlignment.center,
              runAlignment: WrapAlignment.center,
              spacing: gap,
              runSpacing: gap,
              children: [
                for (var i = 0; i < trainIds.length; i++)
                  _buildTroopTrainCard(
                    spec: catalog.byId(trainIds[i]),
                    hotkey: i < 9 ? '${i + 1}' : '',
                    producerEntityId: (!forceBuildMenu &&
                            selectedSpec != null &&
                            selectedSpec.producesIds.contains(trainIds[i]))
                        ? selectedEid
                        : hud.commanderEntityId,
                    width: cardW,
                    height: cardH,
                    primary: primary,
                    accent: accent,
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildFrame({
    required Color primary,
    required Color accent,
    required String title,
    required String subtitle,
    required Widget child,
  }) {
    final panelW = math.min(maxWidth, compact ? 740.0 : 940.0);
    return Container(
      key: const Key('tactical_arsenal_window'),
      width: panelW,
      margin: EdgeInsets.only(bottom: compact ? 4.0 : 7.0),
      constraints: BoxConstraints(maxHeight: math.max(96.0, maxHeight)),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: <Color>[
            const Color(0xEC081524),
            Color.lerp(const Color(0xF2050D17), primary, 0.08)!,
          ],
        ),
        borderRadius: BorderRadius.circular(compact ? 9.0 : 12.0),
        border: Border.all(
          color: primary.withValues(alpha: 0.72),
          width: 1.5,
        ),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: primary.withValues(alpha: 0.22),
            blurRadius: 16.0,
            spreadRadius: 1.0,
          ),
          const BoxShadow(
            color: Color(0xAA000000),
            blurRadius: 12.0,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Header strip
          Container(
            padding: EdgeInsets.symmetric(
              horizontal: compact ? 8.0 : 12.0,
              vertical: compact ? 3.0 : 5.0,
            ),
            decoration: BoxDecoration(
              color: primary.withValues(alpha: 0.14),
              borderRadius: BorderRadius.vertical(
                top: Radius.circular(compact ? 7.5 : 10.5),
              ),
              border: Border(
                bottom: BorderSide(color: primary.withValues(alpha: 0.35)),
              ),
            ),
            child: Row(
              children: [
                Icon(Icons.grid_view_rounded,
                    size: compact ? 12.0 : 15.0, color: accent),
                const SizedBox(width: 6.0),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppConfig.displayStyle(
                          fontSize: compact ? 9.2 : 11.2,
                          color: Colors.white,
                          letterSpacing: 0.6,
                        ),
                      ),
                      if (!compact)
                        Text(
                          subtitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 9.8,
                            color: Color(0xFF94A3B8),
                          ),
                        ),
                    ],
                  ),
                ),
                InkWell(
                  key: const Key('arsenal_window_close_btn'),
                  onTap: onClose,
                  borderRadius: BorderRadius.circular(5.0),
                  child: Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: compact ? 5.0 : 7.0,
                      vertical: 2.0,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0x660F172A),
                      borderRadius: BorderRadius.circular(5.0),
                      border: Border.all(color: Colors.white24),
                    ),
                    child: Text(
                      compact ? '×' : 'FECHAR [ESC]',
                      style: TextStyle(
                        fontSize: compact ? 10.0 : 8.5,
                        fontWeight: FontWeight.w700,
                        color: const Color(0xFFCBD5E1),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          // Scroll-safe uniformly centered content body
          Flexible(
            child: SingleChildScrollView(
              padding: EdgeInsets.all(compact ? 5.0 : 9.0),
              child: Center(child: child),
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionLabel(String label, Color color) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Container(
          width: 18.0,
          height: 1.0,
          color: color.withValues(alpha: 0.45),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6.0),
          child: Text(
            label,
            style: TextStyle(
              fontSize: compact ? 8.0 : 9.2,
              fontWeight: FontWeight.w800,
              color: color,
              letterSpacing: 0.8,
            ),
          ),
        ),
        Container(
          width: 18.0,
          height: 1.0,
          color: color.withValues(alpha: 0.45),
        ),
      ],
    );
  }

  Widget _buildStructureCard({
    required GameObjectSpec spec,
    required String hotkey,
    required double width,
    required double height,
    required Color primary,
    required Color accent,
  }) {
    final unlocked = game.simWorld.isSpecUnlockedForTeam(hud.localTeam, spec);
    final maxedUnique = spec.maxOnePerTeam &&
        game.simWorld.hasTeamBuiltUltimateReactor(hud.localTeam);
    final canAfford = hud.mana >= spec.manaCost;
    final enabled = unlocked && !maxedUnique && canAfford;
    final isSpecial = spec.isUltimateReactor || spec.isBimodalArtillery;
    final isWall = spec.isDefensiveWall;
    final borderCol = maxedUnique
        ? const Color(0xFFFACC15)
        : (enabled
            ? (isSpecial
                ? const Color(0xFFFACC15)
                : (isWall ? const Color(0xFF34D399) : accent))
            : Colors.white24);

    return Tooltip(
      message: '${spec.name}\n${spec.manaCost} Mana • ${spec.requiredCrystals}+💎'
          '${spec.maxOnePerTeam ? ' • LIMITE 1/1 POR PARTIDA' : ''}\n${spec.roleSummary}',
      child: GestureDetector(
        key: Key('build_menu_struct_${spec.id}'),
        onTap: enabled ? () => onSelectBuildStructure(spec.id) : null,
        child: Opacity(
          opacity: enabled ? 1.0 : 0.50,
          child: Container(
            width: width,
            height: height,
            padding: EdgeInsets.all(compact ? 3.0 : 4.5),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: <Color>[
                  isSpecial
                      ? const Color(0xFF221A0A)
                      : const Color(0xFF0C1D30),
                  const Color(0xFF060E18),
                ],
              ),
              borderRadius: BorderRadius.circular(7.0),
              border: Border.all(
                color: borderCol.withValues(alpha: enabled ? 0.85 : 0.35),
                width: isSpecial ? 1.45 : 1.05,
              ),
            ),
            child: Stack(
              children: [
                Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Expanded(
                      child: Center(
                        child: _ArsenalEntityThumb(
                          spec: spec,
                          size: compact ? 28.0 : 42.0,
                        ),
                      ),
                    ),
                    Text(
                      _shortLabel(spec),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: compact ? 7.6 : 9.0,
                        fontWeight: FontWeight.w700,
                        color: isSpecial
                            ? const Color(0xFFFEF08A)
                            : Colors.white,
                      ),
                    ),
                    Text(
                      maxedUnique
                          ? '1/1 MAX'
                          : (!unlocked
                              ? '🔒 ${spec.requiredCrystals}+💎'
                              : '${spec.manaCost} M'),
                      maxLines: 1,
                      style: TextStyle(
                        fontSize: compact ? 7.2 : 8.3,
                        fontWeight: FontWeight.w800,
                        color: maxedUnique
                            ? const Color(0xFFFACC15)
                            : (!unlocked
                                ? const Color(0xFFF87171)
                                : (canAfford
                                    ? const Color(0xFF38BDF8)
                                    : const Color(0xFFFCA5A5))),
                      ),
                    ),
                  ],
                ),
                if (hotkey.isNotEmpty)
                  Positioned(
                    top: 0,
                    left: 0,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 3.2, vertical: 0.8),
                      decoration: BoxDecoration(
                        color: const Color(0xCC040A12),
                        borderRadius: BorderRadius.circular(3.0),
                        border: Border.all(
                            color: accent.withValues(alpha: 0.65), width: 0.7),
                      ),
                      child: Text(
                        hotkey,
                        style: TextStyle(
                          fontSize: compact ? 6.5 : 7.5,
                          fontWeight: FontWeight.w800,
                          color: accent,
                        ),
                      ),
                    ),
                  ),
                if (spec.maxOnePerTeam)
                  Positioned(
                    top: 0,
                    right: 0,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 3.0, vertical: 0.8),
                      decoration: BoxDecoration(
                        color: maxedUnique
                            ? const Color(0xFF854D0E)
                            : const Color(0xCC3B2606),
                        borderRadius: BorderRadius.circular(3.0),
                        border: Border.all(
                            color: const Color(0xFFFACC15), width: 0.7),
                      ),
                      child: Text(
                        maxedUnique ? '1/1' : 'MAX 1',
                        style: TextStyle(
                          fontSize: compact ? 5.8 : 6.8,
                          fontWeight: FontWeight.w900,
                          color: const Color(0xFFFEF08A),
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

  Widget _buildTroopTrainCard({
    required GameObjectSpec spec,
    required String hotkey,
    required int? producerEntityId,
    required double width,
    required double height,
    required Color primary,
    required Color accent,
  }) {
    final unlocked = game.simWorld.isSpecUnlockedForTeam(hud.localTeam, spec);
    final canAfford = hud.mana >= spec.manaCost;
    final enabled = unlocked && canAfford;
    final isDragon = spec.isApexDragon;
    final queued = hud.rightPanelProdQueueBySpecId[spec.id] ?? 0;
    final borderCol = isDragon
        ? (spec.isRedLaserDragon
            ? const Color(0xFFFF3D71)
            : const Color(0xFFC084FC))
        : (enabled ? primary : Colors.white24);

    return Tooltip(
      message: '${spec.name}\n${spec.manaCost} Mana • ${spec.requiredCrystals}+💎 • '
          'HP ${spec.maxHp} • ATK ${spec.attackDamage}\n${spec.roleSummary}',
      child: GestureDetector(
        key: Key('arsenal_train_${spec.id}'),
        onTap: enabled
            ? () {
                if (producerEntityId != null) {
                  game.queueUnitProductionOnStructure(producerEntityId, spec.id);
                } else {
                  game.queueUnitProduction(spec.id);
                }
              }
            : null,
        child: Opacity(
          opacity: enabled ? 1.0 : 0.50,
          child: Container(
            width: width,
            height: height,
            padding: EdgeInsets.all(compact ? 3.0 : 4.5),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: <Color>[
                  isDragon
                      ? const Color(0xFF1F1030)
                      : const Color(0xFF0E1D2F),
                  const Color(0xFF060E18),
                ],
              ),
              borderRadius: BorderRadius.circular(7.0),
              border: Border.all(
                color: borderCol.withValues(alpha: enabled ? 0.88 : 0.35),
                width: isDragon ? 1.4 : 1.05,
              ),
            ),
            child: Stack(
              children: [
                Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Expanded(
                      child: Center(
                        child: _ArsenalEntityThumb(
                          spec: spec,
                          size: compact ? 28.0 : 42.0,
                        ),
                      ),
                    ),
                    Text(
                      _shortLabel(spec),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: compact ? 7.5 : 8.9,
                        fontWeight: FontWeight.w700,
                        color: isDragon
                            ? const Color(0xFFF3E8FF)
                            : Colors.white,
                      ),
                    ),
                    Text(
                      !unlocked
                          ? '🔒 ${spec.requiredCrystals}+💎'
                          : '${spec.manaCost} M',
                      maxLines: 1,
                      style: TextStyle(
                        fontSize: compact ? 7.1 : 8.2,
                        fontWeight: FontWeight.w800,
                        color: !unlocked
                            ? const Color(0xFFF87171)
                            : (canAfford
                                ? const Color(0xFFFACC15)
                                : const Color(0xFFFCA5A5)),
                      ),
                    ),
                  ],
                ),
                if (hotkey.isNotEmpty)
                  Positioned(
                    top: 0,
                    left: 0,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 3.2, vertical: 0.8),
                      decoration: BoxDecoration(
                        color: const Color(0xCC040A12),
                        borderRadius: BorderRadius.circular(3.0),
                        border: Border.all(
                            color: const Color(0xAAFACC15), width: 0.7),
                      ),
                      child: Text(
                        hotkey,
                        style: TextStyle(
                          fontSize: compact ? 6.5 : 7.5,
                          fontWeight: FontWeight.w800,
                          color: const Color(0xFFFACC15),
                        ),
                      ),
                    ),
                  ),
                if (queued > 0)
                  Positioned(
                    top: 0,
                    right: 0,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 4.0, vertical: 0.8),
                      decoration: BoxDecoration(
                        color: const Color(0xFF10B981),
                        borderRadius: BorderRadius.circular(4.0),
                      ),
                      child: Text(
                        '×$queued',
                        style: TextStyle(
                          fontSize: compact ? 6.8 : 7.8,
                          fontWeight: FontWeight.w900,
                          color: const Color(0xFF04130D),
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

  Widget _buildBimodalArtilleryPanel(
    GameObjectSpec spec,
    int slot,
    Color primary,
    Color accent,
  ) {
    final longCdSec =
        slot >= 0 ? (game.simWorld.cooldownTicks[slot] / 20.0) : 0.0;
    final closeCdSec = slot >= 0
        ? (game.simWorld.weaponCloseCooldownTicks[slot] / 20.0)
        : 0.0;
    final activeMode = slot >= 0 ? game.simWorld.weaponLockMode[slot] : 0;

    Widget skillCard({
      required IconData icon,
      required Color col,
      required String badge,
      required String title,
      required String stats,
      required String status,
      required bool highlighted,
    }) {
      return Expanded(
        child: Container(
          padding: EdgeInsets.all(compact ? 6.0 : 10.0),
          decoration: BoxDecoration(
            color: highlighted
                ? col.withValues(alpha: 0.20)
                : const Color(0xFF0A1727),
            borderRadius: BorderRadius.circular(8.0),
            border: Border.all(
              color: col.withValues(alpha: highlighted ? 0.95 : 0.55),
              width: highlighted ? 1.8 : 1.1,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: compact ? 32.0 : 44.0,
                height: compact ? 32.0 : 44.0,
                decoration: BoxDecoration(
                  color: col.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(7.0),
                  border: Border.all(color: col, width: 1.2),
                ),
                child: Icon(icon, color: col, size: compact ? 18.0 : 25.0),
              ),
              const SizedBox(width: 8.0),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '$badge • $title',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: compact ? 8.5 : 10.5,
                        fontWeight: FontWeight.w800,
                        color: col,
                      ),
                    ),
                    Text(
                      stats,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: compact ? 7.4 : 8.8,
                        color: const Color(0xFFCBD5E1),
                      ),
                    ),
                    Text(
                      status,
                      style: TextStyle(
                        fontSize: compact ? 7.2 : 8.4,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Row(
      children: [
        skillCard(
          icon: Icons.bolt_rounded,
          col: accent,
          badge: '[AUTO PADRÃO]',
          title: 'DISPARO VERTICAL ORBITAL',
          stats:
              'Alcance > 4.0–15.5 cél. • Trava: 1.5s • Recarga: 10.0s • Dano: ${spec.attackDamage} (Raio 2.4)',
          status: activeMode == 1
              ? '⚡ TRAVANDO ALVO DISTANTE...'
              : (longCdSec > 0.05
                  ? 'Recarregando: ${longCdSec.toStringAsFixed(1)}s'
                  : 'PRONTO (Dispara automaticamente ao avistar inimigo longe)'),
          highlighted: activeMode == 1,
        ),
        const SizedBox(width: 8.0),
        skillCard(
          icon: Icons.blur_circular_rounded,
          col: const Color(0xFFFACC15),
          badge: '[AUTO CURTO]',
          title: 'BARRAGEM DE 6 BOMBAS (360°)',
          stats:
              'Perímetro ≤ 3.2 cél. • Reação: 0.6s • Recarga: 6.0s • Dano: ${spec.closeDefenseDamage} (Splash 2.8)',
          status: activeMode == 2
              ? '💣 EJETANDO BOMBAS RADIAIS...'
              : (closeCdSec > 0.05
                  ? 'Recarregando: ${closeCdSec.toStringAsFixed(1)}s'
                  : 'PRONTO (Prioridade automática se inimigo se aproximar)'),
          highlighted: activeMode == 2,
        ),
      ],
    );
  }

  Widget _buildUltimateReactorPanel(
    GameObjectSpec spec,
    int entityId,
    int slot,
    bool underConstruction,
    Color primary,
    Color accent,
  ) {
    if (underConstruction) {
      final total = slot >= 0
          ? math.max(1, game.simWorld.constructionTotalTicks[slot])
          : 900;
      final left = slot >= 0 ? game.simWorld.constructionTicksLeft[slot] : total;
      final pct = ((1.0 - (left / total)) * 100.0).clamp(0.0, 100.0);
      final stage = pct < 20
          ? 'Estágio 1/5: Fissura Sub-Crustal & Brilho Cherenkov'
          : (pct < 40
              ? 'Estágio 2/5: Abertura do Poço Circular & Comportas'
              : (pct < 65
                  ? 'Estágio 3/5: Torres de Resfriamento Emergindo no Vapor'
                  : (pct < 90
                      ? 'Estágio 4/5: Elevador Telescópico Erguendo Núcleo Tokamak'
                      : 'Estágio 5/5: Travamento das 6 Garras & Abertura do Silo')));
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '$stage (${pct.toStringAsFixed(0)}%)',
            style: const TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w800,
              color: Color(0xFF38BDF8),
            ),
          ),
          const SizedBox(height: 6.0),
          ClipRRect(
            borderRadius: BorderRadius.circular(4.0),
            child: LinearProgressIndicator(
              value: pct / 100.0,
              minHeight: 8.0,
              backgroundColor: const Color(0xFF1E293B),
              valueColor: AlwaysStoppedAnimation<Color>(accent),
            ),
          ),
        ],
      );
    }

    final cdSec =
        slot >= 0 ? (game.simWorld.abilityCooldownLeft[slot] / 20.0) : 0.0;
    final locking = slot >= 0 && game.simWorld.weaponLockMode[slot] == 3;
    final targeting = game.pendingIcbmReactorEntityId == entityId;
    final ready = cdSec <= 0.05 && !locking && entityId > 0;

    return InkWell(
      key: const Key('ultimate_reactor_launch_btn'),
      onTap: ready ? () => onTriggerManualIcbm(entityId) : null,
      borderRadius: BorderRadius.circular(9.0),
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: compact ? 10.0 : 16.0,
          vertical: compact ? 7.0 : 11.0,
        ),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: targeting
                ? const <Color>[Color(0xFF991B1B), Color(0xFF450A0A)]
                : (ready
                    ? const <Color>[Color(0xFF713F12), Color(0xFF1E1B0A)]
                    : const <Color>[Color(0xFF1E293B), Color(0xFF0F172A)]),
          ),
          borderRadius: BorderRadius.circular(9.0),
          border: Border.all(
            color: targeting
                ? const Color(0xFFFF1744)
                : (ready ? const Color(0xFFFACC15) : Colors.white24),
            width: 1.8,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              targeting ? Icons.gps_fixed_rounded : Icons.rocket_launch_rounded,
              color: targeting
                  ? const Color(0xFFFF5252)
                  : (ready ? const Color(0xFFFACC15) : Colors.white38),
              size: compact ? 22.0 : 28.0,
            ),
            const SizedBox(width: 10.0),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    targeting
                        ? '🎯 CLIQUE EM QUALQUER TROPA INIMIGA NO MAPA PARA LANÇAR!'
                        : (locking
                            ? '⚡ TRAVAMENTO ÓPTICO LASER (1.8s) — LANÇANDO MÍSSIL...'
                            : (ready
                                ? '[MANUAL — Q] LANÇAR ${spec.abilityName?.toUpperCase() ?? 'MÍSSIL NUCLEAR TELEGUIADO'}'
                                : 'RECARREGANDO OGIVA NUCLEAR: ${cdSec.toStringAsFixed(1)}s / 45.0s')),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: compact ? 9.2 : 11.2,
                      fontWeight: FontWeight.w900,
                      color: targeting
                          ? const Color(0xFFFFCDD2)
                          : (ready ? const Color(0xFFFEF08A) : Colors.white60),
                    ),
                  ),
                  Text(
                    '100% Manual (nunca atira sozinha) • Teleguiado infalível em tropas móveis • Dano 720 • Raio 6.5 cél. • Cratera 5.5 cél. • Tremor Global 1.6s',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: compact ? 7.4 : 8.9,
                      color: const Color(0xFFCBD5E1),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  static String _shortLabel(GameObjectSpec spec) {
    if (spec.isEnergyCrystal) return 'Cristal 💎';
    if (spec.isMainBase) return 'Cidadela';
    if (spec.isDefensiveWall) return 'Muro 3D';
    if (spec.id.startsWith('rea_')) return 'Usina';
    if (spec.id.startsWith('bar_')) return 'Quartel';
    if (spec.id.startsWith('fac_')) return 'Fábrica';
    if (spec.id.startsWith('hng_')) return 'Hangar';
    if (spec.isBimodalArtillery) return 'Canhão Orbital';
    if (spec.isUltimateReactor) return 'ULTIMATE-Ω';
    if (spec.id.startsWith('wep_')) return 'Torre Tática';
    if (spec.id == 'spc_solar_draco_eclipse') return 'Draco Eclipse';
    if (spec.id == 'spc_solar_draco_solaris') return 'Draco Solaris';
    if (spec.isApexDragon) {
      return spec.isRedLaserDragon ? 'Draco Laser' : 'Draco Quasar';
    }
    if (spec.isHarvester) return 'Construtor';
    if (spec.isMount) return 'Montaria';
    if (spec.isUltimateWeapon) return 'Relíquia Ω';
    final parts = spec.name.split(' ');
    if (parts.length <= 2) return spec.name;
    return '${parts[0]} ${parts[1]}';
  }
}

class _ArsenalEntityThumb extends StatelessWidget {
  final GameObjectSpec spec;
  final double size;

  const _ArsenalEntityThumb({
    required this.spec,
    required this.size,
  });

  @override
  Widget build(BuildContext context) {
    if (V600BlenderArsenalRenderer.instance.hasAny(spec.id)) {
      return CustomPaint(
        size: Size.square(size),
        painter: _V600ThumbPainter(spec.id),
      );
    }
    return Model3DPreviewWidget(
      spec: spec,
      size: size,
      phase: 0.72,
      isMoving: false,
    );
  }
}

class _V600ThumbPainter extends CustomPainter {
  final String specId;
  const _V600ThumbPainter(this.specId);

  @override
  void paint(Canvas canvas, Size size) {
    V600BlenderArsenalRenderer.instance.drawArsenalIcon(
      canvas,
      specId,
      Offset.zero & size,
    );
  }

  @override
  bool shouldRepaint(covariant _V600ThumbPainter oldDelegate) =>
      oldDelegate.specId != specId;
}
