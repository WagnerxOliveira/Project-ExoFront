import 'dart:convert';

import '../ecs/simulation_world.dart';

/// Deterministic, compact JSON-serializable replay container.
/// Captures initial match configuration, RNG seed, catalog checksum, and ordered commands
/// so any match can be re-simulated bit-for-bit identically on Web, Android, or iOS.
class MatchReplay {
  final String replayVersion;
  final String title;
  final String mapId;
  final String mode;
  final String playerFaction;
  final int aiTeam;
  final String aiDifficulty;
  final bool enableEnemyAi;
  final int rngSeed;
  final String catalogChecksum;
  final int finalTick;
  final String finalStateHash;
  final String recordedAtIso;
  final List<CommandIntent> commands;

  const MatchReplay({
    this.replayVersion = '1.0',
    required this.title,
    required this.mapId,
    required this.mode,
    required this.playerFaction,
    required this.aiTeam,
    required this.aiDifficulty,
    required this.enableEnemyAi,
    required this.rngSeed,
    required this.catalogChecksum,
    required this.finalTick,
    required this.finalStateHash,
    required this.recordedAtIso,
    required this.commands,
  });

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'v': replayVersion,
      'title': title,
      'mapId': mapId,
      'mode': mode,
      'playerFaction': playerFaction,
      'aiTeam': aiTeam,
      'aiDifficulty': aiDifficulty,
      'enableEnemyAi': enableEnemyAi,
      'rngSeed': rngSeed,
      'catalogChecksum': catalogChecksum,
      'finalTick': finalTick,
      'finalStateHash': finalStateHash,
      'recordedAtIso': recordedAtIso,
      'commands': commands.map((c) => c.toJson()).toList(growable: false),
    };
  }

  String toJsonString() => jsonEncode(toJson());

  factory MatchReplay.fromJson(Map<String, dynamic> json) {
    final rawCmds = (json['commands'] as List<dynamic>? ?? const <dynamic>[]);
    return MatchReplay(
      replayVersion: (json['v'] as String?) ?? '1.0',
      title: (json['title'] as String?) ?? 'Operacao Gravada',
      mapId: (json['mapId'] as String?) ?? 'sector_cinza_01',
      mode: (json['mode'] as String?) ?? 'skirmish_ai',
      playerFaction: (json['playerFaction'] as String?) ?? 'vanguard',
      aiTeam: (json['aiTeam'] as num?)?.toInt() ?? SimulationWorld.teamSynapse,
      aiDifficulty: (json['aiDifficulty'] as String?) ?? 'veteran',
      enableEnemyAi: (json['enableEnemyAi'] as bool?) ?? true,
      rngSeed: (json['rngSeed'] as num?)?.toInt() ?? 44201,
      catalogChecksum: (json['catalogChecksum'] as String?) ?? '',
      finalTick: (json['finalTick'] as num?)?.toInt() ?? 0,
      finalStateHash: (json['finalStateHash'] as String?) ?? '00000000',
      recordedAtIso: (json['recordedAtIso'] as String?) ?? '',
      commands: rawCmds
          .map((e) => CommandIntent.fromJson(e as Map<String, dynamic>))
          .toList(growable: false),
    );
  }

  factory MatchReplay.fromJsonString(String raw) {
    return MatchReplay.fromJson(jsonDecode(raw) as Map<String, dynamic>);
  }
}
