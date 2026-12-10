import 'dart:math' as math;

import 'package:exofront_core/exofront_core.dart';
import 'package:flutter/material.dart';

import '../../config/app_config.dart';
import '../../services/match_download_service.dart';
import 'tactical_art_icons.dart';

/// AAA After-Action Sovereign Command Dossier (`v6.2.0+40`) displayed on Victory / Defeat.
///
/// Features:
/// - Heroic chamfered panoramic glassmorphic shell themed to Victory / Defeat & player Sovereign.
/// - 6 comparative KPI telemetry cards (Tempo da Partida, Tropas Abatidas, Dano Causado,
///   Construções Feitas, Cristais Colocados, Tropas Convocadas / Pico até 99) with dual split bars.
/// - Tabbed per-troop breakdown showing each deployed unit's art thumbnail, core characteristics
///   (`HP`, `ESC`, `ATK`, `ARM`, `ALC`), trained count, kills, and proportional damage bar.
/// - One-click `Baixar Partida` button exporting lossless `.terravein.json` (`MatchReplay` + `matchMetrics`).
/// - Guaranteed zero overflow across `1920×1080`, `1366×768`, `1280×720`, and `800×360`.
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

class _PostMatchDossierOverlayState extends State<PostMatchDossierOverlay> {
  bool _showEnemyRoster = false;
  bool _downloading = false;
  String? _downloadStatus;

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

