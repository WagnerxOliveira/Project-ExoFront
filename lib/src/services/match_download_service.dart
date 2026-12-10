import 'dart:convert';

import 'package:exofront_core/exofront_core.dart';

import 'match_download_backend.dart';

/// Full immutable snapshot of match telemetry exported to both the AAA post-match dossier
/// and the downloadable `.terravein.json` match archive.
class MatchPostReport {
  final bool won;
  final int winningCauseCode;
  final int localTeam;
  final int enemyTeam;
  final FactionId localFaction;
  final FactionId enemyFaction;
  final String mapId;
  final String mapName;
  final String difficultyLabel;
  final String mode;
  final int finalTick;
  final int durationSeconds;
  final String finalStateHashHex;
  final String catalogChecksumHex;
  final int playerKills;
  final int enemyKills;
  final int playerTroopsKilled;
  final int enemyTroopsKilled;
  final int playerDamageDealt;
  final int enemyDamageDealt;
  final int playerDamageTaken;
  final int enemyDamageTaken;
  final int playerStructuresBuilt;
  final int enemyStructuresBuilt;
  final int playerCrystalsPlugged;
  final int enemyCrystalsPlugged;
  final int playerUnitsTrained;
  final int enemyUnitsTrained;
  final int playerPeakTroops;
  final int enemyPeakTroops;
  final int playerTotalMana;
  final int enemyTotalMana;
  final List<TeamSpecCombatStat> playerRoster;
  final List<TeamSpecCombatStat> enemyRoster;
  final List<TeamSpecialWeaponStat> playerSpecialWeapons;
  final List<TeamSpecialWeaponStat> enemySpecialWeapons;
  final TeamDamageCategoryTotals playerDamageCategories;
  final TeamDamageCategoryTotals enemyDamageCategories;
  final List<MatchTimelineSample> timelineSamples;

  const MatchPostReport({
    required this.won,
    required this.winningCauseCode,
    required this.localTeam,
    required this.enemyTeam,
    required this.localFaction,
    required this.enemyFaction,
    required this.mapId,
    required this.mapName,
    required this.difficultyLabel,
    required this.mode,
    required this.finalTick,
    required this.durationSeconds,
    required this.finalStateHashHex,
    required this.catalogChecksumHex,
    required this.playerKills,
    required this.enemyKills,
    required this.playerTroopsKilled,
    required this.enemyTroopsKilled,
    required this.playerDamageDealt,
    required this.enemyDamageDealt,
    this.playerDamageTaken = 0,
    this.enemyDamageTaken = 0,
    required this.playerStructuresBuilt,
    required this.enemyStructuresBuilt,
    required this.playerCrystalsPlugged,
    required this.enemyCrystalsPlugged,
    required this.playerUnitsTrained,
    required this.enemyUnitsTrained,
    required this.playerPeakTroops,
    required this.enemyPeakTroops,
    required this.playerTotalMana,
    required this.enemyTotalMana,
    required this.playerRoster,
    required this.enemyRoster,
    this.playerSpecialWeapons = const <TeamSpecialWeaponStat>[],
    this.enemySpecialWeapons = const <TeamSpecialWeaponStat>[],
    this.playerDamageCategories = const TeamDamageCategoryTotals(
      byHero: 0,
      byTroops: 0,
      byDefense: 0,
      bySpecial: 0,
    ),
    this.enemyDamageCategories = const TeamDamageCategoryTotals(
      byHero: 0,
      byTroops: 0,
      byDefense: 0,
      bySpecial: 0,
    ),
    this.timelineSamples = const <MatchTimelineSample>[],
  });

  String get formattedDuration {
    final total = durationSeconds.clamp(0, 359999);
    final hh = total ~/ 3600;
    final mm = ((total % 3600) ~/ 60).toString().padLeft(2, '0');
    final ss = (total % 60).toString().padLeft(2, '0');
    return hh > 0 ? '${hh.toString().padLeft(2, '0')}:$mm:$ss' : '$mm:$ss';
  }

