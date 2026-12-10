import 'dart:math' as math;

import 'package:exofront_core/exofront_core.dart';
import 'package:flutter/material.dart';

import '../../config/app_config.dart';
import '../../services/match_download_service.dart';
import 'tactical_art_icons.dart';

/// AAA Split-Screen After-Action Sovereign Command Dossier & Analytics Observatory (`v6.4.0+42`).
///
/// Features:
/// - **Simultaneous Side-by-Side Split Screen:** Displays **VITORIOSO** and **DERROTADO**
///   simultaneously with `VOCÊ` / `RIVAL` badges, Sovereign portraits, key KPIs (including
///   `DANO SOFRIDO`), unit rosters with bespoke thumbnails, and a dedicated
///   `ARMAS ESPECIAIS & PODER [Q]` breakdown (`shotsFired` + `damageDealt`).
/// - **Interactive `Ver Gráficos` Observatory (`PostMatchChartsObservatory`):** Zero-GC
///   `CustomPainter` comparative temporal curves (`Dano Causado`, `Dano Sofrido`, `Mana`,
///   `Tropas`, `Abates`, `Cristais`) with pointer scrubber tooltip (`ValueNotifier`), plus
///   grouped category bar charts (`Soberano`, `Tropas`, `Defesas`, `Especiais`).
/// - One-click `Baixar Partida` exporting `.terravein.json` (`MatchReplay` + `matchMetrics`).
/// - Guaranteed zero `RenderFlex` overflow across `1920×1080`, `1280×720`, and `800×360`.
class PostMatchDossierOverlay extends StatefulWidget {
  final MatchPostReport report;
  final GameCatalog catalog;
  final MatchReplay? replay;
  final CampaignActSpec? nextCampaignAct;
  final VoidCallback onNewBattle;
  final VoidCallback? onAdvanceCampaign;
  final VoidCallback? onWatchReplay;
  final VoidCallback onMainMenu;
  final Future<String?> Function()? onDownloadOverride;

  const PostMatchDossierOverlay({
    super.key,
    required this.report,
    required this.catalog,
    required this.replay,
    required this.onNewBattle,
    required this.onMainMenu,
    this.nextCampaignAct,
    this.onAdvanceCampaign,
    this.onWatchReplay,
    this.onDownloadOverride,
  });

  @override
  State<PostMatchDossierOverlay> createState() =>
      _PostMatchDossierOverlayState();
}

enum _TimelineMetric {
  damageDealt('Dano Causado', Color(0xFFF97316)),
  damageTaken('Dano Sofrido', Color(0xFFFF3D71)),
  mana('Mana', Color(0xFF00E5FF)),
  troops('Tropas', Color(0xFFA78BFA)),
  kills('Abates', Color(0xFF34D399)),
  crystals('Cristais', Color(0xFFFACC15));

  final String label;
  final Color accent;
  const _TimelineMetric(this.label, this.accent);
}

class _TeamSideData {
  final bool isWinner;
  final bool isLocalPlayer;
  final int teamIndex;
  final FactionId faction;
  final FactionSpec factionSpec;
  final GameObjectSpec heroSpec;
  final Color factionColor;
  final int kills;
  final int troopsKilled;
  final int damageDealt;
  final int damageTaken;
  final int structuresBuilt;
  final int crystalsPlugged;
  final int unitsTrained;
  final int peakTroops;
  final int manaCollected;
  final List<TeamSpecCombatStat> roster;
  final List<TeamSpecialWeaponStat> specialWeapons;
  final TeamDamageCategoryTotals damageCategories;

  const _TeamSideData({
    required this.isWinner,
    required this.isLocalPlayer,
    required this.teamIndex,
    required this.faction,
    required this.factionSpec,
    required this.heroSpec,
    required this.factionColor,
    required this.kills,
    required this.troopsKilled,
    required this.damageDealt,
    required this.damageTaken,
    required this.structuresBuilt,
    required this.crystalsPlugged,
    required this.unitsTrained,
    required this.peakTroops,
    required this.manaCollected,
    required this.roster,
    required this.specialWeapons,
    required this.damageCategories,
  });
}

