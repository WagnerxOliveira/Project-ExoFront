import 'dart:math' as math;

import 'package:exofront_core/exofront_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../config/app_config.dart';
import '../../game/exofront_flame_game.dart';
import '../../game/render3d/render3d.dart';
import 'model_3d_preview_widget.dart';

/// AAA Categorized Holographic Command & Architecture Matrix (`v6.1.0+39`).
///
/// Replaces the loose wrapping grid with a symmetrical, clipping-free, sector-organized
/// panoramic interface showcasing crisp Blender `3.6.23` 3D PBR & HD isometric silhouettes:
/// - **Hold-`[B]` Build & Arsenal Matrix** (momentary: stays open while `[B]` is held,
///   disappears immediately upon clicking any construction card or releasing `[B]`):
///   - Top Panoramic Deck (`3 + 3 + 4 = 10` buildings, ZERO orphan rows!):
///     1. `I. ECONOMIA & BASE` (`Cristal [Z]`, `Cidadela [X]`, `Usina [C]`)
///     2. `II. DEFESA & MURALHAS` (`Muro 1×1 [K]`, `Torre [V]`, `Canhão V [L]`)
///     3. `III. MILITAR & SUPREMACIA` (`Quartel [G]`, `Fábrica [N]`, `Hangar [J]`, `ULTIMATE-Ω [U]`)
///   - Bottom Panoramic Deck (`I. APOIO & VANGUARDA` | `II. BLINDADOS & AÉREO` | `III. DRAGÕES APEX & Ω`)
/// - **Builder (`bld_*`) Selected:** Extra-spacious 3-sector 10-building Engineering Matrix.
/// - **Sovereign Hero (`hero_*`) Selected:** Structured dual-sector Architecture + Direct Invocation Matrix.
/// - **Producer Structure (`bas_*`, `bar_*`, `fac_*`, `hng_*`) Selected:** Centered uniform FIFO production deck.
/// - **Bimodal Automated Artillery (`wep_*`) Selected:** Twin glowing automated skill telemetry cards.
/// - **`ULTIMATE-Ω` Nuclear Reactor (`ult_*`) Selected:** 5-stage subterranean emergence tracker or manual `[Q]` launch console.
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
    final factionSpec = catalog.factionById(hud.localFaction);
    final selectedSpec = hud.selectedPrimarySpecId != null
        ? catalog.tryById(hud.selectedPrimarySpecId!)
        : null;
    final selectedEid = hud.selectedStructureEntityId ??
        (game.selectedEntityIds.isNotEmpty ? game.selectedEntityIds.first : null);
    final selectedSlot =
        selectedEid != null ? game.simWorld.findSlotByEntityId(selectedEid) : -1;
    final selectedUnderConst =
        selectedSlot >= 0 && game.simWorld.underConstruction[selectedSlot] != 0;

    final isCoopGroup = game.isCooperativeEngineeringSelection;
    final showContextualSelected = forceBuildMenu &&
        !isCoopGroup &&
        game.selectedEntityIds.length == 1 &&
        selectedSpec != null;

    // 1. Selected Bimodal Automated Artillery (`wep_solar_siege_colossus` & 5 counterparts)
    if ((!forceBuildMenu || showContextualSelected) &&
        selectedSpec != null &&
        selectedSpec.isBimodalArtillery &&
        !selectedUnderConst) {
      return _buildShell(
        primary: primary,
        accent: accent,
        modeBadge: 'AUTO BIMODAL • [B]',
        modeBadgeColor: const Color(0xFFFACC15),
        title: selectedSpec.name.toUpperCase(),
        subtitle: '2 Habilidades Exclusivas • Comutação Automática por Distância • Solte [B] para fechar',
        showCloseButton: !forceBuildMenu,
        child: _buildBimodalArtilleryPanel(selectedSpec, selectedSlot, primary, accent),
      );
    }

    // 2. Selected ULTIMATE-Ω Subterranean Nuclear Superweapon (`1/1 MAX`)
    if ((!forceBuildMenu || showContextualSelected) &&
        selectedSpec != null &&
        selectedSpec.isUltimateReactor) {
      return _buildShell(
        primary: primary,
        accent: accent,
        modeBadge: '1/1 MAX • [B]',
        modeBadgeColor: const Color(0xFFFF3D71),
        title: selectedSpec.name.toUpperCase(),
        subtitle: selectedUnderConst
            ? 'Emersão Subterrânea em Progresso (5 Estágios • Poço Blindado)'
            : 'Disparo Manual [Q] • Míssil 3D Teleguiado • Cratera 5.5 cél. • Solte [B] para fechar',
        showCloseButton: !forceBuildMenu,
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

    // 3. Determine Architectural & Unit Invocation Sectors by Active LMB Selection (shown while holding [B]!)
    final List<String> buildIds;
    final List<String> trainIds;
    final String modeBadge;
    final Color modeBadgeColor;
    final String title;
    final String subtitle;

    if (forceBuildMenu && isCoopGroup) {
      final hasHero = game.hasCooperativeHeroInSelection;
      final groupCount = game.selectedEntityIds.length;
      buildIds = factionBuildStructures;
      trainIds = hasHero
          ? factionSpec.sovereignSpecialTroopIds
          : const <String>[];
      modeBadge = 'COOPERATIVO ×$groupCount';
      modeBadgeColor = const Color(0xFFFACC15);
      title = hasHero
          ? 'MATRIZ COOPERATIVA — SOBERANO + CONSTRUTORES (×$groupCount)'
          : 'MATRIZ COOPERATIVA — ESQUADRÃO DE ENGENHARIA (×$groupCount)';
      subtitle = hasHero
          ? 'Construções (Economia, Defesa, Militar) & Tropas Especiais (Dragões Apex e Relíquia) • Solte [B] para fechar'
          : 'Todos os $groupCount construtores erguem estruturas & muralhas juntos • Solte [B] para fechar';
    } else if (showContextualSelected &&
        !selectedUnderConst &&
        (selectedSpec.buildsIds.isNotEmpty || selectedSpec.producesIds.isNotEmpty)) {
      buildIds = selectedSpec.buildsIds;
      trainIds = selectedSpec.isCommander
          ? factionSpec.sovereignSpecialTroopIds
          : (selectedSpec.isHarvester
              ? const <String>[]
              : selectedSpec.producesIds);
      if (selectedSpec.isCommander) {
        modeBadge = 'SEGURE [B]';
        modeBadgeColor = AppConfig.emeraldOk;
        title = '${selectedSpec.name.toUpperCase()} — CONSTRUÇÕES & TROPAS ESPECIAIS';
        subtitle =
            'Economia & Base • Defesa & Muralhas • Militar & Supremacia • Dragões Apex & Relíquia Ω • Solte [B] para fechar';
      } else if (selectedSpec.isHarvester) {
        modeBadge = 'ENGENHARIA • [B]';
        modeBadgeColor = AppConfig.cyanTactical;
        title = '${selectedSpec.name.toUpperCase()} — MATRIZ DE CONSTRUÇÃO';
        subtitle =
            'Selecione uma estrutura para fechar e erguer • Arraste Muros 1×1 colados • Solte [B] para fechar';
      } else {
        modeBadge = 'PRODUÇÃO • [B]';
        modeBadgeColor = accent;
        title = '${selectedSpec.name.toUpperCase()} — FILA DE TROPAS (ATÉ 99)';
        subtitle =
            'Clique ou [1..N] enfileira (+1) • Shift+Clique (+5) • Clique direito cancela • Solte [B] para fechar';
      }
    } else if (forceBuildMenu) {
      buildIds = factionBuildStructures;
      trainIds = factionSpec.sovereignSpecialTroopIds;
      modeBadge = 'SEGURE [B]';
      modeBadgeColor = AppConfig.emeraldOk;
      final heroTitle = catalog.byId(factionSpec.heroSpecId).name.toUpperCase();
      title = 'CONSTRUÇÕES & TROPAS ESPECIAIS — $heroTitle';
      subtitle =
          'Economia & Base • Defesa & Muralhas • Militar & Supremacia • Dragões Apex & Relíquia Ω • Solte [B] para fechar';
    } else if (selectedSpec != null &&
        !selectedUnderConst &&
        (selectedSpec.buildsIds.isNotEmpty || selectedSpec.producesIds.isNotEmpty)) {
      buildIds = selectedSpec.buildsIds;
      trainIds = selectedSpec.isCommander
          ? factionSpec.sovereignSpecialTroopIds
          : (selectedSpec.isHarvester
              ? const <String>[]
              : selectedSpec.producesIds);
      if (selectedSpec.isCommander) {
        modeBadge = 'SOBERANO';
        modeBadgeColor = const Color(0xFFFACC15);
        title = '${selectedSpec.name.toUpperCase()} — COMANDO & INVOCAÇÃO';
        subtitle = 'Estruturas, Muros 1×1 Colados, Super-Armas & Tropas/Dragões Exclusivos do Soberano';
      } else if (selectedSpec.isHarvester) {
        modeBadge = 'ENGENHARIA';
        modeBadgeColor = AppConfig.cyanTactical;
        title = '${selectedSpec.name.toUpperCase()} — MATRIZ DE CONSTRUÇÃO';
        subtitle = 'Selecione uma estrutura para erguer • Arraste com o mouse para Muros 1×1 colados sem buracos';
      } else {
        modeBadge = 'PRODUÇÃO';
        modeBadgeColor = accent;
        title = '${selectedSpec.name.toUpperCase()} — FILA DE TROPAS (ATÉ 99)';
        subtitle = 'Clique esquerdo ou [1..N] enfileira • Shift+Clique (+5) • Clique direito cancela';
      }
    } else {
      return const SizedBox.shrink();
    }

    final isDualDeck = buildIds.isNotEmpty && trainIds.isNotEmpty;
    final structCardH = compact ? 74.0 : (isDualDeck ? 108.0 : 126.0);
    final unitCardH = compact ? 72.0 : (isDualDeck ? 96.0 : 122.0);

    return _buildShell(
      primary: primary,
      accent: accent,
      modeBadge: modeBadge,
      modeBadgeColor: modeBadgeColor,
      title: title,
      subtitle: subtitle,
      showCloseButton: !forceBuildMenu,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (buildIds.isNotEmpty)
            _buildCategorizedStructureDeck(
              buildIds: buildIds,
              cardHeight: structCardH,
              primary: primary,
              accent: accent,
            ),
          if (isDualDeck) SizedBox(height: compact ? 5.0 : 8.0),
          if (trainIds.isNotEmpty)
            _buildCategorizedTroopDeck(
              trainIds: trainIds,
              isStandaloneProducer: buildIds.isEmpty,
              selectedSpec: selectedSpec,
              selectedEid: selectedEid,
              cardHeight: unitCardH,
              primary: primary,
              accent: accent,
            ),
        ],
      ),
    );
  }

  /// Organizes structures cleanly into 3 strategic framed sectors (Economy 3 | Defense 3 | Military 4 = 10).
  /// Zero orphan rows, clear visual hierarchy by strategic function & Crystal Tier.
  Widget _buildCategorizedStructureDeck({
    required List<String> buildIds,
    required double cardHeight,
    required Color primary,
    required Color accent,
  }) {
    final hotkeyById = <String, String>{};
    for (var i = 0; i < factionBuildStructures.length && i < _buildHotkeys.length; i++) {
      hotkeyById[factionBuildStructures[i]] = _buildHotkeys[i];
    }

    final economy = <GameObjectSpec>[];
    final defense = <GameObjectSpec>[];
    final military = <GameObjectSpec>[];

    for (final id in buildIds) {
      final spec = catalog.tryById(id);
      if (spec == null) continue;
      if (spec.isEnergyCrystal || spec.isMainBase || spec.id.startsWith('rea_')) {
        economy.add(spec);
      } else if (spec.isDefensiveWall ||
          spec.isBimodalArtillery ||
          spec.id.startsWith('wep_')) {
        defense.add(spec);
      } else {
        military.add(spec);
      }
    }

    // Order Defense cleanly: Wall (0c) -> Turret (1c) -> Bimodal Artillery (2c)
    defense.sort((a, b) => a.requiredCrystals.compareTo(b.requiredCrystals));

    final sectors = <(Key, String, IconData, Color, List<GameObjectSpec>)>[
      if (economy.isNotEmpty)
        (
          const Key('build_sector_economy'),
          compact ? 'I. BASE' : 'I. ECONOMIA & BASE',
          Icons.bolt_rounded,
          const Color(0xFF10B981),
          economy,
        ),
      if (defense.isNotEmpty)
        (
          const Key('build_sector_defense'),
          compact ? 'II. DEFESA' : 'II. DEFESA & MURALHAS',
          Icons.shield_rounded,
          const Color(0xFF38BDF8),
          defense,
        ),
      if (military.isNotEmpty)
        (
          const Key('build_sector_military'),
          compact ? 'III. MILITAR & Ω' : 'III. MILITAR & SUPREMACIA',
          Icons.precision_manufacturing_rounded,
          const Color(0xFFFACC15),
          military,
        ),
    ];

    final rowContent = Row(
      key: const Key('tactical_build_structures_row'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var s = 0; s < sectors.length; s++) ...[
          if (s > 0) SizedBox(width: compact ? 4.0 : 7.0),
          Expanded(
            flex: sectors[s].$5.length,
            child: _SectorBayFrame(
              key: sectors[s].$1,
              label: sectors[s].$2,
              icon: sectors[s].$3,
              tint: sectors[s].$4,
              compact: compact,
              child: Row(
                children: [
                  for (var i = 0; i < sectors[s].$5.length; i++) ...[
                    if (i > 0) SizedBox(width: compact ? 2.5 : 4.5),
                    Expanded(
                      child: _buildStructureCard(
                        spec: sectors[s].$5[i],
                        hotkey: hotkeyById[sectors[s].$5[i].id] ?? '',
                        height: cardHeight,
                        sectorTint: sectors[s].$4,
                        primary: primary,
                        accent: accent,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ],
    );

    if (compact && buildIds.length > 7) {
      return SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: SizedBox(width: math.max(maxWidth - 20.0, 680.0), child: rowContent),
      );
    }
    return rowContent;
  }

  /// Organizes trainable units / Sovereign invocations into balanced framed sectors or a centered FIFO row.
  Widget _buildCategorizedTroopDeck({
    required List<String> trainIds,
    required bool isStandaloneProducer,
    required GameObjectSpec? selectedSpec,
    required int? selectedEid,
    required double cardHeight,
    required Color primary,
    required Color accent,
  }) {
    final specs = <GameObjectSpec>[];
    for (final id in trainIds) {
      final s = catalog.tryById(id);
      if (s != null) specs.add(s);
    }

    int? resolveProducer(GameObjectSpec unit) {
      if (!forceBuildMenu &&
          selectedSpec != null &&
          selectedSpec.producesIds.contains(unit.id)) {
        return selectedEid;
      }
      return hud.commanderEntityId;
    }

    // Standalone Producer Building (Citadel, Barracks, Factory, Hangar) OR Sovereign Special Troops (2 Apex Dragons + Relic):
    final isSovereignSpecialDeck =
        !isStandaloneProducer && specs.isNotEmpty && specs.every((s) => s.isSovereignSpecialTroop);
    if (isStandaloneProducer || specs.length <= 5) {
      final tileW = isSovereignSpecialDeck
          ? (compact ? 116.0 : 186.0)
          : (compact ? 92.0 : 142.0);
      return _SectorBayFrame(
        label: isSovereignSpecialDeck
            ? (compact
                ? 'IV. DRAGÕES APEX & RELÍQUIA'
                : 'IV. TROPAS ESPECIAIS — DRAGÕES APEX & RELÍQUIA Ω')
            : (compact
                ? 'TROPAS GERÁVEIS'
                : 'UNIDADES DISPONÍVEIS PARA PRODUÇÃO (FILA FIFO)'),
        icon: isSovereignSpecialDeck
            ? Icons.auto_awesome_rounded
            : Icons.groups_rounded,
        tint: isSovereignSpecialDeck
            ? const Color(0xFFE879F9)
            : const Color(0xFFFACC15),
        compact: compact,
        child: Center(
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              key: const Key('tactical_build_troop_arsenal_row'),
              mainAxisSize: MainAxisSize.min,
              children: [
                for (var i = 0; i < specs.length; i++) ...[
                  if (i > 0) SizedBox(width: compact ? 5.0 : 8.0),
                  SizedBox(
                    width: tileW,
                    child: _buildTroopTrainCard(
                      spec: specs[i],
                      hotkey: i < 9 ? '${i + 1}' : '',
                      producerEntityId: resolveProducer(specs[i]),
                      height: cardHeight,
                      showDetailedName: true,
                      primary: primary,
                      accent: accent,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      );
    }

    // Sovereign Hero / Full [B] Matrix: split into 3 intuitive tactical classes!
    final vanguard = <GameObjectSpec>[];
    final heavyAir = <GameObjectSpec>[];
    final apexRelic = <GameObjectSpec>[];
    final hotkeyMap = <String, String>{};
    for (var i = 0; i < specs.length; i++) {
      final s = specs[i];
      if (i < 9) hotkeyMap[s.id] = '${i + 1}';
      if (s.isApexDragon || s.isUltimateWeapon) {
        apexRelic.add(s);
      } else if (s.isMachine ||
          s.category == ObjectCategory.aircraft ||
          s.id.startsWith('veh_') ||
          s.id.startsWith('air_') ||
          s.id.startsWith('elt_')) {
        heavyAir.add(s);
      } else {
        vanguard.add(s);
      }
    }

    final groups = <(String, IconData, Color, List<GameObjectSpec>)>[
      if (vanguard.isNotEmpty)
        (
          compact ? 'APOIO & VANGUARDA' : 'IV. APOIO, MONTARIA & VANGUARDA',
          Icons.directions_run_rounded,
          const Color(0xFF22D3EE),
          vanguard,
        ),
      if (heavyAir.isNotEmpty)
        (
          compact ? 'BLINDADOS & AÉREO' : 'V. BLINDADOS, MECHAS & AÉREO',
          Icons.flight_takeoff_rounded,
          const Color(0xFF60A5FA),
          heavyAir,
        ),
      if (apexRelic.isNotEmpty)
        (
          compact ? 'DRAGÕES & Ω' : 'VI. DRAGÕES APEX & RELÍQUIA Ω',
          Icons.auto_awesome_rounded,
          const Color(0xFFE879F9),
          apexRelic,
        ),
    ];

    final rowContent = Row(
      key: const Key('tactical_build_troop_arsenal_row'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var g = 0; g < groups.length; g++) ...[
          if (g > 0) SizedBox(width: compact ? 4.0 : 7.0),
          Expanded(
            flex: groups[g].$4.length,
            child: _SectorBayFrame(
              label: groups[g].$1,
              icon: groups[g].$2,
              tint: groups[g].$3,
              compact: compact,
              child: Row(
                children: [
                  for (var i = 0; i < groups[g].$4.length; i++) ...[
                    if (i > 0) SizedBox(width: compact ? 2.5 : 4.0),
                    Expanded(
                      child: _buildTroopTrainCard(
                        spec: groups[g].$4[i],
                        hotkey: hotkeyMap[groups[g].$4[i].id] ?? '',
                        producerEntityId: resolveProducer(groups[g].$4[i]),
                        height: cardHeight,
                        showDetailedName: groups[g].$4.length <= 3 && !compact,
                        primary: primary,
                        accent: accent,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ],
    );

    if (compact && specs.length > 7) {
      return SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: SizedBox(width: math.max(maxWidth - 20.0, 740.0), child: rowContent),
      );
    }
    return rowContent;
  }

  Widget _buildShell({
    required Color primary,
    required Color accent,
    required String modeBadge,
    required Color modeBadgeColor,
    required String title,
    required String subtitle,
    required bool showCloseButton,
    required Widget child,
  }) {
    final panelW = math.min(maxWidth, compact ? 780.0 : 976.0);
    return Container(
      key: const Key('tactical_arsenal_window'),
      width: panelW,
      margin: EdgeInsets.only(bottom: compact ? 4.0 : 8.0),
      constraints: BoxConstraints(maxHeight: math.max(96.0, maxHeight)),
      child: CustomPaint(
        painter: _MatrixShellPainter(
          primary: primary,
          accent: accent,
          chamfer: compact ? 10.0 : 15.0,
        ),
        child: ClipPath(
          clipper: _ChamferClipper(compact ? 10.0 : 15.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Elevated Holographic Header Strip
              Container(
                padding: EdgeInsets.symmetric(
                  horizontal: compact ? 10.0 : 14.0,
                  vertical: compact ? 4.0 : 7.0,
                ),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: <Color>[
                      primary.withValues(alpha: 0.24),
                      const Color(0xCC0A1C30),
                      accent.withValues(alpha: 0.14),
                    ],
                  ),
                  border: Border(
                    bottom: BorderSide(
                      color: primary.withValues(alpha: 0.45),
                      width: 1.1,
                    ),
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: compact ? 5.0 : 7.5,
                        vertical: compact ? 1.8 : 2.8,
                      ),
                      decoration: BoxDecoration(
                        color: modeBadgeColor.withValues(alpha: 0.18),
                        borderRadius: BorderRadius.circular(4.0),
                        border: Border.all(
                          color: modeBadgeColor.withValues(alpha: 0.90),
                          width: 1.0,
                        ),
                      ),
                      child: Text(
                        modeBadge,
                        style: AppConfig.monoStyle(
                          fontSize: compact ? 7.2 : 8.6,
                          fontWeight: FontWeight.w800,
                          color: modeBadgeColor,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ),
                    SizedBox(width: compact ? 6.0 : 9.0),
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
                              fontSize: compact ? 9.2 : 11.4,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                              letterSpacing: 0.7,
                            ),
                          ),
                          if (!compact)
                            Text(
                              subtitle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppConfig.uiStyle(
                                fontSize: 9.8,
                                color: const Color(0xFFB6C7DC),
                                letterSpacing: 0.15,
                              ),
                            ),
                        ],
                      ),
                    ),
                    if (!compact) ...[
                      _resourcePill(
                        '${hud.mana} M',
                        const Color(0xFF38BDF8),
                        Icons.water_drop_rounded,
                      ),
                      const SizedBox(width: 5.0),
                      _resourcePill(
                        '${hud.pluggedCrystals}💎',
                        const Color(0xFFFACC15),
                        null,
                      ),
                      const SizedBox(width: 5.0),
                      _resourcePill(
                        '${hud.supplyUsed}/${hud.supplyCap}',
                        const Color(0xFF34D399),
                        Icons.groups_2_rounded,
                      ),
                      const SizedBox(width: 7.0),
                    ],
                    if (showCloseButton)
                      GestureDetector(
                        key: const Key('arsenal_window_close_btn'),
                        onTap: onClose,
                        child: Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: compact ? 6.0 : 8.0,
                            vertical: compact ? 2.0 : 3.5,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xAA0A1626),
                            borderRadius: BorderRadius.circular(4.5),
                            border: Border.all(
                              color: Colors.white24,
                              width: 0.9,
                            ),
                          ),
                          child: Text(
                            compact ? '✕' : 'ESC ✕',
                            style: AppConfig.monoStyle(
                              fontSize: compact ? 8.0 : 8.4,
                              fontWeight: FontWeight.w700,
                              color: const Color(0xFFCBD5E1),
                            ),
                          ),
                        ),
                      )
                    else
                      Container(
                        key: const Key('arsenal_window_close_btn'),
                        padding: EdgeInsets.symmetric(
                          horizontal: compact ? 5.0 : 7.5,
                          vertical: compact ? 1.8 : 3.0,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0x66041410),
                          borderRadius: BorderRadius.circular(4.5),
                          border: Border.all(
                            color: AppConfig.emeraldOk.withValues(alpha: 0.45),
                          ),
                        ),
                        child: Text(
                          'SOLTE [B]',
                          style: AppConfig.monoStyle(
                            fontSize: compact ? 6.8 : 7.8,
                            fontWeight: FontWeight.w700,
                            color: AppConfig.emeraldOk,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              // Main Sector Body (scrolls smoothly only on tiny compact screens)
              Flexible(
                child: SingleChildScrollView(
                  padding: EdgeInsets.fromLTRB(
                    compact ? 6.0 : 11.0,
                    compact ? 5.0 : 9.0,
                    compact ? 6.0 : 11.0,
                    compact ? 6.0 : 10.0,
                  ),
                  child: child,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _resourcePill(String text, Color color, IconData? icon) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6.5, vertical: 2.6),
      decoration: BoxDecoration(
        color: const Color(0xB8040C17),
        borderRadius: BorderRadius.circular(5.0),
        border: Border.all(color: color.withValues(alpha: 0.45), width: 0.9),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 10.5, color: color),
            const SizedBox(width: 3.0),
          ],
          Text(
            text,
            style: AppConfig.monoStyle(
              fontSize: 8.6,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStructureCard({
    required GameObjectSpec spec,
    required String hotkey,
    required double height,
    required Color sectorTint,
    required Color primary,
    required Color accent,
  }) {
    final unlocked = game.simWorld.isSpecUnlockedForTeam(hud.localTeam, spec);
    final withinLimit = game.simWorld.canTeamBuildSpec(hud.localTeam, spec);
    final maxedUnique = spec.maxOnePerTeam &&
        !withinLimit &&
        game.simWorld.teamPluggedCrystals[hud.localTeam] >=
            spec.requiredCrystals;
    final waitingForTemple =
        !unlocked && game.simWorld.isSpecWaitingForTemple(hud.localTeam, spec);
    final canAfford = hud.mana >= spec.manaCost;
    final enabled = unlocked && withinLimit && canAfford;
    final isSpecial =
        spec.isUltimateReactor || spec.isBimodalArtillery || spec.isMainBase;
    final cardAccent = spec.isUltimateReactor
        ? const Color(0xFFFF3D71)
        : (spec.isBimodalArtillery || spec.isMainBase
            ? const Color(0xFFFACC15)
            : sectorTint);
    final isPending = game.pendingBuildSpecId == spec.id;
    final thumbSize = compact
        ? 34.0
        : (height >= 120.0 ? 60.0 : 49.0);
    final String lockHint = maxedUnique
        ? (spec.isMainBase
            ? ' • TEMPLO ÚNICO 1/1 CONCLUÍDO'
            : ' • LIMITE 1/1 ATINGIDO')
        : (waitingForTemple
            ? ' • Requer Templo (Cidadela 1/1) concluído'
            : (!unlocked ? ' • Requer ${spec.requiredCrystals}💎' : ''));

    return Tooltip(
      waitDuration: const Duration(milliseconds: 220),
      message: '${spec.name}\n'
          '${hotkey.isNotEmpty ? "Tecla [$hotkey] • " : ""}'
          'Custo: ${spec.manaCost} Mana • Requer: ${spec.requiredCrystals}💎 • '
          'HP: ${spec.maxHp}${spec.maxShield > 0 ? " / ESC: ${spec.maxShield}" : ""}'
          '${spec.isMainBase ? " • TEMPLO ÚNICO 1/1" : (spec.maxOnePerTeam ? " • LIMITE 1/1 POR TIME" : "")}'
          '$lockHint\n'
          '${spec.roleSummary}',
      child: _InteractiveMatrixTile(
        key: Key('build_menu_struct_${spec.id}'),
        height: height,
        enabled: enabled,
        selected: isPending,
        accentColor: cardAccent,
        highlightSpecial: isSpecial,
        onTap: enabled ? () => onSelectBuildStructure(spec.id) : null,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Illuminated 3D Pedestal Stage
                Expanded(
                  child: Container(
                    margin: EdgeInsets.fromLTRB(
                      compact ? 2.5 : 3.5,
                      compact ? 2.5 : 3.5,
                      compact ? 2.5 : 3.5,
                      1.5,
                    ),
                    decoration: BoxDecoration(
                      gradient: RadialGradient(
                        center: const Alignment(0.0, 0.15),
                        radius: 0.88,
                        colors: <Color>[
                          cardAccent.withValues(alpha: enabled ? 0.24 : 0.08),
                          const Color(0xCC06101E),
                        ],
                      ),
                      borderRadius: BorderRadius.circular(5.5),
                      border: Border.all(
                        color: cardAccent.withValues(alpha: enabled ? 0.28 : 0.10),
                        width: 0.7,
                      ),
                    ),
                    alignment: Alignment.center,
                    child: _ArsenalEntityThumb(
                      spec: spec,
                      size: thumbSize,
                    ),
                  ),
                ),
                // Crisp Short Category Label + Subtle Authentic Name
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 3.0),
                  child: Text(
                    _shortLabel(spec),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: AppConfig.displayStyle(
                      fontSize: compact ? 7.0 : 8.5,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.25,
                      color: isSpecial
                          ? const Color(0xFFFEF08A)
                          : (enabled ? Colors.white : const Color(0xFF94A3B8)),
                    ),
                  ),
                ),
                if (!compact)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 3.0),
                    child: Text(
                      spec.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: AppConfig.uiStyle(
                        fontSize: 6.7,
                        height: 1.05,
                        color: const Color(0xFF7D93AE),
                      ),
                    ),
                  ),
                // Bottom Cost / Lock Status Bar
                Container(
                  margin: EdgeInsets.fromLTRB(
                    compact ? 2.0 : 3.0,
                    2.0,
                    compact ? 2.0 : 3.0,
                    compact ? 2.0 : 3.0,
                  ),
                  padding: EdgeInsets.symmetric(vertical: compact ? 1.0 : 1.8),
                  decoration: BoxDecoration(
                    color: maxedUnique
                        ? const Color(0x44FACC15)
                        : (!unlocked
                            ? const Color(0x44334155)
                            : (canAfford
                                ? const Color(0x380EA5E9)
                                : const Color(0x44EF4444))),
                    borderRadius: BorderRadius.circular(3.5),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    maxedUnique
                        ? (spec.isMainBase ? 'TEMPLO 1/1' : '1/1 MAX')
                        : (waitingForTemple
                            ? (compact ? '🔒 TEMPLO' : '🔒 ERG. TEMPLO')
                            : (!unlocked
                                ? '🔒 ${spec.requiredCrystals}💎'
                                : '${spec.manaCost} M')),
                    maxLines: 1,
                    style: AppConfig.monoStyle(
                      fontSize: compact ? 6.6 : 7.8,
                      fontWeight: FontWeight.w800,
                      color: maxedUnique
                          ? const Color(0xFFFACC15)
                          : (!unlocked
                              ? const Color(0xFFFDE68A)
                              : (canAfford
                                  ? const Color(0xFF7DD3FC)
                                  : const Color(0xFFFCA5A5))),
                    ),
                  ),
                ),
              ],
            ),
            if (hotkey.isNotEmpty)
              Positioned(
                top: 3.5,
                left: 3.5,
                child: _keycapBadge(hotkey, cardAccent, compact: compact),
              ),
            if (spec.isMainBase)
              Positioned(
                top: 3.5,
                right: 3.5,
                child: _tierCornerBadge(
                  maxedUnique ? '1/1 ✓' : '1/1 TEMPLO',
                  unlocked ? const Color(0xFF34D399) : const Color(0xFFFACC15),
                  compact: compact,
                ),
              )
            else if (spec.maxOnePerTeam)
              Positioned(
                top: 3.5,
                right: 3.5,
                child: _tierCornerBadge('1/1', const Color(0xFFFACC15), compact: compact),
              )
            else if (waitingForTemple)
              Positioned(
                top: 3.5,
                right: 3.5,
                child: _tierCornerBadge(
                  'TEMPLO',
                  const Color(0xFFFBBF24),
                  compact: compact,
                ),
              )
            else if (spec.requiredCrystals > 0)
              Positioned(
                top: 3.5,
                right: 3.5,
                child: _tierCornerBadge(
                  '${spec.requiredCrystals}💎',
                  unlocked ? const Color(0xFF34D399) : const Color(0xFFFBBF24),
                  compact: compact,
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildTroopTrainCard({
    required GameObjectSpec spec,
    required String hotkey,
    required int? producerEntityId,
    required double height,
    required bool showDetailedName,
    required Color primary,
    required Color accent,
  }) {
    final unlocked = game.simWorld.isSpecUnlockedForTeam(hud.localTeam, spec);
    final waitingForTemple =
        !unlocked && game.simWorld.isSpecWaitingForTemple(hud.localTeam, spec);
    final canAfford = hud.mana >= spec.manaCost;
    final hasSupply =
        game.simWorld.canTeamReserveTroopSlot(hud.localTeam, spec);
    final enabled = unlocked && canAfford && hasSupply;
    final isDragon = spec.isApexDragon;
    final queued = hud.rightPanelProdQueueBySpecId[spec.id] ?? 0;
    final cardAccent = isDragon
        ? (spec.isRedLaserDragon
            ? const Color(0xFFFF3D71)
            : const Color(0xFFD946EF))
        : (spec.isUltimateWeapon ? const Color(0xFFFACC15) : primary);
    final thumbSize = compact
        ? 30.0
        : (height >= 115.0 ? 58.0 : 42.0);
    final String lockHint = waitingForTemple
        ? ' • Erg. Templo (Cidadela 1/1)'
        : (!unlocked ? ' • Requer: ${spec.requiredCrystals}💎' : '');

    return Tooltip(
      waitDuration: const Duration(milliseconds: 220),
      message: '${spec.name}\n'
          '${hotkey.isNotEmpty ? "Tecla [$hotkey] • " : ""}'
          '${spec.manaCost} Mana • Suprimento: ${spec.supplyCost} • Requer: ${spec.requiredCrystals}💎$lockHint\n'
          'HP: ${spec.maxHp}${spec.maxShield > 0 ? " / ESC: ${spec.maxShield}" : ""} • ATK: ${spec.attackDamage}\n'
          '${spec.roleSummary}',
      child: _InteractiveMatrixTile(
        key: Key('arsenal_train_${spec.id}'),
        height: height,
        enabled: enabled,
        selected: queued > 0,
        accentColor: queued > 0 ? const Color(0xFF10B981) : cardAccent,
        highlightSpecial: isDragon || spec.isUltimateWeapon,
        onTap: enabled
            ? () {
                if (hotkey.isNotEmpty) game.pulseHotkeyFlash(hotkey);
                final batch = HardwareKeyboard.instance.isShiftPressed ? 5 : 1;
                if (producerEntityId != null) {
                  game.queueUnitProductionOnStructure(
                    producerEntityId,
                    spec.id,
                    count: batch,
                  );
                } else {
                  game.queueUnitProduction(spec.id, count: batch);
                }
              }
            : null,
        onSecondaryTap: queued > 0
            ? () => game.cancelSelectedProduction(
                  count: HardwareKeyboard.instance.isShiftPressed ? 5 : 1,
                )
            : null,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: Container(
                    margin: EdgeInsets.fromLTRB(
                      compact ? 2.5 : 3.0,
                      compact ? 2.5 : 3.0,
                      compact ? 2.5 : 3.0,
                      1.5,
                    ),
                    decoration: BoxDecoration(
                      gradient: RadialGradient(
                        center: const Alignment(0.0, 0.12),
                        radius: 0.88,
                        colors: <Color>[
                          cardAccent.withValues(alpha: enabled ? 0.22 : 0.08),
                          const Color(0xCC060F1D),
                        ],
                      ),
                      borderRadius: BorderRadius.circular(5.0),
                    ),
                    alignment: Alignment.center,
                    child: _ArsenalEntityThumb(
                      spec: spec,
                      size: thumbSize,
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 2.5),
                  child: Text(
                    _shortLabel(spec),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: AppConfig.displayStyle(
                      fontSize: compact ? 6.6 : 7.8,
                      fontWeight: FontWeight.w800,
                      color: isDragon
                          ? const Color(0xFFF5D0FE)
                          : (enabled ? Colors.white : const Color(0xFF94A3B8)),
                    ),
                  ),
                ),
                if (showDetailedName)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 3.0),
                    child: Text(
                      spec.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 6.4,
                        height: 1.05,
                        color: Color(0xFF7D93AE),
                      ),
                    ),
                  ),
                Container(
                  margin: EdgeInsets.fromLTRB(
                    compact ? 2.0 : 2.8,
                    1.5,
                    compact ? 2.0 : 2.8,
                    compact ? 2.0 : 2.8,
                  ),
                  padding: EdgeInsets.symmetric(vertical: compact ? 0.9 : 1.5),
                  decoration: BoxDecoration(
                    color: !unlocked
                        ? const Color(0x44334155)
                        : (canAfford && hasSupply
                            ? const Color(0x340EA5E9)
                            : const Color(0x44EF4444)),
                    borderRadius: BorderRadius.circular(3.5),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    waitingForTemple
                        ? (compact ? '🔒 TEMPLO' : '🔒 ERG. TEMPLO')
                        : (!unlocked
                            ? '🔒 ${spec.requiredCrystals}💎'
                            : (!hasSupply && canAfford
                                ? 'SUP!'
                                : '${spec.manaCost} M')),
                    maxLines: 1,
                    style: AppConfig.monoStyle(
                      fontSize: compact ? 6.3 : 7.3,
                      fontWeight: FontWeight.w800,
                      color: !unlocked
                          ? const Color(0xFFFDE68A)
                          : (canAfford && hasSupply
                              ? const Color(0xFF7DD3FC)
                              : const Color(0xFFFCA5A5)),
                    ),
                  ),
                ),
              ],
            ),
            if (hotkey.isNotEmpty)
              Positioned(
                top: 3.0,
                left: 3.0,
                child: _keycapBadge(hotkey, const Color(0xFFFACC15), compact: compact),
              ),
            if (queued > 0)
              Positioned(
                top: 3.0,
                right: 3.0,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 4.5, vertical: 1.0),
                  decoration: BoxDecoration(
                    color: const Color(0xFF10B981),
                    borderRadius: BorderRadius.circular(3.5),
                  ),
                  child: Text(
                    '×$queued',
                    style: AppConfig.monoStyle(
                      fontSize: compact ? 6.6 : 7.6,
                      fontWeight: FontWeight.w900,
                      color: const Color(0xFF04130D),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _keycapBadge(String keyText, Color col, {required bool compact}) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 2.8 : 3.8,
        vertical: compact ? 0.6 : 1.0,
      ),
      decoration: BoxDecoration(
        color: const Color(0xE6040A14),
        borderRadius: BorderRadius.circular(3.2),
        border: Border.all(color: col.withValues(alpha: 0.78), width: 0.85),
        boxShadow: const <BoxShadow>[
          BoxShadow(color: Color(0x88000000), blurRadius: 2.0, offset: Offset(0, 1)),
        ],
      ),
      child: Text(
        keyText,
        style: AppConfig.monoStyle(
          fontSize: compact ? 6.2 : 7.4,
          fontWeight: FontWeight.w800,
          height: 1.0,
          color: col,
        ),
      ),
    );
  }

  Widget _tierCornerBadge(String label, Color col, {required bool compact}) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 2.2 : 3.2,
        vertical: compact ? 0.5 : 0.9,
      ),
      decoration: BoxDecoration(
        color: const Color(0xDC08101C),
        borderRadius: BorderRadius.circular(3.0),
        border: Border.all(color: col.withValues(alpha: 0.58), width: 0.75),
      ),
      child: Text(
        label,
        style: AppConfig.monoStyle(
          fontSize: compact ? 5.6 : 6.5,
          fontWeight: FontWeight.w800,
          height: 1.0,
          color: col,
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
          padding: EdgeInsets.all(compact ? 7.0 : 12.0),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: <Color>[
                highlighted
                    ? col.withValues(alpha: 0.24)
                    : const Color(0xFF0C1B2E),
                const Color(0xFF060E18),
              ],
            ),
            borderRadius: BorderRadius.circular(8.0),
            border: Border.all(
              color: col.withValues(alpha: highlighted ? 0.96 : 0.52),
              width: highlighted ? 1.8 : 1.1,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: compact ? 34.0 : 48.0,
                height: compact ? 34.0 : 48.0,
                decoration: BoxDecoration(
                  color: col.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(8.0),
                  border: Border.all(color: col, width: 1.25),
                ),
                child: Icon(icon, color: col, size: compact ? 19.0 : 26.0),
              ),
              const SizedBox(width: 10.0),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 5.0,
                            vertical: 1.2,
                          ),
                          decoration: BoxDecoration(
                            color: col.withValues(alpha: 0.22),
                            borderRadius: BorderRadius.circular(3.5),
                          ),
                          child: Text(
                            badge,
                            style: AppConfig.monoStyle(
                              fontSize: compact ? 6.8 : 7.6,
                              fontWeight: FontWeight.w800,
                              color: col,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6.0),
                        Expanded(
                          child: Text(
                            title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppConfig.displayStyle(
                              fontSize: compact ? 8.6 : 10.2,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 3.0),
                    Text(
                      stats,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: compact ? 7.2 : 8.8,
                        color: const Color(0xFFCBD5E1),
                      ),
                    ),
                    const SizedBox(height: 2.0),
                    Text(
                      status,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppConfig.monoStyle(
                        fontSize: compact ? 7.0 : 8.2,
                        fontWeight: FontWeight.w700,
                        color: highlighted ? Colors.white : col,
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

    final rangeCells = (spec.attackRangeMilliCells / 1000.0).toStringAsFixed(1);
    return Row(
      children: [
        skillCard(
          icon: Icons.vertical_align_top_rounded,
          col: primary,
          badge: 'AUTO LONGO',
          title: 'DISPARO VERTICAL ORBITAL',
          stats:
              'Alcance 4.0–$rangeCells cél. • Lock: 1.5s • Recarga: 10.0s • Dano: ${spec.attackDamage}',
          status: activeMode == 1
              ? '⚡ TRAVANDO LASER ORBITAL...'
              : (longCdSec > 0.05
                  ? 'Recarregando: ${longCdSec.toStringAsFixed(1)}s'
                  : 'PRONTO • Dispara automaticamente em alvos distantes'),
          highlighted: activeMode == 1,
        ),
        const SizedBox(width: 9.0),
        skillCard(
          icon: Icons.blur_circular_rounded,
          col: const Color(0xFFFACC15),
          badge: 'AUTO CURTO',
          title: 'BARRAGEM DE 6 BOMBAS (360°)',
          stats:
              'Perímetro ≤ 3.2 cél. • Reação: 0.6s • Recarga: 6.0s • Dano: ${spec.closeDefenseDamage}',
          status: activeMode == 2
              ? '💣 EJETANDO BOMBAS RADIAIS...'
              : (closeCdSec > 0.05
                  ? 'Recarregando: ${closeCdSec.toStringAsFixed(1)}s'
                  : 'PRONTO • Prioridade automática em inimigos próximos'),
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
      return Container(
        padding: EdgeInsets.all(compact ? 8.0 : 12.0),
        decoration: BoxDecoration(
          color: const Color(0xCC091626),
          borderRadius: BorderRadius.circular(8.0),
          border: Border.all(color: primary.withValues(alpha: 0.55)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              '$stage (${pct.toStringAsFixed(0)}%)',
              textAlign: TextAlign.center,
              style: AppConfig.displayStyle(
                fontSize: compact ? 8.8 : 10.6,
                fontWeight: FontWeight.w800,
                color: accent,
              ),
            ),
            const SizedBox(height: 7.0),
            ClipRRect(
              borderRadius: BorderRadius.circular(5.0),
              child: LinearProgressIndicator(
                value: pct / 100.0,
                minHeight: compact ? 8.0 : 12.0,
                backgroundColor: const Color(0xFF102236),
                valueColor: AlwaysStoppedAnimation<Color>(primary),
              ),
            ),
            const SizedBox(height: 5.0),
            Text(
              'Envie múltiplos Construtores ou o Soberano para acelerar a emersão (até 3.0×) • Restam ${(left / 20.0).toStringAsFixed(1)}s',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: compact ? 7.2 : 8.8,
                color: const Color(0xFF94A3B8),
              ),
            ),
          ],
        ),
      );
    }

    final cdTicks = slot >= 0 ? game.simWorld.cooldownTicks[slot] : 0;
    final locking = slot >= 0 && game.simWorld.weaponLockTicksLeft[slot] > 0;
    final lockSec = slot >= 0 ? (game.simWorld.weaponLockTicksLeft[slot] / 20.0) : 0.0;
    final cdSec = cdTicks / 20.0;
    final targeting = game.pendingIcbmReactorEntityId == entityId;
    final ready = cdTicks <= 0 && !locking && entityId > 0;

    return GestureDetector(
      key: const Key('ultimate_reactor_launch_btn'),
      onTap: ready ? () => onTriggerManualIcbm(entityId) : null,
      child: Opacity(
        opacity: ready || targeting || locking ? 1.0 : 0.62,
        child: Container(
          padding: EdgeInsets.symmetric(
            horizontal: compact ? 10.0 : 16.0,
            vertical: compact ? 8.0 : 12.0,
          ),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: targeting
                  ? const <Color>[Color(0xFF7F1D1D), Color(0xFF450A0A)]
                  : (ready
                      ? const <Color>[Color(0xFF451A03), Color(0xFF7C2D12), Color(0xFF450A0A)]
                      : const <Color>[Color(0xFF111827), Color(0xFF090E17)]),
            ),
            borderRadius: BorderRadius.circular(9.0),
            border: Border.all(
              color: targeting
                  ? const Color(0xFFFF1744)
                  : (ready ? const Color(0xFFFACC15) : Colors.white24),
              width: ready || targeting ? 1.8 : 1.0,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: compact ? 36.0 : 48.0,
                height: compact ? 36.0 : 48.0,
                decoration: BoxDecoration(
                  color: const Color(0x33FF1744),
                  borderRadius: BorderRadius.circular(8.0),
                  border: Border.all(
                    color: ready || targeting
                        ? const Color(0xFFFACC15)
                        : Colors.white30,
                  ),
                ),
                child: Icon(
                  Icons.rocket_launch_rounded,
                  color: targeting
                      ? const Color(0xFFFF8A80)
                      : (ready ? const Color(0xFFFACC15) : Colors.white54),
                  size: compact ? 20.0 : 28.0,
                ),
              ),
              const SizedBox(width: 12.0),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      targeting
                          ? 'MIRA NUCLEAR ATIVA — CLIQUE EM QUALQUER TROPA INIMIGA NO MAPA!'
                          : (locking
                              ? 'TRAVANDO LASER ÓPTICO DE LANÇAMENTO: ${lockSec.toStringAsFixed(1)}s...'
                              : (ready
                                  ? '[Q] DISPARAR MÍSSIL NUCLEAR TELEGUIADO — PRONTO'
                                  : 'RECARREGANDO OGIVA NUCLEAR: ${cdSec.toStringAsFixed(1)}s / 45.0s')),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppConfig.displayStyle(
                        fontSize: compact ? 9.0 : 11.2,
                        fontWeight: FontWeight.w900,
                        color: targeting
                            ? const Color(0xFFFFCDD2)
                            : (ready ? const Color(0xFFFEF08A) : Colors.white60),
                      ),
                    ),
                    const SizedBox(height: 2.0),
                    Text(
                      '100% Manual • Teleguiado ativo em alvos móveis • Dano 720 • Raio 6.5 cél. • Cratera 5.5 cél. • Tremor Global 1.6s',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: compact ? 7.2 : 8.9,
                        color: const Color(0xFFCBD5E1),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  static String _shortLabel(GameObjectSpec spec) {
    if (spec.isEnergyCrystal) return 'Cristal';
    if (spec.isMainBase) return 'Cidadela';
    if (spec.isDefensiveWall) return 'Muro 1×1';
    if (spec.id.startsWith('rea_')) return 'Usina';
    if (spec.id.startsWith('bar_')) return 'Quartel';
    if (spec.id.startsWith('fac_')) return 'Fábrica';
    if (spec.id.startsWith('hng_')) return 'Hangar';
    if (spec.isBimodalArtillery) return 'Canhão V';
    if (spec.isUltimateReactor) return 'ULTIMATE-Ω';
    if (spec.id.startsWith('wep_')) return 'Torre';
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
    return parts.first;
  }
}

class _SectorBayFrame extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color tint;
  final bool compact;
  final Widget child;

  const _SectorBayFrame({
    super.key,
    required this.label,
    required this.icon,
    required this.tint,
    required this.compact,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.fromLTRB(
        compact ? 3.5 : 5.5,
        compact ? 3.0 : 4.5,
        compact ? 3.5 : 5.5,
        compact ? 3.5 : 5.5,
      ),
      decoration: BoxDecoration(
        color: Color.lerp(const Color(0x9E050E1A), tint, 0.055),
        borderRadius: BorderRadius.circular(7.5),
        border: Border.all(
          color: tint.withValues(alpha: 0.34),
          width: 0.95,
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: EdgeInsets.only(
              left: 2.0,
              right: 2.0,
              bottom: compact ? 2.5 : 4.5,
            ),
            child: Row(
              children: [
                Icon(icon, size: compact ? 9.0 : 11.0, color: tint),
                const SizedBox(width: 4.0),
                Expanded(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppConfig.displayStyle(
                      fontSize: compact ? 6.6 : 7.8,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.65,
                      color: tint,
                    ),
                  ),
                ),
              ],
            ),
          ),
          child,
        ],
      ),
    );
  }
}

class _InteractiveMatrixTile extends StatefulWidget {
  final double height;
  final bool enabled;
  final bool selected;
  final Color accentColor;
  final bool highlightSpecial;
  final VoidCallback? onTap;
  final VoidCallback? onSecondaryTap;
  final Widget child;

  const _InteractiveMatrixTile({
    super.key,
    required this.height,
    required this.enabled,
    required this.selected,
    required this.accentColor,
    required this.highlightSpecial,
    required this.onTap,
    this.onSecondaryTap,
    required this.child,
  });

  @override
  State<_InteractiveMatrixTile> createState() => _InteractiveMatrixTileState();
}

class _InteractiveMatrixTileState extends State<_InteractiveMatrixTile> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final activeGlow = widget.selected || (_hovered && widget.enabled);
    return MouseRegion(
      cursor: widget.enabled
          ? SystemMouseCursors.click
          : SystemMouseCursors.basic,
      onEnter: (_) {
        if (!_hovered) setState(() => _hovered = true);
      },
      onExit: (_) {
        if (_hovered) setState(() => _hovered = false);
      },
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        onSecondaryTap: widget.onSecondaryTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 90),
          curve: Curves.easeOut,
          height: widget.height,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: <Color>[
                activeGlow
                    ? Color.lerp(const Color(0xFF102944), widget.accentColor, 0.24)!
                    : (widget.highlightSpecial
                        ? Color.lerp(const Color(0xFF18192C), widget.accentColor, 0.14)!
                        : const Color(0xFF0D2036)),
                const Color(0xFF050D18),
              ],
            ),
            borderRadius: BorderRadius.circular(6.5),
            border: Border.all(
              color: activeGlow
                  ? Colors.white.withValues(alpha: 0.92)
                  : widget.accentColor.withValues(
                      alpha: widget.enabled
                          ? (widget.highlightSpecial ? 0.85 : 0.62)
                          : 0.24,
                    ),
              width: activeGlow ? 1.55 : (widget.highlightSpecial ? 1.25 : 0.95),
            ),
            boxShadow: activeGlow
                ? <BoxShadow>[
                    BoxShadow(
                      color: widget.accentColor.withValues(alpha: 0.42),
                      blurRadius: 9.0,
                      spreadRadius: 0.5,
                    ),
                  ]
                : null,
          ),
          child: Opacity(
            opacity: widget.enabled ? 1.0 : 0.56,
            child: widget.child,
          ),
        ),
      ),
    );
  }
}

class _ChamferClipper extends CustomClipper<Path> {
  final double c;
  const _ChamferClipper(this.c);

  @override
  Path getClip(Size s) => _buildChamferPath(s, c);

  @override
  bool shouldReclip(covariant _ChamferClipper oldClipper) => oldClipper.c != c;
}

Path _buildChamferPath(Size s, double c) {
  return Path()
    ..moveTo(c, 0)
    ..lineTo(s.width - c, 0)
    ..lineTo(s.width, c)
    ..lineTo(s.width, s.height - c)
    ..lineTo(s.width - c, s.height)
    ..lineTo(c, s.height)
    ..lineTo(0, s.height - c)
    ..lineTo(0, c)
    ..close();
}

class _MatrixShellPainter extends CustomPainter {
  final Color primary;
  final Color accent;
  final double chamfer;

  const _MatrixShellPainter({
    required this.primary,
    required this.accent,
    required this.chamfer,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final path = _buildChamferPath(size, chamfer);
    final rect = Offset.zero & size;

    canvas.drawShadow(path, const Color(0xDD000000), 16.0, false);

    canvas.drawPath(
      path,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: <Color>[
            const Color(0xF2081626),
            Color.lerp(const Color(0xF5040B14), primary, 0.08)!,
          ],
        ).createShader(rect),
    );

    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.65
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[
            primary.withValues(alpha: 0.92),
            accent.withValues(alpha: 0.55),
            primary.withValues(alpha: 0.88),
          ],
        ).createShader(rect),
    );

    // Inner bright corner L-brackets for tactile holographic framing
    final brk = Paint()
      ..color = accent.withValues(alpha: 0.92)
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round;
    final len = chamfer + 14.0;
    canvas.drawLine(Offset(chamfer, 1.0), Offset(len, 1.0), brk);
    canvas.drawLine(Offset(size.width - len, 1.0), Offset(size.width - chamfer, 1.0), brk);
    canvas.drawLine(Offset(chamfer, size.height - 1.0), Offset(len, size.height - 1.0), brk);
    canvas.drawLine(
      Offset(size.width - len, size.height - 1.0),
      Offset(size.width - chamfer, size.height - 1.0),
      brk,
    );
  }

  @override
  bool shouldRepaint(covariant _MatrixShellPainter old) =>
      old.primary != primary || old.accent != accent || old.chamfer != chamfer;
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
    if (V650SolarCitadelRenderer.instance.isLoaded &&
        V650SolarCitadelRenderer.instance.hasStructure(spec.id)) {
      return CustomPaint(
        size: Size.square(size),
        painter: const _V650SolarCitadelThumbPainter(),
      );
    }
    if (V640BlenderWorldRenderer.instance.isLoaded &&
        V640BlenderWorldRenderer.instance.hasStructure(spec.id)) {
      return CustomPaint(
        size: Size.square(size),
        painter: _V640StructureThumbPainter(spec.id),
      );
    }
    if (V610BlenderProducersRenderer.instance.hasProducer(spec.id)) {
      return CustomPaint(
        size: Size.square(size),
        painter: _V610ProducerThumbPainter(spec.id),
      );
    }
    if (V600BlenderArsenalRenderer.instance.hasAny(spec.id)) {
      return CustomPaint(
        size: Size.square(size),
        painter: _V600ThumbPainter(spec.id),
      );
    }
    if (spec.isDefensiveWall) {
      return CustomPaint(
        size: Size.square(size),
        painter: _WallRampartThumbPainter(spec.faction),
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

class _V650SolarCitadelThumbPainter extends CustomPainter {
  const _V650SolarCitadelThumbPainter();

  @override
  void paint(Canvas canvas, Size size) {
    V650SolarCitadelRenderer.instance.drawIcon(
      canvas,
      bounds: Offset.zero & size,
    );
  }

  @override
  bool shouldRepaint(covariant _V650SolarCitadelThumbPainter oldDelegate) =>
      false;
}

class _V640StructureThumbPainter extends CustomPainter {
  final String specId;
  const _V640StructureThumbPainter(this.specId);

  @override
  void paint(Canvas canvas, Size size) {
    V640BlenderWorldRenderer.instance.drawV640StructureIcon(
      canvas,
      specId: specId,
      bounds: Offset.zero & size,
    );
  }

  @override
  bool shouldRepaint(covariant _V640StructureThumbPainter oldDelegate) =>
      oldDelegate.specId != specId;
}

class _V610ProducerThumbPainter extends CustomPainter {
  final String specId;
  const _V610ProducerThumbPainter(this.specId);

  @override
  void paint(Canvas canvas, Size size) {
    V610BlenderProducersRenderer.instance.drawProducerIcon(
      canvas,
      specId: specId,
      bounds: Offset.zero & size,
      active: true,
    );
  }

  @override
  bool shouldRepaint(covariant _V610ProducerThumbPainter oldDelegate) =>
      oldDelegate.specId != specId;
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

class _WallRampartThumbPainter extends CustomPainter {
  final FactionId faction;
  const _WallRampartThumbPainter(this.faction);

  @override
  void paint(Canvas canvas, Size size) {
    final primary = AppConfig.factionPrimaryColor(faction);
    final accent = AppConfig.factionAccentColor(faction);
    final r = size.width * 0.27;
    SovereignWalls3DRenderer.renderWall3D(
      canvas,
      faction: faction,
      cx: size.width * 0.50,
      cy: size.height * 0.68,
      radius: r,
      primary: primary,
      accent: accent,
      visualTime: 0.9,
      hpRatio: 1.0,
      connectMask: 3, // E + W seamless fortified rampart icon!
    );
  }

  @override
  bool shouldRepaint(covariant _WallRampartThumbPainter oldDelegate) =>
      oldDelegate.faction != faction;
}