  factory MatchPostReport.capture({
    required SimulationWorld world,
    required int localTeam,
    required String mapId,
    required String mapName,
    required String mode,
  }) {
    final enemyTeam = localTeam == SimulationWorld.team0
        ? SimulationWorld.team1
        : SimulationWorld.team0;
    final won = (localTeam == SimulationWorld.team0 &&
            world.matchStatus == MatchStatus.team0Victory) ||
        (localTeam == SimulationWorld.team1 &&
            world.matchStatus == MatchStatus.team1Victory);
    return MatchPostReport(
      won: won,
      winningCauseCode: world.winningCauseCode,
      localTeam: localTeam,
      enemyTeam: enemyTeam,
      localFaction: world.factionOfTeam(localTeam),
      enemyFaction: world.factionOfTeam(enemyTeam),
      mapId: mapId,
      mapName: mapName,
      difficultyLabel: world.aiDifficulty.label,
      mode: mode,
      finalTick: world.currentTick,
      durationSeconds: world.currentTick ~/ SimulationWorld.ticksPerSecond,
      finalStateHashHex: world.stateHashHex,
      catalogChecksumHex: world.catalog.checksumHex,
      playerKills: world.teamEnemiesEliminated[localTeam],
      enemyKills: world.teamEnemiesEliminated[enemyTeam],
      playerTroopsKilled: world.teamTroopsEliminated[localTeam],
      enemyTroopsKilled: world.teamTroopsEliminated[enemyTeam],
      playerDamageDealt: world.teamTotalDamageDealt[localTeam],
      enemyDamageDealt: world.teamTotalDamageDealt[enemyTeam],
      playerDamageTaken: world.teamTotalDamageTaken[localTeam],
      enemyDamageTaken: world.teamTotalDamageTaken[enemyTeam],
      playerStructuresBuilt: world.teamStructuresBuilt[localTeam],
      enemyStructuresBuilt: world.teamStructuresBuilt[enemyTeam],
      playerCrystalsPlugged: world.teamCrystalsPluggedTotal[localTeam],
      enemyCrystalsPlugged: world.teamCrystalsPluggedTotal[enemyTeam],
      playerUnitsTrained: world.teamUnitsTrained[localTeam],
      enemyUnitsTrained: world.teamUnitsTrained[enemyTeam],
      playerPeakTroops: world.teamPeakTroopCount[localTeam],
      enemyPeakTroops: world.teamPeakTroopCount[enemyTeam],
      playerTotalMana: world.teamTotalManaCollected[localTeam],
      enemyTotalMana: world.teamTotalManaCollected[enemyTeam],
      playerRoster: world.buildCombatLedgerForTeam(localTeam),
      enemyRoster: world.buildCombatLedgerForTeam(enemyTeam),
      playerSpecialWeapons: world.buildSpecialWeaponLedgerForTeam(localTeam),
      enemySpecialWeapons: world.buildSpecialWeaponLedgerForTeam(enemyTeam),
      playerDamageCategories: world.damageCategoriesOfTeam(localTeam),
      enemyDamageCategories: world.damageCategoriesOfTeam(enemyTeam),
      timelineSamples: world.exportTimelineSamples(),
    );
  }