class _PostMatchDossierOverlayState extends State<PostMatchDossierOverlay>
    with SingleTickerProviderStateMixin {
  bool _showCharts = false;
  bool _downloading = false;
  String? _downloadStatus;
  _TimelineMetric _activeMetric = _TimelineMetric.damageDealt;
  final ValueNotifier<int?> _hoverSampleIdx = ValueNotifier<int?>(null);
  late final AnimationController _entranceCtrl;

  @override
  void initState() {
    super.initState();
    _entranceCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 340),
    )..forward();
  }

  @override
  void dispose() {
    _entranceCtrl.dispose();
    _hoverSampleIdx.dispose();
    super.dispose();
  }

  static String _fmtInt(int value) {
    final neg = value < 0;
    final s = value.abs().toString();
    final buf = StringBuffer();
    for (var i = 0; i < s.length; i++) {
      final rem = s.length - i;
      if (i > 0 && rem % 3 == 0) buf.write('.');
      buf.write(s[i]);
    }
    return neg ? '-$buf' : buf.toString();
  }

  Future<void> _handleDownload() async {
    if (_downloading) return;
    setState(() {
      _downloading = true;
      _downloadStatus = null;
    });
    try {
      String? saved;
      if (widget.onDownloadOverride != null) {
        saved = await widget.onDownloadOverride!();
      } else if (widget.replay != null) {
        saved = await MatchDownloadService.downloadMatch(
          replay: widget.replay!,
          report: widget.report,
          catalog: widget.catalog,
        );
      }
      if (!mounted) return;
      setState(() {
        _downloading = false;
        _downloadStatus = saved != null
            ? 'Partida baixada com sucesso (${saved.split(RegExp(r'[/\\]')).last})'
            : 'Exportação indisponível neste dispositivo.';
      });
    } on Object {
      if (!mounted) return;
      setState(() {
        _downloading = false;
        _downloadStatus = 'Falha ao exportar arquivo da partida.';
      });
    }
  }

  _TeamSideData _buildSide({required bool local}) {
    final r = widget.report;
    final fac = local ? r.localFaction : r.enemyFaction;
    final fSpec = widget.catalog.factionById(fac);
    final hSpec = widget.catalog.byId(fSpec.heroSpecId);
    final fCol = AppConfig.factionPrimaryColor(fac);
    return _TeamSideData(
      isWinner: local ? r.won : !r.won,
      isLocalPlayer: local,
      teamIndex: local ? r.localTeam : r.enemyTeam,
      faction: fac,
      factionSpec: fSpec,
      heroSpec: hSpec,
      factionColor: fCol,
      kills: local ? r.playerKills : r.enemyKills,
      troopsKilled: local ? r.playerTroopsKilled : r.enemyTroopsKilled,
      damageDealt: local ? r.playerDamageDealt : r.enemyDamageDealt,
      damageTaken: local ? r.playerDamageTaken : r.enemyDamageTaken,
      structuresBuilt:
          local ? r.playerStructuresBuilt : r.enemyStructuresBuilt,
      crystalsPlugged:
          local ? r.playerCrystalsPlugged : r.enemyCrystalsPlugged,
      unitsTrained: local ? r.playerUnitsTrained : r.enemyUnitsTrained,
      peakTroops: local ? r.playerPeakTroops : r.enemyPeakTroops,
      manaCollected: local ? r.playerTotalMana : r.enemyTotalMana,
      roster: local ? r.playerRoster : r.enemyRoster,
      specialWeapons: local ? r.playerSpecialWeapons : r.enemySpecialWeapons,
      damageCategories:
          local ? r.playerDamageCategories : r.enemyDamageCategories,
    );
  }

  @override
  Widget build(BuildContext context) {
    final screen = MediaQuery.sizeOf(context);
    final compact = screen.height < 480 || screen.width < 780;
    final r = widget.report;
    final won = r.won;
    final themeAccent =
        won ? const Color(0xFF10B981) : const Color(0xFFFF3D71);
    final themeGold = won ? const Color(0xFFFACC15) : const Color(0xFFFF8A65);

    final playerSide = _buildSide(local: true);
    final enemySide = _buildSide(local: false);
    final winnerSide = won ? playerSide : enemySide;
    final loserSide = won ? enemySide : playerSide;

    final headline = won
        ? (r.winningCauseCode == SimulationWorld.winCauseCommanderEliminated
            ? 'SOBERANO INIMIGO ELIMINADO — VITÓRIA!'
            : 'SOBERANIA DA TERRA 3021 CONQUISTADA!')
        : (r.winningCauseCode == SimulationWorld.winCauseCommanderEliminated
            ? 'SEU SOBERANO TOMBOU EM COMBATE!'
            : 'SANTUÁRIOS PERDIDOS — DERROTA TÁTICA');

    final causeSubtitle = r.winningCauseCode ==
            SimulationWorld.winCauseCommanderEliminated
        ? (won
            ? 'O Personagem Principal rival foi derrotado. A partida encerrou imediatamente com sua hegemonia!'
            : 'A queda do Personagem Principal encerra imediatamente o conflito por decreto de Regicídio.')
        : (won
            ? 'Todas as estruturas rivais foram neutralizadas no teatro operacional.'
            : 'Sua malha estrutural foi desmantelada pelo exército adversário.');

    return Container(
      key: const Key('post_match_dossier_overlay'),
      decoration: BoxDecoration(
        gradient: RadialGradient(
          center: const Alignment(0.0, -0.35),
          radius: 1.15,
          colors: <Color>[
            themeAccent.withValues(alpha: 0.22),
            const Color(0xEB040914),
            const Color(0xF702050B),
          ],
        ),
      ),
      alignment: Alignment.center,
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 6.0 : 16.0,
        vertical: compact ? 4.0 : 12.0,
      ),
      child: AnimatedBuilder(
        animation: _entranceCtrl,
        builder: (_, child) {
          final t = Curves.easeOutCubic.transform(_entranceCtrl.value);
          return Opacity(
            opacity: 0.45 + 0.55 * t,
            child: Transform.translate(
              offset: Offset(0.0, (1.0 - t) * 10.0),
              child: child,
            ),
          );
        },
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: 1180.0,
            maxHeight:
                math.max(260.0, screen.height - (compact ? 8.0 : 24.0)),
          ),
          child: CustomPaint(
            painter: _DossierFramePainter(
              accent: themeAccent,
              gold: themeGold,
              chamfer: compact ? 10.0 : 16.0,
            ),
            child: Padding(
              padding: EdgeInsets.all(compact ? 7.0 : 13.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // 1. Heroic Panoramic Header + Ver Gráficos Toggle
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7.0,
                          vertical: 2.0,
                        ),
                        decoration: BoxDecoration(
                          color: themeAccent.withValues(alpha: 0.24),
                          borderRadius: BorderRadius.circular(5.0),
                          border: Border.all(
                            color: themeAccent.withValues(alpha: 0.85),
                          ),
                        ),
                        child: Text(
                          won ? 'VITÓRIA' : 'DERROTA',
                          style: AppConfig.displayStyle(
                            fontSize: compact ? 8.0 : 9.8,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 1.1,
                            color: themeAccent,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8.0),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              headline,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppConfig.displayStyle(
                                fontSize: compact ? 11.2 : 16.2,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 0.75,
                                color: AppConfig.textPrimary,
                              ),
                            ),
                            if (!compact)
                              Text(
                                '${r.mapName} • ${r.difficultyLabel} • $causeSubtitle',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppConfig.uiStyle(
                                  fontSize: 11.4,
                                  fontWeight: FontWeight.w500,
                                  color: themeAccent.withValues(alpha: 0.90),
                                ),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 6.0),
                      // Interactive Toggle: Dossiê <-> Observatory Charts (`Ver Gráficos`)
                      FilledButton.tonalIcon(
                        key: const Key('post_match_view_charts_button'),
                        onPressed: () =>
                            setState(() => _showCharts = !_showCharts),
                        style: FilledButton.styleFrom(
                          backgroundColor: _showCharts
                              ? themeGold.withValues(alpha: 0.25)
                              : AppConfig.cyanTactical.withValues(alpha: 0.18),
                          foregroundColor:
                              _showCharts ? themeGold : AppConfig.cyanTactical,
                          side: BorderSide(
                            color: (_showCharts
                                    ? themeGold
                                    : AppConfig.cyanTactical)
                                .withValues(alpha: 0.85),
                            width: 1.2,
                          ),
                          visualDensity: compact
                              ? VisualDensity.compact
                              : VisualDensity.standard,
                          padding: EdgeInsets.symmetric(
                            horizontal: compact ? 8.0 : 12.0,
                            vertical: compact ? 3.0 : 6.0,
                          ),
                          textStyle: AppConfig.displayStyle(
                            fontSize: compact ? 8.2 : 10.2,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        icon: Icon(
                          _showCharts
                              ? Icons.view_column_rounded
                              : Icons.show_chart_rounded,
                          size: compact ? 13.0 : 16.0,
                        ),
                        label: Text(
                          _showCharts ? 'Ver Dossiê' : 'Ver Gráficos',
                        ),
                      ),
                      const SizedBox(width: 6.0),
                      Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: compact ? 7.0 : 10.0,
                          vertical: compact ? 3.0 : 5.0,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xCC06111E),
                          borderRadius: BorderRadius.circular(8.0),
                          border: Border.all(
                            color: AppConfig.cyanTactical.withValues(alpha: 0.42),
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              '⏱ ${r.formattedDuration}',
                              style: AppConfig.displayStyle(
                                fontSize: compact ? 9.8 : 13.0,
                                fontWeight: FontWeight.w900,
                                color: themeGold,
                              ),
                            ),
                            Text(
                              'T${r.finalTick} • #${r.finalStateHashHex}',
                              style: AppConfig.monoStyle(
                                fontSize: compact ? 7.0 : 8.6,
                                color: AppConfig.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),

                  SizedBox(height: compact ? 4.0 : 8.0),
                  Container(
                    height: 1.0,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: <Color>[
                          Colors.transparent,
                          themeAccent.withValues(alpha: 0.65),
                          themeGold.withValues(alpha: 0.55),
                          Colors.transparent,
                        ],
                      ),
                    ),
                  ),
                  SizedBox(height: compact ? 4.0 : 8.0),

                  // 2. Main Interactive Area: Simultaneous Split-Screen OR Analytics Observatory
                  Expanded(
                    child: _showCharts
                        ? _PostMatchChartsObservatory(
                            report: r,
                            catalog: widget.catalog,
                            playerSide: playerSide,
                            enemySide: enemySide,
                            activeMetric: _activeMetric,
                            hoverSampleIdx: _hoverSampleIdx,
                            compact: compact,
                            fmtInt: _fmtInt,
                            onSelectMetric: (m) {
                              setState(() => _activeMetric = m);
                              _hoverSampleIdx.value = null;
                            },
                          )
                        : Row(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Expanded(
                                child: _SplitSideColumn(
                                  key: const Key('post_match_winner_column'),
                                  side: winnerSide,
                                  catalog: widget.catalog,
                                  compact: compact,
                                  fmtInt: _fmtInt,
                                ),
                              ),
                              SizedBox(width: compact ? 6.0 : 10.0),
                              Expanded(
                                child: _SplitSideColumn(
                                  key: const Key('post_match_loser_column'),
                                  side: loserSide,
                                  catalog: widget.catalog,
                                  compact: compact,
                                  fmtInt: _fmtInt,
                                ),
                              ),
                            ],
                          ),
                  ),

                  SizedBox(height: compact ? 4.0 : 8.0),

                  if (_downloadStatus != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 4.0),
                      child: Text(
                        _downloadStatus!,
                        key: const Key('download_match_status_text'),
                        textAlign: TextAlign.center,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppConfig.monoStyle(
                          fontSize: compact ? 8.2 : 9.8,
                          color: const Color(0xFF34D399),
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),

                  // 3. Action Buttons Footer
                  Wrap(
                    spacing: compact ? 5.0 : 9.0,
                    runSpacing: compact ? 4.0 : 6.0,
                    alignment: WrapAlignment.center,
                    children: [
                      if (widget.nextCampaignAct != null &&
                          widget.onAdvanceCampaign != null)
                        FilledButton.icon(
                          onPressed: widget.onAdvanceCampaign,
                          style: FilledButton.styleFrom(
                            backgroundColor: AppConfig.cyanTactical,
                            foregroundColor: const Color(0xFF06101D),
                            visualDensity: compact
                                ? VisualDensity.compact
                                : VisualDensity.standard,
                            textStyle: AppConfig.uiStyle(
                              fontSize: compact ? 9.6 : 11.6,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          icon: const Icon(Icons.skip_next_rounded, size: 16),
                          label:
                              Text('Avançar: ${widget.nextCampaignAct!.title}'),
                        ),
                      FilledButton.tonalIcon(
                        onPressed: widget.onNewBattle,
                        style: FilledButton.styleFrom(
                          backgroundColor: themeGold,
                          foregroundColor: const Color(0xFF06101D),
                          visualDensity: compact
                              ? VisualDensity.compact
                              : VisualDensity.standard,
                          textStyle: AppConfig.displayStyle(
                            fontSize: compact ? 9.0 : 11.0,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        icon: const Icon(Icons.replay_rounded, size: 15),
                        label: const Text('Nova Batalha'),
                      ),
                      if (widget.replay != null ||
                          widget.onDownloadOverride != null)
                        OutlinedButton.icon(
                          key: const Key('download_match_report_button'),
                          onPressed: _downloading ? null : _handleDownload,
                          style: OutlinedButton.styleFrom(
                            foregroundColor: const Color(0xFF34D399),
                            side: const BorderSide(
                              color: Color(0xCC34D399),
                              width: 1.25,
                            ),
                            backgroundColor: const Color(0x1E10B981),
                            visualDensity: compact
                                ? VisualDensity.compact
                                : VisualDensity.standard,
                            textStyle: AppConfig.uiStyle(
                              fontSize: compact ? 9.6 : 11.8,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          icon: _downloading
                              ? const SizedBox(
                                  width: 12,
                                  height: 12,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 1.8,
                                    color: Color(0xFF34D399),
                                  ),
                                )
                              : const Icon(Icons.download_rounded, size: 15),
                          label: const Text('Baixar Partida'),
                        ),
                      if (widget.replay != null && widget.onWatchReplay != null)
                        OutlinedButton.icon(
                          onPressed: widget.onWatchReplay,
                          style: OutlinedButton.styleFrom(
                            foregroundColor: const Color(0xFF38BDF8),
                            side: const BorderSide(
                              color: Color(0xAA38BDF8),
                              width: 1.15,
                            ),
                            backgroundColor: const Color(0x160EA5E9),
                            visualDensity: compact
                                ? VisualDensity.compact
                                : VisualDensity.standard,
                            textStyle: AppConfig.uiStyle(
                              fontSize: compact ? 9.6 : 11.8,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          icon: const Icon(Icons.movie_outlined, size: 15),
                          label: const Text('Ver Replay'),
                        ),
                      OutlinedButton.icon(
                        onPressed: widget.onMainMenu,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppConfig.textPrimary,
                          side: const BorderSide(
                            color: Color(0x6694A3B8),
                            width: 1.1,
                          ),
                          backgroundColor: const Color(0x221E293B),
                          visualDensity: compact
                              ? VisualDensity.compact
                              : VisualDensity.standard,
                          textStyle: AppConfig.uiStyle(
                            fontSize: compact ? 9.6 : 11.8,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        icon: const Icon(Icons.home_outlined, size: 15),
                        label: const Text('Menu Principal'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SplitSideColumn extends StatelessWidget {
  final _TeamSideData side;
  final GameCatalog catalog;
  final bool compact;
  final String Function(int) fmtInt;

  const _SplitSideColumn({
    super.key,
    required this.side,
    required this.catalog,
    required this.compact,
    required this.fmtInt,
  });

  @override
  Widget build(BuildContext context) {
    final badgeCol =
        side.isWinner ? const Color(0xFF10B981) : const Color(0xFFFF3D71);
    final roleCol =
        side.isLocalPlayer ? const Color(0xFF00E5FF) : const Color(0xFFF97316);

    var maxDealt = 1;
    for (final row in side.roster) {
      if (row.damageDealt > maxDealt) maxDealt = row.damageDealt;
    }

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: <Color>[
            badgeCol.withValues(alpha: 0.14),
            const Color(0xCC06111E),
          ],
        ),
        borderRadius: BorderRadius.circular(compact ? 8.0 : 12.0),
        border: Border.all(
          color: badgeCol.withValues(alpha: side.isWinner ? 0.65 : 0.45),
          width: side.isWinner ? 1.45 : 1.1,
        ),
      ),
      padding: EdgeInsets.all(compact ? 6.0 : 10.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Side Outcome + Player/Rival Sovereign Header
          Row(
            children: [
              Container(
                width: compact ? 28.0 : 38.0,
                height: compact ? 28.0 : 38.0,
                padding: const EdgeInsets.all(2.0),
                decoration: BoxDecoration(
                  color: const Color(0xFF0A1828),
                  borderRadius: BorderRadius.circular(8.0),
                  border: Border.all(
                    color: side.factionColor.withValues(alpha: 0.85),
                  ),
                ),
                child: BespokeTroopIconWidget(
                  spec: side.heroSpec,
                  size: compact ? 22.0 : 32.0,
                ),
              ),
              const SizedBox(width: 7.0),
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
                            vertical: 1.0,
                          ),
                          decoration: BoxDecoration(
                            color: badgeCol.withValues(alpha: 0.24),
                            borderRadius: BorderRadius.circular(4.0),
                            border: Border.all(
                              color: badgeCol.withValues(alpha: 0.85),
                            ),
                          ),
                          child: Text(
                            side.isWinner ? 'VITORIOSO' : 'DERROTADO',
                            style: AppConfig.displayStyle(
                              fontSize: compact ? 6.8 : 8.2,
                              fontWeight: FontWeight.w900,
                              color: badgeCol,
                            ),
                          ),
                        ),
                        const SizedBox(width: 4.0),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 5.0,
                            vertical: 1.0,
                          ),
                          decoration: BoxDecoration(
                            color: roleCol.withValues(alpha: 0.22),
                            borderRadius: BorderRadius.circular(4.0),
                            border: Border.all(
                              color: roleCol.withValues(alpha: 0.78),
                            ),
                          ),
                          child: Text(
                            side.isLocalPlayer ? 'VOCÊ' : 'RIVAL',
                            style: AppConfig.monoStyle(
                              fontSize: compact ? 6.6 : 7.8,
                              fontWeight: FontWeight.w800,
                              color: roleCol,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2.0),
                    Text(
                      '${side.heroSpec.name} • ${side.factionSpec.name}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppConfig.displayStyle(
                        fontSize: compact ? 9.2 : 11.8,
                        fontWeight: FontWeight.w800,
                        color: AppConfig.textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          SizedBox(height: compact ? 4.0 : 7.0),

          // Scrollable Per-Side Metrics, Special Weapons & Detailed Roster
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // 6 Side KPI Mini-Tiles (3 columns x 2 rows)
                  LayoutBuilder(
                    builder: (_, box) {
                      final cols = box.maxWidth >= 240 ? 3 : 2;
                      final gap = compact ? 3.5 : 5.0;
                      final tileW =
                          (box.maxWidth - gap * (cols - 1)) / cols;
                      return Wrap(
                        spacing: gap,
                        runSpacing: gap,
                        children: [
                          _SideKpiMiniTile(
                            width: tileW,
                            compact: compact,
                            label: 'DANO CAUSADO',
                            value: fmtInt(side.damageDealt),
                            accent: const Color(0xFFF97316),
                          ),
                          _SideKpiMiniTile(
                            width: tileW,
                            compact: compact,
                            label: 'DANO SOFRIDO',
                            value: fmtInt(side.damageTaken),
                            accent: const Color(0xFFFF3D71),
                          ),
                          _SideKpiMiniTile(
                            width: tileW,
                            compact: compact,
                            label: 'ABATES',
                            value: '${side.kills}',
                            sub: 'Tropas ${side.troopsKilled}',
                            accent: const Color(0xFF34D399),
                          ),
                          _SideKpiMiniTile(
                            width: tileW,
                            compact: compact,
                            label: 'CONSTRUÇÕES',
                            value: '${side.structuresBuilt}',
                            accent: const Color(0xFF38BDF8),
                          ),
                          _SideKpiMiniTile(
                            width: tileW,
                            compact: compact,
                            label: 'CRISTAIS',
                            value: '${side.crystalsPlugged}',
                            accent: const Color(0xFF00E5FF),
                          ),
                          _SideKpiMiniTile(
                            width: tileW,
                            compact: compact,
                            label: 'TROPAS • MANA',
                            value: '${side.unitsTrained} (${side.peakTroops}/99)',
                            sub: 'Mana ${fmtInt(side.manaCollected)}',
                            accent: const Color(0xFFA78BFA),
                          ),
                        ],
                      );
                    },
                  ),

                  SizedBox(height: compact ? 5.0 : 8.0),

                  // Dedicated Special Weapons & Sovereign [Q] Power Breakdown
                  Text(
                    'ARMAS ESPECIAIS & PODER [Q]',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppConfig.displayStyle(
                      fontSize: compact ? 7.6 : 9.2,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.6,
                      color: const Color(0xFFFACC15),
                    ),
                  ),
                  SizedBox(height: compact ? 3.0 : 4.0),
                  Container(
                    padding: EdgeInsets.all(compact ? 4.0 : 6.0),
                    decoration: BoxDecoration(
                      color: const Color(0xA6050D1A),
                      borderRadius: BorderRadius.circular(7.0),
                      border: Border.all(
                        color: const Color(0x4DFACC15),
                      ),
                    ),
                    child: side.specialWeapons.isEmpty
                        ? Text(
                            'Nenhum disparo especial registrado nesta partida.',
                            style: AppConfig.uiStyle(
                              fontSize: compact ? 8.8 : 10.2,
                              color: AppConfig.textMuted,
                            ),
                          )
                        : Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              for (var i = 0;
                                  i < side.specialWeapons.length;
                                  i++) ...[
                                if (i > 0)
                                  const Divider(
                                    height: 6.0,
                                    thickness: 0.5,
                                    color: Colors.white12,
                                  ),
                                _SpecialWeaponRow(
                                  stat: side.specialWeapons[i],
                                  spec: catalog
                                      .tryById(side.specialWeapons[i].specId),
                                  accent: side.factionColor,
                                  compact: compact,
                                  fmtInt: fmtInt,
                                ),
                              ],
                            ],
                          ),
                  ),

                  SizedBox(height: compact ? 5.0 : 8.0),

                  // Detailed Per-Unit / Tower Roster
                  Text(
                    'TROPAS, ESTRUTURAS & CARACTERÍSTICAS',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppConfig.displayStyle(
                      fontSize: compact ? 7.6 : 9.2,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.6,
                      color: AppConfig.cyanTactical,
                    ),
                  ),
                  SizedBox(height: compact ? 3.0 : 4.0),
                  Container(
                    padding: EdgeInsets.all(compact ? 4.0 : 6.0),
                    decoration: BoxDecoration(
                      color: const Color(0x9E050E1B),
                      borderRadius: BorderRadius.circular(8.0),
                      border: Border.all(
                        color: side.factionColor.withValues(alpha: 0.30),
                      ),
                    ),
                    child: side.roster.isEmpty
                        ? Padding(
                            padding: const EdgeInsets.symmetric(vertical: 8.0),
                            child: Text(
                              'Nenhuma unidade registrada deste lado.',
                              textAlign: TextAlign.center,
                              style: AppConfig.uiStyle(
                                fontSize: compact ? 9.0 : 10.6,
                                color: AppConfig.textMuted,
                              ),
                            ),
                          )
                        : Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              for (var i = 0; i < side.roster.length; i++) ...[
                                if (i > 0)
                                  Divider(
                                    height: compact ? 5.0 : 7.0,
                                    thickness: 0.5,
                                    color: Colors.white10,
                                  ),
                                _RosterStatRow(
                                  stat: side.roster[i],
                                  spec: catalog.tryById(side.roster[i].specId),
                                  maxDamage: maxDealt,
                                  accent: side.factionColor,
                                  compact: compact,
                                  fmtInt: fmtInt,
                                ),
                              ],
                            ],
                          ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SideKpiMiniTile extends StatelessWidget {
  final double width;
  final bool compact;
  final String label;
  final String value;
  final String? sub;
  final Color accent;

  const _SideKpiMiniTile({
    required this.width,
    required this.compact,
    required this.label,
    required this.value,
    this.sub,
    required this.accent,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 4.5 : 7.0,
        vertical: compact ? 3.5 : 5.5,
      ),
      decoration: BoxDecoration(
        color: const Color(0xB8081424),
        borderRadius: BorderRadius.circular(6.0),
        border: Border.all(color: accent.withValues(alpha: 0.36), width: 0.9),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppConfig.monoStyle(
              fontSize: compact ? 6.2 : 7.2,
              fontWeight: FontWeight.w700,
              color: AppConfig.textMuted,
            ),
          ),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppConfig.displayStyle(
              fontSize: compact ? 8.8 : 11.4,
              fontWeight: FontWeight.w900,
              color: accent,
            ),
          ),
          if (sub != null)
            Text(
              sub!,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppConfig.monoStyle(
                fontSize: compact ? 6.0 : 7.0,
                color: AppConfig.textMuted,
              ),
            ),
        ],
      ),
    );
  }
}

class _SpecialWeaponRow extends StatelessWidget {
  final TeamSpecialWeaponStat stat;
  final GameObjectSpec? spec;
  final Color accent;
  final bool compact;
  final String Function(int) fmtInt;

  const _SpecialWeaponRow({
    required this.stat,
    required this.spec,
    required this.accent,
    required this.compact,
    required this.fmtInt,
  });

  @override
  Widget build(BuildContext context) {
    final s = spec;
    return Row(
      children: [
        Container(
          width: compact ? 22.0 : 28.0,
          height: compact ? 22.0 : 28.0,
          padding: const EdgeInsets.all(2.0),
          decoration: BoxDecoration(
            color: const Color(0xFF0A192B),
            borderRadius: BorderRadius.circular(5.0),
            border: Border.all(
              color: const Color(0xFFFACC15).withValues(alpha: 0.55),
            ),
          ),
          child: s != null
              ? (s.isStructure
                  ? BespokeStructureIconWidget(
                      spec: s,
                      size: compact ? 16.0 : 22.0,
                    )
                  : BespokeTroopIconWidget(
                      spec: s,
                      size: compact ? 16.0 : 22.0,
                    ))
              : const Icon(
                  Icons.auto_awesome,
                  size: 14,
                  color: Color(0xFFFACC15),
                ),
        ),
        const SizedBox(width: 6.0),
        Expanded(
          child: Text(
            stat.label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppConfig.uiStyle(
              fontSize: compact ? 9.0 : 10.8,
              fontWeight: FontWeight.w700,
              color: AppConfig.textPrimary,
            ),
          ),
        ),
        const SizedBox(width: 6.0),
        Text(
          '${stat.shotsFired}×',
          style: AppConfig.monoStyle(
            fontSize: compact ? 8.0 : 9.4,
            fontWeight: FontWeight.w700,
            color: AppConfig.cyanTactical,
          ),
        ),
        const SizedBox(width: 8.0),
        Text(
          '${fmtInt(stat.damageDealt)} DANO',
          style: AppConfig.monoStyle(
            fontSize: compact ? 8.0 : 9.4,
            fontWeight: FontWeight.w800,
            color: const Color(0xFFFACC15),
          ),
        ),
      ],
    );
  }
}

class _RosterStatRow extends StatelessWidget {
  final TeamSpecCombatStat stat;
  final GameObjectSpec? spec;
  final int maxDamage;
  final Color accent;
  final bool compact;
  final String Function(int) fmtInt;

  const _RosterStatRow({
    required this.stat,
    required this.spec,
    required this.maxDamage,
    required this.accent,
    required this.compact,
    required this.fmtInt,
  });

  @override
  Widget build(BuildContext context) {
    final s = spec;
    final dmgFrac =
        (stat.damageDealt / math.max(1, maxDamage)).clamp(0.0, 1.0);
    final rangeStr =
        s != null ? (s.attackRangeMilliCells / 1000.0).toStringAsFixed(1) : '-';
    final totalCount =
        stat.trainedCount > 0 ? stat.trainedCount : stat.aliveCount;
    return Row(
      children: [
        Container(
          width: compact ? 24.0 : 32.0,
          height: compact ? 24.0 : 32.0,
          padding: const EdgeInsets.all(2.0),
          decoration: BoxDecoration(
            color: const Color(0xFF0A192B),
            borderRadius: BorderRadius.circular(5.0),
            border: Border.all(color: accent.withValues(alpha: 0.48)),
          ),
          child: s != null
              ? (s.isStructure
                  ? BespokeStructureIconWidget(
                      spec: s,
                      size: compact ? 18.0 : 26.0,
                    )
                  : BespokeTroopIconWidget(
                      spec: s,
                      size: compact ? 18.0 : 26.0,
                    ))
              : Icon(Icons.shield_outlined, size: 14, color: accent),
        ),
        const SizedBox(width: 6.0),
        Expanded(
          flex: 5,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                s?.name ?? stat.specId,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppConfig.uiStyle(
                  fontSize: compact ? 9.0 : 11.2,
                  fontWeight: FontWeight.w700,
                  color: AppConfig.textPrimary,
                ),
              ),
              if (s != null)
                Text(
                  'HP ${s.maxHp} • ESC ${s.maxShield} • ATK ${s.attackDamage} • ARM ${s.armor} • ALC $rangeStr',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppConfig.monoStyle(
                    fontSize: compact ? 6.4 : 7.8,
                    color: AppConfig.textMuted,
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(width: 4.0),
        SizedBox(
          width: compact ? 26.0 : 36.0,
          child: _miniMetric(
            'QTD',
            '$totalCount',
            const Color(0xFFE2E8F0),
            compact,
          ),
        ),
        SizedBox(
          width: compact ? 30.0 : 40.0,
          child: _miniMetric(
            'ABAT',
            '${stat.killsCount}',
            const Color(0xFF34D399),
            compact,
          ),
        ),
        Expanded(
          flex: 3,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '${fmtInt(stat.damageDealt)} / -${fmtInt(stat.damageTaken)}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppConfig.monoStyle(
                  fontSize: compact ? 6.8 : 8.2,
                  fontWeight: FontWeight.w700,
                  color: const Color(0xFFFACC15),
                ),
              ),
              const SizedBox(height: 2.5),
              ClipRRect(
                borderRadius: BorderRadius.circular(2.0),
                child: Container(
                  height: 3.5,
                  color: Colors.white10,
                  alignment: Alignment.centerLeft,
                  child: FractionallySizedBox(
                    widthFactor: dmgFrac,
                    child: Container(color: accent),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _miniMetric(String label, String val, Color col, bool compact) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          maxLines: 1,
          style: AppConfig.monoStyle(
            fontSize: compact ? 5.6 : 6.6,
            color: AppConfig.textMuted,
          ),
        ),
        Text(
          val,
          maxLines: 1,
          style: AppConfig.monoStyle(
            fontSize: compact ? 7.8 : 9.8,
            fontWeight: FontWeight.w800,
            color: col,
          ),
        ),
      ],
    );
  }
}

/// Interactive Zero-GC `Ver Gráficos` Analytics Observatory comparing temporal curves
/// and damage pillars (`Soberano`, `Tropas`, `Defesas`, `Especiais`).
class _PostMatchChartsObservatory extends StatelessWidget {
  final MatchPostReport report;
  final GameCatalog catalog;
  final _TeamSideData playerSide;
  final _TeamSideData enemySide;
  final _TimelineMetric activeMetric;
  final ValueNotifier<int?> hoverSampleIdx;
  final bool compact;
  final String Function(int) fmtInt;
  final ValueChanged<_TimelineMetric> onSelectMetric;

  const _PostMatchChartsObservatory({
    required this.report,
    required this.catalog,
    required this.playerSide,
    required this.enemySide,
    required this.activeMetric,
    required this.hoverSampleIdx,
    required this.compact,
    required this.fmtInt,
    required this.onSelectMetric,
  });

  List<MatchTimelineSample> _effectiveSamples() {
    if (report.timelineSamples.length >= 2) {
      return report.timelineSamples;
    }
    return <MatchTimelineSample>[
      const MatchTimelineSample(
        tick: 0,
        damageDealt0: 0,
        damageDealt1: 0,
        damageTaken0: 0,
        damageTaken1: 0,
        mana0: 480,
        mana1: 480,
        troops0: 2,
        troops1: 2,
        kills0: 0,
        kills1: 0,
        crystals0: 0,
        crystals1: 0,
      ),
      if (report.timelineSamples.isNotEmpty)
        report.timelineSamples.last
      else
        MatchTimelineSample(
          tick: math.max(1, report.finalTick),
          damageDealt0: report.localTeam == 0
              ? report.playerDamageDealt
              : report.enemyDamageDealt,
          damageDealt1: report.localTeam == 0
              ? report.enemyDamageDealt
              : report.playerDamageDealt,
          damageTaken0: report.localTeam == 0
              ? report.playerDamageTaken
              : report.enemyDamageTaken,
          damageTaken1: report.localTeam == 0
              ? report.enemyDamageTaken
              : report.playerDamageTaken,
          mana0: report.localTeam == 0
              ? report.playerTotalMana
              : report.enemyTotalMana,
          mana1: report.localTeam == 0
              ? report.enemyTotalMana
              : report.playerTotalMana,
          troops0: report.localTeam == 0
              ? report.playerPeakTroops
              : report.enemyPeakTroops,
          troops1: report.localTeam == 0
              ? report.enemyPeakTroops
              : report.playerPeakTroops,
          kills0:
              report.localTeam == 0 ? report.playerKills : report.enemyKills,
          kills1:
              report.localTeam == 0 ? report.enemyKills : report.playerKills,
          crystals0: report.localTeam == 0
              ? report.playerCrystalsPlugged
              : report.enemyCrystalsPlugged,
          crystals1: report.localTeam == 0
              ? report.enemyCrystalsPlugged
              : report.playerCrystalsPlugged,
        ),
    ];
  }

  static int _metricVal(MatchTimelineSample s, int team, _TimelineMetric m) {
    final t0 = team == 0;
    return switch (m) {
      _TimelineMetric.damageDealt => t0 ? s.damageDealt0 : s.damageDealt1,
      _TimelineMetric.damageTaken => t0 ? s.damageTaken0 : s.damageTaken1,
      _TimelineMetric.mana => t0 ? s.mana0 : s.mana1,
      _TimelineMetric.troops => t0 ? s.troops0 : s.troops1,
      _TimelineMetric.kills => t0 ? s.kills0 : s.kills1,
      _TimelineMetric.crystals => t0 ? s.crystals0 : s.crystals1,
    };
  }

  @override
  Widget build(BuildContext context) {
    final samples = _effectiveSamples();
    final pTeam = playerSide.teamIndex;
    final eTeam = enemySide.teamIndex;
    final pCol = playerSide.factionColor;
    final eCol = enemySide.factionColor;

    final pCat = playerSide.damageCategories;
    final eCat = enemySide.damageCategories;
    final catMax = math.max(
      1,
      [
        pCat.byHero,
        pCat.byTroops,
        pCat.byDefense,
        pCat.bySpecial,
        eCat.byHero,
        eCat.byTroops,
        eCat.byDefense,
        eCat.bySpecial,
      ].reduce(math.max),
    );

    return Container(
      key: const Key('post_match_charts_observatory'),
      decoration: BoxDecoration(
        color: const Color(0xB806111E),
        borderRadius: BorderRadius.circular(10.0),
        border: Border.all(
          color: AppConfig.cyanTactical.withValues(alpha: 0.42),
        ),
      ),
      padding: EdgeInsets.all(compact ? 6.0 : 10.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Top Metric Selector Chips + Legend
          Wrap(
            spacing: compact ? 4.0 : 6.0,
            runSpacing: 4.0,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              for (final m in _TimelineMetric.values)
                ChoiceChip(
                  label: Text(
                    m.label,
                    style: AppConfig.monoStyle(
                      fontSize: compact ? 7.2 : 8.8,
                      fontWeight: FontWeight.w800,
                      color: m == activeMetric
                          ? const Color(0xFF040A12)
                          : AppConfig.textPrimary,
                    ),
                  ),
                  selected: m == activeMetric,
                  selectedColor: m.accent,
                  backgroundColor: const Color(0xFF0A192B),
                  visualDensity: VisualDensity.compact,
                  materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  padding: EdgeInsets.symmetric(
                    horizontal: compact ? 4.0 : 6.0,
                    vertical: 0,
                  ),
                  onSelected: (_) => onSelectMetric(m),
                ),
            ],
          ),
          SizedBox(height: compact ? 5.0 : 8.0),
          // Split Temporal Curve (left) + Category Damage Breakdown Bars (right)
          Expanded(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Left: Interactive Temporal Multi-Line Curve
                Expanded(
                  flex: 3,
                  child: LayoutBuilder(
                    builder: (_, chartBox) {
                      void updateScrubber(Offset localPos) {
                        if (samples.isEmpty || chartBox.maxWidth <= 32.0) {
                          return;
                        }
                        const padL = 42.0;
                        const padR = 14.0;
                        final plotW = math.max(1.0, chartBox.maxWidth - padL - padR);
                        final frac =
                            ((localPos.dx - padL) / plotW).clamp(0.0, 1.0);
                        final idx = (frac * (samples.length - 1))
                            .round()
                            .clamp(0, samples.length - 1);
                        hoverSampleIdx.value = idx;
                      }

                      return MouseRegion(
                        onHover: (ev) => updateScrubber(ev.localPosition),
                        onExit: (_) => hoverSampleIdx.value = null,
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTapDown: (d) => updateScrubber(d.localPosition),
                          onHorizontalDragUpdate: (d) =>
                              updateScrubber(d.localPosition),
                          child: Container(
                            decoration: BoxDecoration(
                              color: const Color(0xCC040B15),
                              borderRadius: BorderRadius.circular(8.0),
                              border: Border.all(
                                color: Colors.white12,
                              ),
                            ),
                            padding: const EdgeInsets.all(6.0),
                            child: Stack(
                              children: [
                                Positioned.fill(
                                  child: CustomPaint(
                                    painter: _TimelineCurvePainter(
                                      samples: samples,
                                      metric: activeMetric,
                                      playerTeam: pTeam,
                                      enemyTeam: eTeam,
                                      playerColor: pCol,
                                      enemyColor: eCol,
                                      hoverSampleIdx: hoverSampleIdx,
                                      compact: compact,
                                      valueGetter: _metricVal,
                                    ),
                                  ),
                                ),
                                Positioned(
                                  top: 2,
                                  right: 4,
                                  child: ValueListenableBuilder<int?>(
                                    valueListenable: hoverSampleIdx,
                                    builder: (_, idx, _) {
                                      final i = (idx ?? samples.length - 1)
                                          .clamp(0, samples.length - 1);
                                      final smp = samples[i];
                                      final pv =
                                          _metricVal(smp, pTeam, activeMetric);
                                      final ev =
                                          _metricVal(smp, eTeam, activeMetric);
                                      final sec = smp.tick ~/
                                          SimulationWorld.ticksPerSecond;
                                      final tLabel =
                                          '${(sec ~/ 60).toString().padLeft(2, '0')}:${(sec % 60).toString().padLeft(2, '0')}';
                                      return Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 7.0,
                                          vertical: 3.0,
                                        ),
                                        decoration: BoxDecoration(
                                          color: const Color(0xD9050F1D),
                                          borderRadius:
                                              BorderRadius.circular(5.0),
                                          border: Border.all(
                                            color: activeMetric.accent
                                                .withValues(alpha: 0.65),
                                          ),
                                        ),
                                        child: Text(
                                          '$tLabel · VOCÊ ${fmtInt(pv)} × RIVAL ${fmtInt(ev)}',
                                          style: AppConfig.monoStyle(
                                            fontSize: compact ? 7.0 : 8.4,
                                            fontWeight: FontWeight.w800,
                                            color: AppConfig.textPrimary,
                                          ),
                                        ),
                                      );
                                    },
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),

                SizedBox(width: compact ? 6.0 : 10.0),

                // Right: Damage Pillars Breakdown (`Soberano`, `Tropas`, `Defesas`, `Especiais`)
                Expanded(
                  flex: 2,
                  child: Container(
                    decoration: BoxDecoration(
                      color: const Color(0xCC040B15),
                      borderRadius: BorderRadius.circular(8.0),
                      border: Border.all(color: Colors.white12),
                    ),
                    padding: EdgeInsets.all(compact ? 6.0 : 10.0),
                    child: SingleChildScrollView(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'DANO POR PILAR TÁTICO',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppConfig.displayStyle(
                              fontSize: compact ? 7.8 : 9.4,
                              fontWeight: FontWeight.w800,
                              color: AppConfig.amberCore,
                            ),
                          ),
                          SizedBox(height: compact ? 4.0 : 8.0),
                          _CategoryPairBar(
                            label: 'Soberano',
                            playerVal: pCat.byHero,
                            enemyVal: eCat.byHero,
                            maxVal: catMax,
                            playerCol: pCol,
                            enemyCol: eCol,
                            compact: compact,
                            fmtInt: fmtInt,
                          ),
                          _CategoryPairBar(
                            label: 'Tropas',
                            playerVal: pCat.byTroops,
                            enemyVal: eCat.byTroops,
                            maxVal: catMax,
                            playerCol: pCol,
                            enemyCol: eCol,
                            compact: compact,
                            fmtInt: fmtInt,
                          ),
                          _CategoryPairBar(
                            label: 'Defesas',
                            playerVal: pCat.byDefense,
                            enemyVal: eCat.byDefense,
                            maxVal: catMax,
                            playerCol: pCol,
                            enemyCol: eCol,
                            compact: compact,
                            fmtInt: fmtInt,
                          ),
                          _CategoryPairBar(
                            label: 'Especiais',
                            playerVal: pCat.bySpecial,
                            enemyVal: eCat.bySpecial,
                            maxVal: catMax,
                            playerCol: pCol,
                            enemyCol: eCol,
                            compact: compact,
                            fmtInt: fmtInt,
                          ),
                        ],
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

class _CategoryPairBar extends StatelessWidget {
  final String label;
  final int playerVal;
  final int enemyVal;
  final int maxVal;
  final Color playerCol;
  final Color enemyCol;
  final bool compact;
  final String Function(int) fmtInt;

  const _CategoryPairBar({
    required this.label,
    required this.playerVal,
    required this.enemyVal,
    required this.maxVal,
    required this.playerCol,
    required this.enemyCol,
    required this.compact,
    required this.fmtInt,
  });

  @override
  Widget build(BuildContext context) {
    final pFrac = (playerVal / math.max(1, maxVal)).clamp(0.0, 1.0);
    final eFrac = (enemyVal / math.max(1, maxVal)).clamp(0.0, 1.0);
    return Padding(
      padding: EdgeInsets.only(bottom: compact ? 4.0 : 8.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppConfig.uiStyle(
                    fontSize: compact ? 8.8 : 10.6,
                    fontWeight: FontWeight.w700,
                    color: AppConfig.textPrimary,
                  ),
                ),
              ),
              Text(
                '${fmtInt(playerVal)} × ${fmtInt(enemyVal)}',
                style: AppConfig.monoStyle(
                  fontSize: compact ? 7.2 : 8.6,
                  color: AppConfig.textMuted,
                ),
              ),
            ],
          ),
          const SizedBox(height: 3.0),
          _singleBar(pFrac, playerCol, compact ? 4.5 : 6.0),
          const SizedBox(height: 2.0),
          _singleBar(eFrac, enemyCol.withValues(alpha: 0.85), compact ? 4.5 : 6.0),
        ],
      ),
    );
  }

  Widget _singleBar(double frac, Color col, double h) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(2.5),
      child: Container(
        height: h,
        color: Colors.white10,
        alignment: Alignment.centerLeft,
        child: FractionallySizedBox(
          widthFactor: frac,
          child: Container(color: col),
        ),
      ),
    );
  }
}

class _TimelineCurvePainter extends CustomPainter {
  final List<MatchTimelineSample> samples;
  final _TimelineMetric metric;
  final int playerTeam;
  final int enemyTeam;
  final Color playerColor;
  final Color enemyColor;
  final ValueNotifier<int?> hoverSampleIdx;
  final bool compact;
  final int Function(MatchTimelineSample, int, _TimelineMetric) valueGetter;

  _TimelineCurvePainter({
    required this.samples,
    required this.metric,
    required this.playerTeam,
    required this.enemyTeam,
    required this.playerColor,
    required this.enemyColor,
    required this.hoverSampleIdx,
    required this.compact,
    required this.valueGetter,
  }) : super(repaint: hoverSampleIdx);

  @override
  void paint(Canvas canvas, Size size) {
    if (samples.isEmpty || size.width < 60 || size.height < 50) return;

    const padL = 40.0;
    const padR = 12.0;
    const padT = 24.0;
    const padB = 18.0;
    final plotW = math.max(10.0, size.width - padL - padR);
    final plotH = math.max(10.0, size.height - padT - padB);

    var maxV = 1;
    for (final s in samples) {
      final pv = valueGetter(s, playerTeam, metric);
      final ev = valueGetter(s, enemyTeam, metric);
      if (pv > maxV) maxV = pv;
      if (ev > maxV) maxV = ev;
    }

    final gridPaint = Paint()
      ..color = Colors.white12
      ..strokeWidth = 0.8;
    for (var g = 0; g <= 3; g++) {
      final gy = padT + (plotH * g) / 3.0;
      canvas.drawLine(Offset(padL, gy), Offset(padL + plotW, gy), gridPaint);
      final yVal = ((maxV * (3 - g)) / 3.0).round();
      final lbl = yVal >= 1000
          ? '${(yVal / 1000.0).toStringAsFixed(1)}K'
          : '$yVal';
      final tp = TextPainter(
        text: TextSpan(
          text: lbl,
          style: AppConfig.monoStyle(
            fontSize: compact ? 6.8 : 7.8,
            color: AppConfig.textMuted,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(padL - tp.width - 4.0, gy - tp.height * 0.5));
      tp.dispose();
    }

    void drawSeries(int team, Color col, {required bool isPlayer}) {
      final path = Path();
      final fill = Path();
      for (var i = 0; i < samples.length; i++) {
        final frac =
            samples.length == 1 ? 0.5 : (i / (samples.length - 1));
        final px = padL + frac * plotW;
        final val = valueGetter(samples[i], team, metric);
        final py = padT + plotH * (1.0 - (val / maxV).clamp(0.0, 1.0));
        if (i == 0) {
          path.moveTo(px, py);
          fill.moveTo(px, padT + plotH);
          fill.lineTo(px, py);
        } else {
          path.lineTo(px, py);
          fill.lineTo(px, py);
        }
      }
      if (isPlayer) {
        fill.lineTo(padL + plotW, padT + plotH);
        fill.close();
        canvas.drawPath(
          fill,
          Paint()
            ..shader = LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: <Color>[
                col.withValues(alpha: 0.28),
                col.withValues(alpha: 0.02),
              ],
            ).createShader(Rect.fromLTWH(padL, padT, plotW, plotH)),
        );
      }
      canvas.drawPath(
        path,
        Paint()
          ..color = col
          ..style = PaintingStyle.stroke
          ..strokeWidth = isPlayer ? 2.4 : 1.7
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );
    }

    drawSeries(enemyTeam, enemyColor, isPlayer: false);
    drawSeries(playerTeam, playerColor, isPlayer: true);

    // Interactive Scrubber Line & Point Markers
    final hIdx = hoverSampleIdx.value;
    if (hIdx != null && hIdx >= 0 && hIdx < samples.length) {
      final frac = samples.length == 1 ? 0.5 : (hIdx / (samples.length - 1));
      final hx = padL + frac * plotW;
      canvas.drawLine(
        Offset(hx, padT),
        Offset(hx, padT + plotH),
        Paint()
          ..color = metric.accent.withValues(alpha: 0.85)
          ..strokeWidth = 1.2,
      );
      for (final (team, col) in <(int, Color)>[
        (enemyTeam, enemyColor),
        (playerTeam, playerColor),
      ]) {
        final v = valueGetter(samples[hIdx], team, metric);
        final hy = padT + plotH * (1.0 - (v / maxV).clamp(0.0, 1.0));
        canvas.drawCircle(Offset(hx, hy), 4.2, Paint()..color = col);
        canvas.drawCircle(
          Offset(hx, hy),
          2.0,
          Paint()..color = Colors.white,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _TimelineCurvePainter old) =>
      old.samples != samples ||
      old.metric != metric ||
      old.playerColor != playerColor ||
      old.enemyColor != enemyColor;
}

class _DossierFramePainter extends CustomPainter {
  final Color accent;
  final Color gold;
  final double chamfer;

  const _DossierFramePainter({
    required this.accent,
    required this.gold,
    required this.chamfer,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final c = chamfer;
    final w = size.width;
    final h = size.height;
    final path = Path()
      ..moveTo(c, 0)
      ..lineTo(w - c, 0)
      ..lineTo(w, c)
      ..lineTo(w, h - c)
      ..lineTo(w - c, h)
      ..lineTo(c, h)
      ..lineTo(0, h - c)
      ..lineTo(0, c)
      ..close();

    final bgPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: <Color>[
          const Color(0xF50B1829),
          const Color(0xF7060E1A),
        ],
      ).createShader(Offset.zero & size);
    canvas.drawPath(path, bgPaint);

    final borderPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.65
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: <Color>[
          gold.withValues(alpha: 0.90),
          accent.withValues(alpha: 0.78),
          gold.withValues(alpha: 0.72),
        ],
      ).createShader(Offset.zero & size);
    canvas.drawPath(path, borderPaint);
  }

  @override
  bool shouldRepaint(covariant _DossierFramePainter old) =>
      old.accent != accent || old.gold != gold || old.chamfer != chamfer;
}