  @override
  Widget build(BuildContext context) {
    final screen = MediaQuery.sizeOf(context);
    final compact = screen.height < 480 || screen.width < 760;
    final r = widget.report;
    final won = r.won;
    final themeAccent =
        won ? const Color(0xFF10B981) : const Color(0xFFFF3D71);
    final themeGold = won ? const Color(0xFFFACC15) : const Color(0xFFFF8A65);
    final playerFactionSpec = widget.catalog.factionById(r.localFaction);
    final enemyFactionSpec = widget.catalog.factionById(r.enemyFaction);
    final playerHero = widget.catalog.byId(playerFactionSpec.heroSpecId);
    final enemyHero = widget.catalog.byId(enemyFactionSpec.heroSpecId);
    final playerColor = AppConfig.factionPrimaryColor(r.localFaction);
    final enemyColor = AppConfig.factionPrimaryColor(r.enemyFaction);

    final roster = _showEnemyRoster ? r.enemyRoster : r.playerRoster;
    final rosterAccent = _showEnemyRoster ? enemyColor : playerColor;
    var maxDmg = 1;
    for (final row in roster) {
      if (row.damageDealt > maxDmg) maxDmg = row.damageDealt;
    }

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
        horizontal: compact ? 8.0 : 18.0,
        vertical: compact ? 6.0 : 14.0,
      ),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: 960.0,
          maxHeight: math.max(260.0, screen.height - (compact ? 12.0 : 28.0)),
        ),
        child: CustomPaint(
          painter: _DossierFramePainter(
            accent: themeAccent,
            gold: themeGold,
            chamfer: compact ? 12.0 : 18.0,
          ),
          child: Padding(
            padding: EdgeInsets.all(compact ? 10.0 : 16.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // 1. Heroic Header Banner
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Container(
                      width: compact ? 42.0 : 58.0,
                      height: compact ? 42.0 : 58.0,
                      padding: const EdgeInsets.all(4.0),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: <Color>[
                            themeGold.withValues(alpha: 0.30),
                            const Color(0xFF071322),
                          ],
                        ),
                        borderRadius: BorderRadius.circular(12.0),
                        border: Border.all(
                          color: themeGold.withValues(alpha: 0.85),
                          width: 1.5,
                        ),
                      ),
                      child: BespokeTroopIconWidget(
                        spec: playerHero,
                        size: compact ? 32.0 : 48.0,
                      ),
                    ),
                    SizedBox(width: compact ? 9.0 : 14.0),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 7.0,
                                  vertical: 1.5,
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
                                    fontSize: compact ? 8.0 : 9.4,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: 1.2,
                                    color: themeAccent,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 7.0),
                              Flexible(
                                child: Text(
                                  '${r.mapName} • ${r.difficultyLabel}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppConfig.uiStyle(
                                    fontSize: compact ? 9.5 : 11.4,
                                    fontWeight: FontWeight.w600,
                                    color: AppConfig.textMuted,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 2.0),
                          Text(
                            headline,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppConfig.displayStyle(
                              fontSize: compact ? 12.6 : 18.0,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 0.85,
                              color: AppConfig.textPrimary,
                            ),
                          ),
                          if (!compact)
                            Text(
                              causeSubtitle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppConfig.uiStyle(
                                fontSize: 12.0,
                                fontWeight: FontWeight.w500,
                                color: themeAccent.withValues(alpha: 0.92),
                              ),
                            ),
                        ],
                      ),
                    ),
                    SizedBox(width: compact ? 6.0 : 10.0),
                    // Match Duration & Verification Hash Pill
                    Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: compact ? 8.0 : 12.0,
                        vertical: compact ? 4.0 : 7.0,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xCC06111E),
                        borderRadius: BorderRadius.circular(10.0),
                        border: Border.all(
                          color: AppConfig.cyanTactical.withValues(alpha: 0.42),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.schedule_rounded,
                                size: compact ? 12.0 : 14.0,
                                color: themeGold,
                              ),
                              const SizedBox(width: 4.0),
                              Text(
                                r.formattedDuration,
                                style: AppConfig.displayStyle(
                                  fontSize: compact ? 11.5 : 15.0,
                                  fontWeight: FontWeight.w900,
                                  color: themeGold,
                                ),
                              ),
                            ],
                          ),
                          Text(
                            'T${r.finalTick} • #${r.finalStateHashHex}',
                            style: AppConfig.monoStyle(
                              fontSize: compact ? 7.8 : 9.4,
                              color: AppConfig.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),

                SizedBox(height: compact ? 6.0 : 11.0),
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
                SizedBox(height: compact ? 6.0 : 11.0),

                // 2. Scrollable Telemetry Body (KPI Strip + Detailed Troop Roster Breakdown)
                Flexible(
                  child: SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // 6 Comparative KPI Cards
                        LayoutBuilder(
                          builder: (context, box) {
                            final cols = box.maxWidth >= 680 ? 6 : 3;
                            final spacing = compact ? 5.0 : 8.0;
                            final tileW =
                                (box.maxWidth - spacing * (cols - 1)) / cols;
                            final cards = <Widget>[
                              _KpiCard(
                                width: tileW,
                                compact: compact,
                                icon: Icons.timer_outlined,
                                accent: themeGold,
                                label: 'TEMPO',
                                playerValue: r.formattedDuration,
                                subLabel: '${r.finalTick} ticks',
                                playerShare: 1.0,
                                playerColor: themeGold,
                                enemyColor: Colors.white12,
                              ),
                              _KpiCard(
                                width: tileW,
                                compact: compact,
                                icon: Icons.military_tech_rounded,
                                accent: const Color(0xFF34D399),
                                label: 'ABATIDAS',
                                playerValue: _fmtInt(r.playerKills),
                                subLabel:
                                    'Tropas ${r.playerTroopsKilled} • Rival ${r.enemyKills}',
                                playerShare: _share(r.playerKills, r.enemyKills),
                                playerColor: playerColor,
                                enemyColor: enemyColor,
                              ),
                              _KpiCard(
                                width: tileW,
                                compact: compact,
                                icon: Icons.local_fire_department_rounded,
                                accent: const Color(0xFFF97316),
                                label: 'DANO CAUSADO',
                                playerValue: _fmtInt(r.playerDamageDealt),
                                subLabel: 'Rival ${_fmtInt(r.enemyDamageDealt)}',
                                playerShare: _share(
                                  r.playerDamageDealt,
                                  r.enemyDamageDealt,
                                ),
                                playerColor: playerColor,
                                enemyColor: enemyColor,
                              ),
                              _KpiCard(
                                width: tileW,
                                compact: compact,
                                icon: Icons.apartment_rounded,
                                accent: const Color(0xFF38BDF8),
                                label: 'CONSTRUÇÕES',
                                playerValue: _fmtInt(r.playerStructuresBuilt),
                                subLabel: 'Rival ${r.enemyStructuresBuilt}',
                                playerShare: _share(
                                  r.playerStructuresBuilt,
                                  r.enemyStructuresBuilt,
                                ),
                                playerColor: playerColor,
                                enemyColor: enemyColor,
                              ),
                              _KpiCard(
                                width: tileW,
                                compact: compact,
                                icon: Icons.diamond_outlined,
                                accent: const Color(0xFF00E5FF),
                                label: 'CRISTAIS',
                                playerValue: _fmtInt(r.playerCrystalsPlugged),
                                subLabel: 'Rival ${r.enemyCrystalsPlugged}',
                                playerShare: _share(
                                  r.playerCrystalsPlugged,
                                  r.enemyCrystalsPlugged,
                                ),
                                playerColor: playerColor,
                                enemyColor: enemyColor,
                              ),
                              _KpiCard(
                                width: tileW,
                                compact: compact,
                                icon: Icons.groups_2_rounded,
                                accent: const Color(0xFFA78BFA),
                                label: 'TROPAS (MÁX 99)',
                                playerValue: '${r.playerUnitsTrained}',
                                subLabel:
                                    'Pico ${r.playerPeakTroops}/99 • Mana ${_fmtInt(r.playerTotalMana)}',
                                playerShare: _share(
                                  r.playerPeakTroops,
                                  r.enemyPeakTroops,
                                ),
                                playerColor: playerColor,
                                enemyColor: enemyColor,
                              ),
                            ];
                            return Wrap(
                              spacing: spacing,
                              runSpacing: spacing,
                              children: cards,
                            );
                          },
                        ),

                        SizedBox(height: compact ? 7.0 : 12.0),

                        // Roster Section Header + Faction Switcher Tabs
                        Row(
                          children: [
                            Icon(
                              Icons.analytics_outlined,
                              size: compact ? 13.0 : 15.0,
                              color: AppConfig.cyanTactical,
                            ),
                            const SizedBox(width: 6.0),
                            Expanded(
                              child: Text(
                                'TROPAS, CARACTERÍSTICAS & DESEMPENHO EM BATALHA',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppConfig.displayStyle(
                                  fontSize: compact ? 9.0 : 11.0,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 0.7,
                                  color: AppConfig.textPrimary,
                                ),
                              ),
                            ),
                            _RosterTabButton(
                              label: playerHero.name.split(' ').first,
                              color: playerColor,
                              selected: !_showEnemyRoster,
                              compact: compact,
                              onTap: () =>
                                  setState(() => _showEnemyRoster = false),
                            ),
                            const SizedBox(width: 5.0),
                            _RosterTabButton(
                              label: 'Rival: ${enemyHero.name.split(' ').first}',
                              color: enemyColor,
                              selected: _showEnemyRoster,
                              compact: compact,
                              onTap: () =>
                                  setState(() => _showEnemyRoster = true),
                            ),
                          ],
                        ),
                        SizedBox(height: compact ? 4.0 : 7.0),

                        // Detailed Roster Cards
                        Container(
                          decoration: BoxDecoration(
                            color: const Color(0x9E050E1B),
                            borderRadius: BorderRadius.circular(10.0),
                            border: Border.all(
                              color: rosterAccent.withValues(alpha: 0.30),
                            ),
                          ),
                          padding: EdgeInsets.all(compact ? 5.0 : 8.0),
                          child: roster.isEmpty
                              ? Padding(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 14.0,
                                  ),
                                  child: Text(
                                    'Nenhuma tropa registrada neste lado do confronto.',
                                    textAlign: TextAlign.center,
                                    style: AppConfig.uiStyle(
                                      fontSize: 11.5,
                                      color: AppConfig.textMuted,
                                    ),
                                  ),
                                )
                              : Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    for (var i = 0; i < roster.length; i++) ...[
                                      if (i > 0)
                                        Divider(
                                          height: compact ? 6.0 : 9.0,
                                          thickness: 0.6,
                                          color: Colors.white10,
                                        ),
                                      _RosterStatRow(
                                        stat: roster[i],
                                        spec: widget.catalog
                                            .tryById(roster[i].specId),
                                        maxDamage: maxDmg,
                                        accent: rosterAccent,
                                        compact: compact,
                                        fmtInt: _fmtInt,
                                      ),
                                    ],
                                  ],
                                ),
                        ),
                      ],
                    ),
                  ),
                ),

                SizedBox(height: compact ? 6.0 : 10.0),

                if (_downloadStatus != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 5.0),
                    child: Text(
                      _downloadStatus!,
                      key: const Key('download_match_status_text'),
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppConfig.monoStyle(
                        fontSize: compact ? 8.8 : 10.2,
                        color: const Color(0xFF34D399),
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),

                // 3. Action Buttons Footer (including 1-click Download Match!)
                Wrap(
                  spacing: compact ? 6.0 : 10.0,
                  runSpacing: compact ? 5.0 : 8.0,
                  alignment: WrapAlignment.center,
                  children: [
                    if (widget.nextCampaignAct != null &&
                        widget.onAdvanceCampaign != null)
                      FilledButton.icon(
                        onPressed: widget.onAdvanceCampaign,
                        style: FilledButton.styleFrom(
                          backgroundColor: AppConfig.cyanTactical,
                          foregroundColor: const Color(0xFF06101D),
                          textStyle: AppConfig.uiStyle(
                            fontSize: compact ? 10.4 : 12.0,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        icon: const Icon(Icons.skip_next_rounded, size: 17),
                        label: Text('Avançar: ${widget.nextCampaignAct!.title}'),
                      ),
                    FilledButton.tonalIcon(
                      onPressed: widget.onNewBattle,
                      style: FilledButton.styleFrom(
                        backgroundColor: themeGold,
                        foregroundColor: const Color(0xFF06101D),
                        textStyle: AppConfig.displayStyle(
                          fontSize: compact ? 9.8 : 11.4,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      icon: const Icon(Icons.replay_rounded, size: 16),
                      label: const Text('Nova Batalha'),
                    ),
                    if (widget.replay != null || widget.onDownloadOverride != null)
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
                          textStyle: AppConfig.uiStyle(
                            fontSize: compact ? 10.6 : 12.2,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        icon: _downloading
                            ? const SizedBox(
                                width: 13,
                                height: 13,
                                child: CircularProgressIndicator(
                                  strokeWidth: 1.8,
                                  color: Color(0xFF34D399),
                                ),
                              )
                            : const Icon(Icons.download_rounded, size: 16),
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
                          textStyle: AppConfig.uiStyle(
                            fontSize: compact ? 10.6 : 12.2,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        icon: const Icon(Icons.movie_outlined, size: 16),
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
                        textStyle: AppConfig.uiStyle(
                          fontSize: compact ? 10.6 : 12.2,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      icon: const Icon(Icons.home_outlined, size: 16),
                      label: const Text('Menu Principal'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  static double _share(int a, int b) {
    final total = a + b;
    if (total <= 0) return 0.5;
    return (a / total).clamp(0.06, 0.94);
  }
}

class _KpiCard extends StatelessWidget {
  final double width;
  final bool compact;
  final IconData icon;
  final Color accent;
  final String label;
  final String playerValue;
  final String subLabel;
  final double playerShare;
  final Color playerColor;
  final Color enemyColor;

  const _KpiCard({
    required this.width,
    required this.compact,
    required this.icon,
    required this.accent,
    required this.label,
    required this.playerValue,
    required this.subLabel,
    required this.playerShare,
    required this.playerColor,
    required this.enemyColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 6.0 : 9.0,
        vertical: compact ? 5.0 : 8.0,
      ),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: <Color>[
            accent.withValues(alpha: 0.14),
            const Color(0xCC071220),
          ],
        ),
        borderRadius: BorderRadius.circular(9.0),
        border: Border.all(color: accent.withValues(alpha: 0.42), width: 1.0),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Icon(icon, size: compact ? 11.0 : 13.0, color: accent),
              const SizedBox(width: 4.0),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppConfig.displayStyle(
                    fontSize: compact ? 6.8 : 7.8,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.5,
                    color: AppConfig.textMuted,
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: compact ? 2.0 : 4.0),
          Text(
            playerValue,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppConfig.displayStyle(
              fontSize: compact ? 12.2 : 16.5,
              fontWeight: FontWeight.w900,
              color: AppConfig.textPrimary,
            ),
          ),
          Text(
            subLabel,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppConfig.monoStyle(
              fontSize: compact ? 6.8 : 8.2,
              color: AppConfig.textMuted,
            ),
          ),
          SizedBox(height: compact ? 3.0 : 5.0),
          ClipRRect(
            borderRadius: BorderRadius.circular(2.0),
            child: SizedBox(
              height: 3.0,
              child: Row(
                children: [
                  Expanded(
                    flex: math.max(1, (playerShare * 100).round()),
                    child: Container(color: playerColor),
                  ),
                  if (playerShare < 0.999)
                    Expanded(
                      flex: math.max(1, ((1.0 - playerShare) * 100).round()),
                      child: Container(
                        color: enemyColor.withValues(alpha: 0.72),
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

class _RosterTabButton extends StatelessWidget {
  final String label;
  final Color color;
  final bool selected;
  final bool compact;
  final VoidCallback onTap;

  const _RosterTabButton({
    required this.label,
    required this.color,
    required this.selected,
    required this.compact,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(6.0),
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: compact ? 7.0 : 10.0,
          vertical: compact ? 2.5 : 4.0,
        ),
        decoration: BoxDecoration(
          color: selected ? color.withValues(alpha: 0.24) : const Color(0x6606111E),
          borderRadius: BorderRadius.circular(6.0),
          border: Border.all(
            color: selected ? color : Colors.white24,
            width: selected ? 1.2 : 0.8,
          ),
        ),
        child: Text(
          label,
          style: AppConfig.uiStyle(
            fontSize: compact ? 9.2 : 10.8,
            fontWeight: FontWeight.w700,
            color: selected ? AppConfig.textPrimary : AppConfig.textMuted,
          ),
        ),
      ),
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
    final dmgFrac = (stat.damageDealt / math.max(1, maxDamage)).clamp(0.0, 1.0);
    final rangeStr =
        s != null ? (s.attackRangeMilliCells / 1000.0).toStringAsFixed(1) : '-';
    final totalCount = stat.trainedCount > 0 ? stat.trainedCount : stat.aliveCount;
    return Row(
      children: [
        Container(
          width: compact ? 28.0 : 36.0,
          height: compact ? 28.0 : 36.0,
          padding: const EdgeInsets.all(2.0),
          decoration: BoxDecoration(
            color: const Color(0xFF0A192B),
            borderRadius: BorderRadius.circular(6.0),
            border: Border.all(color: accent.withValues(alpha: 0.48)),
          ),
          child: s != null
              ? (s.isStructure
                  ? BespokeStructureIconWidget(
                      spec: s,
                      size: compact ? 22.0 : 30.0,
                    )
                  : BespokeTroopIconWidget(
                      spec: s,
                      size: compact ? 22.0 : 30.0,
                    ))
              : Icon(Icons.shield_outlined, size: 16, color: accent),
        ),
        const SizedBox(width: 8.0),
        Expanded(
          flex: 4,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                s?.name ?? stat.specId,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppConfig.uiStyle(
                  fontSize: compact ? 10.2 : 12.2,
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
                    fontSize: compact ? 7.2 : 8.8,
                    color: AppConfig.textMuted,
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(width: 6.0),
        SizedBox(
          width: compact ? 44.0 : 60.0,
          child: _miniMetric(
            'QTD',
            '$totalCount',
            const Color(0xFFE2E8F0),
            compact,
          ),
        ),
        SizedBox(
          width: compact ? 46.0 : 62.0,
          child: _miniMetric(
            'ABATES',
            '${stat.killsCount}',
            const Color(0xFF34D399),
            compact,
          ),
        ),
        Expanded(
          flex: 2,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '${fmtInt(stat.damageDealt)} DANO',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppConfig.monoStyle(
                  fontSize: compact ? 7.8 : 9.6,
                  fontWeight: FontWeight.w700,
                  color: const Color(0xFFFACC15),
                ),
              ),
              const SizedBox(height: 3.0),
              ClipRRect(
                borderRadius: BorderRadius.circular(2.0),
                child: Container(
                  height: 4.0,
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
          style: AppConfig.monoStyle(
            fontSize: compact ? 6.4 : 7.4,
            color: AppConfig.textMuted,
          ),
        ),
        Text(
          val,
          style: AppConfig.monoStyle(
            fontSize: compact ? 9.4 : 11.2,
            fontWeight: FontWeight.w800,
            color: col,
          ),
        ),
      ],
    );
  }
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