  Map<String, dynamic> toMetricsJson(GameCatalog catalog) {
    List<Map<String, dynamic>> encodeRoster(List<TeamSpecCombatStat> list) =>
        list.map((row) {
          final sp = catalog.tryById(row.specId);
          return <String, dynamic>{
            'specId': row.specId,
            'name': sp?.name ?? row.specId,
            'category': sp?.category.name ?? 'unknown',
            'maxHp': sp?.maxHp ?? 0,
            'maxShield': sp?.maxShield ?? 0,
            'attackDamage': sp?.attackDamage ?? 0,
            'armor': sp?.armor ?? 0,
            'rangeCells': sp != null ? sp.attackRangeMilliCells / 1000.0 : 0.0,
            'trained': row.trainedCount,
            'alive': row.aliveCount,
            'kills': row.killsCount,
            'damageDealt': row.damageDealt,
            'damageTaken': row.damageTaken,
          };
        }).toList(growable: false);

    List<Map<String, dynamic>> encodeSpecials(
            List<TeamSpecialWeaponStat> list) =>
        list
            .map(
              (w) => <String, dynamic>{
                'specId': w.specId,
                'label': w.label,
                'shotsFired': w.shotsFired,
                'damageDealt': w.damageDealt,
                'isHeroAbility': w.isHeroAbility,
              },
            )
            .toList(growable: false);

    Map<String, int> encodeCategories(TeamDamageCategoryTotals c) =>
        <String, int>{
          'byHero': c.byHero,
          'byTroops': c.byTroops,
          'byDefense': c.byDefense,
          'bySpecial': c.bySpecial,
        };

    return <String, dynamic>{
      'result': won ? 'victory' : 'defeat',
      'winningCauseCode': winningCauseCode,
      'mapId': mapId,
      'mapName': mapName,
      'difficulty': difficultyLabel,
      'mode': mode,
      'durationSeconds': durationSeconds,
      'durationFormatted': formattedDuration,
      'finalTick': finalTick,
      'finalStateHashHex': finalStateHashHex,
      'catalogChecksumHex': catalogChecksumHex,
      'maxTroopsPerTeam': SimulationWorld.maxTroopsPerTeam,
      'player': <String, dynamic>{
        'faction': localFaction.name,
        'enemiesEliminated': playerKills,
        'troopsKilled': playerTroopsKilled,
        'damageDealt': playerDamageDealt,
        'damageTaken': playerDamageTaken,
        'structuresBuilt': playerStructuresBuilt,
        'crystalsPlugged': playerCrystalsPlugged,
        'unitsTrained': playerUnitsTrained,
        'peakTroops': playerPeakTroops,
        'totalManaCollected': playerTotalMana,
        'damageCategories': encodeCategories(playerDamageCategories),
        'specialWeapons': encodeSpecials(playerSpecialWeapons),
        'roster': encodeRoster(playerRoster),
      },
      'enemy': <String, dynamic>{
        'faction': enemyFaction.name,
        'enemiesEliminated': enemyKills,
        'troopsKilled': enemyTroopsKilled,
        'damageDealt': enemyDamageDealt,
        'damageTaken': enemyDamageTaken,
        'structuresBuilt': enemyStructuresBuilt,
        'crystalsPlugged': enemyCrystalsPlugged,
        'unitsTrained': enemyUnitsTrained,
        'peakTroops': enemyPeakTroops,
        'totalManaCollected': enemyTotalMana,
        'damageCategories': encodeCategories(enemyDamageCategories),
        'specialWeapons': encodeSpecials(enemySpecialWeapons),
        'roster': encodeRoster(enemyRoster),
      },
      'timeline': [
        for (final s in timelineSamples)
          <String, int>{
            'tick': s.tick,
            'damageDealt0': s.damageDealt0,
            'damageDealt1': s.damageDealt1,
            'damageTaken0': s.damageTaken0,
            'damageTaken1': s.damageTaken1,
            'mana0': s.mana0,
            'mana1': s.mana1,
            'troops0': s.troops0,
            'troops1': s.troops1,
            'kills0': s.kills0,
            'kills1': s.kills1,
            'crystals0': s.crystals0,
            'crystals1': s.crystals1,
          },
      ],
    };
  }
}

/// Cross-platform match replay & dossier exporter (`WebAssembly` instant Blob download + native `.terravein.json` file).
/// The exported JSON preserves ALL top-level [MatchReplay] fields so `MatchReplay.fromJsonString` parses it losslessly,
/// augmented with a rich `matchMetrics` block covering match duration, kills, damage, structures, crystals & troop stats.
class MatchDownloadService {
  static String buildSuggestedFilename(MatchPostReport report) {
    final mm = (report.durationSeconds ~/ 60).toString().padLeft(2, '0');
    final ss = (report.durationSeconds % 60).toString().padLeft(2, '0');
    final outcome = report.won ? 'vitoria' : 'derrota';
    return 'terravein_3021_${outcome}_${report.localFaction.name}_vs_${report.enemyFaction.name}_${mm}m${ss}s_${report.finalStateHashHex}.terravein.json';
  }

  static String buildExportJson({
    required MatchReplay replay,
    required MatchPostReport report,
    required GameCatalog catalog,
  }) {
    final map = jsonDecode(replay.toJsonString()) as Map<String, dynamic>;
    map['exportFormat'] = 'terravein_match_archive_v6.4.0';
    map['exportedAtIso'] = DateTime.now().toUtc().toIso8601String();
    map['matchMetrics'] = report.toMetricsJson(catalog);
    return const JsonEncoder.withIndent('  ').convert(map);
  }

  static Future<String?> downloadMatch({
    required MatchReplay replay,
    required MatchPostReport report,
    required GameCatalog catalog,
  }) {
    final filename = buildSuggestedFilename(report);
    final payload = buildExportJson(
      replay: replay,
      report: report,
      catalog: catalog,
    );
    return saveMatchExportFile(filename: filename, jsonContent: payload);
  }
}
