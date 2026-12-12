import 'dart:typed_data';

import '../catalog/game_object_spec.dart';
import '../math/deterministic_rng.dart';
import '../math/fix32.dart';
import '../pathfinding/flow_field.dart';
import '../scenarios/map_scenarios.dart';

enum EntityOrder {
  idle,
  move,
  attackMove,
  attackTarget,
  harvestGather,
  harvestReturn,
  constructStructure,
}

enum MatchStatus {
  ongoing,
  team0Victory,
  team1Victory,
}

/// Three-phase strategic progression of the tactical AI (`v5.0.0` pacing redesign).
enum AiStrategicPhase {
  foundationPact,
  sanctuaryContest,
  sovereignWar,
}

enum SimEventType {
  weaponShot,
  explosion,
  abilityPulse,
  troopTacticalAbility,
  structureCompleted,
  unitTrained,
  ultimateForged,
  unitUnderAttack,
  baseUnderAttack,
  entityDestroyed,
  orbitalLaserStrike,
  radialBombBarrage,
  nuclearLockStart,
  nuclearMissileLaunch,
  nuclearCataclysmImpact,
  citadelVoltaicArc,
}

/// Lightweight read-only visual/audio event emitted during [SimulationWorld.stepTick].
/// Never mutates simulation state; consumed optionally by client renderers and audio.
class SimVfxEvent {
  final SimEventType type;
  final int tick;
  final int teamId;
  final Fix32 x;
  final Fix32 y;
  final Fix32 radius;
  final String specId;
  final Fix32 fromX;
  final Fix32 fromY;
  final int amount;
  final bool isCritical;
  final int emitterIndex;
  final int targetEntityId;

  const SimVfxEvent({
    required this.type,
    required this.tick,
    required this.teamId,
    required this.x,
    required this.y,
    required this.radius,
    this.specId = '',
    this.fromX = Fix32.zero,
    this.fromY = Fix32.zero,
    this.amount = 0,
    this.isCritical = false,
    this.emitterIndex = 0,
    this.targetEntityId = 0,
  });
}

sealed class CommandIntent {
  final int scheduledTick;
  final int teamId;
  final int sequence;

  const CommandIntent({
    required this.scheduledTick,
    required this.teamId,
    required this.sequence,
  });

  Map<String, dynamic> toJson();

  static CommandIntent fromJson(Map<String, dynamic> json) {
    final type = json['t'] as String;
    final tick = (json['tick'] as num).toInt();
    final team = (json['team'] as num).toInt();
    final seq = (json['seq'] as num).toInt();

    switch (type) {
      case 'move':
        return MoveUnitsCommand(
          scheduledTick: tick,
          teamId: team,
          sequence: seq,
          entityIds: ((json['ids'] as List<dynamic>))
              .map((e) => (e as num).toInt())
              .toList(growable: false),
          targetX: Fix32.fromRaw((json['tx'] as num).toInt()),
          targetY: Fix32.fromRaw((json['ty'] as num).toInt()),
          attackMove: (json['am'] as bool?) ?? false,
        );
      case 'target':
        return TargetEntityCommand(
          scheduledTick: tick,
          teamId: team,
          sequence: seq,
          entityIds: ((json['ids'] as List<dynamic>))
              .map((e) => (e as num).toInt())
              .toList(growable: false),
          targetEntityId: (json['tid'] as num).toInt(),
        );
      case 'produce':
        return ProduceUnitCommand(
          scheduledTick: tick,
          teamId: team,
          sequence: seq,
          structureEntityId: (json['sid'] as num).toInt(),
          unitSpecId: json['uid'] as String,
        );
      case 'cancel_prod':
        return CancelProductionCommand(
          scheduledTick: tick,
          teamId: team,
          sequence: seq,
          structureEntityId: (json['sid'] as num).toInt(),
        );
      case 'rally':
        return SetRallyPointCommand(
          scheduledTick: tick,
          teamId: team,
          sequence: seq,
          structureEntityId: (json['sid'] as num).toInt(),
          rallyX: Fix32.fromRaw((json['rx'] as num).toInt()),
          rallyY: Fix32.fromRaw((json['ry'] as num).toInt()),
        );
      case 'build':
        return BuildStructureCommand(
          scheduledTick: tick,
          teamId: team,
          sequence: seq,
          workerEntityId: (json['wid'] as num).toInt(),
          structureSpecId: json['spec'] as String,
          cellX: (json['cx'] as num).toInt(),
          cellY: (json['cy'] as num).toInt(),
          helperEntityIds: ((json['hids'] as List<dynamic>?) ?? const <dynamic>[])
              .map((e) => (e as num).toInt())
              .toList(growable: false),
        );
      case 'ability':
        return CastAbilityCommand(
          scheduledTick: tick,
          teamId: team,
          sequence: seq,
          casterEntityId: (json['cid'] as num).toInt(),
        );
      case 'cast_troop_ability':
        return CastTroopAbilityCommand(
          scheduledTick: tick,
          teamId: team,
          sequence: seq,
          entityIds: ((json['ids'] as List<dynamic>?) ?? const <dynamic>[])
              .map((e) => (e as num).toInt())
              .toList(growable: false),
          abilitySlot: ((json['slot'] as num?)?.toInt() ?? 0).clamp(0, 2),
        );
      case 'launch_icbm':
        return LaunchUltimateMissileCommand(
          scheduledTick: tick,
          teamId: team,
          sequence: seq,
          reactorEntityId: (json['rid'] as num).toInt(),
          targetEntityId: (json['tid'] as num?)?.toInt() ?? 0,
          targetX: Fix32.fromRaw((json['tx'] as num).toInt()),
          targetY: Fix32.fromRaw((json['ty'] as num).toInt()),
        );
      case 'stop':
        return StopUnitsCommand(
          scheduledTick: tick,
          teamId: team,
          sequence: seq,
          entityIds: ((json['ids'] as List<dynamic>))
              .map((e) => (e as num).toInt())
              .toList(growable: false),
        );
      default:
        throw FormatException('Unknown CommandIntent type: $type');
    }
  }
}

class MoveUnitsCommand extends CommandIntent {
  final List<int> entityIds;
  final Fix32 targetX;
  final Fix32 targetY;
  final bool attackMove;

  const MoveUnitsCommand({
    required super.scheduledTick,
    required super.teamId,
    required super.sequence,
    required this.entityIds,
    required this.targetX,
    required this.targetY,
    this.attackMove = false,
  });

  @override
  Map<String, dynamic> toJson() => <String, dynamic>{
        't': 'move',
        'tick': scheduledTick,
        'team': teamId,
        'seq': sequence,
        'ids': entityIds,
        'tx': targetX.raw,
        'ty': targetY.raw,
        'am': attackMove,
      };
}

class TargetEntityCommand extends CommandIntent {
  final List<int> entityIds;
  final int targetEntityId;

  const TargetEntityCommand({
    required super.scheduledTick,
    required super.teamId,
    required super.sequence,
    required this.entityIds,
    required this.targetEntityId,
  });

  @override
  Map<String, dynamic> toJson() => <String, dynamic>{
        't': 'target',
        'tick': scheduledTick,
        'team': teamId,
        'seq': sequence,
        'ids': entityIds,
        'tid': targetEntityId,
      };
}

class ProduceUnitCommand extends CommandIntent {
  final int structureEntityId;
  final String unitSpecId;

  const ProduceUnitCommand({
    required super.scheduledTick,
    required super.teamId,
    required super.sequence,
    required this.structureEntityId,
    required this.unitSpecId,
  });

  @override
  Map<String, dynamic> toJson() => <String, dynamic>{
        't': 'produce',
        'tick': scheduledTick,
        'team': teamId,
        'seq': sequence,
        'sid': structureEntityId,
        'uid': unitSpecId,
      };
}

class CancelProductionCommand extends CommandIntent {
  final int structureEntityId;

  const CancelProductionCommand({
    required super.scheduledTick,
    required super.teamId,
    required super.sequence,
    required this.structureEntityId,
  });

  @override
  Map<String, dynamic> toJson() => <String, dynamic>{
        't': 'cancel_prod',
        'tick': scheduledTick,
        'team': teamId,
        'seq': sequence,
        'sid': structureEntityId,
      };
}

class SetRallyPointCommand extends CommandIntent {
  final int structureEntityId;
  final Fix32 rallyX;
  final Fix32 rallyY;

  const SetRallyPointCommand({
    required super.scheduledTick,
    required super.teamId,
    required super.sequence,
    required this.structureEntityId,
    required this.rallyX,
    required this.rallyY,
  });

  @override
  Map<String, dynamic> toJson() => <String, dynamic>{
        't': 'rally',
        'tick': scheduledTick,
        'team': teamId,
        'seq': sequence,
        'sid': structureEntityId,
        'rx': rallyX.raw,
        'ry': rallyY.raw,
      };
}

class BuildStructureCommand extends CommandIntent {
  final int workerEntityId;
  final String structureSpecId;
  final int cellX;
  final int cellY;
  final List<int> helperEntityIds;

  const BuildStructureCommand({
    required super.scheduledTick,
    required super.teamId,
    required super.sequence,
    required this.workerEntityId,
    required this.structureSpecId,
    required this.cellX,
    required this.cellY,
    this.helperEntityIds = const <int>[],
  });

  @override
  Map<String, dynamic> toJson() => <String, dynamic>{
        't': 'build',
        'tick': scheduledTick,
        'team': teamId,
        'seq': sequence,
        'wid': workerEntityId,
        'spec': structureSpecId,
        'cx': cellX,
        'cy': cellY,
        if (helperEntityIds.isNotEmpty) 'hids': helperEntityIds,
      };
}

class LaunchUltimateMissileCommand extends CommandIntent {
  final int reactorEntityId;
  final int targetEntityId;
  final Fix32 targetX;
  final Fix32 targetY;

  const LaunchUltimateMissileCommand({
    required super.scheduledTick,
    required super.teamId,
    required super.sequence,
    required this.reactorEntityId,
    this.targetEntityId = 0,
    required this.targetX,
    required this.targetY,
  });

  @override
  Map<String, dynamic> toJson() => <String, dynamic>{
        't': 'launch_icbm',
        'tick': scheduledTick,
        'team': teamId,
        'seq': sequence,
        'rid': reactorEntityId,
        'tid': targetEntityId,
        'tx': targetX.raw,
        'ty': targetY.raw,
      };
}

class CastAbilityCommand extends CommandIntent {
  final int casterEntityId;

  const CastAbilityCommand({
    required super.scheduledTick,
    required super.teamId,
    required super.sequence,
    required this.casterEntityId,
  });

  @override
  Map<String, dynamic> toJson() => <String, dynamic>{
        't': 'ability',
        'tick': scheduledTick,
        'team': teamId,
        'seq': sequence,
        'cid': casterEntityId,
      };
}

class StopUnitsCommand extends CommandIntent {
  final List<int> entityIds;

  const StopUnitsCommand({
    required super.scheduledTick,
    required super.teamId,
    required super.sequence,
    required this.entityIds,
  });

  @override
  Map<String, dynamic> toJson() => <String, dynamic>{
        't': 'stop',
        'tick': scheduledTick,
        'team': teamId,
        'seq': sequence,
        'ids': entityIds,
      };
}

/// Deterministic keyboard-triggered tactical ability command for troops & structures
/// (`abilitySlot`: `0` = `[E]`, `1` = `[R]`, `2` = `[T]`).
class CastTroopAbilityCommand extends CommandIntent {
  final List<int> entityIds;
  final int abilitySlot;

  const CastTroopAbilityCommand({
    required super.scheduledTick,
    required super.teamId,
    required super.sequence,
    required this.entityIds,
    required this.abilitySlot,
  });

  @override
  Map<String, dynamic> toJson() => <String, dynamic>{
        't': 'cast_troop_ability',
        'tick': scheduledTick,
        'team': teamId,
        'seq': sequence,
        'ids': entityIds,
        'slot': abilitySlot,
      };
}

/// Immutable `O(1)` descriptor for a Troop/Structure Tactical Keyboard Ability (`[W]`, `[E]`, `[R]`).
class TroopTacticalAbilitySpec {
  final int slot;
  final String keyLabel;
  final String shortNamePtBr;
  final String fullTitlePtBr;
  final String summaryPtBr;
  final int cooldownTicks;
  final int fireBuffTicks;
  final int speedBuffTicks;
  final bool instantResetFireCd;
  final int hpRestore;
  final int shieldRestore;
  final int constructionPulseTicks;
  final String vfxTag;

  const TroopTacticalAbilitySpec({
    required this.slot,
    required this.keyLabel,
    required this.shortNamePtBr,
    required this.fullTitlePtBr,
    required this.summaryPtBr,
    required this.cooldownTicks,
    this.fireBuffTicks = 0,
    this.speedBuffTicks = 0,
    this.instantResetFireCd = false,
    this.hpRestore = 0,
    this.shieldRestore = 0,
    this.constructionPulseTicks = 0,
    required this.vfxTag,
  });

  /// Direct `O(1)` table lookup for any [GameObjectSpec] and keyboard slot `0..2`.
  /// Returns faction-unique Portuguese names, descriptions, and VFX tags across all 6 Sovereigns!
  static TroopTacticalAbilitySpec? resolveForSpec(
    GameObjectSpec spec,
    int abilitySlot,
  ) {
    if (abilitySlot < 0 || abilitySlot > 2) return null;
    // v6.0.0: Bimodal automated artillery ONLY has its 2 automatic abilities;
    // ULTIMATE-Ω subterranean reactors ONLY have their 1 manual [Q] homing ICBM!
    if (spec.isBimodalArtillery || spec.isUltimateReactor) return null;
    // v6.0.0: Dedicated bespoke abilities & cooldowns for the 12 Apex Special Dragons!
    if (spec.isApexDragon) {
      if (spec.isQuasarMeteorDragon) {
        return switch (abilitySlot) {
          0 => TroopTacticalAbilitySpec(
              slot: 0,
              keyLabel: 'W',
              shortNamePtBr: 'Quasar',
              fullTitlePtBr: 'Meteoros Quasar Negro-Roxo',
              summaryPtBr:
                  'Dispara rajada acelerada de meteoros de quasar com fogo negro e roxo (CD 12s).',
              cooldownTicks: 240,
              fireBuffTicks: 100,
              speedBuffTicks: 0,
              instantResetFireCd: true,
              hpRestore: 0,
              shieldRestore: 0,
              constructionPulseTicks: 0,
              vfxTag: 'dragon_quasar_burst',
            ),
          1 => const TroopTacticalAbilitySpec(
              slot: 1,
              keyLabel: 'E',
              shortNamePtBr: 'Égide',
              fullTitlePtBr: 'Sobrecarga Fotônica',
              summaryPtBr:
                  'Escudo prismático instantâneo (+260) e aceleração aérea (CD 18s).',
              cooldownTicks: 360,
              fireBuffTicks: 0,
              speedBuffTicks: 110,
              instantResetFireCd: false,
              hpRestore: 0,
              shieldRestore: 260,
              constructionPulseTicks: 0,
              vfxTag: 'dragon_photon_overdrive',
            ),
          _ => const TroopTacticalAbilitySpec(
              slot: 2,
              keyLabel: 'R',
              shortNamePtBr: 'Rugido',
              fullTitlePtBr: 'Rugido Astral-Noosférico',
              summaryPtBr:
                  'Pulso sônico de regeneração (+240 HP) e domínio aéreo em 4.2 cél. (CD 24s).',
              cooldownTicks: 480,
              fireBuffTicks: 60,
              speedBuffTicks: 80,
              instantResetFireCd: false,
              hpRestore: 240,
              shieldRestore: 140,
              constructionPulseTicks: 0,
              vfxTag: 'dragon_astral_roar',
            ),
        };
      }
      return switch (abilitySlot) {
        0 => const TroopTacticalAbilitySpec(
            slot: 0,
            keyLabel: 'W',
            shortNamePtBr: 'Laser',
            fullTitlePtBr: 'Raio Laser Carmesim Eclipse',
            summaryPtBr:
                'Concentra feixe laser vermelho perfurante de alta cadência (CD 14s).',
            cooldownTicks: 280,
            fireBuffTicks: 105,
            speedBuffTicks: 0,
            instantResetFireCd: true,
            hpRestore: 0,
            shieldRestore: 0,
            constructionPulseTicks: 0,
            vfxTag: 'dragon_crimson_laser',
          ),
        1 => const TroopTacticalAbilitySpec(
            slot: 1,
            keyLabel: 'E',
            shortNamePtBr: 'Umbra',
            fullTitlePtBr: 'Sobrecarga de Umbra',
            summaryPtBr:
                'Escudo cinético sombrio (+240) e surto de velocidade de ataque (CD 20s).',
            cooldownTicks: 400,
            fireBuffTicks: 70,
            speedBuffTicks: 90,
            instantResetFireCd: false,
            hpRestore: 0,
            shieldRestore: 240,
            constructionPulseTicks: 0,
            vfxTag: 'dragon_umbra_shield',
          ),
        _ => const TroopTacticalAbilitySpec(
            slot: 2,
            keyLabel: 'R',
            shortNamePtBr: 'Rugido',
            fullTitlePtBr: 'Rugido do Vácuo & Voo Noturno',
            summaryPtBr:
                'Voo supersônico de supressão (+220 HP / +120 Escudo) em 4.5 cél. (CD 26s).',
            cooldownTicks: 520,
            fireBuffTicks: 0,
            speedBuffTicks: 140,
            instantResetFireCd: false,
            hpRestore: 220,
            shieldRestore: 120,
            constructionPulseTicks: 0,
            vfxTag: 'dragon_void_roar',
          ),
      };
    }
    final base = switch (spec.category) {
      ObjectCategory.machine => _machineSlots[abilitySlot],
      ObjectCategory.monster => _monsterSlots[abilitySlot],
      ObjectCategory.aircraft => _aircraftSlots[abilitySlot],
      ObjectCategory.mount => _mountSlots[abilitySlot],
      ObjectCategory.harvester => _harvesterSlots[abilitySlot],
      ObjectCategory.structure => (abilitySlot == 0 && spec.id.startsWith('wep_'))
          ? _turretOverloadSlot0
          : _structureSlots[abilitySlot],
      _ => null,
    };
    if (base == null) return null;
    final fIdx = spec.faction.index;
    if (fIdx < 0 || fIdx >= _factionAbilityFlavor.length) return base;
    final flavor = _factionAbilityFlavor[fIdx][abilitySlot];
    final vfxKind = switch (abilitySlot) {
      0 => 'burst',
      1 => 'overdrive',
      _ => 'repair',
    };
    final fTag = switch (spec.faction) {
      FactionId.solarHuman => 'solar',
      FactionId.axiomMachine => 'axiom',
      FactionId.chromeCyborg => 'cyborg',
      FactionId.astralAlien => 'alien',
      FactionId.gaiaMonster => 'gaia',
      FactionId.phageVirus => 'virus',
      FactionId.neutral => 'troop',
    };
    return TroopTacticalAbilitySpec(
      slot: base.slot,
      keyLabel: base.keyLabel,
      shortNamePtBr: flavor.$1,
      fullTitlePtBr: flavor.$2,
      summaryPtBr: '${flavor.$3} ${base.summaryPtBr}',
      cooldownTicks: base.cooldownTicks,
      fireBuffTicks: base.fireBuffTicks,
      speedBuffTicks: base.speedBuffTicks,
      instantResetFireCd: base.instantResetFireCd,
      hpRestore: base.hpRestore,
      shieldRestore: base.shieldRestore,
      constructionPulseTicks: base.constructionPulseTicks,
      vfxTag: '${fTag}_$vfxKind',
    );
  }

  /// `O(1)` faction-bespoke power identities (`[W]`, `[E]`, `[R]`) indexed by `FactionId.index`.
  static const List<List<(String, String, String)>> _factionAbilityFlavor =
      <List<(String, String, String)>>[
    // 0: solarHuman (Aurélio Vance)
    <(String, String, String)>[
      ('Prisma', 'Foco Helioprisma', 'Disparo prismático solar concentrado.'),
      ('Luz Solar', 'Égide Fotônica', 'Cúpula octogonal refrativa e impulso solar.'),
      ('Noosfera', 'Harmonia Solar', 'Reconstrução fotônica de malha e blindagem.'),
    ],
    // 1: axiomMachine (AXIOM-0)
    <(String, String, String)>[
      ('Gauss-X', 'Salva Gauss Tesselada', 'Aceleração eletromagnética de trilho.'),
      ('PEM-Core', 'Sobrecarga Tesseract', 'Onda hexagonal de sobreclock e defletor.'),
      ('Nanomalha', 'Compilação Auto-Reparo', 'Recompilação geométrica de titânio.'),
    ],
    // 2: chromeCyborg (Valéria Kross)
    <(String, String, String)>[
      ('Termo-Fogo', 'Barragem Termobárica', 'Salva incendiária de alta cadência.'),
      ('Nitro-V8', 'Turbo Adrenal Cromo', 'Pós-combustor de cromo e pico de escudo.'),
      ('Forja', 'Sutura Biomecânica', 'Injeção de sangue sintético pressurizado.'),
    ],
    // 3: astralAlien (Zha'Kael)
    <(String, String, String)>[
      ('Quasar', 'Lança de Dobra Quasar', 'Focalização de antimatéria de Áuriga.'),
      ('Véu Veyr', 'Dobra Gravitacional', 'Distorção espacial de velocidade e escudo.'),
      ('Síntese', 'Convergência Astral', 'Restauração dimensional de campo e casco.'),
    ],
    // 4: gaiaMonster (Krag'Mora)
    <(String, String, String)>[
      ('Ácido', 'Frenesi Neuro-Ácido', 'Rajada orgânica corrosiva em alta cadência.'),
      ('Rugido', 'Impulso da Selva', 'Avanço predatório com couraça bioelétrica.'),
      ('Simbiose', 'Regeneração de Gaia', 'Crescimento celular acelerado de carapaça.'),
    ],
    // 5: phageVirus (Nyx-Phage)
    <(String, String, String)>[
      ('Mutação', 'Sobrecarga Helicoidal', 'Disparo rápido de filamentos nanovirais.'),
      ('Enxame', 'Transdução Relâmpago', 'Aceleração polimórfica e capsídeo reativo.'),
      ('Fagocit.', 'Homeostase Ômega', 'Replicação molecular de biomassa e escudo.'),
    ],
  ];

  static bool supportsCategory(ObjectCategory category) {
    return category == ObjectCategory.machine ||
        category == ObjectCategory.monster ||
        category == ObjectCategory.aircraft ||
        category == ObjectCategory.mount ||
        category == ObjectCategory.harvester ||
        category == ObjectCategory.structure;
  }

  static const List<TroopTacticalAbilitySpec> _machineSlots =
      <TroopTacticalAbilitySpec>[
    TroopTacticalAbilitySpec(
      slot: 0,
      keyLabel: 'W',
      shortNamePtBr: 'Rajada',
      fullTitlePtBr: 'Rajada Concentrada',
      summaryPtBr: 'Disparo imediato e -35% intervalo de tiro por 5.0s (CD 16s).',
      cooldownTicks: 320,
      fireBuffTicks: 100,
      instantResetFireCd: true,
      vfxTag: 'troop_burst',
    ),
    TroopTacticalAbilitySpec(
      slot: 1,
      keyLabel: 'E',
      shortNamePtBr: 'Sobrecarga',
      fullTitlePtBr: 'Sobrecarga Motora',
      summaryPtBr: '+35% velocidade por 5.0s e +140 Escudo imediato (CD 18s).',
      cooldownTicks: 360,
      speedBuffTicks: 100,
      shieldRestore: 140,
      vfxTag: 'troop_overdrive',
    ),
    TroopTacticalAbilitySpec(
      slot: 2,
      keyLabel: 'R',
      shortNamePtBr: 'Reparo',
      fullTitlePtBr: 'Nano-Reparo',
      summaryPtBr: 'Restaura +240 Vida e +120 Escudo imediatamente (CD 21s).',
      cooldownTicks: 420,
      hpRestore: 240,
      shieldRestore: 120,
      vfxTag: 'troop_repair',
    ),
  ];

  static const List<TroopTacticalAbilitySpec> _monsterSlots =
      <TroopTacticalAbilitySpec>[
    TroopTacticalAbilitySpec(
      slot: 0,
      keyLabel: 'W',
      shortNamePtBr: 'Surto',
      fullTitlePtBr: 'Surto de Assalto',
      summaryPtBr: '+35% cadência de ataque e +30% velocidade por 4.5s (CD 14s).',
      cooldownTicks: 280,
      fireBuffTicks: 90,
      speedBuffTicks: 90,
      vfxTag: 'troop_burst',
    ),
    TroopTacticalAbilitySpec(
      slot: 1,
      keyLabel: 'E',
      shortNamePtBr: 'Égide',
      fullTitlePtBr: 'Égide Reativa',
      summaryPtBr: 'Projeta e restaura +180 Escudo imediato (CD 16s).',
      cooldownTicks: 320,
      shieldRestore: 180,
      vfxTag: 'troop_overdrive',
    ),
    TroopTacticalAbilitySpec(
      slot: 2,
      keyLabel: 'R',
      shortNamePtBr: 'Regenerar',
      fullTitlePtBr: 'Regeneração Vital',
      summaryPtBr: 'Restaura +200 Vida imediatamente (CD 19s).',
      cooldownTicks: 380,
      hpRestore: 200,
      vfxTag: 'troop_repair',
    ),
  ];

  static const List<TroopTacticalAbilitySpec> _aircraftSlots =
      <TroopTacticalAbilitySpec>[
    TroopTacticalAbilitySpec(
      slot: 0,
      keyLabel: 'W',
      shortNamePtBr: 'Salva',
      fullTitlePtBr: 'Salva de Precisão',
      summaryPtBr: 'Disparo imediato e -35% recarga de ataque por 4.0s (CD 15s).',
      cooldownTicks: 300,
      fireBuffTicks: 80,
      instantResetFireCd: true,
      vfxTag: 'troop_burst',
    ),
    TroopTacticalAbilitySpec(
      slot: 1,
      keyLabel: 'E',
      shortNamePtBr: 'Pós-Comb.',
      fullTitlePtBr: 'Pós-Combustor',
      summaryPtBr: '+45% velocidade aérea por 4.5s e +130 Escudo (CD 17s).',
      cooldownTicks: 340,
      speedBuffTicks: 90,
      shieldRestore: 130,
      vfxTag: 'troop_overdrive',
    ),
    TroopTacticalAbilitySpec(
      slot: 2,
      keyLabel: 'R',
      shortNamePtBr: 'Contramed.',
      fullTitlePtBr: 'Contramedidas',
      summaryPtBr: 'Restaura +180 Escudo e +120 Vida imediatamente (CD 19s).',
      cooldownTicks: 380,
      hpRestore: 120,
      shieldRestore: 180,
      vfxTag: 'troop_repair',
    ),
  ];

  static const List<TroopTacticalAbilitySpec> _mountSlots =
      <TroopTacticalAbilitySpec>[
    TroopTacticalAbilitySpec(
      slot: 0,
      keyLabel: 'W',
      shortNamePtBr: 'Arrancada',
      fullTitlePtBr: 'Arrancada de Vanguarda',
      summaryPtBr: '+45% velocidade e -25% recarga de ataque por 4.5s (CD 15s).',
      cooldownTicks: 300,
      fireBuffTicks: 90,
      speedBuffTicks: 90,
      vfxTag: 'troop_overdrive',
    ),
    TroopTacticalAbilitySpec(
      slot: 1,
      keyLabel: 'E',
      shortNamePtBr: 'Defletor',
      fullTitlePtBr: 'Pulso Defletor',
      summaryPtBr: 'Restaura +200 Escudo imediatamente (CD 16s).',
      cooldownTicks: 320,
      shieldRestore: 200,
      vfxTag: 'troop_overdrive',
    ),
    TroopTacticalAbilitySpec(
      slot: 2,
      keyLabel: 'R',
      shortNamePtBr: 'Revitalizar',
      fullTitlePtBr: 'Revitalizar',
      summaryPtBr: 'Restaura +180 Vida imediatamente (CD 18s).',
      cooldownTicks: 360,
      hpRestore: 180,
      vfxTag: 'troop_repair',
    ),
  ];

  static const List<TroopTacticalAbilitySpec> _harvesterSlots =
      <TroopTacticalAbilitySpec>[
    TroopTacticalAbilitySpec(
      slot: 0,
      keyLabel: 'W',
      shortNamePtBr: 'Solda Turbo',
      fullTitlePtBr: 'Solda Turbo',
      summaryPtBr: '+45% velocidade por 5.0s e +12 ticks de obra adjacente (CD 16s).',
      cooldownTicks: 320,
      speedBuffTicks: 100,
      constructionPulseTicks: 12,
      vfxTag: 'troop_overdrive',
    ),
    TroopTacticalAbilitySpec(
      slot: 1,
      keyLabel: 'E',
      shortNamePtBr: 'Campo Prot.',
      fullTitlePtBr: 'Campo Protetor',
      summaryPtBr: 'Restaura +160 Escudo imediatamente (CD 16s).',
      cooldownTicks: 320,
      shieldRestore: 160,
      vfxTag: 'troop_overdrive',
    ),
    TroopTacticalAbilitySpec(
      slot: 2,
      keyLabel: 'R',
      shortNamePtBr: 'Manutenção',
      fullTitlePtBr: 'Auto-Manutenção',
      summaryPtBr: 'Restaura +160 Vida imediatamente (CD 18s).',
      cooldownTicks: 360,
      hpRestore: 160,
      vfxTag: 'troop_repair',
    ),
  ];

  static const TroopTacticalAbilitySpec _turretOverloadSlot0 =
      TroopTacticalAbilitySpec(
    slot: 0,
    keyLabel: 'W',
    shortNamePtBr: 'Sobrecarga',
    fullTitlePtBr: 'Sobrecarga Defensiva',
    summaryPtBr: 'Zera recarga de tiro e -35% recarga por 6.0s (CD 18s).',
    cooldownTicks: 360,
    fireBuffTicks: 120,
    instantResetFireCd: true,
    vfxTag: 'troop_burst',
  );

  static const List<TroopTacticalAbilitySpec> _structureSlots =
      <TroopTacticalAbilitySpec>[
    TroopTacticalAbilitySpec(
      slot: 0,
      keyLabel: 'W',
      shortNamePtBr: 'Sobrecarga',
      fullTitlePtBr: 'Sobrecarga Defensiva',
      summaryPtBr: 'Projeta +260 Escudo imediato na estrutura (CD 18s).',
      cooldownTicks: 360,
      shieldRestore: 260,
      vfxTag: 'troop_overdrive',
    ),
    TroopTacticalAbilitySpec(
      slot: 1,
      keyLabel: 'E',
      shortNamePtBr: 'Barreira',
      fullTitlePtBr: 'Barreira Harmônica',
      summaryPtBr: 'Restaura +220 Escudo na estrutura concluída (CD 17s).',
      cooldownTicks: 340,
      shieldRestore: 220,
      vfxTag: 'troop_overdrive',
    ),
    TroopTacticalAbilitySpec(
      slot: 2,
      keyLabel: 'R',
      shortNamePtBr: 'Fortificar',
      fullTitlePtBr: 'Protocolo de Fortificação',
      summaryPtBr: 'Restaura +280 Vida e +140 Escudo na estrutura concluída (CD 22s).',
      cooldownTicks: 440,
      hpRestore: 280,
      shieldRestore: 140,
      vfxTag: 'troop_repair',
    ),
  ];
}

/// Immutable per-spec combat performance snapshot exported for the post-match dossier & replay JSON.
class TeamSpecCombatStat {
  final String specId;
  final int trainedCount;
  final int aliveCount;
  final int killsCount;
  final int damageDealt;
  final int damageTaken;

  const TeamSpecCombatStat({
    required this.specId,
    required this.trainedCount,
    required this.aliveCount,
    required this.killsCount,
    required this.damageDealt,
    this.damageTaken = 0,
  });
}

/// Immutable per-special-weapon telemetry row (`ULTIMATE-Ω`, Bimodal Siege Artillery & Hero `[Q]`).
class TeamSpecialWeaponStat {
  final String specId;
  final String label;
  final int shotsFired;
  final int damageDealt;
  final bool isHeroAbility;

  const TeamSpecialWeaponStat({
    required this.specId,
    required this.label,
    required this.shotsFired,
    required this.damageDealt,
    this.isHeroAbility = false,
  });
}

/// Immutable category breakdown for post-match analytics bar charts (`Soberano`, `Tropas`, `Defesas`, `Especiais`).
class TeamDamageCategoryTotals {
  final int byHero;
  final int byTroops;
  final int byDefense;
  final int bySpecial;

  const TeamDamageCategoryTotals({
    required this.byHero,
    required this.byTroops,
    required this.byDefense,
    required this.bySpecial,
  });
}

/// Deterministic post-match time-series sample captured in `O(1)` at 100-tick intervals.
class MatchTimelineSample {
  final int tick;
  final int damageDealt0;
  final int damageDealt1;
  final int damageTaken0;
  final int damageTaken1;
  final int mana0;
  final int mana1;
  final int troops0;
  final int troops1;
  final int kills0;
  final int kills1;
  final int crystals0;
  final int crystals1;

  const MatchTimelineSample({
    required this.tick,
    required this.damageDealt0,
    required this.damageDealt1,
    required this.damageTaken0,
    required this.damageTaken1,
    required this.mana0,
    required this.mana1,
    required this.troops0,
    required this.troops1,
    required this.kills0,
    required this.kills1,
    required this.crystals0,
    required this.crystals1,
  });
}

/// Deterministic 3-tier macro-logistics upkeep band governing Mana efficiency from `1` to `99` troops.
enum ArmyUpkeepTier {
  nominal,
  heavy,
  supreme,
}

/// Data-Oriented Entity Component System (Struct-of-Arrays) running at fixed 20Hz ticks.
/// Powers TERRAVEIN: SOVEREIGNS OF 3021 across all 6 Sovereign Classes, Mana/Crystal resonance,
/// Hero Mounts, Ultimate Weapons, recursive construction, strategic 99-troop logistics,
/// and bit-exact Lockstep/Replays.
class SimulationWorld {
  static const int ticksPerSecond = 20;
  static const int maxEntities = 2048;
  static const int maxProjectiles = 768;
  static const int maxFlowFields = 48;
  /// Strategic headcount cap: up to **99 active mobile troops** per Sovereign team (`v6.2.0+40`).
  static const int maxTroopsPerTeam = 99;
  /// `1` actively training unit + `98` queued FIFO orders = **99** total queue depth per producer/Sovereign.
  static const int maxProdQueue = 98;
  static const int baseCitadelTroopCap = 20;
  static const int sovereignExpeditionBaseManaPerSec = 4;
  static const int sovereignExpeditionBaseTroopCap = 8;
  static const int reactorTroopCapBonus = 15;
  static const int producerTroopCapBonus = 6;
  static const int crystalTroopCapBonus = 5;
  static const int upkeepNominalMaxTroops = 35;
  static const int upkeepHeavyMaxTroops = 68;

  static const int team0 = 0;
  static const int team1 = 1;
  static const int teamNeutral = 2;

  // Legacy aliases preserved for compatibility
  static const int teamVanguard = team0;
  static const int teamSynapse = team1;

  static const int fogUnexplored = 0;
  static const int fogExplored = 1;
  static const int fogVisible = 2;

  /// Tactical radius (`6.5` cells in Q16.16 milli-cells) of `Sinapse Iluminada`
  /// luminous shield regeneration around `hero_solar` and completed `str_crystal_solar`.
  static const int solarSynapseAuraMilliCells = 6500;
  static const int solarSynapseExtraShieldRegen = 5;
  static const int maxSolarHarmonyCrystalBonus = 4;

  /// Tactical radius (`6.5` cells in Q16.16 milli-cells) of AXIOM-0's `Malha Auto-Reparadora`
  /// nanomechanical reconstruction & deflector mesh around `hero_axiom` and completed `str_crystal_axiom`.
  static const int axiomMatrixAuraMilliCells = 6500;
  static const int axiomBaseHpRegen = 7;
  static const int axiomMatrixExtraHpRegen = 5;
  static const int axiomMatrixExtraShieldRegen = 3;
  static const int maxAxiomCompilationCrystalBonus = 4;

  /// Tactical radius (`6.5` cells in Q16.16 milli-cells) of Valéria Kross's
  /// `Reator Cromo-Fúria & Forja Viva` pressurized synthetic blood regeneration
  /// around `hero_cyborg` and completed Forjas (`bas_cyborg`, `rea_cyborg`).
  static const int cyborgForgeAuraMilliCells = 6500;
  static const int cyborgPressurizedBloodRegen = 6;
  static const int maxCyborgForgeCrystalBonus = 4;

  /// Tactical radius (`6.5` cells in Q16.16 milli-cells) of Zha'Kael's `Véu Dimensional`
  /// astral shield mesh around `hero_alien` and completed `str_crystal_alien`.
  static const int astralVeilAuraMilliCells = 6500;
  static const int astralVeilExtraShieldRegen = 4;
  static const int maxAstralAnchorCrystalBonus = 4;

  /// Tactical radius (`6.5` cells in Q16.16 milli-cells) of Krag'Mora's `Florescimento Selvagem`
  /// bioelectric HP & carapace shield regeneration around `hero_gaia` and completed `str_crystal_gaia`.
  static const int gaiaBioAuraMilliCells = 6500;
  static const int gaiaBioExtraHpRegen = 6;
  static const int gaiaBioExtraShieldRegen = 3;
  static const int maxGaiaResonanceCrystalBonus = 4;

  /// Tactical radius (`6.5` cells in Q16.16 milli-cells) of Nyx-Phage's `Replicação Exponencial`
  /// nanoviral homeostasis around `hero_virus` and completed `str_crystal_virus`.
  static const int phageHomeostasisAuraMilliCells = 6500;
  static const int phageHomeostasisExtraShieldRegen = 5;
  static const int phageHomeostasisHpRegen = 6;
  static const int maxPhageReplicationCrystalBonus = 4;
  static const int phageCrystalSpeedBonusPct = 4;

  final GameCatalog catalog;
  final int mapWidth;
  final int mapHeight;
  final int initialSeed;
  final DeterministicRng rng;
  final FactionId team0Faction;
  final FactionId team1Faction;
  final bool enableEnemyAi;
  final bool attractBothTeamsAi;
  final int aiTeam;
  final AiDifficulty aiDifficulty;

  int currentTick = 0;
  int _nextEntityId = 1;
  int _nextFlowSlot = 0;
  MatchStatus matchStatus = MatchStatus.ongoing;

  // --- Team Mana Economy & Crystal Resonance ---
  /// Stores current Mana for each team (`teamMinerals[team]` kept as field name for compatibility).
  final Int32List teamMinerals = Int32List(3);
  /// Stores current Plugged Energy Crystals count for each team (`teamPlasma` kept as alias).
  final Int32List teamPlasma = Int32List(3);
  final Int32List teamPluggedCrystals = Int32List(3);
  final Int32List teamManaPerSec = Int32List(3);
  final Int32List teamBaseManaPerSec = Int32List(3);
  /// Deterministic Mana efficiency percentage (`100`, `85`, or `70`) based on active troop upkeep tier.
  final Int32List teamUpkeepPercent = Int32List(3)..fillRange(0, 3, 100);
  final Int32List teamActiveTroopCount = Int32List(3);
  final Int32List teamQueuedTroopCount = Int32List(3);
  final Int32List teamPeakTroopCount = Int32List(3);
  final Int32List teamSupplyUsed = Int32List(3);
  final Int32List teamSupplyCap = Int32List(3);
  final Int32List teamUnitsTrained = Int32List(3);
  final Int32List teamStructuresBuilt = Int32List(3);
  final Int32List teamCrystalsPluggedTotal = Int32List(3);
  final Int32List teamPeakCrystals = Int32List(3);
  final Int32List teamTotalManaCollected = Int32List(3);
  final Int32List teamTotalDamageDealt = Int32List(3);
  final Int32List teamTotalDamageTaken = Int32List(3);
  final Int32List teamHeroAbilityCasts = Int32List(3);
  final Int32List teamHeroAbilityDamage = Int32List(3);
  final Int32List teamDamageByHero = Int32List(3);
  final Int32List teamDamageByTroops = Int32List(3);
  final Int32List teamDamageByDefense = Int32List(3);
  final Int32List teamDamageBySpecial = Int32List(3);
  final Int32List teamTroopsEliminated = Int32List(3);
  final Int32List teamStructuresDestroyed = Int32List(3);
  final Int32List teamEnemiesEliminated = Int32List(3);
  late final Int32List specTrainedByTeam;
  late final Int32List specKillsByTeam;
  late final Int32List specDamageDealtByTeam;
  late final Int32List specDamageTakenByTeam;
  late final Int32List specSpecialShotsByTeam;
  late final Int32List specSpecialDamageByTeam;
  final Uint8List _teamHadStructures = Uint8List(3);
  final Uint8List _teamHadCommander = Uint8List(3);

  // --- v6.4.0: Fixed-Capacity O(1) Post-Match Timeline Sampler ---
  static const int maxTimelineSamples = 180;
  int _timelineCount = 0;
  int _timelineStrideTicks = 100;
  final Int32List _tlTick = Int32List(maxTimelineSamples);
  final Int32List _tlDmgDealt0 = Int32List(maxTimelineSamples);
  final Int32List _tlDmgDealt1 = Int32List(maxTimelineSamples);
  final Int32List _tlDmgTaken0 = Int32List(maxTimelineSamples);
  final Int32List _tlDmgTaken1 = Int32List(maxTimelineSamples);
  final Int32List _tlMana0 = Int32List(maxTimelineSamples);
  final Int32List _tlMana1 = Int32List(maxTimelineSamples);
  final Int32List _tlTroops0 = Int32List(maxTimelineSamples);
  final Int32List _tlTroops1 = Int32List(maxTimelineSamples);
  final Int32List _tlKills0 = Int32List(maxTimelineSamples);
  final Int32List _tlKills1 = Int32List(maxTimelineSamples);
  final Int32List _tlCrystals0 = Int32List(maxTimelineSamples);
  final Int32List _tlCrystals1 = Int32List(maxTimelineSamples);

  static const int winCauseNone = 0;
  static const int winCauseCommanderEliminated = 1;
  static const int winCauseStructuresAnnihilated = 2;

  /// `0` = ongoing, `1` = Sovereign Commander eliminated (Regicide), `2` = All structures destroyed.
  int winningCauseCode = winCauseNone;

  // --- Contiguous Entity Arrays (Struct-of-Arrays) ---
  final Uint8List active = Uint8List(maxEntities);
  final Int32List entityIds = Int32List(maxEntities);
  final Int32List specIndices = Int32List(maxEntities);
  final Uint8List teamIds = Uint8List(maxEntities);
  final Int32List posXRaw = Int32List(maxEntities);
  final Int32List posYRaw = Int32List(maxEntities);
  final Int32List facingXRaw = Int32List(maxEntities);
  final Int32List facingYRaw = Int32List(maxEntities);
  final Int32List hp = Int32List(maxEntities);
  final Int32List maxHp = Int32List(maxEntities);
  final Int32List shield = Int32List(maxEntities);
  final Int32List maxShield = Int32List(maxEntities);
  final Int32List cooldownTicks = Int32List(maxEntities);
  final Int32List abilityCooldownLeft = Int32List(maxEntities);
  final Int32List troopAbilityCd0 = Int32List(maxEntities);
  final Int32List troopAbilityCd1 = Int32List(maxEntities);
  final Int32List troopAbilityCd2 = Int32List(maxEntities);
  final Int32List troopFireBuffTicks = Int32List(maxEntities);
  final Int32List troopSpeedBuffTicks = Int32List(maxEntities);
  final Uint8List orders = Uint8List(maxEntities);
  final Int32List targetEntityIds = Int32List(maxEntities);
  final Int32List targetXRaw = Int32List(maxEntities);
  final Int32List targetYRaw = Int32List(maxEntities);
  final Int32List flowSlots = Int32List(maxEntities);
  final Uint8List _blockedMoveTicks = Uint8List(maxEntities);
  final Int32List cargoAmount = Int32List(maxEntities);
  final Uint8List cargoIsPlasma = Uint8List(maxEntities);
  final Int32List resourceRemaining = Int32List(maxEntities);

  // --- Hero Sovereign Progression (Mount & Ultimate Weapon) ---
  final Uint8List heroMounted = Uint8List(maxEntities);
  final Uint8List heroUltimateEquipped = Uint8List(maxEntities);
  final Int32List equippedWeaponSpecIndex = Int32List(maxEntities)
    ..fillRange(0, maxEntities, -1);

  // --- Construction & Multi-Slot Creation Queue ---
  final Uint8List underConstruction = Uint8List(maxEntities);
  final Uint8List constructionStarted = Uint8List(maxEntities);
  final Uint8List activeBuildersOnSlot = Uint8List(maxEntities);
  final Uint16List abandonedConstructionTicks = Uint16List(maxEntities);
  final Int32List _constructionProgressAccum = Int32List(maxEntities);
  final Int32List _constructionDecayAccum = Int32List(maxEntities);
  final Int32List constructionTicksLeft = Int32List(maxEntities);
  final Int32List constructionTotalTicks = Int32List(maxEntities);
  final Int32List producingSpecIndex = Int32List(maxEntities)
    ..fillRange(0, maxEntities, -1);
  final Int32List productionTicksLeft = Int32List(maxEntities);
  final Int32List _productionProgressAccum = Int32List(maxEntities);
  final Int32List prodQueueCount = Int32List(maxEntities);
  final Int32List prodQueueSpecs = Int32List(maxEntities * maxProdQueue)
    ..fillRange(0, maxEntities * maxProdQueue, -1);
  final Int32List rallyXRaw = Int32List(maxEntities);
  final Int32List rallyYRaw = Int32List(maxEntities);

  // --- Contiguous Projectile Pool ---
  final Uint8List projActive = Uint8List(maxProjectiles);
  final Uint8List projTeam = Uint8List(maxProjectiles);
  final Int32List projSpecIndex = Int32List(maxProjectiles);
  final Int32List projStartXRaw = Int32List(maxProjectiles);
  final Int32List projStartYRaw = Int32List(maxProjectiles);
  final Int32List projXRaw = Int32List(maxProjectiles);
  final Int32List projYRaw = Int32List(maxProjectiles);
  final Int32List projTargetXRaw = Int32List(maxProjectiles);
  final Int32List projTargetYRaw = Int32List(maxProjectiles);
  final Int32List projTargetEntityId = Int32List(maxProjectiles);
  final Int32List projDamage = Int32List(maxProjectiles);
  final Int32List projSplashMilli = Int32List(maxProjectiles);
  final Int32List projTicksLeft = Int32List(maxProjectiles);
  final Int32List projTotalTicks = Int32List(maxProjectiles);
  final Uint8List projFromAir = Uint8List(maxProjectiles);
  final Uint8List projCategory = Uint8List(maxProjectiles);
  final Int32List projAttackerSpecIndex = Int32List(maxProjectiles)
    ..fillRange(0, maxProjectiles, -1);

  // --- v6.0.0 / v6.2.0: Bimodal Artillery Lock, ULTIMATE-Ω 1/1 MAX Bitmask & Active Homing Missile Pool (Zero-GC!) ---
  static const int maxHomingIcbms = 32;
  static const int homingKindUltimateReactor = 0;
  static const int homingKindSolarObeliscoMissile = 1;
  /// `1` if team `t` (`0` or `1`) has initiated/built its unique `1/1 MAX` ULTIMATE-Ω reactor in this match.
  final Uint8List teamUltimateReactorBuilt = Uint8List(3);
  /// `1` if team `t` (`0` or `1`) has completed/consecrated its unique `1/1 MAX • TEMPLO` Citadel in this match.
  final Uint8List teamCitadelTempleConsumed = Uint8List(3);
  /// `0 = none`, `1 = long-range orbital laser/missile lock`, `2 = close-range 6-bomb lock`, `3 = manual [Q] ICBM lock`.
  final Uint8List weaponLockMode = Uint8List(maxEntities);
  final Int32List weaponLockTicksLeft = Int32List(maxEntities);
  final Int32List weaponLockTargetId = Int32List(maxEntities);
  final Int32List weaponLockXRaw = Int32List(maxEntities);
  final Int32List weaponLockYRaw = Int32List(maxEntities);
  final Int32List weaponCloseCooldownTicks = Int32List(maxEntities);

  final Uint8List icbmActive = Uint8List(maxHomingIcbms);
  final Uint8List icbmKind = Uint8List(maxHomingIcbms);
  final Uint8List icbmTeam = Uint8List(maxHomingIcbms);
  final Int32List icbmSpecIndex = Int32List(maxHomingIcbms);
  final Int32List icbmStartXRaw = Int32List(maxHomingIcbms);
  final Int32List icbmStartYRaw = Int32List(maxHomingIcbms);
  final Int32List icbmXRaw = Int32List(maxHomingIcbms);
  final Int32List icbmYRaw = Int32List(maxHomingIcbms);
  final Int32List icbmTargetEntityId = Int32List(maxHomingIcbms);
  final Int32List icbmTargetXRaw = Int32List(maxHomingIcbms);
  final Int32List icbmTargetYRaw = Int32List(maxHomingIcbms);
  final Int32List icbmFlightTick = Int32List(maxHomingIcbms);
  final Int32List icbmTotalTicks = Int32List(maxHomingIcbms);
  final Int32List icbmDamage = Int32List(maxHomingIcbms);
  final Int32List icbmSplashMilli = Int32List(maxHomingIcbms);
  final Int32List icbmCraterMilli = Int32List(maxHomingIcbms);

  /// `O(1)` check whether [teamId] has already built its unique `1/1 MAX` ULTIMATE-Ω superweapon this match.
  bool hasTeamBuiltUltimateReactor(int teamId) =>
      teamId >= 0 &&
      teamId < teamUltimateReactorBuilt.length &&
      teamUltimateReactorBuilt[teamId] != 0;

  bool hasActiveOrUnderConstructionMainBase(int teamId) {
    for (var i = 0; i <= _activeHighWater; i++) {
      if (active[i] != 0 &&
          teamIds[i] == teamId &&
          catalog.byIndex(specIndices[i]).isMainBase) {
        return true;
      }
    }
    return false;
  }

  bool hasCompletedMainBase(int teamId) {
    for (var i = 0; i <= _activeHighWater; i++) {
      if (active[i] != 0 &&
          teamIds[i] == teamId &&
          underConstruction[i] == 0 &&
          catalog.byIndex(specIndices[i]).isMainBase) {
        return true;
      }
    }
    return false;
  }

  /// Returns `true` once [teamId] has completed its unique Citadel-Temple (`1/1`) in this match.
  bool hasTeamConsecratedCitadelTemple(int teamId) =>
      teamId >= 0 &&
      teamId < teamCitadelTempleConsumed.length &&
      (teamCitadelTempleConsumed[teamId] != 0 || hasCompletedMainBase(teamId));

  /// Returns `true` if [teamId] already built OR currently has an active/unfinished Temple blueprint (`1/1`).
  bool hasTeamConsumedCitadelTemple(int teamId) =>
      teamId >= 0 &&
      teamId < teamCitadelTempleConsumed.length &&
      (teamCitadelTempleConsumed[teamId] != 0 ||
          hasActiveOrUnderConstructionMainBase(teamId));

  /// Structures/troops requiring a consecrated Citadel-Temple (`1/1`) before creation.
  static bool specRequiresConsecratedTemple(GameObjectSpec spec) {
    if (spec.isEnergyCrystal ||
        spec.isDefensiveWall ||
        spec.isMainBase ||
        spec.isCommander ||
        spec.category == ObjectCategory.resourceNode ||
        spec.category == ObjectCategory.obstacle ||
        spec.category == ObjectCategory.projectile) {
      return false;
    }
    return spec.isStructure ||
        spec.isMount ||
        spec.isSovereignSpecialTroop ||
        spec.isUltimateWeapon ||
        spec.requiredCrystals >= 1;
  }

  /// True when [teamId] already plugged enough crystals for [spec] but still needs to build its Citadel-Temple.
  bool isSpecWaitingForTemple(int teamId, GameObjectSpec spec) =>
      pluggedCrystalsOfTeam(teamId) >= spec.requiredCrystals &&
      specRequiresConsecratedTemple(spec) &&
      !hasTeamConsecratedCitadelTemple(teamId);

  /// `O(1)` authoritative check combining crystal unlock, Temple consecration & `1/1 MAX` match limits.
  bool canTeamBuildSpec(int teamId, GameObjectSpec spec) {
    if (!isSpecUnlockedForTeam(teamId, spec)) return false;
    if (spec.isMainBase && hasTeamConsumedCitadelTemple(teamId)) return false;
    if (spec.isUltimateReactor && hasTeamBuiltUltimateReactor(teamId)) return false;
    return true;
  }

  // --- Shared Flow Field Pool, O(1) Memoization, Fog of War, Reference-Counted Collision & O(1) SAT DP ---
  late final List<FlowFieldGrid> flowFields;
  final Int32List _flowGoalKey = Int32List(maxFlowFields)
    ..fillRange(0, maxFlowFields, -1);
  final Int32List _flowTerrainStamp = Int32List(maxFlowFields);
  final Uint8List _flowRefreshMark = Uint8List(maxFlowFields);
  int _terrainStamp = 1;
  int fogGeneration = 0;

  // --- Deterministic 3-Phase AI Strategic Pacing State ---
  final Int32List _aiLastCrystalPlugTick = Int32List(3)
    ..fillRange(0, 3, -10000);
  final Int32List _aiWavesSent = Int32List(3);
  final Uint8List _aiProvoked = Uint8List(3);

  final Uint8List terrainBlocked;
  final Uint8List terrainBlockedCount;
  /// `0` = flat ground, `1..999` = navigable sculpted mountain ramp slope, `1000` = buildable summit plateau.
  final Uint16List terrainElevationMilli;

  /// v7.1.0: Signed permanent crater relief delta (milli-cells, `-3200..+480`) painted by
  /// `ult_solar_vance_helionova` hydrogen blasts. Never touches `terrainBlocked` (100% walkable).
  final Int16List craterReliefMilli;
  Int32List? _blockedSat;
  bool _blockedSatDirty = true;

  // --- v6.4.0: Mutual Stealth Tall Brush (`3+3` Zones, Strict O(1) Visibility & Combat Guard) ---
  static const int maxStealthBrushes = 6;
  static const int noStealthBrush = 255;
  int _brushCount = 0;
  final Int32List _brushCenterXRaw = Int32List(maxStealthBrushes);
  final Int32List _brushCenterYRaw = Int32List(maxStealthBrushes);
  final Int32List _brushRadiusMilli = Int32List(maxStealthBrushes);
  final Int32List _brushRadiusRaw = Int32List(maxStealthBrushes);
  final Int32List _brushRadiusSqScaled = Int32List(maxStealthBrushes);
  final Uint8List entityBrushZone = Uint8List(maxEntities)
    ..fillRange(0, maxEntities, 255);
  final Uint16List teamBrushPresence = Uint16List(3 * maxStealthBrushes);

  // --- v6.4.0: Permanent Active Power [Q] Craters & Balanced Residual Hazard (Zero-GC Fixed Pool) ---
  static const int maxAbilityCraters = 32;
  final Uint8List abilityCraterActive = Uint8List(maxAbilityCraters);
  final Uint8List abilityCraterTeam = Uint8List(maxAbilityCraters);
  final Uint8List abilityCraterFaction = Uint8List(maxAbilityCraters);
  final Int32List abilityCraterXRaw = Int32List(maxAbilityCraters);
  final Int32List abilityCraterYRaw = Int32List(maxAbilityCraters);
  final Int32List abilityCraterRadiusMilli = Int32List(maxAbilityCraters);
  final Int32List abilityCraterTickCreated = Int32List(maxAbilityCraters);
  final Uint8List abilityCraterVariant = Uint8List(maxAbilityCraters);
  final Int8List lastHeroAbilityVariantByTeam = Int8List(3)..fillRange(0, 3, -1);
  int abilityCraterCount = 0;
  int _abilityCraterHead = 0;

  // --- v7.0.0: Crateras Nucleares Eternas (`ult_solar_vance_helionova`) (Zero-GC Fix32) ---
  static const int maxNuclearCraters = 8;

  // --- v7.1.0: Hydrogen-Bomb Blast Zones & Deep Navigable Crater Relief (`Fix32`/int milli-cells) ---
  static const int hBombOuterRadiusMilli = 26000;
  static const int hBombZone1RadiusMilli = 8500;
  static const int hBombZone2RadiusMilli = 17500;
  static const int hBombZone1Damage = 2800;
  static const int hBombZone2EdgeDamage = 950;
  static const int hBombZone3EdgeDamage = 260;
  static const int hBombKnockbackNearMilli = 3000;
  static const int hBombKnockbackFarMilli = 1500;
  static const int nuclearCraterOuterRadiusMilli = 6500;
  static const int nuclearCraterRimStartMilli = 5200;
  static const int nuclearCraterBasinRadiusMilli = 2200;
  static const int nuclearCraterBuildBlockMilli = 5800;
  static const int nuclearCraterRimHeightMilli = 480;
  static const int nuclearCraterDepthMilli = -3200;
  static const int nuclearCraterResidualRadiusMilli = 5500;
  static const int nuclearCraterResidualDamage = 35;
  static const int nuclearCraterUphillSpeedPct = 88;

  static int _smoothstep1000(int t) {
    final c = t < 0 ? 0 : (t > 1000 ? 1000 : t);
    return (c * c * (3000 - 2 * c)) ~/ 1000000;
  }

  /// Pure `O(1)` integer radial crater relief profile (milli-cells) for radial distance [rMilli]:
  /// `r >= 6.5` => `0` • rim `6.5..5.2` => smoothstep `0 -> +480` • walls `5.2..2.2` =>
  /// smoothstep `+480 -> -3200` • basin `r <= 2.2` => flat `-3200`.
  static int craterReliefProfileMilli(int rMilli) {
    if (rMilli >= nuclearCraterOuterRadiusMilli) return 0;
    if (rMilli >= nuclearCraterRimStartMilli) {
      final t = ((nuclearCraterOuterRadiusMilli - rMilli) * 1000) ~/
          (nuclearCraterOuterRadiusMilli - nuclearCraterRimStartMilli);
      return (nuclearCraterRimHeightMilli * _smoothstep1000(t)) ~/ 1000;
    }
    if (rMilli > nuclearCraterBasinRadiusMilli) {
      final t = ((rMilli - nuclearCraterBasinRadiusMilli) * 1000) ~/
          (nuclearCraterRimStartMilli - nuclearCraterBasinRadiusMilli);
      final span = nuclearCraterRimHeightMilli - nuclearCraterDepthMilli;
      return nuclearCraterDepthMilli + (span * _smoothstep1000(t)) ~/ 1000;
    }
    return nuclearCraterDepthMilli;
  }

  /// Hydrogen-bomb radial damage (`Fix32`-safe ints) for distance [dMilli]: `2800` (`<= 8.5`),
  /// `2800 -> 950` (`<= 17.5`), `950 -> 260` (`<= 26.0`), else `0`.
  static int hBombDamageAtMilli(int dMilli) {
    if (dMilli > hBombOuterRadiusMilli) return 0;
    if (dMilli <= hBombZone1RadiusMilli) return hBombZone1Damage;
    if (dMilli <= hBombZone2RadiusMilli) {
      final span = hBombZone2RadiusMilli - hBombZone1RadiusMilli;
      return hBombZone1Damage -
          (((hBombZone1Damage - hBombZone2EdgeDamage) *
                  (dMilli - hBombZone1RadiusMilli)) ~/
              span);
    }
    final span = hBombOuterRadiusMilli - hBombZone2RadiusMilli;
    return hBombZone2EdgeDamage -
        (((hBombZone2EdgeDamage - hBombZone3EdgeDamage) *
                (dMilli - hBombZone2RadiusMilli)) ~/
            span);
  }
  final Uint8List nuclearCraterActive = Uint8List(maxNuclearCraters);
  final Uint8List nuclearCraterTeam = Uint8List(maxNuclearCraters);
  final Uint8List nuclearCraterFaction = Uint8List(maxNuclearCraters);
  final Int32List nuclearCraterXRaw = Int32List(maxNuclearCraters);
  final Int32List nuclearCraterYRaw = Int32List(maxNuclearCraters);
  final Int32List nuclearCraterRadiusMilli = Int32List(maxNuclearCraters);
  final Int32List nuclearCraterTickCreated = Int32List(maxNuclearCraters);
  int nuclearCraterCount = 0;
  int _nuclearCraterHead = 0;

  // --- v6.5.0: Cidadela Noosférica Lumina (`bas_solar`) 4-Sphere Voltaic Defense (Zero-GC Fix32) ---
  static const int solarCitadelMaxTargets = 4;
  static const int solarCitadelInnerCritRangeMilli = 7500;
  static const int solarCitadelBaseDamage = 120;
  /// Exact `1.125x` in Q16.16 (`(120 * 73728) >> 16 == 135`).
  static const int solarCitadelCritTier1MultiplierRaw = 73728;
  /// Exact Q16.16 multiplier yielding `145` (`(120 * 79190) >> 16 == 145`, ~`1.2083x`).
  static const int solarCitadelCritTier2MultiplierRaw = 79190;
  static const int solarCitadelCritTier2Damage =
      (solarCitadelBaseDamage * solarCitadelCritTier2MultiplierRaw) >> 16;
  static const List<int> _solarPylonOffX = <int>[0, 900, 0, -900]; // N, E, S, W
  static const List<int> _solarPylonOffY = <int>[-900, 0, 900, 0];
  static const List<int> _solarPylonPerms24 = <int>[
    0, 1, 2, 3, 0, 1, 3, 2, 0, 2, 1, 3, 0, 2, 3, 1, 0, 3, 1, 2, 0, 3, 2, 1,
    1, 0, 2, 3, 1, 0, 3, 2, 1, 2, 0, 3, 1, 2, 3, 0, 1, 3, 0, 2, 1, 3, 2, 0,
    2, 0, 1, 3, 2, 0, 3, 1, 2, 1, 0, 3, 2, 1, 3, 0, 2, 3, 0, 1, 2, 3, 1, 0,
    3, 0, 1, 2, 3, 0, 2, 1, 3, 1, 0, 2, 3, 1, 2, 0, 3, 2, 0, 1, 3, 2, 1, 0,
  ];
  final Int32List _citadelCandSlots = Int32List(solarCitadelMaxTargets);
  final Int32List _citadelCandDistSq = Int32List(solarCitadelMaxTargets);
  final Int32List _citadelCandDxMilli = Int32List(solarCitadelMaxTargets);
  final Int32List _citadelCandDyMilli = Int32List(solarCitadelMaxTargets);
  final Int32List _citadelCandEntityIds = Int32List(solarCitadelMaxTargets);
  final Int32List _citadelAssignedPylons = Int32List(solarCitadelMaxTargets);
  final Uint8List fogTeam0;
  final Uint8List fogTeam1;
  late final Int32List _cellHead;
  final Int32List _cellPrev = Int32List(maxEntities)
    ..fillRange(0, maxEntities, -1);
  final Int32List _cellNext = Int32List(maxEntities)
    ..fillRange(0, maxEntities, -1);
  final Int32List _entityCell = Int32List(maxEntities)
    ..fillRange(0, maxEntities, -1);
  final Int32List _socketSlots = Int32List(64)..fillRange(0, 64, -1);
  int _socketCount = 0;
  final Int32List _auraEmitterSlots0 = Int32List(maxEntities);
  final Int32List _auraEmitterSlots1 = Int32List(maxEntities);
  // Pre-allocated Zero-GC buffers for 2-pass deterministic Jacobi solid collision resolution
  final Int32List _corrDxRaw = Int32List(maxEntities);
  final Int32List _corrDyRaw = Int32List(maxEntities);
  final Uint8List _corrMoved = Uint8List(maxEntities);
  // Incremental O(V_lit) Fog-of-War dirty lists (avoids scanning all 43,008 cells at 4Hz!)
  late final Int32List _litCells0;
  late final Int32List _litCells1;
  int _litCount0 = 0;
  int _litCount1 = 0;
  bool _deferEconomyTelemetry = false;

  int _activeHighWater = -1;
  int _firstFreeSlot = 0;
  int _projHighWater = -1;
  int _firstFreeProjSlot = 0;

  /// Upper inclusive slot index currently active (`-1` when world is empty).
  /// Allows client renderers and ECS passes to iterate `0..activeHighWaterSlot` in `O(E)`.
  int get activeHighWaterSlot => _activeHighWater;

  /// Upper inclusive projectile slot index currently active (`-1` when none in flight).
  int get projHighWaterSlot => _projHighWater;

  /// Current 3-phase strategic state of the AI for [teamId] (`O(1)`).
  AiStrategicPhase strategicPhaseOfTeam(int teamId) {
    if (aiDifficulty.isPacifist) return AiStrategicPhase.foundationPact;
    if (currentTick < aiDifficulty.peaceGraceTicks) {
      return AiStrategicPhase.foundationPact;
    }
    if (currentTick < aiDifficulty.totalWarTick) {
      return AiStrategicPhase.sanctuaryContest;
    }
    return AiStrategicPhase.sovereignWar;
  }

  /// Remaining Foundation Pact grace ticks before AI may contest central sanctuaries (`0` once expired).
  int peaceGraceTicksRemainingForTeam(int teamId) {
    if (aiDifficulty.isPacifist) return aiDifficulty.peaceGraceTicks;
    final rem = aiDifficulty.peaceGraceTicks - currentTick;
    return rem > 0 ? rem : 0;
  }

  bool isTeamProvoked(int teamId) => teamId >= 0 && teamId < 3 && _aiProvoked[teamId] != 0;

  int aiWavesSentByTeam(int teamId) => teamId >= 0 && teamId < 3 ? _aiWavesSent[teamId] : 0;

  final List<CommandIntent> _commandQueue = <CommandIntent>[];
  final List<CommandIntent> recordedCommands = <CommandIntent>[];
  final List<SimVfxEvent> recentEvents = <SimVfxEvent>[];

  SimulationWorld({
    required this.catalog,
    this.mapWidth = Earth3021MapLayout.continentalWidth,
    this.mapHeight = Earth3021MapLayout.continentalHeight,
    int seed = 302101,
    this.team0Faction = FactionId.solarHuman,
    this.team1Faction = FactionId.phageVirus,
    this.enableEnemyAi = true,
    this.attractBothTeamsAi = false,
    this.aiTeam = team1,
    this.aiDifficulty = AiDifficulty.recruit,
  })  : initialSeed = seed,
        rng = DeterministicRng(seed),
        terrainBlocked = Uint8List(mapWidth * mapHeight),
        terrainBlockedCount = Uint8List(mapWidth * mapHeight),
        terrainElevationMilli = Uint16List(mapWidth * mapHeight),
        craterReliefMilli = Int16List(mapWidth * mapHeight),
        fogTeam0 = Uint8List(mapWidth * mapHeight),
        fogTeam1 = Uint8List(mapWidth * mapHeight),
        _cellHead = Int32List(mapWidth * mapHeight)
          ..fillRange(0, mapWidth * mapHeight, -1) {
    _litCells0 = Int32List(mapWidth * mapHeight);
    _litCells1 = Int32List(mapWidth * mapHeight);
    final ledgerLen = 3 * catalog.objects.length;
    specTrainedByTeam = Int32List(ledgerLen);
    specKillsByTeam = Int32List(ledgerLen);
    specDamageDealtByTeam = Int32List(ledgerLen);
    specDamageTakenByTeam = Int32List(ledgerLen);
    specSpecialShotsByTeam = Int32List(ledgerLen);
    specSpecialDamageByTeam = Int32List(ledgerLen);
    final sharedFlowCosts = Uint8List(mapWidth * mapHeight)
      ..fillRange(0, mapWidth * mapHeight, 1);
    final sharedFlowScratch =
        FlowFieldScratch(initialCells: mapWidth * mapHeight);
    flowFields = List<FlowFieldGrid>.generate(
      maxFlowFields,
      (_) => FlowFieldGrid(
        width: mapWidth,
        height: mapHeight,
        sharedCosts: sharedFlowCosts,
        sharedScratch: sharedFlowScratch,
      ),
      growable: false,
    );
  }

  /// Canonical archenemy pairing for Earth 3021 lore & live showcase theaters (`O(1)`).
  static FactionId defaultRivalFor(FactionId player) {
    return switch (player) {
      FactionId.solarHuman => FactionId.phageVirus,
      FactionId.axiomMachine => FactionId.chromeCyborg,
      FactionId.chromeCyborg => FactionId.axiomMachine,
      FactionId.astralAlien => FactionId.gaiaMonster,
      FactionId.gaiaMonster => FactionId.astralAlien,
      FactionId.phageVirus => FactionId.solarHuman,
      FactionId.neutral => FactionId.phageVirus,
    };
  }

  factory SimulationWorld.forMap({
    required GameCatalog catalog,
    required String mapId,
    int seed = 302101,
    FactionId team0Faction = FactionId.solarHuman,
    FactionId team1Faction = FactionId.phageVirus,
    bool enableEnemyAi = true,
    bool attractBothTeamsAi = false,
    int aiTeam = team1,
    AiDifficulty aiDifficulty = AiDifficulty.recruit,
  }) {
    final map = TheaterMaps.byId(mapId);
    final world = SimulationWorld(
      catalog: catalog,
      mapWidth: map.width,
      mapHeight: map.height,
      seed: seed,
      team0Faction: team0Faction.isPlayable ? team0Faction : FactionId.solarHuman,
      team1Faction: team1Faction.isPlayable ? team1Faction : FactionId.phageVirus,
      enableEnemyAi: enableEnemyAi,
      attractBothTeamsAi: attractBothTeamsAi,
      aiTeam: aiTeam,
      aiDifficulty: aiDifficulty,
    );
    world.setupScenario(mapId: map.id);
    return world;
  }

  /// Instantiates a live climax showcase battle for [sovereignFaction] (`team0`) against
  /// [rivalFaction] (`team1`) in `O(E_init)` (`0` blocking warm-up ticks).
  factory SimulationWorld.forSovereignShowcase({
    required GameCatalog catalog,
    required FactionId sovereignFaction,
    FactionId? rivalFaction,
    int seed = 302150,
  }) {
    final pFac =
        sovereignFaction.isPlayable ? sovereignFaction : FactionId.solarHuman;
    final eFac = (rivalFaction != null && rivalFaction.isPlayable)
        ? rivalFaction
        : defaultRivalFor(pFac);
    final map = TheaterMaps.terra3021Nexus;
    final world = SimulationWorld(
      catalog: catalog,
      mapWidth: map.width,
      mapHeight: map.height,
      seed: seed,
      team0Faction: pFac,
      team1Faction: eFac,
      enableEnemyAi: true,
      attractBothTeamsAi: true,
      aiTeam: team1,
      aiDifficulty: AiDifficulty.archon,
    );
    world.setupSovereignShowcaseScenario();
    return world;
  }

  void _unlinkEntitySpatialCell(int slot) {
    final oldCell = _entityCell[slot];
    if (oldCell < 0) return;
    final prev = _cellPrev[slot];
    final next = _cellNext[slot];
    if (prev >= 0) {
      _cellNext[prev] = next;
    } else {
      _cellHead[oldCell] = next;
    }
    if (next >= 0) {
      _cellPrev[next] = prev;
    }
    _cellPrev[slot] = -1;
    _cellNext[slot] = -1;
    _entityCell[slot] = -1;
  }

  void _syncEntitySpatialCell(int slot) {
    if (active[slot] == 0) {
      _unlinkEntitySpatialCell(slot);
      return;
    }
    final cx = Fix32.fromRaw(posXRaw[slot]).toIntFloor().clamp(0, mapWidth - 1);
    final cy = Fix32.fromRaw(posYRaw[slot]).toIntFloor().clamp(0, mapHeight - 1);
    final newCell = cy * mapWidth + cx;
    if (_entityCell[slot] == newCell) return;

    _unlinkEntitySpatialCell(slot);
    final curHead = _cellHead[newCell];
    _cellPrev[slot] = -1;
    _cellNext[slot] = curHead;
    if (curHead >= 0) {
      _cellPrev[curHead] = slot;
    }
    _cellHead[newCell] = slot;
    _entityCell[slot] = newCell;
  }

  FactionId factionOfTeam(int teamId) {
    if (teamId == team0) return team0Faction;
    if (teamId == team1) return team1Faction;
    return FactionId.neutral;
  }

  int manaOfTeam(int teamId) => teamId < 3 ? teamMinerals[teamId] : 0;

  int pluggedCrystalsOfTeam(int teamId) =>
      teamId < 3 ? teamPluggedCrystals[teamId] : 0;

  String get stateHashHex =>
      computeStateHash().toUnsigned(32).toRadixString(16).padLeft(8, '0');

  void setupDefaultSkirmishScenario() {
    setupScenario(mapId: TheaterMaps.terra3021Nexus.id);
  }

  /// Populates the Earth 3021 Living Singularity Valley (`terra_3021_nexus`) deterministically.
  void setupScenario({String mapId = 'terra_3021_nexus'}) {
    teamMinerals[team0] = 520;
    teamMinerals[team1] = 520;

    if (enableEnemyAi && (aiTeam == team0 || aiTeam == team1)) {
      teamMinerals[aiTeam] += aiDifficulty.startingBonusMinerals;
    }

    _deferEconomyTelemetry = true;
    _populateEarth3021Nexus();
    _deferEconomyTelemetry = false;
    _recomputeEconomyTelemetry();
    _updateStealthBrushes();
    _recomputeFogOfWar();
    _recordTimelineSample(force: true);
  }

  /// Populates an instant mid-battle climax showcase in `O(E_init)` (`0` warm-up ticks):
  /// - Chosen Sovereign (`team0`) & Canonical Rival (`team1`) each control a completed 3D Citadel,
  ///   Usina-Hangar, Tactical Defense Turrets, and 3 plugged 3D Energy Crystals on TerraVeins;
  /// - Both Sovereign Heroes are mounted on their 3D Steeds and wield their forged Ultimate Weapons;
  /// - Full ground & air strike groups clash across the central Singularity Bridge from Frame 0.
  void setupSovereignShowcaseScenario() {
    teamMinerals[team0] = 1850;
    teamMinerals[team1] = 1850;

    _deferEconomyTelemetry = true;
    _populateEarth3021TerrainNodes();

    final pSpec = catalog.factionById(team0Faction);
    final eSpec = catalog.factionById(team1Faction);

    final cx = mapWidth ~/ 2;
    final cy = mapHeight ~/ 2;
    final baseOffX = mapWidth >= 128 ? 18 : 17;
    final turretOffX = mapWidth >= 128 ? 11 : 11;

    // Team 0 (Chosen Sovereign) Citadel, Usina-Hangar, Turrets & 3 Plugged TerraVein Crystals
    final pBaseId = spawnEntity(
      specId: pSpec.baseSpecId,
      teamId: team0,
      x: Fix32.fromInt(cx - baseOffX),
      y: Fix32.fromInt(cy),
    );
    final pReactorId = spawnEntity(
      specId: pSpec.reactorSpecId,
      teamId: team0,
      x: Fix32.fromInt(cx - baseOffX),
      y: Fix32.fromInt(cy - 6),
    );
    spawnEntity(
      specId: pSpec.tacticalWeaponSpecId,
      teamId: team0,
      x: Fix32.fromInt(cx - turretOffX),
      y: Fix32.fromInt(cy - 4),
    );
    spawnEntity(
      specId: pSpec.tacticalWeaponSpecId,
      teamId: team0,
      x: Fix32.fromInt(cx - turretOffX),
      y: Fix32.fromInt(cy + 4),
    );
    final pCrystalSockets = mapWidth == Earth3021MapLayout.continentalWidth
        ? const <(int, int)>[(196, 168), (222, 104), (222, 232)]
        : <(int, int)>[
            (cx - 16, (cy - 12).clamp(2, mapHeight - 3)),
            (cx - 16, (cy + 12).clamp(2, mapHeight - 3)),
            (cx - 5, (cy - 2).clamp(2, mapHeight - 3)),
          ];
    for (final sock in pCrystalSockets) {
      spawnEntity(
        specId: pSpec.crystalSpecId,
        teamId: team0,
        x: Fix32.fromInt(sock.$1),
        y: Fix32.fromInt(sock.$2),
      );
    }

    // Team 1 (Rival Sovereign) Citadel, Usina-Hangar, Turrets & 3 Plugged TerraVein Crystals
    final eBaseId = spawnEntity(
      specId: eSpec.baseSpecId,
      teamId: team1,
      x: Fix32.fromInt(cx + baseOffX),
      y: Fix32.fromInt(cy),
    );
    final eReactorId = spawnEntity(
      specId: eSpec.reactorSpecId,
      teamId: team1,
      x: Fix32.fromInt(cx + baseOffX),
      y: Fix32.fromInt(cy + 6),
    );
    spawnEntity(
      specId: eSpec.tacticalWeaponSpecId,
      teamId: team1,
      x: Fix32.fromInt(cx + turretOffX),
      y: Fix32.fromInt(cy - 3),
    );
    spawnEntity(
      specId: eSpec.tacticalWeaponSpecId,
      teamId: team1,
      x: Fix32.fromInt(cx + turretOffX),
      y: Fix32.fromInt(cy + 3),
    );
    final eCrystalSockets = mapWidth == Earth3021MapLayout.continentalWidth
        ? const <(int, int)>[(316, 168), (290, 232), (290, 104)]
        : <(int, int)>[
            (cx + 16, (cy - 12).clamp(2, mapHeight - 3)),
            (cx + 16, (cy + 12).clamp(2, mapHeight - 3)),
            (cx + 5, (cy + 2).clamp(2, mapHeight - 3)),
          ];
    for (final sock in eCrystalSockets) {
      spawnEntity(
        specId: eSpec.crystalSpecId,
        teamId: team1,
        x: Fix32.fromInt(sock.$1),
        y: Fix32.fromInt(sock.$2),
      );
    }

    // Active production rings glowing on bases & reactors
    final pBaseSlot = findSlotByEntityId(pBaseId);
    if (pBaseSlot >= 0) {
      producingSpecIndex[pBaseSlot] = catalog.indexOfId(pSpec.aircraftSpecId);
      productionTicksLeft[pBaseSlot] = 18;
    }
    final pReaSlot = findSlotByEntityId(pReactorId);
    if (pReaSlot >= 0) {
      producingSpecIndex[pReaSlot] = catalog.indexOfId(pSpec.machineSpecId);
      productionTicksLeft[pReaSlot] = 24;
    }
    final eBaseSlot = findSlotByEntityId(eBaseId);
    if (eBaseSlot >= 0) {
      producingSpecIndex[eBaseSlot] = catalog.indexOfId(eSpec.aircraftSpecId);
      productionTicksLeft[eBaseSlot] = 20;
    }
    final eReaSlot = findSlotByEntityId(eReactorId);
    if (eReaSlot >= 0) {
      producingSpecIndex[eReaSlot] = catalog.indexOfId(eSpec.machineSpecId);
      productionTicksLeft[eReaSlot] = 22;
    }

    // Team 0 Sovereign Hero (Mounted + Ultimate Weapon) & Full 3D Strike Group around Central Bridge
    final pHeroId = spawnEntity(
      specId: pSpec.heroSpecId,
      teamId: team0,
      x: Fix32.fromInt(cx - 3),
      y: Fix32.fromInt(cy),
    );
    _bondShowcaseSovereign(pHeroId, pSpec);
    spawnEntity(
      specId: pSpec.builderSpecId,
      teamId: team0,
      x: Fix32.fromInt(cx - 14),
      y: Fix32.fromInt(cy + 1),
    );
    final pVanguard = <int>[
      pHeroId,
      spawnEntity(
        specId: pSpec.mountSpecId,
        teamId: team0,
        x: Fix32.fromInt(cx - 5),
        y: Fix32.fromInt(cy - 1),
      ),
      spawnEntity(
        specId: pSpec.monsterSpecId,
        teamId: team0,
        x: Fix32.fromInt(cx - 2),
        y: Fix32.fromInt(cy - 2),
      ),
      spawnEntity(
        specId: pSpec.monsterSpecId,
        teamId: team0,
        x: Fix32.fromInt(cx - 2),
        y: Fix32.fromInt(cy + 2),
      ),
      spawnEntity(
        specId: pSpec.machineSpecId,
        teamId: team0,
        x: Fix32.fromInt(cx - 5),
        y: Fix32.fromInt(cy - 3),
      ),
      spawnEntity(
        specId: pSpec.machineSpecId,
        teamId: team0,
        x: Fix32.fromInt(cx - 5),
        y: Fix32.fromInt(cy + 3),
      ),
      spawnEntity(
        specId: pSpec.aircraftSpecId,
        teamId: team0,
        x: Fix32.fromInt(cx - 4),
        y: Fix32.fromInt(cy - 5),
      ),
      spawnEntity(
        specId: pSpec.aircraftSpecId,
        teamId: team0,
        x: Fix32.fromInt(cx - 4),
        y: Fix32.fromInt(cy + 5),
      ),
    ]..removeWhere((id) => id <= 0);

    // Team 1 Rival Sovereign Hero (Mounted + Ultimate Weapon) & Counter-Force
    final eHeroId = spawnEntity(
      specId: eSpec.heroSpecId,
      teamId: team1,
      x: Fix32.fromInt(cx + 3),
      y: Fix32.fromInt(cy),
    );
    _bondShowcaseSovereign(eHeroId, eSpec);
    spawnEntity(
      specId: eSpec.builderSpecId,
      teamId: team1,
      x: Fix32.fromInt(cx + 14),
      y: Fix32.fromInt(cy - 1),
    );
    final eVanguard = <int>[
      eHeroId,
      spawnEntity(
        specId: eSpec.mountSpecId,
        teamId: team1,
        x: Fix32.fromInt(cx + 5),
        y: Fix32.fromInt(cy + 1),
      ),
      spawnEntity(
        specId: eSpec.monsterSpecId,
        teamId: team1,
        x: Fix32.fromInt(cx + 2),
        y: Fix32.fromInt(cy - 2),
      ),
      spawnEntity(
        specId: eSpec.monsterSpecId,
        teamId: team1,
        x: Fix32.fromInt(cx + 2),
        y: Fix32.fromInt(cy + 2),
      ),
      spawnEntity(
        specId: eSpec.machineSpecId,
        teamId: team1,
        x: Fix32.fromInt(cx + 5),
        y: Fix32.fromInt(cy - 3),
      ),
      spawnEntity(
        specId: eSpec.machineSpecId,
        teamId: team1,
        x: Fix32.fromInt(cx + 5),
        y: Fix32.fromInt(cy + 3),
      ),
      spawnEntity(
        specId: eSpec.aircraftSpecId,
        teamId: team1,
        x: Fix32.fromInt(cx + 4),
        y: Fix32.fromInt(cy - 5),
      ),
      spawnEntity(
        specId: eSpec.aircraftSpecId,
        teamId: team1,
        x: Fix32.fromInt(cx + 4),
        y: Fix32.fromInt(cy + 5),
      ),
    ]..removeWhere((id) => id <= 0);

    _deferEconomyTelemetry = false;
    _recomputeEconomyTelemetry();
    _updateStealthBrushes();
    _recomputeFogOfWar();
    _recordTimelineSample(force: true);

    // Direct engagement orders (uses direct attack-target steering on Frame 0 so showcase init stays < 5ms even on 256x168!)
    _applyCommand(
      TargetEntityCommand(
        scheduledTick: 0,
        teamId: team0,
        sequence: 1,
        entityIds: pVanguard,
        targetEntityId: eHeroId,
      ),
    );
    _applyCommand(
      TargetEntityCommand(
        scheduledTick: 0,
        teamId: team1,
        sequence: 2,
        entityIds: eVanguard,
        targetEntityId: pHeroId,
      ),
    );
    final pHeroSlot = findSlotByEntityId(pHeroId);
    final eHeroSlot = findSlotByEntityId(eHeroId);
    if (pHeroSlot >= 0 && eHeroSlot >= 0) {
      final pWep = _effectiveWeaponSpec(
        pHeroSlot,
        catalog.byIndex(specIndices[pHeroSlot]),
      );
      final eWep = _effectiveWeaponSpec(
        eHeroSlot,
        catalog.byIndex(specIndices[eHeroSlot]),
      );
      _fireWeapon(pHeroSlot, eHeroSlot, pWep);
      _fireWeapon(eHeroSlot, pHeroSlot, eWep);
      _applyCommand(
        CastAbilityCommand(
          scheduledTick: 0,
          teamId: team0,
          sequence: 3,
          casterEntityId: pHeroId,
        ),
      );
    }
  }

  void _bondShowcaseSovereign(int heroEntityId, FactionSpec fSpec) {
    final slot = findSlotByEntityId(heroEntityId);
    if (slot < 0) return;
    final ultIdx = catalog.indexOfId(fSpec.ultimateWeaponSpecId);
    final ultSpec = catalog.byIndex(ultIdx);
    heroMounted[slot] = 1;
    heroUltimateEquipped[slot] = 1;
    equippedWeaponSpecIndex[slot] = ultIdx;
    maxHp[slot] += ultSpec.maxHp;
    hp[slot] = maxHp[slot];
    maxShield[slot] += 220 + ultSpec.maxShield;
    shield[slot] = maxShield[slot];
    abilityCooldownLeft[slot] = 0;
  }

  bool get hasTacticalLandmarks => mapWidth >= 256 && mapHeight >= 168;

  /// `O(1)` exact integer terrain elevation in milli-cells (`0` = flat ground, `1..999` = ramp slope, `1000` = summit plateau).
  int terrainElevationMilliAtCell(int cx, int cy) {
    if (cx < 0 || cx >= mapWidth || cy < 0 || cy >= mapHeight) return 0;
    return terrainElevationMilli[cy * mapWidth + cx];
  }

  /// `O(1)` smooth bilinear-interpolated elevation (`0..1000`) at fixed-point coordinate `(xRaw, yRaw)`.
  int terrainElevationMilliAtRaw(int xRaw, int yRaw) {
    if (!hasTacticalLandmarks) return 0;
    final fx = Fix32.fromRaw(xRaw).toIntFloor().clamp(0, mapWidth - 1);
    final fy = Fix32.fromRaw(yRaw).toIntFloor().clamp(0, mapHeight - 1);
    final e00 = terrainElevationMilli[fy * mapWidth + fx];
    final nx = fx + 1 < mapWidth ? fx + 1 : fx;
    final ny = fy + 1 < mapHeight ? fy + 1 : fy;
    final e10 = terrainElevationMilli[fy * mapWidth + nx];
    final e01 = terrainElevationMilli[ny * mapWidth + fx];
    final e11 = terrainElevationMilli[ny * mapWidth + nx];
    if (e00 == 0 && e10 == 0 && e01 == 0 && e11 == 0) return 0;
    if (e00 == 1000 && e10 == 1000 && e01 == 1000 && e11 == 1000) return 1000;
    final wx = ((xRaw & 0xFFFF) * 1000) >> 16;
    final wy = ((yRaw & 0xFFFF) * 1000) >> 16;
    final top = e00 + (((e10 - e00) * wx) ~/ 1000);
    final bot = e01 + (((e11 - e01) * wx) ~/ 1000);
    return (top + (((bot - top) * wy) ~/ 1000)).clamp(0, 1000);
  }

  /// Float helper used purely by client renderers to compute `Z` elevation lift (`O(1)`).
  /// Includes permanent signed nuclear-crater relief (negative inside craters) when present.
  double terrainElevationAtWorld(double wx, double wy) {
    if (!hasTacticalLandmarks && nuclearCraterCount == 0) return 0.0;
    final xRaw = (wx * Fix32.scaleFactor).round();
    final yRaw = (wy * Fix32.scaleFactor).round();
    if (nuclearCraterCount > 0) {
      return terrainElevationSignedMilliAtRaw(xRaw, yRaw) / 1000.0;
    }
    return terrainElevationMilliAtRaw(xRaw, yRaw) / 1000.0;
  }

  /// Ground-level (base) terrain elevation WITHOUT crater relief (`0..1`) — used to anchor
  /// crater sprites and mushroom clouds on the original ground plane.
  double terrainBaseElevationAtWorld(double wx, double wy) {
    if (!hasTacticalLandmarks) return 0.0;
    final xRaw = (wx * Fix32.scaleFactor).round();
    final yRaw = (wy * Fix32.scaleFactor).round();
    return terrainElevationMilliAtRaw(xRaw, yRaw) / 1000.0;
  }

  /// Integer milli-cell helper used by client ground-decal renderers (`O(1)`); signed inside craters.
  int terrainElevationMilliAtWorldO1(double wx, double wy) {
    if (!hasTacticalLandmarks && nuclearCraterCount == 0) return 0;
    final xRaw = (wx * Fix32.scaleFactor).round();
    final yRaw = (wy * Fix32.scaleFactor).round();
    if (nuclearCraterCount > 0) {
      return terrainElevationSignedMilliAtRaw(xRaw, yRaw);
    }
    return terrainElevationMilliAtRaw(xRaw, yRaw);
  }

  /// `O(1)` exact signed elevation (`base + crater relief`) at an integer cell — equals `-3200`
  /// at the exact center of a hydrogen-bomb crater.
  int terrainElevationMilliAtO1(int cx, int cy) {
    if (cx < 0 || cx >= mapWidth || cy < 0 || cy >= mapHeight) return 0;
    final idx = cy * mapWidth + cx;
    return terrainElevationMilli[idx] + craterReliefMilli[idx];
  }

  /// `O(1)` bilinear signed elevation (`base + crater relief`) at fixed-point `(xRaw, yRaw)`.
  int terrainElevationSignedMilliAtRaw(int xRaw, int yRaw) {
    final fx = Fix32.fromRaw(xRaw).toIntFloor().clamp(0, mapWidth - 1);
    final fy = Fix32.fromRaw(yRaw).toIntFloor().clamp(0, mapHeight - 1);
    final nx = fx + 1 < mapWidth ? fx + 1 : fx;
    final ny = fy + 1 < mapHeight ? fy + 1 : fy;
    final e00 = terrainElevationMilliAtO1(fx, fy);
    final e10 = terrainElevationMilliAtO1(nx, fy);
    final e01 = terrainElevationMilliAtO1(fx, ny);
    final e11 = terrainElevationMilliAtO1(nx, ny);
    final wx = ((xRaw & 0xFFFF) * 1000) >> 16;
    final wy = ((yRaw & 0xFFFF) * 1000) >> 16;
    final top = e00 + (((e10 - e00) * wx) ~/ 1000);
    final bot = e01 + (((e11 - e01) * wx) ~/ 1000);
    return top + (((bot - top) * wy) ~/ 1000);
  }

  /// `true` when integer cell `(cellX, cellY)` lies inside any permanent nuclear crater's
  /// no-build zone (`r < 5.8` cells).
  bool isInsideNuclearCraterBuildBlock(int cellX, int cellY) {
    if (nuclearCraterCount <= 0) return false;
    for (var c = 0; c < maxNuclearCraters; c++) {
      if (nuclearCraterActive[c] == 0) continue;
      final cx = nuclearCraterXRaw[c] >> 16;
      final cy = nuclearCraterYRaw[c] >> 16;
      final dx = cellX - cx;
      final dy = cellY - cy;
      final rMilli = Fix32.isqrt((dx * dx + dy * dy) * 1000000);
      if (rMilli < nuclearCraterBuildBlockMilli) return true;
    }
    return false;
  }

  void _initStealthBrushes() {
    _brushCount = 0;
    if (!hasTacticalLandmarks) return;
    final brushes = Earth3021MapLayout.stealthBrushZones;
    for (var k = 0; k < brushes.length && k < maxStealthBrushes; k++) {
      final b = brushes[k];
      final bx = (b.centerX * mapWidth) ~/ Earth3021MapLayout.continentalWidth;
      final by = (b.centerY * mapHeight) ~/ Earth3021MapLayout.continentalHeight;
      final rMilli = mapWidth == Earth3021MapLayout.continentalWidth
          ? b.radiusMilli
          : (b.radiusMilli * 7) ~/ 10;
      _brushCenterXRaw[k] = Fix32.fromInt(bx).raw;
      _brushCenterYRaw[k] = Fix32.fromInt(by).raw;
      _brushRadiusMilli[k] = rMilli;
      final rRaw = Fix32.fromMilli(rMilli).raw;
      _brushRadiusRaw[k] = rRaw;
      final rS = rRaw >> 6;
      _brushRadiusSqScaled[k] = rS * rS;
      _brushCount++;
    }
  }

  /// Scaled radius (cells) of stealth brush [index] (`0..5`) for UI/render alignment.
  double stealthBrushRadiusCells(int index) {
    if (index < 0 || index >= _brushCount) return 3.2;
    return _brushRadiusMilli[index] / 1000.0;
  }

  /// Scaled world center `(wx, wy)` of stealth brush [index] (`0..5`).
  (double, double) stealthBrushCenterWorld(int index) {
    if (index < 0 || index >= _brushCount) return (0.0, 0.0);
    return (
      _brushCenterXRaw[index] / Fix32.scaleFactor,
      _brushCenterYRaw[index] / Fix32.scaleFactor,
    );
  }

  /// `O(1)` lookup returning brush index `0..5` if `(xRaw, yRaw)` is inside a stealth brush, else `255`.
  int brushZoneAtRaw(int xRaw, int yRaw) {
    for (var z = 0; z < _brushCount; z++) {
      final rRaw = _brushRadiusRaw[z];
      final dxRaw = xRaw - _brushCenterXRaw[z];
      if (dxRaw.abs() > rRaw) continue;
      final dyRaw = yRaw - _brushCenterYRaw[z];
      if (dyRaw.abs() > rRaw) continue;
      final dxS = dxRaw >> 6;
      final dyS = dyRaw >> 6;
      if (dxS * dxS + dyS * dyS <= _brushRadiusSqScaled[z]) {
        return z;
      }
    }
    return noStealthBrush;
  }

  /// Updates `O(1)` per-entity brush index and per-team presence counters (`3+3` zones).
  void syncStealthBrushes() => _updateStealthBrushes();

  void _updateStealthBrushes() {
    teamBrushPresence.fillRange(0, teamBrushPresence.length, 0);
    if (_brushCount == 0) {
      entityBrushZone.fillRange(0, _activeHighWater + 1, noStealthBrush);
      return;
    }
    for (var s = 0; s <= _activeHighWater; s++) {
      if (active[s] == 0) {
        entityBrushZone[s] = noStealthBrush;
        continue;
      }
      final t = teamIds[s];
      if (t != team0 && t != team1) {
        entityBrushZone[s] = noStealthBrush;
        continue;
      }
      final spec = catalog.byIndex(specIndices[s]);
      // Main Sovereigns & grounded mobile troops can conceal inside tall wildflower brushes; high flyers pass above.
      if (!spec.isCommander && (!spec.isMobile || _isEntityFlying(s, spec))) {
        entityBrushZone[s] = noStealthBrush;
        continue;
      }
      final z = brushZoneAtRaw(posXRaw[s], posYRaw[s]);
      entityBrushZone[s] = z;
      if (z < maxStealthBrushes) {
        final key = t * maxStealthBrushes + z;
        if (teamBrushPresence[key] < 65535) {
          teamBrushPresence[key]++;
        }
      }
    }
  }

  bool isSlotInStealthBrush(int slot) =>
      slot >= 0 && slot < maxEntities && entityBrushZone[slot] < maxStealthBrushes;

  /// True if [slot] is hidden inside a stealth brush where [viewerTeam] has ZERO units present!
  bool isSlotConcealedFromTeam(int slot, int viewerTeam) {
    if (slot < 0 || slot >= maxEntities || active[slot] == 0) return false;
    final owner = teamIds[slot];
    if (owner == viewerTeam || viewerTeam < 0 || viewerTeam >= 2) return false;
    final z = entityBrushZone[slot];
    if (z >= maxStealthBrushes) return false;
    return teamBrushPresence[viewerTeam * maxStealthBrushes + z] == 0;
  }

  void _stampTacticalMountains() {
    if (!hasTacticalLandmarks) return;
    final isCanonical = mapWidth == Earth3021MapLayout.continentalWidth &&
        mapHeight == Earth3021MapLayout.continentalHeight;
    final sharedCosts = flowFields.isNotEmpty ? flowFields[0].costs : null;

    for (final m in Earth3021MapLayout.tacticalMountains) {
      final cx = isCanonical
          ? m.centerX
          : (m.centerX * mapWidth) ~/ Earth3021MapLayout.continentalWidth;
      final cy = isCanonical
          ? m.centerY
          : (m.centerY * mapHeight) ~/ Earth3021MapLayout.continentalHeight;
      final ox = isCanonical ? m.outerHalfX : 5;
      final oy = isCanonical ? m.outerHalfY : 4;
      final px = isCanonical ? m.plateauHalfX : 3;
      final py = isCanonical ? m.plateauHalfY : 2;
      final rw = isCanonical ? m.rampHalfWidth : 1;
      final rampLen = (ox - px).clamp(1, 16);

      final oxSq = ox * ox;
      final oySq = oy * oy;
      final minX = (cx - ox - 1).clamp(1, mapWidth - 2);
      final maxX = (cx + ox + 1).clamp(1, mapWidth - 2);
      final minY = (cy - oy - 1).clamp(1, mapHeight - 2);
      final maxY = (cy + oy + 1).clamp(1, mapHeight - 2);

      for (var y = minY; y <= maxY; y++) {
        final dy = y - cy;
        final rowOff = y * mapWidth;
        for (var x = minX; x <= maxX; x++) {
          final dx = x - cx;
          final idx = rowOff + x;

          // 1. Flat buildable Summit Plateau (`terrainBlocked == 0`, `elevation == 1000`)
          if (dx.abs() <= px && dy.abs() <= py) {
            terrainElevationMilli[idx] = 1000;
            terrainBlockedCount[idx] = 0;
            terrainBlocked[idx] = 0;
            if (sharedCosts != null) sharedCosts[idx] = 1;
            continue;
          }

          // 2. Sculpted Stone Entry Ramp & Ground Apron (`terrainBlocked == 0`, smooth `1..999` elevation)
          final inRampX = m.rampSide < 0
              ? (dx >= -ox && dx < -px)
              : (dx > px && dx <= ox);
          if (inRampX && dy.abs() <= rw) {
            final distFromFoot = m.rampSide < 0 ? (dx + ox) : (ox - dx);
            final elev = ((distFromFoot + 1) * 1000) ~/ (rampLen + 1);
            terrainElevationMilli[idx] = elev.clamp(1, 999);
            terrainBlockedCount[idx] = 0;
            terrainBlocked[idx] = 0;
            if (sharedCosts != null) sharedCosts[idx] = 1;
            continue;
          }
          final inRampApron = m.rampSide < 0
              ? (dx >= -ox - 2 && dx < -ox)
              : (dx > ox && dx <= ox + 2);
          if (inRampApron && dy.abs() <= rw) {
            terrainBlockedCount[idx] = 0;
            terrainBlocked[idx] = 0;
            if (sharedCosts != null) sharedCosts[idx] = 1;
            continue;
          }

          // 3. Steep Perimeter Cliffs (`terrainBlocked == 1` blocking ground crossing, free for air)
          final ellScaled = dx * dx * oySq + dy * dy * oxSq;
          final ellLim = (oxSq * oySq * 106) ~/ 100;
          if (ellScaled <= ellLim) {
            final cur = terrainBlockedCount[idx];
            terrainBlockedCount[idx] = cur < 255 ? cur + 1 : 255;
            terrainBlocked[idx] = 1;
            if (sharedCosts != null) {
              sharedCosts[idx] = FlowFieldGrid.impassableCost;
            }
          }
        }
      }
    }
    _blockedSatDirty = true;
    _terrainStamp++;
  }

  void _populateEarth3021TerrainNodes() {
    _initStealthBrushes();
    _stampTacticalMountains();
    final isCanonical = mapWidth == Earth3021MapLayout.continentalWidth &&
        mapHeight == Earth3021MapLayout.continentalHeight;

    (int, int) mapCoord((int, int) pt) {
      if (isCanonical) return pt;
      final sx = (pt.$1 * mapWidth) ~/ Earth3021MapLayout.continentalWidth;
      final sy = (pt.$2 * mapHeight) ~/ Earth3021MapLayout.continentalHeight;
      return (sx.clamp(2, mapWidth - 3), sy.clamp(2, mapHeight - 3));
    }

    // 1. Sacred TerraVein Crystal Sockets (25 symmetric on 256x168)
    for (final rawPt in Earth3021MapLayout.crystalSockets) {
      final pt = mapCoord(rawPt);
      if (pt.$1 >= mapWidth - 1 || pt.$2 >= mapHeight - 1) continue;
      spawnEntity(
        specId: 'res_terravein_node',
        teamId: teamNeutral,
        x: Fix32.fromInt(pt.$1),
        y: Fix32.fromInt(pt.$2),
      );
    }

    // 2. Crystal-clear water lakes
    for (final rawPt in Earth3021MapLayout.crystalWaterCells) {
      final pt = mapCoord(rawPt);
      if (pt.$1 >= mapWidth - 2 || pt.$2 >= mapHeight - 2) continue;
      spawnEntity(
        specId: 'obs_crystal_water',
        teamId: teamNeutral,
        x: Fix32.fromInt(pt.$1),
        y: Fix32.fromInt(pt.$2),
      );
    }

    // 3. Bioluminescent Techno-Botanical Trees
    for (final rawPt in Earth3021MapLayout.technoTrees) {
      final pt = mapCoord(rawPt);
      if (pt.$1 >= mapWidth - 2 || pt.$2 >= mapHeight - 2) continue;
      spawnEntity(
        specId: 'obs_techno_tree',
        teamId: teamNeutral,
        x: Fix32.fromInt(pt.$1),
        y: Fix32.fromInt(pt.$2),
      );
    }

    // 4. Futuristic 3021 Residential Solar Domes (Houses)
    for (final rawPt in Earth3021MapLayout.habitatDomes3021) {
      final pt = mapCoord(rawPt);
      if (pt.$1 >= mapWidth - 2 || pt.$2 >= mapHeight - 2) continue;
      spawnEntity(
        specId: 'obs_habitat_dome_3021',
        teamId: teamNeutral,
        x: Fix32.fromInt(pt.$1),
        y: Fix32.fromInt(pt.$2),
      );
    }

    // 5. Monumental 3021 Quantum Tech Arches
    for (final rawPt in Earth3021MapLayout.techArches3021) {
      final pt = mapCoord(rawPt);
      if (pt.$1 >= mapWidth - 2 || pt.$2 >= mapHeight - 2) continue;
      spawnEntity(
        specId: 'obs_tech_arch_3021',
        teamId: teamNeutral,
        x: Fix32.fromInt(pt.$1),
        y: Fix32.fromInt(pt.$2),
      );
    }
  }

  void _populateEarth3021Nexus() {
    _populateEarth3021TerrainNodes();

    // 6. Spawn Sovereign expedition forces for Team 0 (West) and Team 1 (East)
    final isCanonical = mapWidth == Earth3021MapLayout.continentalWidth &&
        mapHeight == Earth3021MapLayout.continentalHeight;
    final t0x = isCanonical
        ? TheaterMaps.terra3021Nexus.team0BaseX
        : (mapWidth * TheaterMaps.terra3021Nexus.team0BaseX) ~/
            Earth3021MapLayout.continentalWidth;
    final t1x = isCanonical
        ? TheaterMaps.terra3021Nexus.team1BaseX
        : (mapWidth * TheaterMaps.terra3021Nexus.team1BaseX) ~/
            Earth3021MapLayout.continentalWidth;
    final baseY = isCanonical
        ? TheaterMaps.terra3021Nexus.team0BaseY
        : mapHeight ~/ 2;
    _spawnSovereignExpedition(team0, t0x, baseY, dirSign: 1);
    _spawnSovereignExpedition(team1, t1x, baseY, dirSign: -1);
  }

  void _spawnSovereignExpedition(
    int team,
    int bx,
    int by, {
    required int dirSign,
  }) {
    final fSpec = catalog.factionById(factionOfTeam(team));
    final clampedBx = bx.clamp(4, mapWidth - 5);
    final clampedBy = by.clamp(4, mapHeight - 5);

    spawnEntity(
      specId: fSpec.heroSpecId,
      teamId: team,
      x: Fix32.fromInt((clampedBx + 3 * dirSign).clamp(2, mapWidth - 3)),
      y: Fix32.fromInt(clampedBy),
    );
    spawnEntity(
      specId: fSpec.builderSpecId,
      teamId: team,
      x: Fix32.fromInt((clampedBx - 2 * dirSign).clamp(2, mapWidth - 3)),
      y: Fix32.fromInt((clampedBy - 2).clamp(2, mapHeight - 3)),
    );
    spawnEntity(
      specId: fSpec.monsterSpecId,
      teamId: team,
      x: Fix32.fromInt((clampedBx + 3 * dirSign).clamp(2, mapWidth - 3)),
      y: Fix32.fromInt((clampedBy + 2).clamp(2, mapHeight - 3)),
    );
  }

  final Int32List _entityIdSlotHint = Int32List(4096)..fillRange(0, 4096, -1);

  int findSlotByEntityId(int entityId) {
    if (entityId <= 0) return -1;
    final bucket = entityId & 4095;
    final hint = _entityIdSlotHint[bucket];
    if (hint >= 0 && active[hint] != 0 && entityIds[hint] == entityId) {
      return hint;
    }
    for (var i = 0; i <= _activeHighWater; i++) {
      if (active[i] != 0 && entityIds[i] == entityId) {
        _entityIdSlotHint[bucket] = i;
        return i;
      }
    }
    return -1;
  }

  /// Checks whether [teamId] currently controls at least one completed structure of [specId].
  bool hasCompletedStructure(int teamId, String? specId) {
    if (specId == null || specId.isEmpty) return true;
    final requiredIdx = catalog.indexOfId(specId);
    for (var i = 0; i <= _activeHighWater; i++) {
      if (active[i] != 0 &&
          teamIds[i] == teamId &&
          specIndices[i] == requiredIdx &&
          underConstruction[i] == 0) {
        return true;
      }
    }
    return false;
  }

  /// Checks whether [teamId] meets Crystal Resonance count, Temple consecration, and tech dependencies for [spec].
  bool isSpecUnlockedForTeam(int teamId, GameObjectSpec spec) {
    if (pluggedCrystalsOfTeam(teamId) < spec.requiredCrystals) {
      return false;
    }
    if (specRequiresConsecratedTemple(spec) &&
        !hasTeamConsecratedCitadelTemple(teamId)) {
      return false;
    }
    return hasCompletedStructure(teamId, spec.requiresTechId);
  }

  bool teamHasUltimateWeaponOrQueued(int teamId) {
    for (var i = 0; i <= _activeHighWater; i++) {
      if (active[i] == 0 || teamIds[i] != teamId) continue;
      if (heroUltimateEquipped[i] != 0) return true;
      final pIdx = producingSpecIndex[i];
      if (pIdx >= 0 && catalog.byIndex(pIdx).isUltimateWeapon) return true;
      final qLen = prodQueueCount[i];
      for (var q = 0; q < qLen; q++) {
        final qIdx = prodQueueSpecs[i * maxProdQueue + q];
        if (qIdx >= 0 && catalog.byIndex(qIdx).isUltimateWeapon) return true;
      }
    }
    return false;
  }

  bool _teamHasHeroAliveOrQueued(int teamId, int heroSpecIdx) {
    for (var i = 0; i <= _activeHighWater; i++) {
      if (active[i] == 0 || teamIds[i] != teamId) continue;
      if (specIndices[i] == heroSpecIdx) return true;
      if (producingSpecIndex[i] == heroSpecIdx) return true;
      final qLen = prodQueueCount[i];
      for (var q = 0; q < qLen; q++) {
        if (prodQueueSpecs[i * maxProdQueue + q] == heroSpecIdx) return true;
      }
    }
    return false;
  }

  /// True when [slot] is a placed blueprint/crystal site that NO allied Builder or Sovereign
  /// has physically started constructing yet (`constructionStarted == 0`).
  /// Unstarted blueprints are 100% invisible, non-blocking, and invulnerable to enemy teams!
  bool isUnstartedBlueprint(int slot) =>
      slot >= 0 &&
      slot < maxEntities &&
      active[slot] != 0 &&
      underConstruction[slot] != 0 &&
      constructionStarted[slot] == 0;

  /// Finds the nearest unoccupied TerraVein Crystal Socket (`res_terravein_node`) in `O(1)` (`<= 25` sockets).
  (int, int)? findSnapCrystalSocket(
    int cellX,
    int cellY, {
    int maxDistMilli = 3400,
    int? forTeam,
  }) {
    final target = FixVec2.fromInts(cellX, cellY);
    var bestDist = Fix32.fromMilli(maxDistMilli);
    (int, int)? bestSocket;

    for (var k = 0; k < _socketCount; k++) {
      final i = _socketSlots[k];
      if (i < 0 || active[i] == 0) continue;
      final spec = catalog.byIndex(specIndices[i]);
      if (!spec.isResource) continue;
      final sx = Fix32.fromRaw(posXRaw[i]).toIntRound();
      final sy = Fix32.fromRaw(posYRaw[i]).toIntRound();
      final sPos = FixVec2.fromInts(sx, sy);
      final d = target.distanceTo(sPos);
      if (d > bestDist) continue;

      if (_isSocketOccupiedByCrystal(sx, sy, forTeam: forTeam)) continue;
      bestDist = d;
      bestSocket = (sx, sy);
    }
    return bestSocket;
  }

  bool _isSocketOccupiedByCrystal(int sx, int sy, {int? forTeam}) {
    final sPos = FixVec2.fromInts(sx, sy);
    final minY = (sy - 2).clamp(0, mapHeight - 1);
    final maxY = (sy + 2).clamp(0, mapHeight - 1);
    final minX = (sx - 2).clamp(0, mapWidth - 1);
    final maxX = (sx + 2).clamp(0, mapWidth - 1);
    for (var gy = minY; gy <= maxY; gy++) {
      final rowOff = gy * mapWidth;
      for (var gx = minX; gx <= maxX; gx++) {
        for (var j = _cellHead[rowOff + gx]; j >= 0; j = _cellNext[j]) {
          final oSpec = catalog.byIndex(specIndices[j]);
          if (!oSpec.isStructure) continue;
          if (forTeam != null &&
              isUnstartedBlueprint(j) &&
              teamIds[j] != forTeam) {
            continue;
          }
          final d = sPos.distanceTo(FixVec2.fromRaw(posXRaw[j], posYRaw[j]));
          if (d <= Fix32.fromMilli(1800)) {
            return true;
          }
        }
      }
    }
    return false;
  }

  /// Returns the [FactionId] of a completed `str_crystal_*` currently plugged into `(sx, sy)`
  /// in strict `O(1)` time via the uniform spatial grid (`null` when unoccupied or still building).
  FactionId? pluggedCrystalFactionAtSocket(int sx, int sy) {
    final sPos = FixVec2.fromInts(sx, sy);
    final minY = (sy - 2).clamp(0, mapHeight - 1);
    final maxY = (sy + 2).clamp(0, mapHeight - 1);
    final minX = (sx - 2).clamp(0, mapWidth - 1);
    final maxX = (sx + 2).clamp(0, mapWidth - 1);
    for (var gy = minY; gy <= maxY; gy++) {
      final rowOff = gy * mapWidth;
      for (var gx = minX; gx <= maxX; gx++) {
        for (var j = _cellHead[rowOff + gx]; j >= 0; j = _cellNext[j]) {
          if (underConstruction[j] != 0) continue;
          final oSpec = catalog.byIndex(specIndices[j]);
          if (!oSpec.isEnergyCrystal) continue;
          final d = sPos.distanceTo(FixVec2.fromRaw(posXRaw[j], posYRaw[j]));
          if (d <= Fix32.fromMilli(1800)) {
            return factionOfTeam(teamIds[j]);
          }
        }
      }
    }
    return null;
  }

  /// Checks in strict `O(1)` time whether `(cx, cy)` overlaps an `obs_crystal_water` cell.
  bool hasWaterObstacleAtCell(int cx, int cy) {
    if (cx < 0 || cx >= mapWidth || cy < 0 || cy >= mapHeight) return false;
    final cPos = FixVec2.fromInts(cx, cy);
    final minY = (cy - 1).clamp(0, mapHeight - 1);
    final maxY = (cy + 1).clamp(0, mapHeight - 1);
    final minX = (cx - 1).clamp(0, mapWidth - 1);
    final maxX = (cx + 1).clamp(0, mapWidth - 1);
    for (var gy = minY; gy <= maxY; gy++) {
      final rowOff = gy * mapWidth;
      for (var gx = minX; gx <= maxX; gx++) {
        for (var j = _cellHead[rowOff + gx]; j >= 0; j = _cellNext[j]) {
          final oSpec = catalog.byIndex(specIndices[j]);
          if (oSpec.id != 'obs_crystal_water') continue;
          if (cPos.distanceTo(FixVec2.fromRaw(posXRaw[j], posYRaw[j])) <=
              Fix32.fromMilli(1350)) {
            return true;
          }
        }
      }
    }
    return false;
  }

  /// Validates whether [teamId] can place [structureSpecId] centered at `(cellX, cellY)` in `O(1)`.
  bool canPlaceStructure(
    String structureSpecId,
    int teamId,
    int cellX,
    int cellY,
  ) {
    final specIdx = catalog.indexOfId(structureSpecId);
    final spec = catalog.byIndex(specIdx);
    if (!spec.isStructure) return false;
    if (!canTeamBuildSpec(teamId, spec)) return false;

    // Energy Crystals MUST plug into an unoccupied TerraVein Socket!
    if (spec.isEnergyCrystal) {
      return findSnapCrystalSocket(cellX, cellY, forTeam: teamId) != null;
    }

    if (cellX < 2 ||
        cellX > mapWidth - 3 ||
        cellY < 2 ||
        cellY > mapHeight - 3) {
      return false;
    }

    // v7.1.0: Nobody may build a structure floating over the deep nuclear crater basin (`r < 5.8`).
    if (nuclearCraterCount > 0 && isInsideNuclearCraterBuildBlock(cellX, cellY)) {
      return false;
    }

    final isWall = spec.isDefensiveWall;
    if (isWall) {
      if (!isAreaClearO1(cellX, cellY, cellX, cellY)) {
        return false;
      }
    } else if (!isAreaClearO1(cellX - 1, cellY - 1, cellX + 1, cellY + 1)) {
      return false;
    }

    // Permit structures/walls/towers seamlessly on flat mountain plateau (1000) OR flat ground (0),
    // while keeping sloped ramps (1..999) open and blocking ground-to-cliff straddles!
    if (hasTacticalLandmarks) {
      final span = isWall ? 0 : 1;
      var minElev = 1000;
      var maxElev = 0;
      for (var ey = cellY - span; ey <= cellY + span; ey++) {
        for (var ex = cellX - span; ex <= cellX + span; ex++) {
          final e = terrainElevationMilliAtCell(ex, ey);
          if (e < minElev) minElev = e;
          if (e > maxElev) maxElev = e;
        }
      }
      if (maxElev > 0 && (minElev < 950 || maxElev < 950)) {
        return false;
      }
    }

    final center = FixVec2.fromInts(cellX, cellY);
    final minY = (cellY - 3).clamp(0, mapHeight - 1);
    final maxY = (cellY + 3).clamp(0, mapHeight - 1);
    final minX = (cellX - 3).clamp(0, mapWidth - 1);
    final maxX = (cellX + 3).clamp(0, mapWidth - 1);
    for (var gy = minY; gy <= maxY; gy++) {
      final rowOff = gy * mapWidth;
      for (var gx = minX; gx <= maxX; gx++) {
        for (var i = _cellHead[rowOff + gx]; i >= 0; i = _cellNext[i]) {
          final otherSpec = catalog.byIndex(specIndices[i]);
          if (otherSpec.isFlying) continue;
          if (isUnstartedBlueprint(i) && teamIds[i] != teamId) continue;
          if (otherSpec.isResource ||
              otherSpec.isStructure ||
              otherSpec.isObstacle) {
            final d = center.distanceTo(FixVec2.fromRaw(posXRaw[i], posYRaw[i]));
            final minClear = isWall
                ? (otherSpec.isDefensiveWall
                    ? Fix32.fromMilli(920)
                    : Fix32.fromMilli(1350))
                : (otherSpec.isDefensiveWall
                    ? Fix32.fromMilli(1350)
                    : Fix32.fromMilli(2350));
            if (d < minClear) return false;
          }
        }
      }
    }
    return true;
  }

  /// Computes in strict `O(1)` (`3×3` uniform spatial grid lookup via `_cellHead`) an 8-bit
  /// neighbor mask for friendly defensive walls surrounding cell `(cx, cy)`:
  /// `E=1, W=2, S=4, N=8, SE=16, SW=32, NE=64, NW=128`.
  int wallConnectMaskAtCellO1(int teamId, int cx, int cy, {int ignoreSlot = -1}) {
    var mask = 0;
    final minY = cy > 0 ? cy - 1 : 0;
    final maxY = cy + 1 < mapHeight ? cy + 1 : mapHeight - 1;
    final minX = cx > 0 ? cx - 1 : 0;
    final maxX = cx + 1 < mapWidth ? cx + 1 : mapWidth - 1;
    for (var gy = minY; gy <= maxY; gy++) {
      final dy = gy - cy;
      final rowOff = gy * mapWidth;
      for (var gx = minX; gx <= maxX; gx++) {
        final dx = gx - cx;
        if (dx == 0 && dy == 0) continue;
        for (var i = _cellHead[rowOff + gx]; i >= 0; i = _cellNext[i]) {
          if (i == ignoreSlot || active[i] == 0 || teamIds[i] != teamId) {
            continue;
          }
          if (!catalog.byIndex(specIndices[i]).isDefensiveWall) continue;
          if (dx == 1 && dy == 0) {
            mask |= 1; // East
          } else if (dx == -1 && dy == 0) {
            mask |= 2; // West
          } else if (dx == 0 && dy == 1) {
            mask |= 4; // South
          } else if (dx == 0 && dy == -1) {
            mask |= 8; // North
          } else if (dx == 1 && dy == 1) {
            mask |= 16; // South-East
          } else if (dx == -1 && dy == 1) {
            mask |= 32; // South-West
          } else if (dx == 1 && dy == -1) {
            mask |= 64; // North-East
          } else if (dx == -1 && dy == -1) {
            mask |= 128; // North-West
          }
          break;
        }
      }
    }
    return mask;
  }

  int spawnEntity({
    required String specId,
    required int teamId,
    required Fix32 x,
    required Fix32 y,
    bool startUnderConstruction = false,
  }) {
    final specIdx = catalog.indexOfId(specId);
    final spec = catalog.byIndex(specIdx);

    var slot = -1;
    for (var i = _firstFreeSlot; i < maxEntities; i++) {
      if (active[i] == 0) {
        slot = i;
        _firstFreeSlot = i + 1;
        break;
      }
    }
    if (slot < 0) return -1;
    if (slot > _activeHighWater) {
      _activeHighWater = slot;
    }

    final clampedX = x.clamp(Fix32.one, Fix32.fromInt(mapWidth - 1));
    final clampedY = y.clamp(Fix32.one, Fix32.fromInt(mapHeight - 1));

    final id = _nextEntityId++;
    active[slot] = 1;
    entityIds[slot] = id;
    _entityIdSlotHint[id & 4095] = slot;
    specIndices[slot] = specIdx;
    teamIds[slot] = teamId;
    posXRaw[slot] = clampedX.raw;
    posYRaw[slot] = clampedY.raw;
    _syncEntitySpatialCell(slot);
    if (spec.isResource && _socketCount < _socketSlots.length) {
      var alreadyTracked = false;
      for (var k = 0; k < _socketCount; k++) {
        if (_socketSlots[k] == slot) {
          alreadyTracked = true;
          break;
        }
      }
      if (!alreadyTracked) {
        _socketSlots[_socketCount++] = slot;
      }
    }
    facingXRaw[slot] = teamId == team1 ? -Fix32.scaleFactor : Fix32.scaleFactor;
    facingYRaw[slot] = 0;
    maxHp[slot] = spec.maxHp;
    maxShield[slot] = spec.maxShield;
    hp[slot] = startUnderConstruction
        ? ((spec.maxHp * 15) ~/ 100).clamp(1, spec.maxHp)
        : spec.maxHp;
    shield[slot] = startUnderConstruction ? 0 : spec.maxShield;
    cooldownTicks[slot] = 0;
    abilityCooldownLeft[slot] = 0;
    weaponLockMode[slot] = 0;
    weaponLockTicksLeft[slot] = 0;
    weaponLockTargetId[slot] = 0;
    weaponLockXRaw[slot] = 0;
    weaponLockYRaw[slot] = 0;
    weaponCloseCooldownTicks[slot] = 0;
    if (spec.isUltimateReactor &&
        teamId >= 0 &&
        teamId < teamUltimateReactorBuilt.length) {
      teamUltimateReactorBuilt[teamId] = 1;
    }
    if (spec.isMainBase &&
        !startUnderConstruction &&
        teamId >= 0 &&
        teamId < teamCitadelTempleConsumed.length) {
      teamCitadelTempleConsumed[teamId] = 1;
    }
    troopAbilityCd0[slot] = 0;
    troopAbilityCd1[slot] = 0;
    troopAbilityCd2[slot] = 0;
    troopFireBuffTicks[slot] = 0;
    troopSpeedBuffTicks[slot] = 0;
    orders[slot] = EntityOrder.idle.index;
    targetEntityIds[slot] = -1;
    targetXRaw[slot] = clampedX.raw;
    targetYRaw[slot] = clampedY.raw;
    flowSlots[slot] = -1;
    cargoAmount[slot] = 0;
    cargoIsPlasma[slot] = 0;
    resourceRemaining[slot] = spec.resourceYield;

    heroMounted[slot] = 0;
    heroUltimateEquipped[slot] = 0;
    equippedWeaponSpecIndex[slot] = -1;

    underConstruction[slot] = startUnderConstruction ? 1 : 0;
    constructionStarted[slot] = startUnderConstruction ? 0 : 1;
    activeBuildersOnSlot[slot] = 0;
    abandonedConstructionTicks[slot] = 0;
    _constructionProgressAccum[slot] = 0;
    _constructionDecayAccum[slot] = 0;
    constructionTicksLeft[slot] = startUnderConstruction ? spec.buildTicks : 0;
    constructionTotalTicks[slot] = startUnderConstruction ? spec.buildTicks : 0;

    producingSpecIndex[slot] = -1;
    productionTicksLeft[slot] = 0;
    _productionProgressAccum[slot] = 0;
    prodQueueCount[slot] = 0;
    for (var q = 0; q < maxProdQueue; q++) {
      prodQueueSpecs[slot * maxProdQueue + q] = -1;
    }

    final defaultRallyOffset =
        teamId == team1 ? Fix32.fromInt(-3) : Fix32.fromInt(3);
    rallyXRaw[slot] = (clampedX + defaultRallyOffset)
        .clamp(Fix32.one, Fix32.fromInt(mapWidth - 1))
        .raw;
    rallyYRaw[slot] = clampedY.raw;

    if (teamId < 3) {
      teamSupplyUsed[teamId] += spec.supplyCost;
      if (!startUnderConstruction) {
        teamSupplyCap[teamId] += spec.supplyProvided;
      }
      if (spec.isStructure) {
        _teamHadStructures[teamId] = 1;
      }
      if (spec.isCommander) {
        _teamHadCommander[teamId] = 1;
      }
    }

    if (spec.isObstacle || (spec.isStructure && !startUnderConstruction)) {
      _stampStaticFootprint(
        clampedX.toIntRound(),
        clampedY.toIntRound(),
        spec.collisionRadiusMilliCells,
        true,
      );
    }

    if (_brushCount > 0 &&
        (teamId == team0 || teamId == team1) &&
        (spec.isCommander || (spec.isMobile && !_isEntityFlying(slot, spec)))) {
      final z = brushZoneAtRaw(posXRaw[slot], posYRaw[slot]);
      entityBrushZone[slot] = z;
      if (z < maxStealthBrushes && teamBrushPresence[teamId * maxStealthBrushes + z] < 65535) {
        teamBrushPresence[teamId * maxStealthBrushes + z]++;
      }
    } else {
      entityBrushZone[slot] = noStealthBrush;
    }

    if (!_deferEconomyTelemetry) {
      _recomputeEconomyTelemetry();
    }
    return id;
  }

  /// Stamps or clears a symmetric radius-aware static footprint around `(cx, cy)`
  /// in both `terrainBlocked` and `FlowFieldGrid.costs`.
  void _stampStaticFootprint(
    int cx,
    int cy,
    int radiusMilli,
    bool blocked,
  ) {
    final halfSpan = radiusMilli >= 900 ? 1 : 0;
    final x0 = (cx - halfSpan).clamp(0, mapWidth - 1);
    final y0 = (cy - halfSpan).clamp(0, mapHeight - 1);
    final x1 = (cx + halfSpan).clamp(0, mapWidth - 1);
    final y1 = (cy + halfSpan).clamp(0, mapHeight - 1);
    final sharedCosts = flowFields.isNotEmpty ? flowFields[0].costs : null;
    for (var y = y0; y <= y1; y++) {
      final rowOff = y * mapWidth;
      for (var x = x0; x <= x1; x++) {
        final idx = rowOff + x;
        if (blocked) {
          final cur = terrainBlockedCount[idx];
          terrainBlockedCount[idx] = cur < 255 ? cur + 1 : 255;
          terrainBlocked[idx] = 1;
          if (sharedCosts != null) {
            sharedCosts[idx] = FlowFieldGrid.impassableCost;
          }
        } else {
          final cur = terrainBlockedCount[idx];
          final next = cur > 0 ? cur - 1 : 0;
          terrainBlockedCount[idx] = next;
          if (next == 0) {
            terrainBlocked[idx] = 0;
            if (sharedCosts != null) {
              sharedCosts[idx] = 1;
            }
          }
        }
      }
    }
    _blockedSatDirty = true;
    _terrainStamp++;
    if (blocked) {
      _ejectGroundUnitsFromNewlyBlockedFootprint(x0, y0, x1, y1);
    }
  }

  /// `O(1)` bounded spiral lookup returning the nearest passable cell `(cx, cy)` around `(startCx, startCy)`.
  (int, int) _findNearestPassableCell(int startCx, int startCy) {
    final sx = startCx.clamp(1, mapWidth - 2);
    final sy = startCy.clamp(1, mapHeight - 2);
    if (terrainBlocked[sy * mapWidth + sx] == 0) return (sx, sy);

    var bestX = sx;
    var bestY = sy;
    var bestDistSq = 0x3FFFFFFF;
    for (var r = 1; r <= 6; r++) {
      final minY = (sy - r).clamp(1, mapHeight - 2);
      final maxY = (sy + r).clamp(1, mapHeight - 2);
      final minX = (sx - r).clamp(1, mapWidth - 2);
      final maxX = (sx + r).clamp(1, mapWidth - 2);
      for (var y = minY; y <= maxY; y++) {
        final dy = y - sy;
        final rowOff = y * mapWidth;
        for (var x = minX; x <= maxX; x++) {
          if ((x - sx).abs() != r && dy.abs() != r) continue;
          if (terrainBlocked[rowOff + x] != 0) continue;
          final dx = x - sx;
          final d2 = dx * dx + dy * dy;
          if (d2 < bestDistSq) {
            bestDistSq = d2;
            bestX = x;
            bestY = y;
          }
        }
      }
      if (bestDistSq < 0x3FFFFFFF) return (bestX, bestY);
    }
    return (bestX, bestY);
  }

  /// Immediately and deterministically nudges any mobile ground unit caught inside a newly stamped
  /// construction/obstacle footprint `[x0..x1] × [y0..y1]` onto the nearest passable perimeter cell (`O(1)`).
  void _ejectGroundUnitsFromNewlyBlockedFootprint(
    int x0,
    int y0,
    int x1,
    int y1,
  ) {
    final minY = (y0 - 1).clamp(0, mapHeight - 1);
    final maxY = (y1 + 1).clamp(0, mapHeight - 1);
    final minX = (x0 - 1).clamp(0, mapWidth - 1);
    final maxX = (x1 + 1).clamp(0, mapWidth - 1);
    for (var gy = minY; gy <= maxY; gy++) {
      final rowOff = gy * mapWidth;
      for (var gx = minX; gx <= maxX; gx++) {
        var u = _cellHead[rowOff + gx];
        while (u >= 0) {
          final nextU = _cellNext[u];
          if (active[u] != 0) {
            final uSpec = catalog.byIndex(specIndices[u]);
            if (uSpec.isMobile && !_isEntityFlying(u, uSpec)) {
              final ucx = Fix32.fromRaw(posXRaw[u]).toIntFloor().clamp(0, mapWidth - 1);
              final ucy = Fix32.fromRaw(posYRaw[u]).toIntFloor().clamp(0, mapHeight - 1);
              if (terrainBlocked[ucy * mapWidth + ucx] != 0) {
                final (freeCx, freeCy) = _findNearestPassableCell(ucx, ucy);
                if (terrainBlocked[freeCy * mapWidth + freeCx] == 0) {
                  posXRaw[u] = Fix32.fromMilli(freeCx * 1000 + 500).raw;
                  posYRaw[u] = Fix32.fromMilli(freeCy * 1000 + 500).raw;
                  _syncEntitySpatialCell(u);
                  _enforceStaticRadialClearance(u, uSpec.collisionRadiusMilliCells);
                }
              }
            }
          }
          u = nextU;
        }
      }
    }
  }

  Int32List _ensureBlockedSat() {
    final sat = (_blockedSat ??= Int32List((mapWidth + 1) * (mapHeight + 1)));
    if (!_blockedSatDirty) return sat;
    final stride = mapWidth + 1;
    sat.fillRange(0, stride, 0);
    for (var y = 1; y <= mapHeight; y++) {
      final rowOff = y * stride;
      final prevRowOff = (y - 1) * stride;
      final gridRowOff = (y - 1) * mapWidth;
      sat[rowOff] = 0;
      var rowSum = 0;
      for (var x = 1; x <= mapWidth; x++) {
        if (terrainBlocked[gridRowOff + (x - 1)] != 0) {
          rowSum++;
        }
        sat[rowOff + x] = sat[prevRowOff + x] + rowSum;
      }
    }
    _blockedSatDirty = false;
    return sat;
  }

  /// Returns the exact count of blocked terrain cells in `[x0..x1] × [y0..y1]`
  /// (clamped to valid map bounds) in strict `O(1)` time (`4` array reads) using the
  /// 2D Summed-Area Table DP `sat[y][x] = blocked + sat[y-1][x] + sat[y][x-1] - sat[y-1][x-1]`.
  int blockedCountInRectO1(int x0, int y0, int x1, int y1) {
    if (x0 > x1 || y0 > y1) return 0;
    if (x1 < 0 || y1 < 0 || x0 >= mapWidth || y0 >= mapHeight) return 0;
    final cx0 = x0 < 0 ? 0 : x0;
    final cy0 = y0 < 0 ? 0 : y0;
    final cx1 = x1 >= mapWidth ? mapWidth - 1 : x1;
    final cy1 = y1 >= mapHeight ? mapHeight - 1 : y1;
    final sat = _ensureBlockedSat();
    final stride = mapWidth + 1;
    final r0 = cy0 * stride;
    final r1 = (cy1 + 1) * stride;
    return sat[r1 + (cx1 + 1)] -
        sat[r0 + (cx1 + 1)] -
        sat[r1 + cx0] +
        sat[r0 + cx0];
  }

  /// Evaluates in strict `O(1)` time (`4` array reads after lazy DP memoization)
  /// whether the inclusive rectangle `[x0..x1] × [y0..y1]` lies within map bounds
  /// and contains `0` blocked terrain cells.
  bool isAreaClearO1(int x0, int y0, int x1, int y1) {
    if (x0 > x1 || y0 > y1) return true;
    if (x0 < 0 || y0 < 0 || x1 >= mapWidth || y1 >= mapHeight) {
      return false;
    }
    final sat = _ensureBlockedSat();
    final stride = mapWidth + 1;
    final r0 = y0 * stride;
    final r1 = (y1 + 1) * stride;
    final sum = sat[r1 + (x1 + 1)] -
        sat[r0 + (x1 + 1)] -
        sat[r1 + x0] +
        sat[r0 + x0];
    return sum == 0;
  }

  void _refreshActiveFlowFieldsAfterTerrainOpened() {
    _flowRefreshMark.fillRange(0, maxFlowFields, 0);
    for (var i = 0; i <= _activeHighWater; i++) {
      if (active[i] == 0) continue;
      final fSlot = flowSlots[i];
      if (fSlot < 0 || fSlot >= maxFlowFields) continue;
      if (_flowRefreshMark[fSlot] != 0) continue;
      _flowRefreshMark[fSlot] = 1;
      final fg = flowFields[fSlot];
      final gx = fg.rawGoalCellX >= 0 ? fg.rawGoalCellX : fg.targetCellX;
      final gy = fg.rawGoalCellY >= 0 ? fg.rawGoalCellY : fg.targetCellY;
      if (gx >= 0 && gy >= 0) {
        fg.compute(gx, gy);
        _flowGoalKey[fSlot] = gy.clamp(0, mapHeight - 1) * mapWidth +
            gx.clamp(0, mapWidth - 1);
        _flowTerrainStamp[fSlot] = _terrainStamp;
      }
    }
  }

  /// Returns `true` if [spec] consumes `1` headcount slot toward the `99`-troop strategic ceiling.
  static bool countsAsTroopHead(GameObjectSpec spec) =>
      spec.isMobile && !spec.isUltimateWeapon && spec.supplyCost > 0;

  /// Strategic troop capacity granted by a completed [spec] structure toward [maxTroopsPerTeam] (`99`).
  static int troopCapContributionForStructure(GameObjectSpec spec) {
    if (!spec.isStructure) return 0;
    if (spec.isMainBase) return baseCitadelTroopCap;
    if (spec.id.startsWith('rea_')) return reactorTroopCapBonus;
    if (spec.id.startsWith('bar_') ||
        spec.id.startsWith('fac_') ||
        spec.id.startsWith('hng_')) {
      return producerTroopCapBonus;
    }
    if (spec.isEnergyCrystal) return crystalTroopCapBonus;
    return spec.supplyProvided > 0 ? spec.supplyProvided : 0;
  }

  /// Deterministic 3-tier macro-logistics upkeep tier for [activeTroops] (`0..99`).
  static ArmyUpkeepTier upkeepTierForTroopCount(int activeTroops) {
    if (activeTroops <= upkeepNominalMaxTroops) return ArmyUpkeepTier.nominal;
    if (activeTroops <= upkeepHeavyMaxTroops) return ArmyUpkeepTier.heavy;
    return ArmyUpkeepTier.supreme;
  }

  /// Deterministic integer Mana efficiency percentage (`100`, `85`, or `70`) for [activeTroops].
  static int upkeepPercentForTroopCount(int activeTroops) {
    if (activeTroops <= upkeepNominalMaxTroops) return 100;
    if (activeTroops <= upkeepHeavyMaxTroops) return 85;
    return 70;
  }

  /// `O(1)` check whether [teamId] can reserve another headcount slot (`active + queued < cap <= 99`).
  bool canTeamReserveTroopSlot(int teamId, GameObjectSpec unitSpec) {
    if (!countsAsTroopHead(unitSpec)) return true;
    if (teamId < 0 || teamId >= 3) return false;
    final cap = teamSupplyCap[teamId] > maxTroopsPerTeam
        ? maxTroopsPerTeam
        : teamSupplyCap[teamId];
    return teamActiveTroopCount[teamId] + teamQueuedTroopCount[teamId] + 1 <=
        cap;
  }

  /// Counts allied builders standing near [heroSlot] (`<= 5.2` cells) channeling cooperative forge synergy (`0..3`).
  int countCooperativeForgeBuilders(int heroSlot) {
    if (heroSlot < 0 || heroSlot >= maxEntities || active[heroSlot] == 0) {
      return 0;
    }
    final myTeam = teamIds[heroSlot];
    final hx = posXRaw[heroSlot];
    final hy = posYRaw[heroSlot];
    final cx = Fix32.fromRaw(hx).toIntFloor().clamp(0, mapWidth - 1);
    final cy = Fix32.fromRaw(hy).toIntFloor().clamp(0, mapHeight - 1);
    final minX = (cx - 6).clamp(0, mapWidth - 1);
    final maxX = (cx + 6).clamp(0, mapWidth - 1);
    final minY = (cy - 6).clamp(0, mapHeight - 1);
    final maxY = (cy + 6).clamp(0, mapHeight - 1);
    final maxDistRaw = Fix32.fromMilli(5200).raw;
    var count = 0;
    for (var gy = minY; gy <= maxY; gy++) {
      final rowOff = gy * mapWidth;
      for (var gx = minX; gx <= maxX; gx++) {
        for (var j = _cellHead[rowOff + gx]; j >= 0; j = _cellNext[j]) {
          if (j == heroSlot || teamIds[j] != myTeam) continue;
          final sp = catalog.byIndex(specIndices[j]);
          if (!sp.isHarvester) continue;
          if (FixVec2.distanceRaw(hx, hy, posXRaw[j], posYRaw[j]) <=
              maxDistRaw) {
            count++;
            if (count >= 3) return 3;
          }
        }
      }
    }
    return count;
  }

  /// Builds an immutable per-spec combat ledger for [teamId] (invoked on match completion / replay export).
  List<TeamSpecCombatStat> buildCombatLedgerForTeam(int teamId) {
    if (teamId < 0 || teamId >= 3) return const <TeamSpecCombatStat>[];
    final specCount = catalog.objects.length;
    final aliveCounts = Int32List(specCount);
    for (var i = 0; i <= _activeHighWater; i++) {
      if (active[i] == 0 || teamIds[i] != teamId) continue;
      final si = specIndices[i];
      if (si >= 0 && si < specCount) {
        aliveCounts[si]++;
      }
    }
    final baseOff = teamId * specCount;
    final rows = <TeamSpecCombatStat>[];
    for (var si = 0; si < specCount; si++) {
      final spec = catalog.byIndex(si);
      if (spec.isResource || spec.isObstacle || spec.isUltimateWeapon) continue;
      final trained = specTrainedByTeam[baseOff + si];
      final alive = aliveCounts[si];
      final kills = specKillsByTeam[baseOff + si];
      final dmg = specDamageDealtByTeam[baseOff + si];
      final dmgTaken = specDamageTakenByTeam[baseOff + si];
      if (trained == 0 && alive == 0 && kills == 0 && dmg == 0 && dmgTaken == 0) {
        continue;
      }
      rows.add(
        TeamSpecCombatStat(
          specId: spec.id,
          trainedCount: trained,
          aliveCount: alive,
          killsCount: kills,
          damageDealt: dmg,
          damageTaken: dmgTaken,
        ),
      );
    }
    rows.sort((a, b) {
      final sa = catalog.byId(a.specId);
      final sb = catalog.byId(b.specId);
      if (sa.isCommander != sb.isCommander) return sa.isCommander ? -1 : 1;
      if (sa.isMobile != sb.isMobile) return sa.isMobile ? -1 : 1;
      final dCmp = b.damageDealt.compareTo(a.damageDealt);
      if (dCmp != 0) return dCmp;
      final kCmp = b.killsCount.compareTo(a.killsCount);
      if (kCmp != 0) return kCmp;
      return (b.trainedCount + b.aliveCount)
          .compareTo(a.trainedCount + a.aliveCount);
    });
    return rows;
  }

  /// Builds special weapons & Sovereign `[Q]` telemetry ledger for [teamId].
  List<TeamSpecialWeaponStat> buildSpecialWeaponLedgerForTeam(int teamId) {
    if (teamId < 0 || teamId >= 2) return const <TeamSpecialWeaponStat>[];
    final rows = <TeamSpecialWeaponStat>[];
    final fSpec = catalog.factionById(factionOfTeam(teamId));
    final heroSpec = catalog.byId(fSpec.heroSpecId);
    final heroCasts = teamHeroAbilityCasts[teamId];
    final heroDmg = teamHeroAbilityDamage[teamId];
    if (heroCasts > 0 || heroDmg > 0) {
      rows.add(
        TeamSpecialWeaponStat(
          specId: heroSpec.id,
          label: '${heroSpec.abilityName ?? "Poder [Q]"} (${heroSpec.name})',
          shotsFired: heroCasts,
          damageDealt: heroDmg,
          isHeroAbility: true,
        ),
      );
    }
    final specCount = catalog.objects.length;
    final baseOff = teamId * specCount;
    for (var si = 0; si < specCount; si++) {
      final spec = catalog.byIndex(si);
      if (!spec.isBimodalArtillery && !spec.isUltimateReactor) continue;
      final shots = specSpecialShotsByTeam[baseOff + si];
      final dmg = specSpecialDamageByTeam[baseOff + si];
      final built = specTrainedByTeam[baseOff + si];
      if (shots > 0 || dmg > 0 || built > 0) {
        rows.add(
          TeamSpecialWeaponStat(
            specId: spec.id,
            label: spec.name,
            shotsFired: shots,
            damageDealt: dmg,
          ),
        );
      }
    }
    return rows;
  }

  TeamDamageCategoryTotals damageCategoriesOfTeam(int teamId) {
    if (teamId < 0 || teamId >= 2) {
      return const TeamDamageCategoryTotals(
        byHero: 0,
        byTroops: 0,
        byDefense: 0,
        bySpecial: 0,
      );
    }
    return TeamDamageCategoryTotals(
      byHero: teamDamageByHero[teamId],
      byTroops: teamDamageByTroops[teamId],
      byDefense: teamDamageByDefense[teamId],
      bySpecial: teamDamageBySpecial[teamId],
    );
  }

  void _recordTimelineSample({bool force = false}) {
    if (!force && currentTick % _timelineStrideTicks != 0) return;
    if (_timelineCount >= maxTimelineSamples) {
      // Deterministic O(N) 2:1 temporal compaction preserving start & doubling cadence.
      var dst = 0;
      for (var src = 0; src < _timelineCount; src += 2) {
        _tlTick[dst] = _tlTick[src];
        _tlDmgDealt0[dst] = _tlDmgDealt0[src];
        _tlDmgDealt1[dst] = _tlDmgDealt1[src];
        _tlDmgTaken0[dst] = _tlDmgTaken0[src];
        _tlDmgTaken1[dst] = _tlDmgTaken1[src];
        _tlMana0[dst] = _tlMana0[src];
        _tlMana1[dst] = _tlMana1[src];
        _tlTroops0[dst] = _tlTroops0[src];
        _tlTroops1[dst] = _tlTroops1[src];
        _tlKills0[dst] = _tlKills0[src];
        _tlKills1[dst] = _tlKills1[src];
        _tlCrystals0[dst] = _tlCrystals0[src];
        _tlCrystals1[dst] = _tlCrystals1[src];
        dst++;
      }
      _timelineCount = dst;
      _timelineStrideTicks *= 2;
    }
    if (_timelineCount > 0 && _tlTick[_timelineCount - 1] == currentTick) {
      return;
    }
    final i = _timelineCount++;
    _tlTick[i] = currentTick;
    _tlDmgDealt0[i] = teamTotalDamageDealt[team0];
    _tlDmgDealt1[i] = teamTotalDamageDealt[team1];
    _tlDmgTaken0[i] = teamTotalDamageTaken[team0];
    _tlDmgTaken1[i] = teamTotalDamageTaken[team1];
    _tlMana0[i] = teamTotalManaCollected[team0];
    _tlMana1[i] = teamTotalManaCollected[team1];
    _tlTroops0[i] = teamActiveTroopCount[team0];
    _tlTroops1[i] = teamActiveTroopCount[team1];
    _tlKills0[i] = teamEnemiesEliminated[team0];
    _tlKills1[i] = teamEnemiesEliminated[team1];
    _tlCrystals0[i] = teamPluggedCrystals[team0];
    _tlCrystals1[i] = teamPluggedCrystals[team1];
  }

  List<MatchTimelineSample> exportTimelineSamples() {
    final samples = <MatchTimelineSample>[];
    for (var i = 0; i < _timelineCount; i++) {
      samples.add(
        MatchTimelineSample(
          tick: _tlTick[i],
          damageDealt0: _tlDmgDealt0[i],
          damageDealt1: _tlDmgDealt1[i],
          damageTaken0: _tlDmgTaken0[i],
          damageTaken1: _tlDmgTaken1[i],
          mana0: _tlMana0[i],
          mana1: _tlMana1[i],
          troops0: _tlTroops0[i],
          troops1: _tlTroops1[i],
          kills0: _tlKills0[i],
          kills1: _tlKills1[i],
          crystals0: _tlCrystals0[i],
          crystals1: _tlCrystals1[i],
        ),
      );
    }
    if (samples.isEmpty || samples.last.tick < currentTick) {
      samples.add(
        MatchTimelineSample(
          tick: currentTick,
          damageDealt0: teamTotalDamageDealt[team0],
          damageDealt1: teamTotalDamageDealt[team1],
          damageTaken0: teamTotalDamageTaken[team0],
          damageTaken1: teamTotalDamageTaken[team1],
          mana0: teamTotalManaCollected[team0],
          mana1: teamTotalManaCollected[team1],
          troops0: teamActiveTroopCount[team0],
          troops1: teamActiveTroopCount[team1],
          kills0: teamEnemiesEliminated[team0],
          kills1: teamEnemiesEliminated[team1],
          crystals0: teamPluggedCrystals[team0],
          crystals1: teamPluggedCrystals[team1],
        ),
      );
    }
    return samples;
  }

  void _recomputeEconomyTelemetry() {
    for (var t = 0; t < 2; t++) {
      var crystals = 0;
      var manaRate = 0;
      var heroAlive = false;
      var activeTroops = 0;
      var queuedTroops = 0;
      var troopCap = 0;
      final fId = factionOfTeam(t);

      for (var i = 0; i <= _activeHighWater; i++) {
        if (active[i] == 0 || teamIds[i] != t) {
          continue;
        }
        final spec = catalog.byIndex(specIndices[i]);
        if (countsAsTroopHead(spec)) {
          activeTroops++;
        }
        if (underConstruction[i] != 0) continue;
        if (spec.isCommander) heroAlive = true;
        if (spec.isEnergyCrystal) crystals++;
        manaRate += spec.manaPerSec;
        if (spec.isStructure) {
          troopCap += troopCapContributionForStructure(spec);
        }
        final curProd = producingSpecIndex[i];
        if (curProd >= 0 && countsAsTroopHead(catalog.byIndex(curProd))) {
          queuedTroops++;
        }
        final qCnt = prodQueueCount[i];
        if (qCnt > 0) {
          final qBase = i * maxProdQueue;
          for (var q = 0; q < qCnt; q++) {
            final qs = prodQueueSpecs[qBase + q];
            if (qs >= 0 && countsAsTroopHead(catalog.byIndex(qs))) {
              queuedTroops++;
            }
          }
        }
      }

      // Basal Sovereign Expedition Mana & Troop Cap (prevents Tick-0 soft-lock before 1st Crystal & Temple)
      if (heroAlive) {
        manaRate += sovereignExpeditionBaseManaPerSec;
        troopCap += sovereignExpeditionBaseTroopCap;
      }

      // Faction Passive Economy Bonuses
      if (fId == FactionId.solarHuman && heroAlive && crystals > 0) {
        manaRate += crystals * 2; // Sinapse Iluminada (+2 Mana/s per Crystal)
      } else if (fId == FactionId.axiomMachine && heroAlive && crystals > 0) {
        manaRate += crystals * 2; // Compilacao Matrioshka (+2 Mana/s per Crystal)
      } else if (fId == FactionId.chromeCyborg && heroAlive && crystals > 0) {
        manaRate += crystals * 2; // Reator Cromo-Furia & Forja Viva (+2 Mana/s per Crystal)
      } else if (fId == FactionId.astralAlien && heroAlive && crystals > 0) {
        manaRate += crystals; // Ancoragem de Nova Veyr (+1 Mana/s per Crystal)
      } else if (fId == FactionId.gaiaMonster && heroAlive && crystals > 0) {
        manaRate += crystals * 2; // Ressonancia da Mae Feral (+2 Mana/s per Crystal)
      } else if (fId == FactionId.phageVirus &&
          crystals > 0 &&
          (heroAlive || crystals >= 2)) {
        manaRate += crystals * 2; // Replicacao Exponencial (+2 Mana/s per Crystal)
      }

      final clampedCap = troopCap.clamp(0, maxTroopsPerTeam);
      final upkeepPct = upkeepPercentForTroopCount(activeTroops);
      final effectiveMana = manaRate > 0
          ? ((manaRate * upkeepPct + 50) ~/ 100).clamp(1, 999999)
          : 0;

      teamPluggedCrystals[t] = crystals;
      teamPlasma[t] = crystals; // Mirrored for HUD/telemetry compatibility
      if (crystals > teamPeakCrystals[t]) {
        teamPeakCrystals[t] = crystals;
      }
      teamBaseManaPerSec[t] = manaRate;
      teamUpkeepPercent[t] = upkeepPct;
      teamManaPerSec[t] = effectiveMana;
      teamActiveTroopCount[t] = activeTroops;
      teamQueuedTroopCount[t] = queuedTroops;
      if (activeTroops > teamPeakTroopCount[t]) {
        teamPeakTroopCount[t] = activeTroops;
      }
      teamSupplyUsed[t] = activeTroops;
      teamSupplyCap[t] = clampedCap;
    }
  }

  int cellFogState(int teamId, int cx, int cy) {
    if (cx < 0 || cx >= mapWidth || cy < 0 || cy >= mapHeight) {
      return fogUnexplored;
    }
    final idx = cy * mapWidth + cx;
    if (teamId == team0) return fogTeam0[idx];
    if (teamId == team1) return fogTeam1[idx];
    return fogVisible;
  }

  bool isSlotVisibleToTeam(int slot, int viewerTeam) {
    if (slot < 0 || active[slot] == 0) return false;
    if (teamIds[slot] == viewerTeam) return true;
    // Unstarted blueprints/crystals are completely invisible to rival teams until a Builder/Sovereign begins!
    if (isUnstartedBlueprint(slot)) return false;
    // Tall wildflower stealth brushes conceal hidden units unless viewer has >= 1 unit inside the SAME brush!
    if (isSlotConcealedFromTeam(slot, viewerTeam)) return false;
    final cx = Fix32.fromRaw(posXRaw[slot]).toIntFloor().clamp(0, mapWidth - 1);
    final cy =
        Fix32.fromRaw(posYRaw[slot]).toIntFloor().clamp(0, mapHeight - 1);
    final fog = cellFogState(viewerTeam, cx, cy);
    final spec = catalog.byIndex(specIndices[slot]);
    if (spec.isResource || spec.isObstacle || spec.isStructure) {
      return fog >= fogExplored;
    }
    return fog == fogVisible;
  }

  void _recomputeFogOfWar() {
    // O(V_lit) incremental clear: only demote cells that were actually visible last update!
    for (var k = 0; k < _litCount0; k++) {
      final idx = _litCells0[k];
      if (fogTeam0[idx] == fogVisible) fogTeam0[idx] = fogExplored;
    }
    for (var k = 0; k < _litCount1; k++) {
      final idx = _litCells1[k];
      if (fogTeam1[idx] == fogVisible) fogTeam1[idx] = fogExplored;
    }
    _litCount0 = 0;
    _litCount1 = 0;

    for (var s = 0; s <= _activeHighWater; s++) {
      if (active[s] == 0) continue;
      if (isUnstartedBlueprint(s)) continue;
      final t = teamIds[s];
      if (t != team0 && t != team1) continue;
      final spec = catalog.byIndex(specIndices[s]);
      final cx = Fix32.fromRaw(posXRaw[s]).toIntFloor().clamp(0, mapWidth - 1);
      final cy = Fix32.fromRaw(posYRaw[s]).toIntFloor().clamp(0, mapHeight - 1);
      final highGroundBonus =
          (hasTacticalLandmarks && terrainElevationMilli[cy * mapWidth + cx] >= 900)
              ? 2200
              : 0;
      final sightMilli = underConstruction[s] != 0
          ? (3800 + highGroundBonus)
          : (spec.sightRangeMilliCells + highGroundBonus);
      final rCells = (sightMilli + 999) ~/ 1000;
      final sightSq = sightMilli * sightMilli;
      final isT0 = t == team0;
      final grid = isT0 ? fogTeam0 : fogTeam1;
      final litList = isT0 ? _litCells0 : _litCells1;

      final minY = (cy - rCells).clamp(0, mapHeight - 1);
      final maxY = (cy + rCells).clamp(0, mapHeight - 1);
      final minX = (cx - rCells).clamp(0, mapWidth - 1);
      final maxX = (cx + rCells).clamp(0, mapWidth - 1);

      for (var y = minY; y <= maxY; y++) {
        final dym = (y - cy) * 1000;
        final dySq = dym * dym;
        final rowOff = y * mapWidth;
        for (var x = minX; x <= maxX; x++) {
          final dxm = (x - cx) * 1000;
          if (dxm * dxm + dySq <= sightSq) {
            final idx = rowOff + x;
            if (grid[idx] != fogVisible) {
              grid[idx] = fogVisible;
              if (isT0) {
                litList[_litCount0++] = idx;
              } else {
                litList[_litCount1++] = idx;
              }
            }
          }
        }
      }
    }
    fogGeneration++;
  }

  void enqueueCommand(CommandIntent command, {bool recordForReplay = true}) {
    _commandQueue.add(command);
    if (recordForReplay) {
      recordedCommands.add(command);
    }
  }

  /// Allocates or reuses a memoized [FlowFieldGrid] in `O(1)` by `(goalIdx, _terrainStamp)`.
  /// When an optional squad origin bounding box is provided, computes an **Adaptive Bounded Corridor**
  /// via Dial's Bucket Queue (`< 0.15ms` on `256×168`!), seamlessly falling back to full-map if
  /// any squad member's origin cell is unreachable within the corridor.
  int _allocateFlowField(
    int goalCellX,
    int goalCellY, {
    int? originMinX,
    int? originMinY,
    int? originMaxX,
    int? originMaxY,
    int? sampleOriginX,
    int? sampleOriginY,
  }) {
    final gx = goalCellX.clamp(0, mapWidth - 1);
    final gy = goalCellY.clamp(0, mapHeight - 1);
    final goalKey = gy * mapWidth + gx;
    final wantBounded = originMinX != null &&
        originMinY != null &&
        originMaxX != null &&
        originMaxY != null;

    for (var s = 0; s < maxFlowFields; s++) {
      if (_flowGoalKey[s] == goalKey && _flowTerrainStamp[s] == _terrainStamp) {
        final fg = flowFields[s];
        if (!wantBounded) {
          if (fg.isFullMap) return s;
        } else if (fg.isFullMap ||
            (fg.coversCell(originMinX, originMinY) &&
                fg.coversCell(originMaxX, originMaxY))) {
          return s;
        }
      }
    }

    final slot = _nextFlowSlot % maxFlowFields;
    _nextFlowSlot++;
    final fg = flowFields[slot];

    if (wantBounded && (mapWidth * mapHeight) > 4096) {
      final ox = (sampleOriginX ?? originMinX).clamp(0, mapWidth - 1);
      final oy = (sampleOriginY ?? originMinY).clamp(0, mapHeight - 1);
      final oIdx = oy * mapWidth + ox;
      final totalCells = mapWidth * mapHeight;

      var solved = false;
      for (final margin in const <int>[28, 72]) {
        final bMinX = ((originMinX < gx ? originMinX : gx) - margin)
            .clamp(0, mapWidth - 1);
        final bMinY = ((originMinY < gy ? originMinY : gy) - margin)
            .clamp(0, mapHeight - 1);
        final bMaxX = ((originMaxX > gx ? originMaxX : gx) + margin)
            .clamp(0, mapWidth - 1);
        final bMaxY = ((originMaxY > gy ? originMaxY : gy) + margin)
            .clamp(0, mapHeight - 1);
        final boxArea = (bMaxX - bMinX + 1) * (bMaxY - bMinY + 1);
        if (boxArea * 5 >= totalCells * 4) {
          break;
        }
        fg.compute(
          gx,
          gy,
          minX: bMinX,
          minY: bMinY,
          maxX: bMaxX,
          maxY: bMaxY,
        );
        final reached = (ox == fg.targetCellX && oy == fg.targetCellY) ||
            fg.dirXRaw[oIdx] != 0 ||
            fg.dirYRaw[oIdx] != 0;
        if (reached) {
          solved = true;
          break;
        }
      }
      if (!solved) {
        fg.compute(gx, gy);
      }
    } else {
      fg.compute(gx, gy);
    }

    _flowGoalKey[slot] = goalKey;
    _flowTerrainStamp[slot] = _terrainStamp;
    return slot;
  }

  /// Advances the deterministic simulation by exactly 1 fixed tick (50ms at 20Hz).
  void stepTick() {
    if (matchStatus != MatchStatus.ongoing) {
      recentEvents.clear();
      return;
    }
    recentEvents.clear();

    _processScheduledCommands();
    _updateStealthBrushes();
    if (attractBothTeamsAi &&
        currentTick % aiDifficulty.aiDecisionIntervalTicks == 0) {
      _runFactionTacticalAi(team0);
      _runFactionTacticalAi(team1);
    } else if (enableEnemyAi &&
        (aiTeam == team0 || aiTeam == team1) &&
        currentTick % aiDifficulty.aiDecisionIntervalTicks == 0) {
      _runFactionTacticalAi(aiTeam);
    }

    _updateManaStreamAndPassives();
    _updateStructuresProductionAndCooldowns();
    _updateBuildersAndHarvesters();
    _updateMovementAndCombat();
    _updateProjectiles();
    _updateHomingIcbms();
    if (currentTick > 0 && currentTick % 20 == 0) {
      _updateAbilityCraterZones();
      _updateNuclearCraterZones();
    }
    _updateStealthBrushes();
    if (currentTick % 5 == 0) {
      _recomputeFogOfWar();
    }
    _evaluateMatchVictory();
    _recordTimelineSample();

    currentTick++;
  }

  void _updateManaStreamAndPassives() {
    _recomputeEconomyTelemetry();

    // Stream Mana smoothly 4 times per second (every 5 ticks = 250ms)
    if (currentTick > 0 && currentTick % 5 == 0) {
      final quarterIdx = (currentTick ~/ 5) % 4;
      for (var t = 0; t < 2; t++) {
        final rate = teamManaPerSec[t];
        final grant = (rate + quarterIdx) ~/ 4;
        if (grant > 0) {
          teamMinerals[t] += grant;
          teamTotalManaCollected[t] += grant;
        }
      }
    }

    // Apply 1Hz Faction Sovereign Passives (every 20 ticks = 1.0s)
    if (currentTick > 0 && currentTick % 20 == 0) {
      // Collect active aura emitters across both teams in a single Zero-GC linear `O(E)` pass.
      var emitCount0 = 0;
      var emitCount1 = 0;
      for (var e = 0; e <= _activeHighWater; e++) {
        if (active[e] == 0 || underConstruction[e] != 0) continue;
        final et = teamIds[e];
        if (et != team0 && et != team1) continue;
        final ef = factionOfTeam(et);
        if (ef == FactionId.neutral) continue;
        final eSpec = catalog.byIndex(specIndices[e]);
        final isEmitter = ef == FactionId.chromeCyborg
            ? (eSpec.isCommander ||
                eSpec.id == 'bas_cyborg' ||
                eSpec.id == 'rea_cyborg')
            : (eSpec.isCommander || eSpec.isEnergyCrystal);
        if (!isEmitter) continue;
        if (et == team0 && emitCount0 < _auraEmitterSlots0.length) {
          _auraEmitterSlots0[emitCount0++] = e;
        } else if (et == team1 && emitCount1 < _auraEmitterSlots1.length) {
          _auraEmitterSlots1[emitCount1++] = e;
        }
      }

      final auraRaw = Fix32.fromMilli(solarSynapseAuraMilliCells).raw; // 6.5 cells across all 6 Sovereigns
      final auraBoxRaw = auraRaw + 256;

      for (var i = 0; i <= _activeHighWater; i++) {
        if (active[i] == 0 || underConstruction[i] != 0) continue;
        final t = teamIds[i];
        if (t != team0 && t != team1) continue;
        final fId = factionOfTeam(t);
        final spec = catalog.byIndex(specIndices[i]);

        final needsShieldRegen = maxShield[i] > 0 && shield[i] < maxShield[i];
        final needsHpRegen = hp[i] < maxHp[i];
        final isAxiomSynthetic = fId == FactionId.axiomMachine &&
            (spec.isStructure ||
                spec.isCommander ||
                spec.isHarvester ||
                spec.isMount ||
                spec.isMonster ||
                spec.isMachine ||
                spec.isAircraft);

        var inSovereignAura = false;
        final emitCount = t == team0 ? emitCount0 : emitCount1;
        if (emitCount > 0 && (needsShieldRegen || needsHpRegen)) {
          final emitSlots =
              t == team0 ? _auraEmitterSlots0 : _auraEmitterSlots1;
          final px = posXRaw[i];
          final py = posYRaw[i];
          for (var k = 0; k < emitCount; k++) {
            final eSlot = emitSlots[k];
            if (eSlot == i) {
              inSovereignAura = true;
              break;
            }
            final ex = posXRaw[eSlot];
            if ((px - ex).abs() > auraBoxRaw) continue;
            final ey = posYRaw[eSlot];
            if ((py - ey).abs() > auraBoxRaw) continue;
            if (FixVec2.distanceRaw(px, py, ex, ey) <= auraRaw) {
              inSovereignAura = true;
              break;
            }
          }
        }

        // Shield regeneration across all 6 Factions
        if (needsShieldRegen) {
          var boost = fId == FactionId.astralAlien ? 7 : 3;
          if (inSovereignAura) {
            if (fId == FactionId.solarHuman) {
              boost += solarSynapseExtraShieldRegen;
            } else if (fId == FactionId.axiomMachine) {
              boost += axiomMatrixExtraShieldRegen;
            } else if (fId == FactionId.astralAlien) {
              boost += astralVeilExtraShieldRegen;
            } else if (fId == FactionId.gaiaMonster) {
              boost += gaiaBioExtraShieldRegen;
            } else if (fId == FactionId.phageVirus) {
              boost += phageHomeostasisExtraShieldRegen;
            }
          }
          final next = shield[i] + boost;
          shield[i] = next > maxShield[i] ? maxShield[i] : next;
        }

        // HP regeneration across AXIOM-0, Gaia-Feral, Cromo-Valquíria & Phage-Omega
        if (needsHpRegen) {
          if (isAxiomSynthetic) {
            final hpBoost = inSovereignAura
                ? (axiomBaseHpRegen + axiomMatrixExtraHpRegen)
                : axiomBaseHpRegen;
            final nextHp = hp[i] + hpBoost;
            hp[i] = nextHp > maxHp[i] ? maxHp[i] : nextHp;
          } else if (fId == FactionId.gaiaMonster) {
            final hpBoost = inSovereignAura ? (9 + gaiaBioExtraHpRegen) : 9;
            final nextHp = hp[i] + hpBoost;
            hp[i] = nextHp > maxHp[i] ? maxHp[i] : nextHp;
          } else if (fId == FactionId.chromeCyborg && inSovereignAura) {
            final nextHp = hp[i] + cyborgPressurizedBloodRegen;
            hp[i] = nextHp > maxHp[i] ? maxHp[i] : nextHp;
          } else if (fId == FactionId.phageVirus && inSovereignAura) {
            final nextHp = hp[i] + phageHomeostasisHpRegen;
            hp[i] = nextHp > maxHp[i] ? maxHp[i] : nextHp;
          }
        }
      }
    }
  }

  void _processScheduledCommands() {
    if (_commandQueue.isEmpty) return;

    _commandQueue.sort((a, b) {
      final t = a.scheduledTick.compareTo(b.scheduledTick);
      if (t != 0) return t;
      final team = a.teamId.compareTo(b.teamId);
      if (team != 0) return team;
      return a.sequence.compareTo(b.sequence);
    });

    final remaining = <CommandIntent>[];
    for (final cmd in _commandQueue) {
      if (cmd.scheduledTick > currentTick) {
        remaining.add(cmd);
        continue;
      }
      _applyCommand(cmd);
    }
    _commandQueue
      ..clear()
      ..addAll(remaining);
  }

  void _applyCommand(CommandIntent cmd) {
    switch (cmd) {
      case MoveUnitsCommand():
        final goalX = cmd.targetX.clamp(
          Fix32.one,
          Fix32.fromInt(mapWidth - 1),
        );
        final goalY = cmd.targetY.clamp(
          Fix32.one,
          Fix32.fromInt(mapHeight - 1),
        );
        // Compute tight squad origin bounding box in O(k) for bounded Dial corridor pathing
        var oMinX = mapWidth - 1;
        var oMinY = mapHeight - 1;
        var oMaxX = 0;
        var oMaxY = 0;
        var sampleX = -1;
        var sampleY = -1;
        for (final id in cmd.entityIds) {
          final slot = findSlotByEntityId(id);
          if (slot < 0 || teamIds[slot] != cmd.teamId) continue;
          final spec = catalog.byIndex(specIndices[slot]);
          if (!spec.isMobile || _isEntityFlying(slot, spec)) continue;
          final ux = Fix32.fromRaw(posXRaw[slot]).toIntFloor().clamp(0, mapWidth - 1);
          final uy = Fix32.fromRaw(posYRaw[slot]).toIntFloor().clamp(0, mapHeight - 1);
          if (ux < oMinX) oMinX = ux;
          if (ux > oMaxX) oMaxX = ux;
          if (uy < oMinY) oMinY = uy;
          if (uy > oMaxY) oMaxY = uy;
          if (sampleX < 0) {
            sampleX = ux;
            sampleY = uy;
          }
        }
        int? sharedGroundFlowSlot;
        for (final id in cmd.entityIds) {
          final slot = findSlotByEntityId(id);
          if (slot < 0 || teamIds[slot] != cmd.teamId) continue;
          final spec = catalog.byIndex(specIndices[slot]);
          if (!spec.isMobile) continue;
          orders[slot] = cmd.attackMove
              ? EntityOrder.attackMove.index
              : EntityOrder.move.index;
          _blockedMoveTicks[slot] = 0;
          targetXRaw[slot] = goalX.raw;
          targetYRaw[slot] = goalY.raw;
          targetEntityIds[slot] = -1;
          if (_isEntityFlying(slot, spec)) {
            flowSlots[slot] = -1;
          } else {
            sharedGroundFlowSlot ??= sampleX >= 0
                ? _allocateFlowField(
                    goalX.toIntFloor(),
                    goalY.toIntFloor(),
                    originMinX: oMinX,
                    originMinY: oMinY,
                    originMaxX: oMaxX,
                    originMaxY: oMaxY,
                    sampleOriginX: sampleX,
                    sampleOriginY: sampleY,
                  )
                : _allocateFlowField(goalX.toIntFloor(), goalY.toIntFloor());
            flowSlots[slot] = sharedGroundFlowSlot;
          }
        }

      case TargetEntityCommand():
        final targetSlot = findSlotByEntityId(cmd.targetEntityId);
        if (targetSlot < 0) return;
        final targetSpec = catalog.byIndex(specIndices[targetSlot]);

        // Smart Context: Clicking an unoccupied TerraVein Socket with a Hero/Builder plugs an Energy Crystal!
        if (targetSpec.isResource) {
          final sx = Fix32.fromRaw(posXRaw[targetSlot]).toIntRound();
          final sy = Fix32.fromRaw(posYRaw[targetSlot]).toIntRound();
          if (!_isSocketOccupiedByCrystal(sx, sy)) {
            final fSpec = catalog.factionById(factionOfTeam(cmd.teamId));
            for (final id in cmd.entityIds) {
              final slot = findSlotByEntityId(id);
              if (slot < 0 || teamIds[slot] != cmd.teamId) continue;
              final spec = catalog.byIndex(specIndices[slot]);
              if (spec.buildsIds.contains(fSpec.crystalSpecId)) {
                _applyCommand(
                  BuildStructureCommand(
                    scheduledTick: currentTick,
                    teamId: cmd.teamId,
                    sequence: cmd.sequence,
                    workerEntityId: id,
                    structureSpecId: fSpec.crystalSpecId,
                    cellX: sx,
                    cellY: sy,
                  ),
                );
                return;
              }
            }
          }
        }

        for (final id in cmd.entityIds) {
          final slot = findSlotByEntityId(id);
          if (slot < 0 || teamIds[slot] != cmd.teamId) continue;
          final spec = catalog.byIndex(specIndices[slot]);
          if (teamIds[targetSlot] == cmd.teamId &&
              targetSpec.isStructure &&
              underConstruction[targetSlot] != 0 &&
              spec.isBuilder) {
            orders[slot] = EntityOrder.constructStructure.index;
            targetEntityIds[slot] = cmd.targetEntityId;
            if (!_isEntityFlying(slot, spec)) {
              final wx = Fix32.fromRaw(posXRaw[slot]).toIntFloor().clamp(0, mapWidth - 1);
              final wy = Fix32.fromRaw(posYRaw[slot]).toIntFloor().clamp(0, mapHeight - 1);
              final bx = Fix32.fromRaw(posXRaw[targetSlot]).toIntRound().clamp(0, mapWidth - 1);
              final by = Fix32.fromRaw(posYRaw[targetSlot]).toIntRound().clamp(0, mapHeight - 1);
              flowSlots[slot] = _allocateFlowField(
                bx,
                by,
                originMinX: wx,
                originMinY: wy,
                originMaxX: wx,
                originMaxY: wy,
                sampleOriginX: wx,
                sampleOriginY: wy,
              );
            } else {
              flowSlots[slot] = -1;
            }
          } else if (teamIds[targetSlot] != cmd.teamId &&
              !isUnstartedBlueprint(targetSlot) &&
              !isSlotConcealedFromTeam(targetSlot, cmd.teamId) &&
              (teamIds[targetSlot] != teamNeutral ||
                  targetSpec.isDestructibleObstacle) &&
              spec.canAttack) {
            orders[slot] = EntityOrder.attackTarget.index;
            targetEntityIds[slot] = cmd.targetEntityId;
          }
        }

      case ProduceUnitCommand():
        final structSlot = findSlotByEntityId(cmd.structureEntityId);
        if (structSlot < 0 || teamIds[structSlot] != cmd.teamId) return;
        if (underConstruction[structSlot] != 0) return;
        final structSpec = catalog.byIndex(specIndices[structSlot]);
        if (!structSpec.producesIds.contains(cmd.unitSpecId)) return;

        final unitIdx = catalog.indexOfId(cmd.unitSpecId);
        final unitSpec = catalog.byIndex(unitIdx);
        final t = cmd.teamId;

        if (!isSpecUnlockedForTeam(t, unitSpec)) return;
        if (unitSpec.isCommander && _teamHasHeroAliveOrQueued(t, unitIdx)) {
          return;
        }
        if (unitSpec.isUltimateWeapon && teamHasUltimateWeaponOrQueued(t)) {
          return;
        }

        final isIdleProd = producingSpecIndex[structSlot] < 0;
        if (!isIdleProd && prodQueueCount[structSlot] >= maxProdQueue) {
          return;
        }
        if (teamMinerals[t] < unitSpec.manaCost) {
          return;
        }
        if (!canTeamReserveTroopSlot(t, unitSpec)) {
          return;
        }

        teamMinerals[t] -= unitSpec.manaCost;
        if (countsAsTroopHead(unitSpec)) {
          teamQueuedTroopCount[t]++;
        }

        if (isIdleProd) {
          producingSpecIndex[structSlot] = unitIdx;
          productionTicksLeft[structSlot] = unitSpec.buildTicks;
          _productionProgressAccum[structSlot] = 0;
        } else {
          final qPos = prodQueueCount[structSlot];
          prodQueueSpecs[structSlot * maxProdQueue + qPos] = unitIdx;
          prodQueueCount[structSlot] = qPos + 1;
        }

      case CancelProductionCommand():
        final structSlot = findSlotByEntityId(cmd.structureEntityId);
        if (structSlot < 0 || teamIds[structSlot] != cmd.teamId) return;
        final t = cmd.teamId;
        final qCount = prodQueueCount[structSlot];
        if (qCount > 0) {
          final lastIdx =
              prodQueueSpecs[structSlot * maxProdQueue + (qCount - 1)];
          prodQueueSpecs[structSlot * maxProdQueue + (qCount - 1)] = -1;
          prodQueueCount[structSlot] = qCount - 1;
          if (lastIdx >= 0) {
            final spec = catalog.byIndex(lastIdx);
            teamMinerals[t] += spec.manaCost;
            if (countsAsTroopHead(spec) && teamQueuedTroopCount[t] > 0) {
              teamQueuedTroopCount[t]--;
            }
          }
        } else if (producingSpecIndex[structSlot] >= 0) {
          final curIdx = producingSpecIndex[structSlot];
          producingSpecIndex[structSlot] = -1;
          productionTicksLeft[structSlot] = 0;
          _productionProgressAccum[structSlot] = 0;
          final spec = catalog.byIndex(curIdx);
          teamMinerals[t] += spec.manaCost;
          if (countsAsTroopHead(spec) && teamQueuedTroopCount[t] > 0) {
            teamQueuedTroopCount[t]--;
          }
        }

      case SetRallyPointCommand():
        final structSlot = findSlotByEntityId(cmd.structureEntityId);
        if (structSlot < 0 || teamIds[structSlot] != cmd.teamId) return;
        rallyXRaw[structSlot] = cmd.rallyX
            .clamp(Fix32.one, Fix32.fromInt(mapWidth - 1))
            .raw;
        rallyYRaw[structSlot] = cmd.rallyY
            .clamp(Fix32.one, Fix32.fromInt(mapHeight - 1))
            .raw;

      case BuildStructureCommand():
        final t = cmd.teamId;
        final workerSlot = findSlotByEntityId(cmd.workerEntityId);
        if (workerSlot < 0 || teamIds[workerSlot] != t) return;
        final workerSpec = catalog.byIndex(specIndices[workerSlot]);
        if (!workerSpec.buildsIds.contains(cmd.structureSpecId)) return;

        final structSpec = catalog.byId(cmd.structureSpecId);
        var placeX = cmd.cellX;
        var placeY = cmd.cellY;

        if (structSpec.isEnergyCrystal) {
          final snap = findSnapCrystalSocket(placeX, placeY, forTeam: t);
          if (snap == null) return;
          placeX = snap.$1;
          placeY = snap.$2;
        } else if (!canPlaceStructure(
          cmd.structureSpecId,
          t,
          placeX,
          placeY,
        )) {
          return;
        }

        if (!canTeamBuildSpec(t, structSpec)) return;
        if (teamMinerals[t] < structSpec.manaCost) return;

        teamMinerals[t] -= structSpec.manaCost;

        final newStructId = spawnEntity(
          specId: cmd.structureSpecId,
          teamId: t,
          x: Fix32.fromInt(placeX),
          y: Fix32.fromInt(placeY),
          startUnderConstruction: true,
        );
        if (newStructId > 0) {
          var sharedFlowSlot = -1;
          void assignBuilderSlot(int s, GameObjectSpec bSpec) {
            orders[s] = EntityOrder.constructStructure.index;
            targetEntityIds[s] = newStructId;
            if (!_isEntityFlying(s, bSpec)) {
              if (sharedFlowSlot < 0) {
                final wx = Fix32.fromRaw(posXRaw[s])
                    .toIntFloor()
                    .clamp(0, mapWidth - 1);
                final wy = Fix32.fromRaw(posYRaw[s])
                    .toIntFloor()
                    .clamp(0, mapHeight - 1);
                sharedFlowSlot = _allocateFlowField(
                  placeX,
                  placeY,
                  originMinX: wx,
                  originMinY: wy,
                  originMaxX: wx,
                  originMaxY: wy,
                  sampleOriginX: wx,
                  sampleOriginY: wy,
                );
              }
              flowSlots[s] = sharedFlowSlot;
            } else {
              flowSlots[s] = -1;
            }
          }

          assignBuilderSlot(workerSlot, workerSpec);
          for (var h = 0; h < cmd.helperEntityIds.length; h++) {
            final hid = cmd.helperEntityIds[h];
            if (hid == cmd.workerEntityId) continue;
            final hSlot = findSlotByEntityId(hid);
            if (hSlot < 0 || active[hSlot] == 0 || teamIds[hSlot] != t) {
              continue;
            }
            final hSpec = catalog.byIndex(specIndices[hSlot]);
            if (hSpec.isHarvester ||
                hSpec.isCommander ||
                hSpec.buildsIds.isNotEmpty) {
              assignBuilderSlot(hSlot, hSpec);
            }
          }
        }

      case LaunchUltimateMissileCommand():
        final rSlot = findSlotByEntityId(cmd.reactorEntityId);
        if (rSlot < 0 ||
            teamIds[rSlot] != cmd.teamId ||
            underConstruction[rSlot] != 0) {
          return;
        }
        final rSpec = catalog.byIndex(specIndices[rSlot]);
        if (!rSpec.isUltimateReactor) return;
        if (abilityCooldownLeft[rSlot] > 0) return;
        if (weaponLockMode[rSlot] == 3 && weaponLockTicksLeft[rSlot] > 0) {
          return;
        }
        var lockTid = cmd.targetEntityId;
        var lockX = cmd.targetX.raw;
        var lockY = cmd.targetY.raw;
        if (lockTid > 0) {
          final ts = findSlotByEntityId(lockTid);
          if (ts >= 0 && teamIds[ts] != cmd.teamId) {
            lockX = posXRaw[ts];
            lockY = posYRaw[ts];
          } else {
            lockTid = 0;
          }
        }
        if (lockTid == 0) {
          // Snap onto nearest live enemy within 8.5 cells of player's click for reliable homing!
          final snapSlot = _findNearestEnemyToRaw(cmd.teamId, lockX, lockY, 8500);
          if (snapSlot >= 0) {
            lockTid = entityIds[snapSlot];
            lockX = posXRaw[snapSlot];
            lockY = posYRaw[snapSlot];
          }
        }
        final lockTicks =
            rSpec.longRangeLockTicks > 0 ? rSpec.longRangeLockTicks : 36;
        weaponLockMode[rSlot] = 3;
        weaponLockTicksLeft[rSlot] = lockTicks;
        weaponLockTargetId[rSlot] = lockTid;
        weaponLockXRaw[rSlot] = lockX;
        weaponLockYRaw[rSlot] = lockY;
        recentEvents.add(
          SimVfxEvent(
            type: SimEventType.nuclearLockStart,
            tick: currentTick,
            teamId: cmd.teamId,
            x: Fix32.fromRaw(lockX),
            y: Fix32.fromRaw(lockY),
            fromX: Fix32.fromRaw(posXRaw[rSlot]),
            fromY: Fix32.fromRaw(posYRaw[rSlot]),
            radius: Fix32.fromMilli(rSpec.splashRadiusMilliCells),
            specId: rSpec.id,
          ),
        );

      case CastAbilityCommand():
        final slot = findSlotByEntityId(cmd.casterEntityId);
        if (slot < 0 || teamIds[slot] != cmd.teamId) return;
        if (abilityCooldownLeft[slot] > 0) return;
        final spec = catalog.byIndex(specIndices[slot]);
        if (!spec.hasActiveAbility) return;

        abilityCooldownLeft[slot] = spec.abilityCooldownTicks;
        final cxRaw = posXRaw[slot];
        final cyRaw = posYRaw[slot];
        final center = FixVec2.fromRaw(cxRaw, cyRaw);
        final radius = Fix32.fromMilli(spec.abilityRadiusMilliCells);
        final radiusRaw = radius.raw;
        final radiusBoxRaw = radiusRaw + 256;
        if (cmd.teamId >= 0 && cmd.teamId < 3) {
          teamHeroAbilityCasts[cmd.teamId]++;
        }
        final casterSpecIdx = catalog.indexOfId(spec.id);
        final abilityId = spec.abilityId ?? '';
        final isSolarDome = abilityId == 'solar_helioprism_dome';
        final isAxiomEmp = abilityId == 'axiom_singularity_emp';
        final isCyborgImpact = abilityId == 'cyborg_adrenal_impact';
        final isAstralTempest = abilityId == 'alien_quasar_tempest';
        final isGaiaEruption = abilityId == 'gaia_bio_eruption';
        final isPhageOutbreak = abilityId == 'virus_omega_outbreak';
        // Deterministic scaling per plugged Crystal across all 6 Sovereigns, capped at 4 for Zero-Pay-to-Win parity.
        final solarHarmonyCrystals = isSolarDome
            ? pluggedCrystalsOfTeam(cmd.teamId)
                .clamp(0, maxSolarHarmonyCrystalBonus)
            : 0;
        final solarUltOverload =
            isSolarDome && heroUltimateEquipped[slot] != 0;
        final axiomCrystals = isAxiomEmp
            ? pluggedCrystalsOfTeam(cmd.teamId)
                .clamp(0, maxAxiomCompilationCrystalBonus)
            : 0;
        final axiomUltOverload =
            isAxiomEmp && heroUltimateEquipped[slot] != 0;
        final cyborgForgeCrystals = isCyborgImpact
            ? pluggedCrystalsOfTeam(cmd.teamId)
                .clamp(0, maxCyborgForgeCrystalBonus)
            : 0;
        final cyborgUltOverload =
            isCyborgImpact && heroUltimateEquipped[slot] != 0;
        final astralCrystals = isAstralTempest
            ? pluggedCrystalsOfTeam(cmd.teamId)
                .clamp(0, maxAstralAnchorCrystalBonus)
            : 0;
        final astralUltOverload =
            isAstralTempest && heroUltimateEquipped[slot] != 0;
        final gaiaCrystals = isGaiaEruption
            ? pluggedCrystalsOfTeam(cmd.teamId)
                .clamp(0, maxGaiaResonanceCrystalBonus)
            : 0;
        final gaiaUltOverload =
            isGaiaEruption && heroUltimateEquipped[slot] != 0;
        final phageCrystals = isPhageOutbreak
            ? pluggedCrystalsOfTeam(cmd.teamId)
                .clamp(0, maxPhageReplicationCrystalBonus)
            : 0;
        final phageUltOverload =
            isPhageOutbreak && heroUltimateEquipped[slot] != 0;
        var enemiesHit = 0;

        for (var j = 0; j <= _activeHighWater; j++) {
          if (active[j] == 0) continue;
          final otherTeam = teamIds[j];
          if (otherTeam == teamNeutral) continue;
          final jxRaw = posXRaw[j];
          if ((jxRaw - cxRaw).abs() > radiusBoxRaw) continue;
          final jyRaw = posYRaw[j];
          if ((jyRaw - cyRaw).abs() > radiusBoxRaw) continue;
          if (FixVec2.distanceRaw(cxRaw, cyRaw, jxRaw, jyRaw) > radiusRaw) {
            continue;
          }

          if (otherTeam == cmd.teamId) {
            // Unique Faction Support Effects
            final shieldRestore = switch (abilityId) {
              'alien_quasar_tempest' => 240 +
                  astralCrystals * 25 +
                  (astralUltOverload ? 50 : 0),
              'solar_helioprism_dome' => 190 +
                  solarHarmonyCrystals * 25 +
                  (solarUltOverload ? 45 : 0),
              'virus_omega_outbreak' => 170 +
                  phageCrystals * 24 +
                  (phageUltOverload ? 45 : 0),
              'axiom_singularity_emp' => 135 +
                  axiomCrystals * 20 +
                  (axiomUltOverload ? 40 : 0),
              'cyborg_adrenal_impact' => 125 +
                  cyborgForgeCrystals * 20 +
                  (cyborgUltOverload ? 35 : 0),
              'gaia_bio_eruption' => 120 +
                  gaiaCrystals * 16 +
                  (gaiaUltOverload ? 30 : 0),
              _ => 120,
            };
            final hpRestore = switch (abilityId) {
              'alien_quasar_tempest' => 80 +
                  astralCrystals * 12 +
                  (astralUltOverload ? 25 : 0),
              'gaia_bio_eruption' => 240 +
                  gaiaCrystals * 20 +
                  (gaiaUltOverload ? 45 : 0),
              'axiom_singularity_emp' => 190 +
                  axiomCrystals * 18 +
                  (axiomUltOverload ? 35 : 0),
              'solar_helioprism_dome' => 130 +
                  solarHarmonyCrystals * 15 +
                  (solarUltOverload ? 30 : 0),
              'cyborg_adrenal_impact' => 135 +
                  cyborgForgeCrystals * 15 +
                  (cyborgUltOverload ? 30 : 0),
              'virus_omega_outbreak' => 105 +
                  phageCrystals * 16 +
                  (phageUltOverload ? 35 : 0),
              _ => 80,
            };
            if (underConstruction[j] == 0) {
              if (maxShield[j] > 0 && !(isAxiomEmp && j == slot)) {
                final nextS = shield[j] + shieldRestore;
                shield[j] = nextS > maxShield[j] ? maxShield[j] : nextS;
              }
              if (hp[j] < maxHp[j]) {
                final nextH = hp[j] + hpRestore;
                hp[j] = nextH > maxHp[j] ? maxHp[j] : nextH;
              }
            }
            // Sincronia Sináptica, Overclock de Cálculo-Zero, Assalto Implacável & Instinto Alfa Telepático:
            if ((isSolarDome || isAxiomEmp || isCyborgImpact) &&
                underConstruction[j] == 0 &&
                cooldownTicks[j] > 0) {
              cooldownTicks[j] = cooldownTicks[j] ~/ 2;
            } else if (isGaiaEruption &&
                underConstruction[j] == 0 &&
                cooldownTicks[j] > 1) {
              cooldownTicks[j] = (cooldownTicks[j] * 3) ~/ 4;
            }
          } else {
            if (isUnstartedBlueprint(j)) continue;
            enemiesHit++;
            if (isAxiomEmp && maxShield[j] > 0 && shield[j] > 0) {
              final empShieldDrain =
                  45 + axiomCrystals * 10 + (axiomUltOverload ? 25 : 0);
              shield[j] = (shield[j] - empShieldDrain).clamp(0, maxShield[j]);
            }
            final int effectiveAbilityPower;
            if (isSolarDome) {
              effectiveAbilityPower = spec.abilityPower +
                  solarHarmonyCrystals * 12 +
                  (solarUltOverload ? 35 : 0);
            } else if (isAxiomEmp) {
              effectiveAbilityPower = spec.abilityPower +
                  axiomCrystals * 12 +
                  (axiomUltOverload ? 38 : 0);
            } else if (isCyborgImpact) {
              effectiveAbilityPower = spec.abilityPower +
                  cyborgForgeCrystals * 12 +
                  (cyborgUltOverload ? 38 : 0);
            } else if (isAstralTempest) {
              effectiveAbilityPower = spec.abilityPower +
                  astralCrystals * 12 +
                  (astralUltOverload ? 36 : 0);
            } else if (isGaiaEruption) {
              effectiveAbilityPower = spec.abilityPower +
                  gaiaCrystals * 12 +
                  (gaiaUltOverload ? 36 : 0);
            } else if (isPhageOutbreak) {
              effectiveAbilityPower = spec.abilityPower +
                  phageCrystals * 12 +
                  (phageUltOverload ? 36 : 0);
            } else {
              effectiveAbilityPower = spec.abilityPower;
            }
            _applyDamage(
              j,
              effectiveAbilityPower,
              cmd.teamId,
              attackerSpecIndex: casterSpecIdx,
              isSpecialWeapon: true,
              isHeroAbilityCast: true,
            );
            if (active[j] != 0) {
              if (isAxiomEmp) {
                cooldownTicks[j] +=
                    30 + axiomCrystals * 4 + (axiomUltOverload ? 10 : 0);
              } else if (isAstralTempest && underConstruction[j] == 0) {
                cooldownTicks[j] += 18 + astralCrystals * 3;
              } else if (isGaiaEruption) {
                final victimWep =
                    _effectiveWeaponSpec(j, catalog.byIndex(specIndices[j]));
                final cap = victimWep.attackCooldownTicks + 45;
                if (cooldownTicks[j] < cap) {
                  final nextCd = cooldownTicks[j] + 30;
                  cooldownTicks[j] = nextCd > cap ? cap : nextCd;
                }
              } else if (isPhageOutbreak) {
                // Transdução Ômega: quantum-viral corrosion of enemy weapon reload
                cooldownTicks[j] +=
                    18 + phageCrystals * 4 + (phageUltOverload ? 10 : 0);
              }
            }
          }
        }

        // Unique Caster Self-Synergies (Valeria lifesteal / AXIOM-0 entropy shield / Krag'Mora biomass / Nyx-Phage Mana & capsid regen)
        if (isCyborgImpact && enemiesHit > 0 && active[slot] != 0) {
          final vamp = enemiesHit * 85;
          final nextH = hp[slot] + vamp;
          hp[slot] = nextH > maxHp[slot] ? maxHp[slot] : nextH;
          if (maxShield[slot] > 0) {
            final vampShield = enemiesHit * 35;
            final nextS = shield[slot] + vampShield;
            shield[slot] = nextS > maxShield[slot] ? maxShield[slot] : nextS;
          }
        } else if (isAxiomEmp &&
            enemiesHit > 0 &&
            active[slot] != 0 &&
            maxShield[slot] > 0) {
          final entropyShield = enemiesHit * 35;
          final nextS = shield[slot] + entropyShield;
          shield[slot] = nextS > maxShield[slot] ? maxShield[slot] : nextS;
        } else if (isGaiaEruption && enemiesHit > 0 && active[slot] != 0) {
          final siphonHp = enemiesHit.clamp(0, 4) * 40;
          final nextH = hp[slot] + siphonHp;
          hp[slot] = nextH > maxHp[slot] ? maxHp[slot] : nextH;
        } else if (isPhageOutbreak && enemiesHit > 0 && active[slot] != 0) {
          final manaPerHit =
              36 + phageCrystals * 6 + (phageUltOverload ? 14 : 0);
          final manaCap = 180 + (phageUltOverload ? 60 : 0);
          final bonusMana = (enemiesHit * manaPerHit).clamp(0, manaCap);
          teamMinerals[cmd.teamId] += bonusMana;

          final selfHeal =
              (enemiesHit * (28 + (phageUltOverload ? 12 : 0))).clamp(0, 160);
          if (hp[slot] < maxHp[slot]) {
            final nextH = hp[slot] + selfHeal;
            hp[slot] = nextH > maxHp[slot] ? maxHp[slot] : nextH;
          }
          if (shield[slot] < maxShield[slot]) {
            final nextS = shield[slot] + selfHeal;
            shield[slot] = nextS > maxShield[slot] ? maxShield[slot] : nextS;
          }
        }

        final abilityVariant = _pickDeterministicAbilityVariant(
          cmd.teamId,
          cmd.casterEntityId,
        );
        _recordAbilityCrater(
          teamId: cmd.teamId,
          factionIndex: factionOfTeam(cmd.teamId).index,
          xRaw: center.x.raw,
          yRaw: center.y.raw,
          radiusMilli: spec.abilityRadiusMilliCells,
          variantIndex: abilityVariant,
        );
        recentEvents.add(
          SimVfxEvent(
            type: SimEventType.abilityPulse,
            tick: currentTick,
            teamId: cmd.teamId,
            x: center.x,
            y: center.y,
            radius: radius,
            specId: abilityId,
            emitterIndex: abilityVariant,
          ),
        );

      case StopUnitsCommand():
        for (final id in cmd.entityIds) {
          final slot = findSlotByEntityId(id);
          if (slot < 0 || teamIds[slot] != cmd.teamId) continue;
          orders[slot] = EntityOrder.idle.index;
          targetEntityIds[slot] = -1;
          flowSlots[slot] = -1;
        }

      case CastTroopAbilityCommand():
        final aSlot = cmd.abilitySlot;
        if (aSlot < 0 || aSlot > 2) return;
        var vfxEmitted = 0;
        for (final id in cmd.entityIds) {
          final slot = findSlotByEntityId(id);
          if (slot < 0 || teamIds[slot] != cmd.teamId) continue;
          if (underConstruction[slot] != 0) continue;
          final spec = catalog.byIndex(specIndices[slot]);
          final ability = TroopTacticalAbilitySpec.resolveForSpec(spec, aSlot);
          if (ability == null) continue;
          if (troopAbilityCooldownAt(slot, aSlot) > 0) continue;

          _setTroopAbilityCooldownAt(slot, aSlot, ability.cooldownTicks);

          if (ability.instantResetFireCd) {
            cooldownTicks[slot] = 0;
          }
          if (ability.fireBuffTicks > 0) {
            if (ability.fireBuffTicks > troopFireBuffTicks[slot]) {
              troopFireBuffTicks[slot] = ability.fireBuffTicks;
            }
            if (!ability.instantResetFireCd && cooldownTicks[slot] > 0) {
              final weaponSpec = _effectiveWeaponSpec(slot, spec);
              final mult = spec.isMount ? 75 : 65;
              final cappedCd = ((weaponSpec.attackCooldownTicks * mult) ~/ 100)
                  .clamp(1, 9999);
              if (cooldownTicks[slot] > cappedCd) {
                cooldownTicks[slot] = cappedCd;
              }
            }
          }
          if (ability.speedBuffTicks > 0 &&
              ability.speedBuffTicks > troopSpeedBuffTicks[slot]) {
            troopSpeedBuffTicks[slot] = ability.speedBuffTicks;
          }
          if (ability.hpRestore > 0 && hp[slot] < maxHp[slot]) {
            final nextHp = hp[slot] + ability.hpRestore;
            hp[slot] = nextHp > maxHp[slot] ? maxHp[slot] : nextHp;
          }
          if (ability.shieldRestore > 0 && maxShield[slot] > 0) {
            final nextShield = shield[slot] + ability.shieldRestore;
            shield[slot] =
                nextShield > maxShield[slot] ? maxShield[slot] : nextShield;
          }
          if (ability.constructionPulseTicks > 0 && spec.isBuilder) {
            _applyAdjacentConstructionPulse(
              slot,
              spec,
              ability.constructionPulseTicks,
            );
          }

          if (vfxEmitted < 4) {
            vfxEmitted++;
            recentEvents.add(
              SimVfxEvent(
                type: SimEventType.troopTacticalAbility,
                tick: currentTick,
                teamId: cmd.teamId,
                x: Fix32.fromRaw(posXRaw[slot]),
                y: Fix32.fromRaw(posYRaw[slot]),
                radius: Fix32.fromMilli(1650),
                specId: ability.vfxTag,
              ),
            );
          }
        }
    }
  }

  /// Direct `O(1)` read of remaining cooldown ticks for troop keyboard slot `0` (`[E]`), `1` (`[R]`), or `2` (`[T]`).
  int troopAbilityCooldownAt(int slot, int abilitySlot) {
    if (slot < 0 || slot >= maxEntities) return 0;
    return switch (abilitySlot) {
      0 => troopAbilityCd0[slot],
      1 => troopAbilityCd1[slot],
      2 => troopAbilityCd2[slot],
      _ => 0,
    };
  }

  void _setTroopAbilityCooldownAt(int slot, int abilitySlot, int ticks) {
    switch (abilitySlot) {
      case 0:
        troopAbilityCd0[slot] = ticks;
      case 1:
        troopAbilityCd1[slot] = ticks;
      case 2:
        troopAbilityCd2[slot] = ticks;
    }
  }

  void _applyAdjacentConstructionPulse(
    int workerSlot,
    GameObjectSpec workerSpec,
    int extraTicks,
  ) {
    final workerTeam = teamIds[workerSlot];
    final workerPos = FixVec2.fromRaw(posXRaw[workerSlot], posYRaw[workerSlot]);
    int bestStructSlot = -1;
    Fix32 bestDist = Fix32.fromInt(9999);

    if (orders[workerSlot] == EntityOrder.constructStructure.index) {
      final tSlot = findSlotByEntityId(targetEntityIds[workerSlot]);
      if (tSlot >= 0 &&
          teamIds[tSlot] == workerTeam &&
          underConstruction[tSlot] != 0) {
        final sSpec = catalog.byIndex(specIndices[tSlot]);
        final reach = Fix32.fromMilli(
          sSpec.collisionRadiusMilliCells +
              workerSpec.collisionRadiusMilliCells +
              1450,
        );
        final d =
            workerPos.distanceTo(FixVec2.fromRaw(posXRaw[tSlot], posYRaw[tSlot]));
        if (d <= reach) {
          bestStructSlot = tSlot;
          bestDist = d;
        }
      }
    }

    if (bestStructSlot < 0) {
      final wcx = workerPos.x.toIntFloor().clamp(0, mapWidth - 1);
      final wcy = workerPos.y.toIntFloor().clamp(0, mapHeight - 1);
      final minY = (wcy - 4).clamp(0, mapHeight - 1);
      final maxY = (wcy + 4).clamp(0, mapHeight - 1);
      final minX = (wcx - 4).clamp(0, mapWidth - 1);
      final maxX = (wcx + 4).clamp(0, mapWidth - 1);
      for (var gy = minY; gy <= maxY; gy++) {
        final rowOff = gy * mapWidth;
        for (var gx = minX; gx <= maxX; gx++) {
          for (var s = _cellHead[rowOff + gx]; s >= 0; s = _cellNext[s]) {
            if (teamIds[s] != workerTeam || underConstruction[s] == 0) continue;
            final sSpec = catalog.byIndex(specIndices[s]);
            final reach = Fix32.fromMilli(
              sSpec.collisionRadiusMilliCells +
                  workerSpec.collisionRadiusMilliCells +
                  1450,
            );
            final d =
                workerPos.distanceTo(FixVec2.fromRaw(posXRaw[s], posYRaw[s]));
            if (d <= reach &&
                (bestStructSlot < 0 ||
                    d < bestDist ||
                    (d == bestDist && s < bestStructSlot))) {
              bestStructSlot = s;
              bestDist = d;
            }
          }
        }
      }
    }

    if (bestStructSlot >= 0) {
      _advanceStructureConstructionByTicks(bestStructSlot, extraTicks);
    }
  }

  void _ensureConstructionMaterialized(int structSlot) {
    if (constructionStarted[structSlot] != 0) return;
    constructionStarted[structSlot] = 1;
    final selfSpec = catalog.byIndex(specIndices[structSlot]);
    if (selfSpec.isStructure) {
      final scx = Fix32.fromRaw(posXRaw[structSlot]).toIntRound();
      final scy = Fix32.fromRaw(posYRaw[structSlot]).toIntRound();
      _stampStaticFootprint(scx, scy, selfSpec.collisionRadiusMilliCells, true);
      _refreshActiveFlowFieldsAfterTerrainOpened();
    }
  }

  void _dissolveAbandonedConstruction(int structSlot) {
    if (active[structSlot] == 0) return;
    final victimSpec = catalog.byIndex(specIndices[structSlot]);
    final vTeam = teamIds[structSlot];
    final vx = Fix32.fromRaw(posXRaw[structSlot]);
    final vy = Fix32.fromRaw(posYRaw[structSlot]);
    final wasMaterialized = constructionStarted[structSlot] != 0;

    active[structSlot] = 0;
    underConstruction[structSlot] = 0;
    constructionStarted[structSlot] = 0;
    activeBuildersOnSlot[structSlot] = 0;
    abandonedConstructionTicks[structSlot] = 0;
    _constructionProgressAccum[structSlot] = 0;
    _constructionDecayAccum[structSlot] = 0;
    _unlinkEntitySpatialCell(structSlot);
    if (structSlot < _firstFreeSlot) _firstFreeSlot = structSlot;
    if (structSlot == _activeHighWater) {
      while (_activeHighWater >= 0 && active[_activeHighWater] == 0) {
        _activeHighWater--;
      }
    }
    if (vTeam < 3) {
      teamSupplyUsed[vTeam] =
          (teamSupplyUsed[vTeam] - victimSpec.supplyCost).clamp(0, 999);
    }
    if (wasMaterialized && (victimSpec.isStructure || victimSpec.isObstacle)) {
      _stampStaticFootprint(
        vx.toIntRound(),
        vy.toIntRound(),
        victimSpec.collisionRadiusMilliCells,
        false,
      );
      _refreshActiveFlowFieldsAfterTerrainOpened();
    }
    _recomputeEconomyTelemetry();
    recentEvents.add(
      SimVfxEvent(
        type: SimEventType.entityDestroyed,
        tick: currentTick,
        teamId: vTeam,
        x: vx,
        y: vy,
        radius: Fix32.one,
        specId: victimSpec.id,
      ),
    );
  }

  void _advanceStructureConstructionByTicks(int structSlot, int progressStep) {
    if (progressStep <= 0 || underConstruction[structSlot] == 0) return;
    _ensureConstructionMaterialized(structSlot);
    final selfSpec = catalog.byIndex(specIndices[structSlot]);
    constructionTicksLeft[structSlot] -= progressStep;
    final total = constructionTotalTicks[structSlot] > 0
        ? constructionTotalTicks[structSlot]
        : 1;
    final doneTicks =
        (total - constructionTicksLeft[structSlot]).clamp(0, total);
    final baseHp = (maxHp[structSlot] * 15) ~/ 100;
    final targetHp =
        baseHp + ((maxHp[structSlot] - baseHp) * doneTicks) ~/ total;
    if (targetHp > hp[structSlot]) {
      hp[structSlot] = targetHp.clamp(1, maxHp[structSlot]);
    }

    if (constructionTicksLeft[structSlot] <= 0) {
      underConstruction[structSlot] = 0;
      constructionStarted[structSlot] = 1;
      activeBuildersOnSlot[structSlot] = 0;
      abandonedConstructionTicks[structSlot] = 0;
      _constructionProgressAccum[structSlot] = 0;
      _constructionDecayAccum[structSlot] = 0;
      constructionTicksLeft[structSlot] = 0;
      hp[structSlot] = maxHp[structSlot];
      shield[structSlot] = maxShield[structSlot];
      if (teamIds[structSlot] < 3) {
        final st = teamIds[structSlot];
        teamStructuresBuilt[st]++;
        if (selfSpec.isEnergyCrystal) {
          teamCrystalsPluggedTotal[st]++;
        }
        if (selfSpec.isMainBase && st < teamCitadelTempleConsumed.length) {
          teamCitadelTempleConsumed[st] = 1;
        }
      }
      _recomputeEconomyTelemetry();
      recentEvents.add(
        SimVfxEvent(
          type: SimEventType.structureCompleted,
          tick: currentTick,
          teamId: teamIds[structSlot],
          x: Fix32.fromRaw(posXRaw[structSlot]),
          y: Fix32.fromRaw(posYRaw[structSlot]),
          radius: Fix32.two,
          specId: selfSpec.id,
        ),
      );
    }
  }

  /// Universal 3-Phase Strategic Tactical AI capable of piloting all 6 Sovereign Classes on Earth 3021.
  /// Enforces:
  ///   - Phase 1 (`foundationPact`): builds home economy, respects crystal cooldown, NEVER crosses center
  ///     or attacks player base (unless locally defending against an intruder via Provocation Override);
  ///   - Phase 2 (`sanctuaryContest`): sends moderate patrols (holding Hero at home) to contest central sanctuaries;
  ///   - Phase 3 (`sovereignWar`): coordinated waves with deterministic Dynamic Pacing Budget on `pacifist_sandbox` & `recruit`.
  void _runFactionTacticalAi(int team) {
    final fSpec = catalog.factionById(factionOfTeam(team));
    final enemyTeam = 1 - team;
    final isShowcase = attractBothTeamsAi;
    final phase = isShowcase
        ? AiStrategicPhase.sovereignWar
        : strategicPhaseOfTeam(team);
    final midX = mapWidth ~/ 2;
    final homeThirdLimit =
        team == team1 ? (mapWidth * 2) ~/ 3 : mapWidth ~/ 3;

    var builderCount = 0;
    int idleBuilderId = -1;
    int anyBuilderId = -1;
    int heroSlot = -1;
    int baseSlot = -1;
    int reactorSlot = -1;
    int hqX = team == team0
        ? (mapWidth * TheaterMaps.terra3021Nexus.team0BaseX) ~/
            Earth3021MapLayout.continentalWidth
        : (mapWidth * TheaterMaps.terra3021Nexus.team1BaseX) ~/
            Earth3021MapLayout.continentalWidth;
    int hqY = mapHeight ~/ 2;

    var aiCombatSupply = 0;
    var playerCombatSupply = 0;
    int intruderSlot = -1;
    var intruderBestDist = Fix32.fromInt(9999);

    for (var i = 0; i <= _activeHighWater; i++) {
      if (active[i] == 0) continue;
      final t = teamIds[i];
      if (t == teamNeutral) continue;
      final spec = catalog.byIndex(specIndices[i]);

      if (t == enemyTeam) {
        if (spec.isMobile && !spec.isHarvester) {
          playerCombatSupply += spec.supplyCost;
        }
        if (isSlotConcealedFromTeam(i, team)) {
          continue;
        }
        // Detect enemy intrusion into AI's home third for deterministic Provocation Override!
        final ex = Fix32.fromRaw(posXRaw[i]).toIntFloor();
        final inMyHome =
            team == team1 ? ex >= homeThirdLimit : ex <= homeThirdLimit;
        if (inMyHome) {
          _aiProvoked[team] = 1;
          final d = FixVec2.fromInts(hqX, hqY)
              .distanceTo(FixVec2.fromRaw(posXRaw[i], posYRaw[i]));
          if (d < intruderBestDist) {
            intruderBestDist = d;
            intruderSlot = i;
          }
        }
        continue;
      }

      if (t != team) continue;
      if (spec.isMobile && !spec.isHarvester) {
        aiCombatSupply += spec.supplyCost;
      }
      if (spec.isHarvester) {
        builderCount++;
        if (anyBuilderId < 0) anyBuilderId = entityIds[i];
        if (idleBuilderId < 0 &&
            orders[i] != EntityOrder.constructStructure.index) {
          idleBuilderId = entityIds[i];
        }
      }
      if (spec.isCommander) {
        heroSlot = i;
        anyBuilderId = anyBuilderId < 0 ? entityIds[i] : anyBuilderId;
        if (idleBuilderId < 0 &&
            orders[i] != EntityOrder.constructStructure.index) {
          idleBuilderId = entityIds[i];
        }
      }
      if (spec.isMainBase && underConstruction[i] == 0 && baseSlot < 0) {
        baseSlot = i;
        hqX = Fix32.fromRaw(posXRaw[i]).toIntRound();
        hqY = Fix32.fromRaw(posYRaw[i]).toIntRound();
      } else if (spec.id == fSpec.reactorSpecId &&
          underConstruction[i] == 0 &&
          reactorSlot < 0) {
        reactorSlot = i;
      }

      // Auto-cast Sovereign Unique Power when >= 2 enemies are in range
      if (spec.hasActiveAbility && abilityCooldownLeft[i] == 0) {
        final myPos = FixVec2.fromRaw(posXRaw[i], posYRaw[i]);
        final r = Fix32.fromMilli(spec.abilityRadiusMilliCells);
        final rCells = (spec.abilityRadiusMilliCells + 999) ~/ 1000 + 1;
        final cx = myPos.x.toIntFloor().clamp(0, mapWidth - 1);
        final cy = myPos.y.toIntFloor().clamp(0, mapHeight - 1);
        final minY = (cy - rCells).clamp(0, mapHeight - 1);
        final maxY = (cy + rCells).clamp(0, mapHeight - 1);
        final minX = (cx - rCells).clamp(0, mapWidth - 1);
        final maxX = (cx + rCells).clamp(0, mapWidth - 1);
        var nearbyEnemies = 0;
        for (var gy = minY; gy <= maxY && nearbyEnemies < 2; gy++) {
          final rowOff = gy * mapWidth;
          for (var gx = minX; gx <= maxX && nearbyEnemies < 2; gx++) {
            for (var j = _cellHead[rowOff + gx]; j >= 0; j = _cellNext[j]) {
              if (teamIds[j] == team || teamIds[j] == teamNeutral) continue;
              if (isUnstartedBlueprint(j) || isSlotConcealedFromTeam(j, team)) {
                continue;
              }
              if (myPos.distanceTo(FixVec2.fromRaw(posXRaw[j], posYRaw[j])) <=
                  r) {
                nearbyEnemies++;
                if (nearbyEnemies >= 2) break;
              }
            }
          }
        }
        if (nearbyEnemies >= 2) {
          _applyCommand(
            CastAbilityCommand(
              scheduledTick: currentTick,
              teamId: team,
              sequence: 800 + i,
              casterEntityId: entityIds[i],
            ),
          );
        }
      }
    }

    // 0. Regicide Sovereign Preservation: if AI's Main Sovereign is critically wounded (<32% HP),
    //    tactically withdraw toward friendly Citadel/Aura rather than suiciding the match!
    if (!isShowcase &&
        heroSlot >= 0 &&
        hp[heroSlot] * 100 < maxHp[heroSlot] * 32) {
      final hPos = FixVec2.fromRaw(posXRaw[heroSlot], posYRaw[heroSlot]);
      final homePt = FixVec2.fromInts(hqX, hqY);
      if (hPos.distanceTo(homePt) > Fix32.fromInt(7)) {
        _applyCommand(
          MoveUnitsCommand(
            scheduledTick: currentTick,
            teamId: team,
            sequence: 700,
            entityIds: <int>[entityIds[heroSlot]],
            targetX: homePt.x,
            targetY: homePt.y,
            attackMove: false,
          ),
        );
      }
    }

    final crystals = pluggedCrystalsOfTeam(team);
    final maxDesiredCrystals = isShowcase ? 6 : aiDifficulty.maxDesiredCrystals;
    final crystalReady = isShowcase ||
        (currentTick - _aiLastCrystalPlugTick[team] >=
            aiDifficulty.aiCrystalCooldownTicks);

    // 0.5. Resume any orphaned unfinished allied structure so slower Builder-Only builds always complete!
    if (idleBuilderId > 0) {
      for (var i = 0; i <= _activeHighWater; i++) {
        if (active[i] == 0 ||
            teamIds[i] != team ||
            underConstruction[i] == 0) {
          continue;
        }
        final structId = entityIds[i];
        var hasAssignedWorker = false;
        for (var j = 0; j <= _activeHighWater; j++) {
          if (active[j] == 0 || teamIds[j] != team) continue;
          if (orders[j] == EntityOrder.constructStructure.index &&
              targetEntityIds[j] == structId) {
            hasAssignedWorker = true;
            break;
          }
        }
        if (!hasAssignedWorker) {
          _applyCommand(
            TargetEntityCommand(
              scheduledTick: currentTick,
              teamId: team,
              sequence: 700,
              entityIds: <int>[idleBuilderId],
              targetEntityId: structId,
            ),
          );
          idleBuilderId = -1;
          break;
        }
      }
    }

    // Strictly use an idle builder so an in-flight Crystal Plug or structure build is NEVER interrupted!
    final crystalBuilderId = idleBuilderId;

    // 1. Plug Energy Crystals into nearest free TerraVein Sockets (respecting cooldown & home half during Phase 1!)
    if (crystalBuilderId > 0 &&
        crystals < maxDesiredCrystals &&
        crystalReady &&
        teamMinerals[team] >= catalog.byId(fSpec.crystalSpecId).manaCost) {
      final restrictToHomeHalf =
          !isShowcase && phase == AiStrategicPhase.foundationPact;
      final socket = _findNearestFreeSocketFrom(
        hqX,
        hqY,
        restrictTeamHalf: restrictToHomeHalf ? team : -1,
      );
      if (socket != null) {
        _aiLastCrystalPlugTick[team] = currentTick;
        _applyCommand(
          BuildStructureCommand(
            scheduledTick: currentTick,
            teamId: team,
            sequence: 701,
            workerEntityId: crystalBuilderId,
            structureSpecId: fSpec.crystalSpecId,
            cellX: socket.$1,
            cellY: socket.$2,
          ),
        );
        if (idleBuilderId == crystalBuilderId) {
          idleBuilderId = -1;
        }
      }
    }

    // 2. Priority #2 after 1st Crystal: Consecrate unique Sovereign Citadel-Temple (`1/1 MAX`),
    //    then unlock Usina-Hangar, Tactical Field Weapon, and Crystal-Tier Producer Structures.
    if (idleBuilderId > 0 && crystals >= 1) {
      if (!hasTeamConsecratedCitadelTemple(team)) {
        final baseSpec = catalog.byId(fSpec.baseSpecId);
        if (!hasActiveOrUnderConstructionMainBase(team) &&
            teamMinerals[team] >= baseSpec.manaCost &&
            canTeamBuildSpec(team, baseSpec)) {
          final spot = canPlaceStructure(fSpec.baseSpecId, team, hqX, hqY)
              ? (hqX, hqY)
              : _findBuildSpotNear(fSpec.baseSpecId, team, hqX, hqY);
          if (spot != null) {
            _applyCommand(
              BuildStructureCommand(
                scheduledTick: currentTick,
                teamId: team,
                sequence: 704,
                workerEntityId: idleBuilderId,
                structureSpecId: fSpec.baseSpecId,
                cellX: spot.$1,
                cellY: spot.$2,
              ),
            );
          }
        }
      } else if (teamMinerals[team] >= 220) {
        final reaCount = _countStructuresOfSpec(team, fSpec.reactorSpecId);
        final barCount = fSpec.barracksSpecId.isNotEmpty
            ? _countStructuresOfSpec(team, fSpec.barracksSpecId)
            : 1;
        final facCount = fSpec.factorySpecId.isNotEmpty
            ? _countStructuresOfSpec(team, fSpec.factorySpecId)
            : 1;
        final hngCount = fSpec.hangarSpecId.isNotEmpty
            ? _countStructuresOfSpec(team, fSpec.hangarSpecId)
            : 1;
        final wepCount = _countStructuresOfSpec(team, fSpec.tacticalWeaponSpecId);

        String? buildStructId;
        if (reaCount < 1 && teamMinerals[team] >= catalog.byId(fSpec.reactorSpecId).manaCost) {
          buildStructId = fSpec.reactorSpecId;
        } else if (wepCount < 1 &&
            teamMinerals[team] >= catalog.byId(fSpec.tacticalWeaponSpecId).manaCost) {
          buildStructId = fSpec.tacticalWeaponSpecId;
        } else if (barCount < 1 &&
            fSpec.barracksSpecId.isNotEmpty &&
            crystals >= 1 &&
            teamMinerals[team] >= catalog.byId(fSpec.barracksSpecId).manaCost) {
          buildStructId = fSpec.barracksSpecId;
        } else if (facCount < 1 &&
            fSpec.factorySpecId.isNotEmpty &&
            crystals >= 2 &&
            teamMinerals[team] >= catalog.byId(fSpec.factorySpecId).manaCost) {
          buildStructId = fSpec.factorySpecId;
        } else if (hngCount < 1 &&
            fSpec.hangarSpecId.isNotEmpty &&
            crystals >= 3 &&
            teamMinerals[team] >= catalog.byId(fSpec.hangarSpecId).manaCost) {
          buildStructId = fSpec.hangarSpecId;
        } else if (wepCount < 2 &&
            teamMinerals[team] >= catalog.byId(fSpec.tacticalWeaponSpecId).manaCost) {
          buildStructId = fSpec.tacticalWeaponSpecId;
        }

        if (buildStructId != null) {
          final spot = _findBuildSpotNear(buildStructId, team, hqX, hqY);
          if (spot != null) {
            _applyCommand(
              BuildStructureCommand(
                scheduledTick: currentTick,
                teamId: team,
                sequence: 704,
                workerEntityId: idleBuilderId,
                structureSpecId: buildStructId,
                cellX: spot.$1,
                cellY: spot.$2,
              ),
            );
          }
        }
      }
    }

    // 3. Sovereign Hero crafts Unique Mount (1+ Crystal) & Ultimate Weapon (3+ Crystals)!
    if (heroSlot >= 0 && producingSpecIndex[heroSlot] < 0) {
      if (crystals >= 3 &&
          !aiDifficulty.isPacifist &&
          !teamHasUltimateWeaponOrQueued(team) &&
          teamMinerals[team] >=
              catalog.byId(fSpec.ultimateWeaponSpecId).manaCost) {
        _applyCommand(
          ProduceUnitCommand(
            scheduledTick: currentTick,
            teamId: team,
            sequence: 710,
            structureEntityId: entityIds[heroSlot],
            unitSpecId: fSpec.ultimateWeaponSpecId,
          ),
        );
      } else if (crystals >= 1 &&
          heroMounted[heroSlot] == 0 &&
          teamMinerals[team] >= catalog.byId(fSpec.mountSpecId).manaCost) {
        _applyCommand(
          ProduceUnitCommand(
            scheduledTick: currentTick,
            teamId: team,
            sequence: 711,
            structureEntityId: entityIds[heroSlot],
            unitSpecId: fSpec.mountSpecId,
          ),
        );
      }
    }

    // Deterministic Dynamic Pacing Budget (soft supply ceiling on pacifist_sandbox & recruit)
    var canTrainMoreCombat = true;
    if (!isShowcase && aiDifficulty.hasDynamicSupplyCap) {
      final capFromPlayer =
          playerCombatSupply + aiDifficulty.supplyAllowanceOverPlayer;
      final maxAiCombatSupply = capFromPlayer > aiDifficulty.supplyFloor
          ? capFromPlayer
          : aiDifficulty.supplyFloor;
      if (aiCombatSupply >= maxAiCombatSupply) {
        canTrainMoreCombat = false;
      }
    }

    // 4. Base & Usina-Hangar train Secondary Constructors, Monsters, Heavy Tanks & Aircraft
    if (baseSlot >= 0 && producingSpecIndex[baseSlot] < 0 && crystals >= 1) {
      String? desiredUnitId;
      if (builderCount < 2) {
        desiredUnitId = fSpec.builderSpecId;
      } else if (canTrainMoreCombat) {
        if (crystals >= 2 && teamMinerals[team] >= 220) {
          final roll = rng.nextRange(100);
          if (roll < 34) {
            desiredUnitId = fSpec.machineSpecId;
          } else if (roll < 64) {
            desiredUnitId = fSpec.aircraftSpecId;
          } else {
            desiredUnitId = fSpec.monsterSpecId;
          }
        } else {
          desiredUnitId = fSpec.monsterSpecId;
        }
      }
      if (desiredUnitId != null) {
        _applyCommand(
          ProduceUnitCommand(
            scheduledTick: currentTick,
            teamId: team,
            sequence: 720,
            structureEntityId: entityIds[baseSlot],
            unitSpecId: desiredUnitId,
          ),
        );
      }
    }

    if (canTrainMoreCombat &&
        reactorSlot >= 0 &&
        producingSpecIndex[reactorSlot] < 0 &&
        crystals >= 2 &&
        teamMinerals[team] >= 240) {
      final pickAir = rng.nextRange(100) < 60;
      _applyCommand(
        ProduceUnitCommand(
          scheduledTick: currentTick,
          teamId: team,
          sequence: 725,
          structureEntityId: entityIds[reactorSlot],
          unitSpecId: pickAir ? fSpec.aircraftSpecId : fSpec.machineSpecId,
        ),
      );
    }

    // 5A. Local Self-Defense (Provocation Override): intercept intruders inside AI's home territory ONLY!
    if (intruderSlot >= 0) {
      final defenders = <int>[];
      for (var i = 0; i <= _activeHighWater; i++) {
        if (active[i] == 0 || teamIds[i] != team) continue;
        final spec = catalog.byIndex(specIndices[i]);
        if (spec.isMobile &&
            !spec.isHarvester &&
            orders[i] == EntityOrder.idle.index) {
          defenders.add(entityIds[i]);
        }
      }
      if (defenders.isNotEmpty) {
        _applyCommand(
          MoveUnitsCommand(
            scheduledTick: currentTick,
            teamId: team,
            sequence: 995,
            entityIds: defenders,
            targetX: Fix32.fromRaw(posXRaw[intruderSlot]),
            targetY: Fix32.fromRaw(posYRaw[intruderSlot]),
            attackMove: true,
          ),
        );
      }
    }

    // 5B. 3-Phase Strategic Offense Cadence
    if (!isShowcase &&
        (aiDifficulty.isPacifist || phase == AiStrategicPhase.foundationPact)) {
      // Phase 1 (Foundation Pact) or Pacifist Sandbox: NEVER invade across center or attack player base!
      return;
    }

    if (currentTick > 0 &&
        currentTick % aiDifficulty.waveIntervalTicks <
            aiDifficulty.aiDecisionIntervalTicks) {
      final allowHeroInWave = isShowcase ||
          (phase == AiStrategicPhase.sovereignWar &&
              (aiDifficulty.heroJoinsEarlyWaves || _aiWavesSent[team] >= 2));

      final raiders = <int>[];
      for (var i = 0; i <= _activeHighWater; i++) {
        if (active[i] == 0 || teamIds[i] != team) continue;
        final spec = catalog.byIndex(specIndices[i]);
        if (!spec.isMobile || spec.isHarvester) continue;
        if (spec.isCommander && !allowHeroInWave) continue;
        raiders.add(entityIds[i]);
      }

      if (raiders.length >= aiDifficulty.minWaveSize) {
        if (!isShowcase && phase == AiStrategicPhase.sanctuaryContest) {
          // Phase 2: Send a moderate tactical patrol to contest central neutral sanctuaries (keep home garrison!)
          final maxPatrol = (aiDifficulty.minWaveSize + 2).clamp(3, raiders.length);
          final patrol = raiders.sublist(0, maxPatrol);
          final centralTarget = _findCentralSanctuaryGoal(midX);
          _aiWavesSent[team]++;
          _applyCommand(
            MoveUnitsCommand(
              scheduledTick: currentTick,
              teamId: team,
              sequence: 998,
              entityIds: patrol,
              targetX: centralTarget.x,
              targetY: centralTarget.y,
              attackMove: true,
            ),
          );
        } else {
          // Phase 3 (Sovereign War): Coordinated offensive wave toward enemy base
          final targetGoal = _findEnemyStructurePosition(enemyTeam);
          if (targetGoal != null) {
            final attackGroup = (!isShowcase &&
                    aiDifficulty == AiDifficulty.recruit &&
                    raiders.length > 2)
                ? raiders.sublist(0, raiders.length - 1)
                : raiders;
            _aiWavesSent[team]++;
            _applyCommand(
              MoveUnitsCommand(
                scheduledTick: currentTick,
                teamId: team,
                sequence: 999,
                entityIds: attackGroup,
                targetX: targetGoal.x,
                targetY: targetGoal.y,
                attackMove: true,
              ),
            );
          }
        }
      }
    }
  }

  FixVec2 _findCentralSanctuaryGoal(int midX) {
    final cy = mapHeight ~/ 2;
    var bestX = midX;
    var bestY = cy;
    var bestDistToCenter = 999999;
    for (var k = 0; k < _socketCount; k++) {
      final i = _socketSlots[k];
      if (i < 0 || active[i] == 0) continue;
      final sx = Fix32.fromRaw(posXRaw[i]).toIntRound();
      final sy = Fix32.fromRaw(posYRaw[i]).toIntRound();
      if ((sx - midX).abs() > mapWidth ~/ 6) continue;
      if (_isSocketOccupiedByCrystal(sx, sy)) continue;
      final score = (sx - midX).abs() + (sy - cy).abs();
      if (score < bestDistToCenter) {
        bestDistToCenter = score;
        bestX = sx;
        bestY = sy;
      }
    }
    return FixVec2.fromInts(bestX, bestY);
  }

  (int, int)? _findNearestFreeSocketFrom(
    int cx,
    int cy, {
    int restrictTeamHalf = -1,
  }) {
    final origin = FixVec2.fromInts(cx, cy);
    final midX = mapWidth ~/ 2;
    var bestDist = Fix32.fromInt(9999);
    (int, int)? best;
    for (var k = 0; k < _socketCount; k++) {
      final i = _socketSlots[k];
      if (i < 0 || active[i] == 0) continue;
      final spec = catalog.byIndex(specIndices[i]);
      if (!spec.isResource) continue;
      final sx = Fix32.fromRaw(posXRaw[i]).toIntRound();
      final sy = Fix32.fromRaw(posYRaw[i]).toIntRound();
      if (restrictTeamHalf == team0 && sx >= midX - 4) continue;
      if (restrictTeamHalf == team1 && sx <= midX + 4) continue;
      if (_isSocketOccupiedByCrystal(sx, sy)) continue;
      final d = origin.distanceTo(FixVec2.fromInts(sx, sy));
      if (d < bestDist) {
        bestDist = d;
        best = (sx, sy);
      }
    }
    return best;
  }

  int _countStructuresOfSpec(int team, String specId) {
    final idx = catalog.indexOfId(specId);
    var count = 0;
    for (var i = 0; i <= _activeHighWater; i++) {
      if (active[i] != 0 && teamIds[i] == team && specIndices[i] == idx) {
        count++;
      }
    }
    return count;
  }

  (int, int)? _findBuildSpotNear(String specId, int team, int cx, int cy) {
    const offsets = <(int, int)>[
      (-4, -4),
      (4, -4),
      (-4, 4),
      (4, 4),
      (-6, 0),
      (6, 0),
      (0, -5),
      (0, 5),
      (-7, -3),
      (7, 3),
    ];
    for (final off in offsets) {
      final tx = cx + off.$1;
      final ty = cy + off.$2;
      if (canPlaceStructure(specId, team, tx, ty)) {
        return (tx, ty);
      }
    }
    return null;
  }

  FixVec2? _findEnemyStructurePosition(int enemyTeam) {
    for (var i = 0; i <= _activeHighWater; i++) {
      if (active[i] == 0 || teamIds[i] != enemyTeam) continue;
      final spec = catalog.byIndex(specIndices[i]);
      if (spec.isStructure) {
        return FixVec2.fromRaw(posXRaw[i], posYRaw[i]);
      }
    }
    return null;
  }

  void _updateStructuresProductionAndCooldowns() {
    for (var i = 0; i <= _activeHighWater; i++) {
      if (active[i] == 0) continue;
      final selfSpec = catalog.byIndex(specIndices[i]);

      if (cooldownTicks[i] > 0) {
        cooldownTicks[i]--;
        // Cyborg Chrome-Fury passive: faster attack recovery below 75% HP
        if (cooldownTicks[i] > 0 &&
            factionOfTeam(teamIds[i]) == FactionId.chromeCyborg &&
            hp[i] * 4 < maxHp[i] * 3 &&
            currentTick % 2 == 0) {
          cooldownTicks[i]--;
        }
      }
      if (abilityCooldownLeft[i] > 0) abilityCooldownLeft[i]--;
      if (troopAbilityCd0[i] > 0) troopAbilityCd0[i]--;
      if (troopAbilityCd1[i] > 0) troopAbilityCd1[i]--;
      if (troopAbilityCd2[i] > 0) troopAbilityCd2[i]--;
      if (troopFireBuffTicks[i] > 0) troopFireBuffTicks[i]--;
      if (troopSpeedBuffTicks[i] > 0) troopSpeedBuffTicks[i]--;

      // Handle structures & crystals currently being built:
      // STRICT RTS RULE (v5.7.0):
      // 1. ZERO auto-construction! Progress advances ONLY while >=1 living allied Constructor or
      //    Main Sovereign is physically working at the construction perimeter (`O(1)` spatial 5x5 check).
      // 2. Unstarted blueprints (`constructionStarted == 0`) remain invisible & invulnerable to enemies
      //    until a Builder or Sovereign arrives and physically begins construction (`0 -> 1`).
      // 3. Cooperative Multi-Builder scaling: 1 -> 100%, 2 -> 165%, 3 -> 225%, 4+ -> 300%!
      // 4. Abandoned started structures (`constructionStarted == 1 && buildersWorking == 0`) smoothly
      //    decay HP after a brief 1.0s grace until they dissolve completely unless resumed!
      if (underConstruction[i] != 0) {
        var buildersWorking = 0;
        final structPos = FixVec2.fromRaw(posXRaw[i], posYRaw[i]);
        final scx = structPos.x.toIntFloor().clamp(0, mapWidth - 1);
        final scy = structPos.y.toIntFloor().clamp(0, mapHeight - 1);
        final minY = (scy - 4).clamp(0, mapHeight - 1);
        final maxY = (scy + 4).clamp(0, mapHeight - 1);
        final minX = (scx - 4).clamp(0, mapWidth - 1);
        final maxX = (scx + 4).clamp(0, mapWidth - 1);
        final structEntityId = entityIds[i];

        for (var gy = minY; gy <= maxY && buildersWorking < 4; gy++) {
          final rowOff = gy * mapWidth;
          for (var gx = minX; gx <= maxX && buildersWorking < 4; gx++) {
            for (var w = _cellHead[rowOff + gx]; w >= 0; w = _cellNext[w]) {
              if (teamIds[w] != teamIds[i]) continue;
              final wSpec = catalog.byIndex(specIndices[w]);
              if (!wSpec.isBuilder) continue;
              final reachMilli =
                  selfSpec.collisionRadiusMilliCells + wSpec.collisionRadiusMilliCells + 1450;
              if (structPos
                      .distanceTo(FixVec2.fromRaw(posXRaw[w], posYRaw[w])) <=
                  Fix32.fromMilli(reachMilli)) {
                final wOrder = EntityOrder.values[orders[w]];
                if (wOrder == EntityOrder.constructStructure &&
                    targetEntityIds[w] == structEntityId) {
                  buildersWorking++;
                  if (buildersWorking >= 4) break;
                } else if (wOrder == EntityOrder.idle) {
                  // Nearby idle Constructor or Sovereign automatically assists adjacent foundation!
                  orders[w] = EntityOrder.constructStructure.index;
                  targetEntityIds[w] = structEntityId;
                  flowSlots[w] = -1;
                  buildersWorking++;
                  if (buildersWorking >= 4) break;
                }
              }
            }
          }
        }

        activeBuildersOnSlot[i] = buildersWorking;

        if (buildersWorking == 0) {
          if (constructionStarted[i] != 0) {
            // Started construction was abandoned -> slowly decay HP until it dissolves completely!
            if (abandonedConstructionTicks[i] < 65535) {
              abandonedConstructionTicks[i]++;
            }
            if (abandonedConstructionTicks[i] > 20) {
              // ~3.0% maxHp/sec exact integer hundredths per tick (at 20Hz -> 3*maxHp/2000 HP/tick)
              final decayHundredths =
                  (maxHp[i] * 3) ~/ 20 < 15 ? 15 : (maxHp[i] * 3) ~/ 20;
              _constructionDecayAccum[i] += decayHundredths;
              final hpLoss = _constructionDecayAccum[i] ~/ 100;
              if (hpLoss > 0) {
                _constructionDecayAccum[i] %= 100;
                hp[i] -= hpLoss;
                final total = constructionTotalTicks[i] > 0
                    ? constructionTotalTicks[i]
                    : 1;
                if (hp[i] <= 0) {
                  _dissolveAbandonedConstruction(i);
                  continue;
                }
                // Roll back remaining construction ticks proportionally so resuming rebuilds cleanly
                final baseHp = (maxHp[i] * 15) ~/ 100;
                final span = (maxHp[i] - baseHp).clamp(1, maxHp[i]);
                final approxDone =
                    (((hp[i] - baseHp).clamp(0, span)) * total) ~/ span;
                final targetLeft = (total - approxDone).clamp(1, total);
                if (targetLeft > constructionTicksLeft[i]) {
                  constructionTicksLeft[i] = targetLeft;
                }
              }
            }
          }
          continue;
        }

        _ensureConstructionMaterialized(i);
        abandonedConstructionTicks[i] = 0;
        _constructionDecayAccum[i] = 0;
        final speedPct = switch (buildersWorking) {
          1 => 100,
          2 => 165,
          3 => 225,
          _ => 300,
        };
        _constructionProgressAccum[i] += speedPct;
        final progressStep = _constructionProgressAccum[i] ~/ 100;
        _constructionProgressAccum[i] %= 100;
        if (progressStep > 0) {
          _advanceStructureConstructionByTicks(i, progressStep);
        }
        continue;
      }

      // Tick unit / mount / ultimate weapon creation & advance multi-slot FIFO queue (up to 99!)
      final prodIdx = producingSpecIndex[i];
      if (prodIdx >= 0) {
        final coopBuilders =
            selfSpec.isCommander ? countCooperativeForgeBuilders(i) : 0;
        final prodSpeedPct = 100 + coopBuilders * 20;
        _productionProgressAccum[i] += prodSpeedPct;
        final prodStep = _productionProgressAccum[i] ~/ 100;
        _productionProgressAccum[i] %= 100;
        if (prodStep > 0) {
          productionTicksLeft[i] -= prodStep;
        }
        if (productionTicksLeft[i] <= 0) {
          final unitSpec = catalog.byIndex(prodIdx);
          final t = teamIds[i];

          // Hold completion at 1 tick if active headcount is temporarily at cap (<= 99)
          final cap = teamSupplyCap[t] > maxTroopsPerTeam
              ? maxTroopsPerTeam
              : teamSupplyCap[t];
          if (countsAsTroopHead(unitSpec) && teamActiveTroopCount[t] >= cap) {
            productionTicksLeft[i] = 1;
            continue;
          }

          producingSpecIndex[i] = -1;
          _productionProgressAccum[i] = 0;
          if (countsAsTroopHead(unitSpec) && teamQueuedTroopCount[t] > 0) {
            teamQueuedTroopCount[t]--;
          }
          final sx = Fix32.fromRaw(posXRaw[i]);
          final sy = Fix32.fromRaw(posYRaw[i]);

          if (unitSpec.isUltimateWeapon) {
            // Equip the Unique Most Powerful Weapon directly onto the Sovereign Hero!
            final heroSlot = selfSpec.isCommander ? i : _findHeroSlot(t);
            if (heroSlot >= 0) {
              heroUltimateEquipped[heroSlot] = 1;
              equippedWeaponSpecIndex[heroSlot] = prodIdx;
              maxHp[heroSlot] += unitSpec.maxHp;
              hp[heroSlot] += unitSpec.maxHp;
              maxShield[heroSlot] += unitSpec.maxShield;
              shield[heroSlot] = maxShield[heroSlot];
              recentEvents.add(
                SimVfxEvent(
                  type: SimEventType.ultimateForged,
                  tick: currentTick,
                  teamId: t,
                  x: Fix32.fromRaw(posXRaw[heroSlot]),
                  y: Fix32.fromRaw(posYRaw[heroSlot]),
                  radius: Fix32.fromInt(3),
                  specId: unitSpec.id,
                ),
              );
            }
          } else {
            // If Hero crafted their Unique Mount, bond/mount the Hero AND materialize the steed!
            if (unitSpec.isMount && selfSpec.isCommander && heroMounted[i] == 0) {
              heroMounted[i] = 1;
              maxShield[i] += 220;
              shield[i] = maxShield[i];
            }

            final spawnPt = _findCleanSpawnPoint(
              sx,
              sy,
              t,
              isFlying: unitSpec.isFlying,
            );
            final spawnedId = spawnEntity(
              specId: unitSpec.id,
              teamId: t,
              x: spawnPt.x,
              y: spawnPt.y,
            );
            if (spawnedId > 0) {
              teamUnitsTrained[t]++;
              if (t < 3 && prodIdx >= 0 && prodIdx < catalog.objects.length) {
                specTrainedByTeam[t * catalog.objects.length + prodIdx]++;
              }
              recentEvents.add(
                SimVfxEvent(
                  type: SimEventType.unitTrained,
                  tick: currentTick,
                  teamId: t,
                  x: spawnPt.x,
                  y: spawnPt.y,
                  radius: Fix32.one,
                  specId: unitSpec.id,
                ),
              );
              if (selfSpec.isStructure && !unitSpec.isHarvester) {
                final rx = Fix32.fromRaw(rallyXRaw[i]);
                final ry = Fix32.fromRaw(rallyYRaw[i]);
                final spawnedSlot = findSlotByEntityId(spawnedId);
                if (spawnedSlot >= 0 &&
                    spawnPt.distanceTo(FixVec2(rx, ry)) >
                        Fix32.fromMilli(1600)) {
                  orders[spawnedSlot] = EntityOrder.attackMove.index;
                  targetXRaw[spawnedSlot] = rx.raw;
                  targetYRaw[spawnedSlot] = ry.raw;
                  if (!unitSpec.isFlying) {
                    flowSlots[spawnedSlot] =
                        _allocateFlowField(rx.toIntFloor(), ry.toIntFloor());
                  }
                }
              }
            }
          }

          // Pop next item from multi-slot queue
          if (prodQueueCount[i] > 0) {
            final nextSpecIdx = prodQueueSpecs[i * maxProdQueue];
            for (var q = 0; q < prodQueueCount[i] - 1; q++) {
              prodQueueSpecs[i * maxProdQueue + q] =
                  prodQueueSpecs[i * maxProdQueue + q + 1];
            }
            prodQueueSpecs[i * maxProdQueue + prodQueueCount[i] - 1] = -1;
            prodQueueCount[i]--;
            if (nextSpecIdx >= 0) {
              producingSpecIndex[i] = nextSpecIdx;
              productionTicksLeft[i] = catalog.byIndex(nextSpecIdx).buildTicks;
            }
          }
        }
      }
    }
  }

  int _findHeroSlot(int teamId) {
    for (var i = 0; i <= _activeHighWater; i++) {
      if (active[i] != 0 &&
          teamIds[i] == teamId &&
          catalog.byIndex(specIndices[i]).isCommander) {
        return i;
      }
    }
    return -1;
  }

  FixVec2 _findCleanSpawnPoint(
    Fix32 sx,
    Fix32 sy,
    int team, {
    required bool isFlying,
  }) {
    final dir = team == team1 ? -1 : 1;
    final jitterY = (rng.nextRange(5) - 2);
    final candidates = <(int, int)>[
      (3 * dir, jitterY),
      (3 * dir, 0),
      (0, 3),
      (0, -3),
      (-3 * dir, 0),
      (3 * dir, 2),
      (3 * dir, -2),
      (4 * dir, 0),
      (0, 4),
      (0, -4),
    ];
    for (final c in candidates) {
      final cx = (sx.toIntRound() + c.$1).clamp(2, mapWidth - 3);
      final cy = (sy.toIntRound() + c.$2).clamp(2, mapHeight - 3);
      if (isFlying || terrainBlocked[cy * mapWidth + cx] == 0) {
        return FixVec2.fromInts(cx, cy);
      }
    }
    return FixVec2(
      sx.clamp(Fix32.two, Fix32.fromInt(mapWidth - 2)),
      sy.clamp(Fix32.two, Fix32.fromInt(mapHeight - 2)),
    );
  }

  void _updateBuildersAndHarvesters() {
    for (var i = 0; i <= _activeHighWater; i++) {
      if (active[i] == 0) continue;
      final spec = catalog.byIndex(specIndices[i]);
      if (!spec.isBuilder) continue;

      final order = EntityOrder.values[orders[i]];
      if (order == EntityOrder.constructStructure) {
        final bSlot = findSlotByEntityId(targetEntityIds[i]);
        if (bSlot < 0 || underConstruction[bSlot] == 0) {
          orders[i] = EntityOrder.idle.index;
          targetEntityIds[i] = -1;
          flowSlots[i] = -1;
          continue;
        }
        final bSpec = catalog.byIndex(specIndices[bSlot]);
        final pos = FixVec2.fromRaw(posXRaw[i], posYRaw[i]);
        final bPos = FixVec2.fromRaw(posXRaw[bSlot], posYRaw[bSlot]);
        final stopDist = Fix32.fromMilli(
          bSpec.collisionRadiusMilliCells + spec.collisionRadiusMilliCells + 1050,
        );
        final flying = _isEntityFlying(i, spec);
        if (pos.distanceTo(bPos) > stopDist) {
          FixVec2 moveDir;
          if (flying) {
            moveDir = (bPos - pos).normalized();
          } else {
            final ux = pos.x.toIntFloor().clamp(0, mapWidth - 1);
            final uy = pos.y.toIntFloor().clamp(0, mapHeight - 1);
            final bx = bPos.x.toIntRound().clamp(0, mapWidth - 1);
            final by = bPos.y.toIntRound().clamp(0, mapHeight - 1);
            var fSlot = flowSlots[i];
            if (fSlot < 0 ||
                fSlot >= maxFlowFields ||
                _flowTerrainStamp[fSlot] != _terrainStamp ||
                flowFields[fSlot].rawGoalCellX != bx ||
                flowFields[fSlot].rawGoalCellY != by ||
                !flowFields[fSlot].coversCell(ux, uy)) {
              fSlot = _allocateFlowField(
                bx,
                by,
                originMinX: ux,
                originMinY: uy,
                originMaxX: ux,
                originMaxY: uy,
                sampleOriginX: ux,
                sampleOriginY: uy,
              );
              flowSlots[i] = fSlot;
            }
            moveDir = flowFields[fSlot].lookupDirection(pos.x, pos.y);
            if (moveDir == FixVec2.zero) {
              moveDir = (bPos - pos).normalized();
            }
          }
          _applyStepVelocityWithSeparation(
            i,
            moveDir,
            _effectiveSpeedMilli(i, spec),
            isFlying: flying,
          );
        } else {
          // Arrived at perimeter: face the construction site while welding!
          flowSlots[i] = -1;
          final aim = (bPos - pos).normalized();
          if (aim != FixVec2.zero) {
            facingXRaw[i] = aim.x.raw;
            facingYRaw[i] = aim.y.raw;
          }
        }
      }
    }
  }

  bool _isEntityFlying(int slot, GameObjectSpec spec) {
    if (spec.isFlying) return true;
    if (heroMounted[slot] != 0) {
      final fSpec = catalog.factionById(factionOfTeam(teamIds[slot]));
      if (catalog.containsId(fSpec.mountSpecId) &&
          catalog.byId(fSpec.mountSpecId).isFlying) {
        return true;
      }
    }
    return false;
  }

  /// Effective movement speed (`milli-cells / sec`) of entity [slot] including Mount,
  /// Sovereign passives, and active `[E]`/`[R]` Tactical Speed Buff (`O(1)` integer exact).
  int effectiveMoveSpeedMilliAt(int slot) {
    if (slot < 0 || slot >= maxEntities || active[slot] == 0) return 0;
    return _effectiveSpeedMilli(slot, catalog.byIndex(specIndices[slot]));
  }

  /// Effective weapon reload interval (`ticks`) of entity [slot] including active
  /// `[E]` Tactical Fire-Rate Buff (`O(1)` integer exact).
  int effectiveAttackCooldownTicksAt(int slot) {
    if (slot < 0 || slot >= maxEntities || active[slot] == 0) return 0;
    final spec = catalog.byIndex(specIndices[slot]);
    final weaponSpec = _effectiveWeaponSpec(slot, spec);
    var cd = weaponSpec.attackCooldownTicks;
    if (cd <= 0) return 0;
    if (troopFireBuffTicks[slot] > 0) {
      final mult = spec.isMount ? 75 : 65;
      cd = (cd * mult) ~/ 100;
      if (cd < 1) cd = 1;
    }
    return cd;
  }

  int _effectiveSpeedMilli(int slot, GameObjectSpec spec) {
    var spd = spec.moveSpeedMilliCellsPerSec;
    if (spd <= 0) return 0;
    if (heroMounted[slot] != 0) {
      spd = (spd * 145) ~/ 100; // +45% speed when riding Unique Mount!
    }
    if (troopSpeedBuffTicks[slot] > 0) {
      final mult = spec.isMachine ? 135 : (spec.isMonster ? 130 : 145);
      spd = (spd * mult) ~/ 100;
    }
    final t = teamIds[slot];
    final fId = factionOfTeam(t);
    if (fId == FactionId.chromeCyborg && hp[slot] * 4 < maxHp[slot] * 3) {
      spd = (spd * 120) ~/ 100; // Cyborg Adrenal Fury speed boost
    } else if (fId == FactionId.phageVirus && t < 2) {
      // Replicação Exponencial: O(1) deterministic +4% mobility per plugged Crystal (up to +16%)
      final crystals = teamPluggedCrystals[t];
      if (crystals > 0) {
        final clamped = crystals > maxPhageReplicationCrystalBonus
            ? maxPhageReplicationCrystalBonus
            : crystals;
        spd = (spd * (100 + clamped * phageCrystalSpeedBonusPct)) ~/ 100;
      }
    }
    // v7.1.0: Heavier physical feel climbing the steep nuclear-crater walls (`0.88x` uphill).
    if (nuclearCraterCount > 0 && !_isEntityFlying(slot, spec)) {
      final curE = terrainElevationSignedMilliAtRaw(posXRaw[slot], posYRaw[slot]);
      final aheadE = terrainElevationSignedMilliAtRaw(
        posXRaw[slot] + facingXRaw[slot],
        posYRaw[slot] + facingYRaw[slot],
      );
      if (aheadE > curE + 40) {
        spd = (spd * nuclearCraterUphillSpeedPct) ~/ 100;
      }
    }
    return spd;
  }

  GameObjectSpec _effectiveWeaponSpec(int slot, GameObjectSpec baseSpec) {
    if (heroUltimateEquipped[slot] != 0) {
      final wIdx = equippedWeaponSpecIndex[slot];
      if (wIdx >= 0) {
        return catalog.byIndex(wIdx);
      }
    }
    return baseSpec;
  }

  void _updateMovementAndCombat() {
    for (var i = 0; i <= _activeHighWater; i++) {
      if (active[i] == 0 || underConstruction[i] != 0) continue;
      final spec = catalog.byIndex(specIndices[i]);
      final weaponSpec = _effectiveWeaponSpec(i, spec);
      final order = EntityOrder.values[orders[i]];
      final flying = _isEntityFlying(i, spec);
      final moveSpeed = _effectiveSpeedMilli(i, spec);

      // 0. v6.0.0 Special Structure Weapon Controllers (Zero-GC Fix32!)
      if (spec.isUltimateReactor) {
        _stepUltimateReactor(i, spec);
        continue;
      }
      if (spec.isBimodalArtillery) {
        _stepBimodalArtillery(i, spec);
        continue;
      }
      // v6.5.0: Exclusive 4-sphere simultaneous voltaic arc defense for Aurélio Vance's `bas_solar`.
      // Keeps architectural facing locked (never rotates the Citadel hull) and ignores blueprints/unfinished scaffolds.
      if (spec.id == 'bas_solar') {
        _stepSolarCitadelLumina(i, spec);
        continue;
      }

      // 1. Combat target resolution for armed units, Heroes, Mounts & Weapons
      if (weaponSpec.autoAttack &&
          weaponSpec.canAttack &&
          order != EntityOrder.constructStructure) {
        var enemySlot = -1;
        if (order == EntityOrder.attackTarget) {
          enemySlot = findSlotByEntityId(targetEntityIds[i]);
          if (enemySlot < 0 ||
              isUnstartedBlueprint(enemySlot) ||
              isSlotConcealedFromTeam(enemySlot, teamIds[i])) {
            orders[i] = EntityOrder.idle.index;
            enemySlot = -1;
          }
        }
        if (enemySlot < 0 &&
            (order == EntityOrder.idle || order == EntityOrder.attackMove)) {
          enemySlot =
              _findNearestEnemyInSight(i, weaponSpec.sightRangeMilliCells);
        }

        if (enemySlot >= 0) {
          final myPos = FixVec2.fromRaw(posXRaw[i], posYRaw[i]);
          final enemyPos =
              FixVec2.fromRaw(posXRaw[enemySlot], posYRaw[enemySlot]);
          final dist = myPos.distanceTo(enemyPos);
          final range = Fix32.fromMilli(weaponSpec.attackRangeMilliCells);

          if (dist <= range) {
            final aim = (enemyPos - myPos).normalized();
            if (aim != FixVec2.zero) {
              facingXRaw[i] = aim.x.raw;
              facingYRaw[i] = aim.y.raw;
            }
            if (cooldownTicks[i] == 0) {
              _fireWeapon(i, enemySlot, weaponSpec);
              var nextCd = weaponSpec.attackCooldownTicks;
              if (troopFireBuffTicks[i] > 0) {
                final mult = spec.isMount ? 75 : 65;
                nextCd = (nextCd * mult) ~/ 100;
                if (nextCd < 1) nextCd = 1;
              }
              cooldownTicks[i] = nextCd;
            }
            continue;
          } else if (spec.isMobile &&
              (order == EntityOrder.attackTarget ||
                  order == EntityOrder.attackMove)) {
            if (!flying && _isSegmentBlocked(myPos, enemyPos)) {
              final ux = myPos.x.toIntFloor().clamp(0, mapWidth - 1);
              final uy = myPos.y.toIntFloor().clamp(0, mapHeight - 1);
              final fSlot = _allocateFlowField(
                enemyPos.x.toIntFloor(),
                enemyPos.y.toIntFloor(),
                originMinX: ux,
                originMinY: uy,
                originMaxX: ux,
                originMaxY: uy,
                sampleOriginX: ux,
                sampleOriginY: uy,
              );
              final fDir = flowFields[fSlot].lookupDirection(myPos.x, myPos.y);
              _applyStepVelocityWithSeparation(
                i,
                fDir != FixVec2.zero ? fDir : (enemyPos - myPos).normalized(),
                moveSpeed,
                isFlying: false,
              );
            } else {
              _steerDirectlyToward(
                i,
                enemyPos,
                moveSpeed,
                isFlying: flying,
              );
            }
            continue;
          }
        }
      }

      // 2. Flow Field (ground) or Direct Vector (air) movement with O(1) Group Arrival Wake-Sleep
      if (spec.isMobile &&
          (order == EntityOrder.move || order == EntityOrder.attackMove)) {
        final myPos = FixVec2.fromRaw(posXRaw[i], posYRaw[i]);
        final goalPos = FixVec2.fromRaw(targetXRaw[i], targetYRaw[i]);
        final distToGoal = myPos.distanceTo(goalPos);
        if (distToGoal <= Fix32.fromMilli(850)) {
          orders[i] = EntityOrder.idle.index;
          flowSlots[i] = -1;
          _blockedMoveTicks[i] = 0;
          continue;
        }

        // O(1) Group Arrival Propagation: if touching an already-idle ally tightly clustered
        // around the goal, settle cleanly instead of ramming and trembling against the front rank!
        if (distToGoal <= Fix32.fromMilli(1650) &&
            _isTouchingIdleAllyNearGoal(i, spec, flying, goalPos)) {
          orders[i] = EntityOrder.idle.index;
          flowSlots[i] = -1;
          _blockedMoveTicks[i] = 0;
          continue;
        }

        FixVec2 moveDir;
        if (flying) {
          moveDir = (goalPos - myPos).normalized();
        } else {
          final curCx = myPos.x.toIntFloor().clamp(0, mapWidth - 1);
          final curCy = myPos.y.toIntFloor().clamp(0, mapHeight - 1);
          final goalGx = goalPos.x.toIntFloor().clamp(0, mapWidth - 1);
          final goalGy = goalPos.y.toIntFloor().clamp(0, mapHeight - 1);
          var fSlot = flowSlots[i];
          if (fSlot < 0 ||
              fSlot >= maxFlowFields ||
              _flowTerrainStamp[fSlot] != _terrainStamp ||
              flowFields[fSlot].rawGoalCellX != goalGx ||
              flowFields[fSlot].rawGoalCellY != goalGy ||
              !flowFields[fSlot].coversCell(curCx, curCy)) {
            fSlot = _allocateFlowField(
              goalGx,
              goalGy,
              originMinX: curCx,
              originMinY: curCy,
              originMaxX: curCx,
              originMaxY: curCy,
              sampleOriginX: curCx,
              sampleOriginY: curCy,
            );
            flowSlots[i] = fSlot;
          }
          moveDir = flowFields[fSlot].lookupDirection(myPos.x, myPos.y);
          if (moveDir == FixVec2.zero) {
            if (terrainBlocked[curCy * mapWidth + curCx] != 0) {
              final (freeCx, freeCy) = _findNearestPassableCell(curCx, curCy);
              final freeCenter = FixVec2(
                Fix32.fromMilli(freeCx * 1000 + 500),
                Fix32.fromMilli(freeCy * 1000 + 500),
              );
              moveDir = (freeCenter - myPos).normalized();
            }
            if (moveDir == FixVec2.zero) {
              moveDir = (goalPos - myPos).normalized();
            }
          }
        }
        final beforeX = posXRaw[i];
        final beforeY = posYRaw[i];
        _applyStepVelocityWithSeparation(
          i,
          moveDir,
          moveSpeed,
          isFlying: flying,
        );

        // Stall-arrival vs. corner-unstick guard:
        // - Near goal (`<= 1.75` cells or crowd-pinned with zero radial progress against settled
        //   allies within `3.40` cells): settle calmly instead of oscillating sideways in V-pockets.
        // - Far from goal and terrain-blocked for `>= 4` ticks: recompute FlowField & detour out!
        final movedManhattan =
            (posXRaw[i] - beforeX).abs() + (posYRaw[i] - beforeY).abs();
        final afterDistToGoalRaw = FixVec2.distanceRaw(
          posXRaw[i],
          posYRaw[i],
          goalPos.x.raw,
          goalPos.y.raw,
        );
        final crowdPinned = distToGoal <= Fix32.fromMilli(3400) &&
            (distToGoal.raw - afterDistToGoalRaw) < 180 &&
            _isTouchingIdleAllyNearGoal(i, spec, flying, goalPos);
        if (crowdPinned || movedManhattan < 180) {
          final nextBlocked = _blockedMoveTicks[i] < 250
              ? _blockedMoveTicks[i] + 1
              : 250;
          final nearGoalSettle =
              crowdPinned || distToGoal <= Fix32.fromMilli(1750);
          if (nearGoalSettle && nextBlocked >= 4) {
            orders[i] = EntityOrder.idle.index;
            flowSlots[i] = -1;
            _blockedMoveTicks[i] = 0;
          } else if (!flying &&
              !nearGoalSettle &&
              movedManhattan < 180 &&
              nextBlocked >= 4) {
            final goalGx = goalPos.x.toIntFloor().clamp(0, mapWidth - 1);
            final goalGy = goalPos.y.toIntFloor().clamp(0, mapHeight - 1);
            flowSlots[i] = _allocateFlowField(goalGx, goalGy);
            final side = ((i + (currentTick >> 2)) & 1) == 0 ? 1 : -1;
            final perpDir = FixVec2.fromRaw(
              -moveDir.y.raw * side,
              moveDir.x.raw * side,
            );
            if (perpDir != FixVec2.zero) {
              _applyStepVelocityWithSeparation(
                i,
                perpDir,
                moveSpeed,
                isFlying: false,
              );
            }
            _blockedMoveTicks[i] = 0;
          } else {
            _blockedMoveTicks[i] = nextBlocked;
          }
        } else {
          _blockedMoveTicks[i] = 0;
        }
      }
    }

    // 3. Hard Deterministic Non-Penetration Pass (Zero-Restitution PBD — Zero Trembling!)
    _resolveSolidUnitCollisions();
  }

  /// `O(1)` 3×3 neighborhood check: returns `true` when [slot] is contacting a settled allied unit
  /// whose position is already in the destination crowd cluster, preventing endless pushing/trembling.
  bool _isTouchingIdleAllyNearGoal(
    int slot,
    GameObjectSpec mySpec,
    bool isFlying,
    FixVec2 goalPos,
  ) {
    final myTeam = teamIds[slot];
    final px = posXRaw[slot];
    final py = posYRaw[slot];
    final myDistToGoal = FixVec2.fromRaw(px, py).distanceTo(goalPos);
    final myR = mySpec.collisionRadiusMilliCells;
    final cx = Fix32.fromRaw(px).toIntFloor().clamp(0, mapWidth - 1);
    final cy = Fix32.fromRaw(py).toIntFloor().clamp(0, mapHeight - 1);
    final minY = (cy - 1).clamp(0, mapHeight - 1);
    final maxY = (cy + 1).clamp(0, mapHeight - 1);
    final minX = (cx - 1).clamp(0, mapWidth - 1);
    final maxX = (cx + 1).clamp(0, mapWidth - 1);

    for (var gy = minY; gy <= maxY; gy++) {
      final rowOff = gy * mapWidth;
      for (var gx = minX; gx <= maxX; gx++) {
        for (var j = _cellHead[rowOff + gx]; j >= 0; j = _cellNext[j]) {
          if (j == slot || teamIds[j] != myTeam) continue;
          if (orders[j] != EntityOrder.idle.index) continue;
          final oSpec = catalog.byIndex(specIndices[j]);
          if (!oSpec.isMobile || _isEntityFlying(j, oSpec) != isFlying) {
            continue;
          }
          final touchDistRaw =
              Fix32.fromMilli(myR + oSpec.collisionRadiusMilliCells + 160).raw;
          if ((px - posXRaw[j]).abs() > touchDistRaw ||
              (py - posYRaw[j]).abs() > touchDistRaw) {
            continue;
          }
          if (FixVec2.distanceRaw(px, py, posXRaw[j], posYRaw[j]) <=
              touchDistRaw) {
            final allyPos = FixVec2.fromRaw(posXRaw[j], posYRaw[j]);
            final allyDist = allyPos.distanceTo(goalPos);
            if (allyDist <= Fix32.fromMilli(2250) && allyDist < myDistToGoal) {
              return true;
            }
          }
        }
      }
    }
    return false;
  }

  /// `O(1)` count of how many instances of [unitSpecIndex] are currently in-progress or queued
  /// on producer structure [structSlot].
  int countQueuedSpecForStructure(int structSlot, int unitSpecIndex) {
    if (structSlot < 0 || structSlot >= maxEntities || active[structSlot] == 0) {
      return 0;
    }
    var total = producingSpecIndex[structSlot] == unitSpecIndex ? 1 : 0;
    final qCount = prodQueueCount[structSlot];
    final base = structSlot * maxProdQueue;
    for (var k = 0; k < qCount; k++) {
      if (prodQueueSpecs[base + k] == unitSpecIndex) {
        total++;
      }
    }
    return total;
  }

  /// `O(1)` normalized `[0.0 .. 1.0]` production progress of the currently training unit on [structSlot].
  double productionProgressRatio(int structSlot) {
    if (structSlot < 0 || structSlot >= maxEntities || active[structSlot] == 0) {
      return 0.0;
    }
    final specIdx = producingSpecIndex[structSlot];
    if (specIdx < 0) return 0.0;
    final totalTicks = catalog.byIndex(specIdx).buildTicks;
    if (totalTicks <= 0) return 1.0;
    final left = productionTicksLeft[structSlot].clamp(0, totalTicks);
    return (1.0 - left / totalTicks).clamp(0.0, 1.0);
  }

  /// Fast `O(1)` midpoint probe checking whether a direct ground segment crosses blocked terrain.
  bool _isSegmentBlocked(FixVec2 a, FixVec2 b) {
    final mx = (a.x.raw + b.x.raw) >> 1;
    final my = (a.y.raw + b.y.raw) >> 1;
    final cx = Fix32.fromRaw(mx).toIntFloor().clamp(0, mapWidth - 1);
    final cy = Fix32.fromRaw(my).toIntFloor().clamp(0, mapHeight - 1);
    return terrainBlocked[cy * mapWidth + cx] != 0;
  }

  int _findNearestEnemyInSight(int slot, int sightMilliCells) {
    final myTeam = teamIds[slot];
    final myPos = FixVec2.fromRaw(posXRaw[slot], posYRaw[slot]);
    final maxRange = Fix32.fromMilli(sightMilliCells);
    var bestDist = maxRange;
    var bestSlot = -1;

    final cx = myPos.x.toIntFloor().clamp(0, mapWidth - 1);
    final cy = myPos.y.toIntFloor().clamp(0, mapHeight - 1);
    final maxRing = (sightMilliCells + 999) ~/ 1000 + 1;

    void inspectCell(int gx, int gy) {
      for (var j = _cellHead[gy * mapWidth + gx]; j >= 0; j = _cellNext[j]) {
        final otherTeam = teamIds[j];
        if (otherTeam == myTeam || otherTeam == teamNeutral) continue;
        // Enemies NEVER detect or target unstarted blueprints/crystals or units concealed in stealth brush!
        if (isUnstartedBlueprint(j) || isSlotConcealedFromTeam(j, myTeam)) continue;
        final d = myPos.distanceTo(FixVec2.fromRaw(posXRaw[j], posYRaw[j]));
        if (d <= maxRange &&
            (bestSlot < 0 || d < bestDist || (d == bestDist && j > bestSlot))) {
          bestDist = d;
          bestSlot = j;
        }
      }
    }

    inspectCell(cx, cy);
    for (var ring = 1; ring <= maxRing; ring++) {
      // Exact Q16.16 Chebyshev early-exit: any entity in `ring` has `d > ring - 1` (`O(1)` best-case!)
      if (ring >= 2 && bestSlot >= 0 && Fix32.fromInt(ring - 1) >= bestDist) {
        break;
      }
      final minX = (cx - ring).clamp(0, mapWidth - 1);
      final maxX = (cx + ring).clamp(0, mapWidth - 1);
      final topY = cy - ring;
      final botY = cy + ring;

      if (topY >= 0) {
        for (var gx = minX; gx <= maxX; gx++) {
          inspectCell(gx, topY);
        }
      }
      if (botY < mapHeight) {
        for (var gx = minX; gx <= maxX; gx++) {
          inspectCell(gx, botY);
        }
      }

      final midMinY = (topY + 1).clamp(0, mapHeight - 1);
      final midMaxY = (botY - 1).clamp(0, mapHeight - 1);
      final leftX = cx - ring;
      final rightX = cx + ring;
      if (leftX >= 0) {
        for (var gy = midMinY; gy <= midMaxY; gy++) {
          inspectCell(leftX, gy);
        }
      }
      if (rightX < mapWidth) {
        for (var gy = midMinY; gy <= midMaxY; gy++) {
          inspectCell(rightX, gy);
        }
      }
    }
    return bestSlot;
  }

  void _steerDirectlyToward(
    int slot,
    FixVec2 target,
    int speedMilliCellsPerSec, {
    required bool isFlying,
  }) {
    final myPos = FixVec2.fromRaw(posXRaw[slot], posYRaw[slot]);
    final dir = (target - myPos).normalized();
    _applyStepVelocityWithSeparation(
      slot,
      dir,
      speedMilliCellsPerSec,
      isFlying: isFlying,
    );
  }

  static final Int32List _tieBreakNx = Int32List.fromList(
    const <int>[65536, 46341, 0, -46341, -65536, -46341, 0, 46341],
  );
  static final Int32List _tieBreakNy = Int32List.fromList(
    const <int>[0, 46341, 65536, 46341, 0, -46341, -65536, -46341],
  );

  /// Strictly enforces `dist(slot, static) >= r_slot + r_static` against all structures
  /// and obstacles in the `5×5` spatial grid neighborhood (`O(1)`, Zero-GC, `Fix32` exact).
  void _enforceStaticRadialClearance(int slot, int myRadiusMilli) {
    final minBoundX = Fix32.one.raw;
    final maxBoundX = Fix32.fromInt(mapWidth - 1).raw;
    final minBoundY = Fix32.one.raw;
    final maxBoundY = Fix32.fromInt(mapHeight - 1).raw;

    var px = posXRaw[slot];
    var py = posYRaw[slot];
    final cx = Fix32.fromRaw(px).toIntFloor().clamp(0, mapWidth - 1);
    final cy = Fix32.fromRaw(py).toIntFloor().clamp(0, mapHeight - 1);
    final minY = (cy - 2).clamp(0, mapHeight - 1);
    final maxY = (cy + 2).clamp(0, mapHeight - 1);
    final minX = (cx - 2).clamp(0, mapWidth - 1);
    final maxX = (cx + 2).clamp(0, mapWidth - 1);

    var changed = false;
    for (var gy = minY; gy <= maxY; gy++) {
      final rowOff = gy * mapWidth;
      for (var gx = minX; gx <= maxX; gx++) {
        for (var j = _cellHead[rowOff + gx]; j >= 0; j = _cellNext[j]) {
          if (j == slot) continue;
          final oSpec = catalog.byIndex(specIndices[j]);
          if (!oSpec.isStructure && !oSpec.isObstacle) continue;

          final ox = posXRaw[j];
          final oy = posYRaw[j];
          final minDistRaw =
              Fix32.fromMilli(myRadiusMilli + oSpec.collisionRadiusMilliCells).raw;
          final dxRaw = px - ox;
          final dyRaw = py - oy;
          if (dxRaw.abs() >= minDistRaw || dyRaw.abs() >= minDistRaw) continue;

          final distRaw = FixVec2.distanceRaw(px, py, ox, oy);
          if (distRaw < minDistRaw) {
            final int nxRaw;
            final int nyRaw;
            if (distRaw > 16) {
              nxRaw = (dxRaw << 16) ~/ distRaw;
              nyRaw = (dyRaw << 16) ~/ distRaw;
            } else {
              final tb = (slot * 13 + j * 7) & 7;
              nxRaw = _tieBreakNx[tb];
              nyRaw = _tieBreakNy[tb];
            }
            // Add tiny +64 raw epsilon (~0.001 cell) to stay cleanly outside boundary,
            // never pushing a ground unit from a passable cell into an impassable cell!
            final pushDist = minDistRaw + 64;
            final candPx = (ox + ((nxRaw * pushDist) >> 16)).clamp(minBoundX, maxBoundX);
            final candPy = (oy + ((nyRaw * pushDist) >> 16)).clamp(minBoundY, maxBoundY);
            final curCellX = Fix32.fromRaw(px).toIntFloor().clamp(0, mapWidth - 1);
            final curCellY = Fix32.fromRaw(py).toIntFloor().clamp(0, mapHeight - 1);
            final candCellX = Fix32.fromRaw(candPx).toIntFloor().clamp(0, mapWidth - 1);
            final candCellY = Fix32.fromRaw(candPy).toIntFloor().clamp(0, mapHeight - 1);
            if (terrainBlocked[candCellY * mapWidth + candCellX] == 0 ||
                terrainBlocked[curCellY * mapWidth + curCellX] != 0) {
              px = candPx;
              py = candPy;
              changed = true;
            } else if (terrainBlocked[curCellY * mapWidth + candCellX] == 0) {
              px = candPx;
              changed = true;
            } else if (terrainBlocked[candCellY * mapWidth + curCellX] == 0) {
              py = candPy;
              changed = true;
            }
          }
        }
      }
    }

    if (changed) {
      posXRaw[slot] = px;
      posYRaw[slot] = py;
      _syncEntitySpatialCell(slot);
    }
  }

  /// Two-pass deterministic Jacobi hard circle-vs-circle non-penetration solver (`O(E)` / `O(1)` per entity).
  /// Guarantees that NO troop traverses another troop, NO troop traverses a Sovereign (`commander`),
  /// NO Sovereign traverses a troop, and NO ground unit/Sovereign is ever pushed into a structure!
  void _resolveSolidUnitCollisions() {
    final maxSlot = _activeHighWater;
    if (maxSlot < 0) return;

    final minBoundX = Fix32.one.raw;
    final maxBoundX = Fix32.fromInt(mapWidth - 1).raw;
    final minBoundY = Fix32.one.raw;
    final maxBoundY = Fix32.fromInt(mapHeight - 1).raw;

    for (var pass = 0; pass < 2; pass++) {
      var anyPairOverlap = false;
      for (var i = 0; i <= maxSlot; i++) {
        _corrDxRaw[i] = 0;
        _corrDyRaw[i] = 0;
        _corrMoved[i] = 0;
      }

      for (var i = 0; i <= maxSlot; i++) {
        if (active[i] == 0) continue;
        final specI = catalog.byIndex(specIndices[i]);
        if (!specI.isMobile) continue;
        final flyI = _isEntityFlying(i, specI);
        final pxI = posXRaw[i];
        final pyI = posYRaw[i];
        final rI = specI.collisionRadiusMilliCells;

        final cx = Fix32.fromRaw(pxI).toIntFloor().clamp(0, mapWidth - 1);
        final cy = Fix32.fromRaw(pyI).toIntFloor().clamp(0, mapHeight - 1);
        final minY = (cy - 1).clamp(0, mapHeight - 1);
        final maxY = (cy + 1).clamp(0, mapHeight - 1);
        final minX = (cx - 1).clamp(0, mapWidth - 1);
        final maxX = (cx + 1).clamp(0, mapWidth - 1);

        for (var gy = minY; gy <= maxY; gy++) {
          final rowOff = gy * mapWidth;
          for (var gx = minX; gx <= maxX; gx++) {
            for (var j = _cellHead[rowOff + gx]; j >= 0; j = _cellNext[j]) {
              if (j <= i) continue;
              final specJ = catalog.byIndex(specIndices[j]);
              if (!specJ.isMobile || _isEntityFlying(j, specJ) != flyI) {
                continue;
              }

              final minDistRaw =
                  Fix32.fromMilli(rI + specJ.collisionRadiusMilliCells).raw;
              final dxRaw = pxI - posXRaw[j];
              final dyRaw = pyI - posYRaw[j];
              if (dxRaw.abs() >= minDistRaw || dyRaw.abs() >= minDistRaw) {
                continue;
              }

              final distRaw = FixVec2.distanceRaw(pxI, pyI, posXRaw[j], posYRaw[j]);
              if (distRaw >= minDistRaw) continue;

              anyPairOverlap = true;
              // Zero-Restitution PBD: exact contact resolution (no artificial bounce overshoot!)
              final penRaw = minDistRaw - distRaw;
              final int nxRaw;
              final int nyRaw;
              if (distRaw > 16) {
                nxRaw = (dxRaw << 16) ~/ distRaw;
                nyRaw = (dyRaw << 16) ~/ distRaw;
              } else {
                final tb = (i * 31 + j * 17) & 7;
                nxRaw = _tieBreakNx[tb];
                nyRaw = _tieBreakNy[tb];
              }

              // Kinematic inverse-mass weights:
              // - Stationary/idle units act as stable anchors (4:1) against moving passers-by so they NEVER shudder;
              // - Sovereigns (`commander`) hold higher momentum stability, yet BOTH yield proportionally so
              //   impenetrability (`dist >= r_i + r_j`) holds 100% deterministically!
              final idleI = orders[i] == EntityOrder.idle.index;
              final idleJ = orders[j] == EntityOrder.idle.index;
              final int wI;
              final int wJ;
              if (idleI != idleJ) {
                wI = idleI ? 1 : 4;
                wJ = idleJ ? 1 : 4;
              } else {
                wI = specI.isCommander ? 1 : (specJ.isCommander ? 3 : 2);
                wJ = specJ.isCommander ? 1 : (specI.isCommander ? 3 : 2);
              }
              final wSum = wI + wJ;
              final pushI = (penRaw * wI) ~/ wSum;
              final pushJ = penRaw - pushI;

              _corrDxRaw[i] += (nxRaw * pushI) >> 16;
              _corrDyRaw[i] += (nyRaw * pushI) >> 16;
              _corrDxRaw[j] -= (nxRaw * pushJ) >> 16;
              _corrDyRaw[j] -= (nyRaw * pushJ) >> 16;
              _corrMoved[i] = 1;
              _corrMoved[j] = 1;
            }
          }
        }
      }

      if (!anyPairOverlap) break;

      for (var i = 0; i <= maxSlot; i++) {
        if (_corrMoved[i] == 0) continue;
        final specI = catalog.byIndex(specIndices[i]);
        final nextX = (posXRaw[i] + _corrDxRaw[i]).clamp(minBoundX, maxBoundX);
        final nextY = (posYRaw[i] + _corrDyRaw[i]).clamp(minBoundY, maxBoundY);
        posXRaw[i] = nextX;
        posYRaw[i] = nextY;
        _syncEntitySpatialCell(i);
        if (!_isEntityFlying(i, specI)) {
          _enforceStaticRadialClearance(i, specI.collisionRadiusMilliCells);
        }
      }
    }
  }

  void _applyStepVelocityWithSeparation(
    int slot,
    FixVec2 desiredDir,
    int speedMilliCellsPerSec, {
    required bool isFlying,
  }) {
    final myPos = FixVec2.fromRaw(posXRaw[slot], posYRaw[slot]);
    final mySpec = catalog.byIndex(specIndices[slot]);
    final myRadMilli = mySpec.collisionRadiusMilliCells;

    // Smooth contact-sliding steering:
    // 1. Gently deflect around nearby neighbors (`softSep`) with low-gain tangential bias;
    // 2. Project out any inward normal component against contacting neighbors (`<= r_i + r_j + 65milli`)
    //    so troops GLIDE past each other cleanly instead of stepping in & bouncing back!
    var steerX = desiredDir.x.raw;
    var steerY = desiredDir.y.raw;
    final cx = myPos.x.toIntFloor().clamp(0, mapWidth - 1);
    final cy = myPos.y.toIntFloor().clamp(0, mapHeight - 1);
    final minY = (cy - 1).clamp(0, mapHeight - 1);
    final maxY = (cy + 1).clamp(0, mapHeight - 1);
    final minX = (cx - 1).clamp(0, mapWidth - 1);
    final maxX = (cx + 1).clamp(0, mapWidth - 1);

    for (var gy = minY; gy <= maxY; gy++) {
      final rowOff = gy * mapWidth;
      for (var gx = minX; gx <= maxX; gx++) {
        for (var j = _cellHead[rowOff + gx]; j >= 0; j = _cellNext[j]) {
          if (j == slot) continue;
          final otherSpec = catalog.byIndex(specIndices[j]);
          if (!otherSpec.isMobile || _isEntityFlying(j, otherSpec) != isFlying) {
            continue;
          }
          final hardDistRaw =
              Fix32.fromMilli(myRadMilli + otherSpec.collisionRadiusMilliCells).raw;
          final contactDistRaw = hardDistRaw + Fix32.fromMilli(65).raw;
          final softSepRaw = hardDistRaw + Fix32.fromMilli(220).raw;
          final dxRaw = posXRaw[slot] - posXRaw[j];
          final dyRaw = posYRaw[slot] - posYRaw[j];
          if (dxRaw.abs() > softSepRaw || dyRaw.abs() > softSepRaw) continue;
          final distRaw = FixVec2.distanceRaw(
            posXRaw[slot],
            posYRaw[slot],
            posXRaw[j],
            posYRaw[j],
          );
          if (distRaw > 16 && distRaw < softSepRaw) {
            // Unit outward normal from neighbor j -> slot
            final nxRaw = (dxRaw << 16) ~/ distRaw;
            final nyRaw = (dyRaw << 16) ~/ distRaw;
            final dotInward = ((steerX * nxRaw) + (steerY * nyRaw)) >> 16;
            if (distRaw <= contactDistRaw && dotInward < 0) {
              // Remove inward normal velocity component (pure tangential slide, zero bounce!)
              steerX -= (nxRaw * dotInward) >> 16;
              steerY -= (nyRaw * dotInward) >> 16;
              // Deterministic slight right-hand lane preference when dead-center head-on
              final tangDot = ((steerX * (-nyRaw)) + (steerY * nxRaw)) >> 16;
              if (tangDot.abs() < 12000) {
                final side = ((slot & 1) == 0) ? 1 : -1;
                steerX += (-nyRaw * side * 18000) >> 16;
                steerY += (nxRaw * side * 18000) >> 16;
              }
            } else if (dotInward < 0) {
              // Gentle proportional avoidance only while closing in
              final weight = ((softSepRaw - distRaw) * 14000) ~/
                  (softSepRaw - contactDistRaw + 1);
              steerX += (nxRaw * weight) >> 16;
              steerY += (nyRaw * weight) >> 16;
            }
          }
        }
      }
    }

    var steerLenRaw = FixVec2.distanceRaw(0, 0, steerX, steerY);
    if (steerLenRaw < 4096) {
      if (desiredDir == FixVec2.zero) return;
      final side = ((slot & 1) == 0) ? 1 : -1;
      steerX = (-desiredDir.y.raw * side) >> 1;
      steerY = (desiredDir.x.raw * side) >> 1;
      steerLenRaw = FixVec2.distanceRaw(0, 0, steerX, steerY);
      if (steerLenRaw < 1024) return;
    }
    final combined = FixVec2.fromRaw(
      (steerX << 16) ~/ steerLenRaw,
      (steerY << 16) ~/ steerLenRaw,
    );

    final prevXRaw = posXRaw[slot];
    final prevYRaw = posYRaw[slot];

    final stepSpeed =
        Fix32.fromMilli(speedMilliCellsPerSec ~/ ticksPerSecond);
    final nextX = (myPos.x + combined.x * stepSpeed)
        .clamp(Fix32.one, Fix32.fromInt(mapWidth - 1));
    final nextY = (myPos.y + combined.y * stepSpeed)
        .clamp(Fix32.one, Fix32.fromInt(mapHeight - 1));

    if (isFlying) {
      posXRaw[slot] = nextX.raw;
      posYRaw[slot] = nextY.raw;
      _syncEntitySpatialCell(slot);
      facingXRaw[slot] = desiredDir != FixVec2.zero ? desiredDir.x.raw : combined.x.raw;
      facingYRaw[slot] = desiredDir != FixVec2.zero ? desiredDir.y.raw : combined.y.raw;
      return;
    }

    final curCx = myPos.x.toIntFloor().clamp(0, mapWidth - 1);
    final curCy = myPos.y.toIntFloor().clamp(0, mapHeight - 1);
    final startedInBlocked = terrainBlocked[curCy * mapWidth + curCx] != 0;
    final cellIdx = nextY.toIntFloor() * mapWidth + nextX.toIntFloor();
    if (terrainBlocked[cellIdx] == 0) {
      posXRaw[slot] = nextX.raw;
      posYRaw[slot] = nextY.raw;
    } else if (startedInBlocked) {
      // Guaranteed blocked-cell outward egress: NEVER stay trapped inside an impassable cell!
      final (freeCx, freeCy) = _findNearestPassableCell(curCx, curCy);
      final freeCenter = FixVec2(
        Fix32.fromMilli(freeCx * 1000 + 500),
        Fix32.fromMilli(freeCy * 1000 + 500),
      );
      final escDir = (freeCenter - myPos).normalized();
      if (escDir != FixVec2.zero) {
        posXRaw[slot] = (myPos.x + escDir.x * stepSpeed)
            .clamp(Fix32.one, Fix32.fromInt(mapWidth - 1))
            .raw;
        posYRaw[slot] = (myPos.y + escDir.y * stepSpeed)
            .clamp(Fix32.one, Fix32.fromInt(mapHeight - 1))
            .raw;
      }
    } else {
      final cellIdxX = myPos.y.toIntFloor() * mapWidth + nextX.toIntFloor();
      final cellIdxY = nextY.toIntFloor() * mapWidth + myPos.x.toIntFloor();
      if (terrainBlocked[cellIdxX] == 0) {
        posXRaw[slot] = nextX.raw;
      } else if (terrainBlocked[cellIdxY] == 0) {
        posYRaw[slot] = nextY.raw;
      }
      // Deterministic tangent detour when steering dead-on into a flat obstacle face
      if ((posXRaw[slot] - prevXRaw).abs() + (posYRaw[slot] - prevYRaw).abs() <
          64) {
        final slideStep = Fix32.fromRaw((stepSpeed.raw * 3) >> 2);
        if (combined.x.raw.abs() >= combined.y.raw.abs()) {
          final signY = combined.y.raw >= 0 ? 1 : -1;
          for (final sDir in <int>[signY, -signY]) {
            final candY = (myPos.y +
                    (sDir > 0 ? slideStep : Fix32.fromRaw(-slideStep.raw)))
                .clamp(Fix32.one, Fix32.fromInt(mapHeight - 1));
            if (terrainBlocked[
                    candY.toIntFloor() * mapWidth + myPos.x.toIntFloor()] ==
                0) {
              posYRaw[slot] = candY.raw;
              break;
            }
          }
        } else {
          final signX = combined.x.raw >= 0 ? 1 : -1;
          for (final sDir in <int>[signX, -signX]) {
            final candX = (myPos.x +
                    (sDir > 0 ? slideStep : Fix32.fromRaw(-slideStep.raw)))
                .clamp(Fix32.one, Fix32.fromInt(mapWidth - 1));
            if (terrainBlocked[
                    myPos.y.toIntFloor() * mapWidth + candX.toIntFloor()] ==
                0) {
              posXRaw[slot] = candX.raw;
              break;
            }
          }
        }
      }
    }
    _syncEntitySpatialCell(slot);
    _enforceStaticRadialClearance(slot, myRadMilli);

    // Jitter-free physical facing derived from meaningful aligned displacement (deadband >= 384 raw)
    final moveDx = posXRaw[slot] - prevXRaw;
    final moveDy = posYRaw[slot] - prevYRaw;
    if (moveDx.abs() + moveDy.abs() >= 384) {
      final actualDir = FixVec2.fromRaw(moveDx, moveDy).normalized();
      if (actualDir != FixVec2.zero) {
        final alignedDot =
            ((actualDir.x.raw * desiredDir.x.raw) +
                (actualDir.y.raw * desiredDir.y.raw)) >>
            16;
        if (alignedDot >= -16384) {
          facingXRaw[slot] = actualDir.x.raw;
          facingYRaw[slot] = actualDir.y.raw;
        }
      }
    } else if (desiredDir != FixVec2.zero) {
      facingXRaw[slot] = desiredDir.x.raw;
      facingYRaw[slot] = desiredDir.y.raw;
    }
  }

  /// v6.5.0: Deterministic `O(1)` Zero-GC 4-sphere simultaneous voltaic arc controller
  /// exclusive to Sovereign Aurélio Vance's `Cidadela Noosférica Lumina` (`bas_solar`).
  ///
  /// Event coordinate convention for [SimEventType.citadelVoltaicArc]:
  /// - `(fromX, fromY)`: world center of the firing `bas_solar` Citadel.
  /// - `(x, y)`: world center of the struck enemy entity.
  void _stepSolarCitadelLumina(int slot, GameObjectSpec spec) {
    if (active[slot] == 0 ||
        underConstruction[slot] != 0 ||
        isUnstartedBlueprint(slot)) {
      return;
    }
    if (cooldownTicks[slot] > 0) return;

    final myTeam = teamIds[slot];
    final myXRaw = posXRaw[slot];
    final myYRaw = posYRaw[slot];
    final rangeMilli = spec.attackRangeMilliCells;
    if (rangeMilli <= 0) return;
    final rangeSqMilli = rangeMilli * rangeMilli;
    final innerCritSqMilli =
        solarCitadelInnerCritRangeMilli * solarCitadelInnerCritRangeMilli;

    var count = 0;
    var forcedSlot = -1;

    bool isValidTarget(int j) {
      if (j < 0 || j == slot || active[j] == 0) return false;
      final jt = teamIds[j];
      if (jt == myTeam || jt == teamNeutral) return false;
      if (isUnstartedBlueprint(j)) return false;
      final jSpec = catalog.byIndex(specIndices[j]);
      if (jSpec.isResource || jSpec.id == 'obs_crystal_water') return false;
      // Enforces both Fog-of-War visibility and O(1) mutual tall-brush stealth (`entityBrushZone`).
      return isSlotVisibleToTeam(j, myTeam);
    }

    // Honor explicit player right-click focus target if valid & within 11.5-cell perimeter.
    if (orders[slot] == EntityOrder.attackTarget.index) {
      final manualSlot = findSlotByEntityId(targetEntityIds[slot]);
      if (isValidTarget(manualSlot)) {
        final dxRaw = posXRaw[manualSlot] - myXRaw;
        final dyRaw = posYRaw[manualSlot] - myYRaw;
        final dxM = (dxRaw * 1000) ~/ Fix32.scaleFactor;
        final dyM = (dyRaw * 1000) ~/ Fix32.scaleFactor;
        final dSq = dxM * dxM + dyM * dyM;
        if (dxM.abs() <= rangeMilli &&
            dyM.abs() <= rangeMilli &&
            dSq <= rangeSqMilli) {
          forcedSlot = manualSlot;
          _citadelCandSlots[0] = manualSlot;
          _citadelCandDistSq[0] = dSq;
          _citadelCandDxMilli[0] = dxM;
          _citadelCandDyMilli[0] = dyM;
          _citadelCandEntityIds[0] = entityIds[manualSlot];
          count = 1;
        }
      } else {
        orders[slot] = EntityOrder.idle.index;
      }
    }

    final rCells = (rangeMilli + 999) ~/ 1000;
    final centerX = Fix32.fromRaw(myXRaw).toIntFloor().clamp(0, mapWidth - 1);
    final centerY = Fix32.fromRaw(myYRaw).toIntFloor().clamp(0, mapHeight - 1);
    final minY = (centerY - rCells - 1).clamp(0, mapHeight - 1);
    final maxY = (centerY + rCells + 1).clamp(0, mapHeight - 1);
    final minX = (centerX - rCells - 1).clamp(0, mapWidth - 1);
    final maxX = (centerX + rCells + 1).clamp(0, mapWidth - 1);
    final startInsert = forcedSlot >= 0 ? 1 : 0;

    for (var gy = minY; gy <= maxY; gy++) {
      final rowOff = gy * mapWidth;
      for (var gx = minX; gx <= maxX; gx++) {
        for (var j = _cellHead[rowOff + gx]; j >= 0; j = _cellNext[j]) {
          if (j == forcedSlot || !isValidTarget(j)) continue;
          final dxM = ((posXRaw[j] - myXRaw) * 1000) ~/ Fix32.scaleFactor;
          final dyM = ((posYRaw[j] - myYRaw) * 1000) ~/ Fix32.scaleFactor;
          if (dxM.abs() > rangeMilli || dyM.abs() > rangeMilli) continue;
          final dSq = dxM * dxM + dyM * dyM;
          if (dSq > rangeSqMilli) continue;
          final eid = entityIds[j];

          var pos = count;
          while (pos > startInsert) {
            final prevSq = _citadelCandDistSq[pos - 1];
            if (dSq < prevSq ||
                (dSq == prevSq && eid < _citadelCandEntityIds[pos - 1])) {
              if (pos < solarCitadelMaxTargets) {
                _citadelCandSlots[pos] = _citadelCandSlots[pos - 1];
                _citadelCandDistSq[pos] = prevSq;
                _citadelCandDxMilli[pos] = _citadelCandDxMilli[pos - 1];
                _citadelCandDyMilli[pos] = _citadelCandDyMilli[pos - 1];
                _citadelCandEntityIds[pos] = _citadelCandEntityIds[pos - 1];
              }
              pos--;
            } else {
              break;
            }
          }
          if (pos < solarCitadelMaxTargets) {
            _citadelCandSlots[pos] = j;
            _citadelCandDistSq[pos] = dSq;
            _citadelCandDxMilli[pos] = dxM;
            _citadelCandDyMilli[pos] = dyM;
            _citadelCandEntityIds[pos] = eid;
            if (count < solarCitadelMaxTargets) count++;
          }
        }
      }
    }

    if (count == 0) return;

    // Optimal non-crossing deterministic assignment of distinct targets `0..count-1`
    // to distinct Celestial Pylon spheres (`0=N, 1=E, 2=S, 3=W`) via pre-tabulated 24 permutations.
    var bestCost = 0x7FFFFFFF;
    var bestPermOff = 0;
    for (var p = 0; p < 24; p++) {
      final off = p * 4;
      var cost = 0;
      for (var k = 0; k < count; k++) {
        final pyIdx = _solarPylonPerms24[off + k];
        final pdx = _citadelCandDxMilli[k] - _solarPylonOffX[pyIdx];
        final pdy = _citadelCandDyMilli[k] - _solarPylonOffY[pyIdx];
        cost += (pdx * pdx + pdy * pdy) >> 4;
      }
      if (cost < bestCost) {
        bestCost = cost;
        bestPermOff = off;
      }
    }
    for (var k = 0; k < count; k++) {
      _citadelAssignedPylons[k] = _solarPylonPerms24[bestPermOff + k];
    }

    final fromX = Fix32.fromRaw(myXRaw);
    final fromY = Fix32.fromRaw(myYRaw);
    final attackerSpecIdx = specIndices[slot];
    final baseDmg = spec.attackDamage > 0
        ? spec.attackDamage
        : solarCitadelBaseDamage;

    for (var k = 0; k < count; k++) {
      final targetSlot = _citadelCandSlots[k];
      if (active[targetSlot] == 0) continue;
      final tSpec = catalog.byIndex(specIndices[targetSlot]);
      final tx = Fix32.fromRaw(posXRaw[targetSlot]);
      final ty = Fix32.fromRaw(posYRaw[targetSlot]);
      final tEid = entityIds[targetSlot];

      final isArmoredOrMech = tSpec.category == ObjectCategory.machine ||
          tSpec.category == ObjectCategory.aircraft ||
          tSpec.category == ObjectCategory.ultimateWeapon ||
          tSpec.category == ObjectCategory.structure ||
          tSpec.armor >= 4;
      final isInnerZone = _citadelCandDistSq[k] <= innerCritSqMilli;

      final int rawDmg;
      final bool isCrit;
      if (isArmoredOrMech && isInnerZone) {
        rawDmg = (baseDmg * solarCitadelCritTier2MultiplierRaw) >> 16;
        isCrit = true;
      } else if (isArmoredOrMech || isInnerZone) {
        rawDmg = (baseDmg * solarCitadelCritTier1MultiplierRaw) >> 16;
        isCrit = true;
      } else {
        rawDmg = baseDmg;
        isCrit = false;
      }

      final dealt = _applyDamage(
        targetSlot,
        rawDmg,
        myTeam,
        attackerSpecIndex: attackerSpecIdx,
        ignoreArmor: true,
      );

      recentEvents.add(
        SimVfxEvent(
          type: SimEventType.citadelVoltaicArc,
          tick: currentTick,
          teamId: myTeam,
          x: tx,
          y: ty,
          fromX: fromX,
          fromY: fromY,
          radius: Fix32.fromMilli(rangeMilli),
          specId: spec.id,
          amount: dealt,
          isCritical: isCrit,
          emitterIndex: _citadelAssignedPylons[k],
          targetEntityId: tEid,
        ),
      );
    }

    var nextCd = spec.attackCooldownTicks;
    if (troopFireBuffTicks[slot] > 0) {
      nextCd = (nextCd * 65) ~/ 100;
      if (nextCd < 1) nextCd = 1;
    }
    cooldownTicks[slot] = nextCd;
  }

  void _fireWeapon(int attackerSlot, int targetSlot, GameObjectSpec weaponSpec) {
    final fKey = switch (factionOfTeam(teamIds[attackerSlot])) {
      FactionId.solarHuman => 'solar',
      FactionId.axiomMachine => 'axiom',
      FactionId.chromeCyborg => 'cyborg',
      FactionId.astralAlien => 'alien',
      FactionId.gaiaMonster => 'gaia',
      FactionId.phageVirus => 'virus',
      FactionId.neutral => 'solar',
    };
    final projId = weaponSpec.projectileId ?? 'prj_std_$fKey';
    final projIdx = catalog.indexOfId(projId);

    final attackerBaseSpec = catalog.byIndex(specIndices[attackerSlot]);
    recentEvents.add(
      SimVfxEvent(
        type: SimEventType.weaponShot,
        tick: currentTick,
        teamId: teamIds[attackerSlot],
        x: Fix32.fromRaw(posXRaw[attackerSlot]),
        y: Fix32.fromRaw(posYRaw[attackerSlot]),
        fromX: Fix32.fromRaw(posXRaw[targetSlot]),
        fromY: Fix32.fromRaw(posYRaw[targetSlot]),
        radius: Fix32.half,
        specId: attackerBaseSpec.id,
      ),
    );

    final travelTicks = weaponSpec.splashRadiusMilliCells > 0 ? 6 : 4;
    for (var p = _firstFreeProjSlot; p < maxProjectiles; p++) {
      if (projActive[p] == 0) {
        _firstFreeProjSlot = p + 1;
        if (p > _projHighWater) _projHighWater = p;
        projActive[p] = 1;
        projTeam[p] = teamIds[attackerSlot];
        projSpecIndex[p] = projIdx;
        projStartXRaw[p] = posXRaw[attackerSlot];
        projStartYRaw[p] = posYRaw[attackerSlot];
        projXRaw[p] = posXRaw[attackerSlot];
        projYRaw[p] = posYRaw[attackerSlot];
        projTargetXRaw[p] = posXRaw[targetSlot];
        projTargetYRaw[p] = posYRaw[targetSlot];
        projTargetEntityId[p] = entityIds[targetSlot];
        projDamage[p] = weaponSpec.attackDamage;
        projSplashMilli[p] = weaponSpec.splashRadiusMilliCells;
        projTotalTicks[p] = travelTicks;
        projTicksLeft[p] = travelTicks;
        projFromAir[p] = _isEntityFlying(attackerSlot, attackerBaseSpec) ? 1 : 0;
        projCategory[p] = attackerBaseSpec.category.index;
        projAttackerSpecIndex[p] = specIndices[attackerSlot];
        return;
      }
    }
    _resolveProjectileImpact(
      targetSlot: targetSlot,
      impactXRaw: posXRaw[targetSlot],
      impactYRaw: posYRaw[targetSlot],
      damage: weaponSpec.attackDamage,
      splashMilli: weaponSpec.splashRadiusMilliCells,
      attackerTeam: teamIds[attackerSlot],
      attackerSpecIndex: specIndices[attackerSlot],
    );
  }

  void _updateProjectiles() {
    for (var p = 0; p <= _projHighWater; p++) {
      if (projActive[p] == 0) continue;

      final tSlot = findSlotByEntityId(projTargetEntityId[p]);
      if (tSlot >= 0) {
        projTargetXRaw[p] = posXRaw[tSlot];
        projTargetYRaw[p] = posYRaw[tSlot];
      }

      projTicksLeft[p]--;
      if (projTicksLeft[p] <= 0) {
        projActive[p] = 0;
        if (p < _firstFreeProjSlot) _firstFreeProjSlot = p;
        if (p == _projHighWater) {
          while (_projHighWater >= 0 && projActive[_projHighWater] == 0) {
            _projHighWater--;
          }
        }
        _resolveProjectileImpact(
          targetSlot: tSlot,
          impactXRaw: projTargetXRaw[p],
          impactYRaw: projTargetYRaw[p],
          damage: projDamage[p],
          splashMilli: projSplashMilli[p],
          attackerTeam: projTeam[p],
          attackerSpecIndex: projAttackerSpecIndex[p],
        );
      } else {
        final total = projTotalTicks[p];
        final elapsed = total - projTicksLeft[p];
        projXRaw[p] = projStartXRaw[p] +
            ((projTargetXRaw[p] - projStartXRaw[p]) * elapsed) ~/ total;
        projYRaw[p] = projStartYRaw[p] +
            ((projTargetYRaw[p] - projStartYRaw[p]) * elapsed) ~/ total;
      }
    }
  }

  void _resolveProjectileImpact({
    required int targetSlot,
    required int impactXRaw,
    required int impactYRaw,
    required int damage,
    required int splashMilli,
    required int attackerTeam,
    int attackerSpecIndex = -1,
  }) {
    if (targetSlot >= 0) {
      _applyDamage(
        targetSlot,
        damage,
        attackerTeam,
        attackerSpecIndex: attackerSpecIndex,
      );
    }

    if (splashMilli > 0) {
      final center = FixVec2.fromRaw(impactXRaw, impactYRaw);
      final splashRadius = Fix32.fromMilli(splashMilli);
      final splashRaw = splashRadius.raw > 0 ? splashRadius.raw : 1;
      final rCells = (splashMilli + 999) ~/ 1000 + 1;
      final cx = center.x.toIntFloor().clamp(0, mapWidth - 1);
      final cy = center.y.toIntFloor().clamp(0, mapHeight - 1);
      final minY = (cy - rCells).clamp(0, mapHeight - 1);
      final maxY = (cy + rCells).clamp(0, mapHeight - 1);
      final minX = (cx - rCells).clamp(0, mapWidth - 1);
      final maxX = (cx + rCells).clamp(0, mapWidth - 1);

      // O(1) spatial-grid splash query with deterministic linear radial falloff (60% core -> 20% edge)
      for (var gy = minY; gy <= maxY; gy++) {
        final rowOff = gy * mapWidth;
        for (var gx = minX; gx <= maxX; gx++) {
          for (var j = _cellHead[rowOff + gx]; j >= 0; j = _cellNext[j]) {
            if (j == targetSlot) continue;
            final otherTeam = teamIds[j];
            if (otherTeam == attackerTeam || otherTeam == teamNeutral) continue;
            if (isUnstartedBlueprint(j)) continue;
            final dRaw =
                FixVec2.distanceRaw(impactXRaw, impactYRaw, posXRaw[j], posYRaw[j]);
            if (dRaw <= splashRaw) {
              final pct = (60 - (40 * dRaw) ~/ splashRaw).clamp(20, 60);
              final splashDmg = (damage * pct) ~/ 100;
              if (splashDmg > 0) {
                _applyDamage(
                  j,
                  splashDmg,
                  attackerTeam,
                  attackerSpecIndex: attackerSpecIndex,
                );
              }
            }
          }
        }
      }
      recentEvents.add(
        SimVfxEvent(
          type: SimEventType.explosion,
          tick: currentTick,
          teamId: attackerTeam,
          x: center.x,
          y: center.y,
          radius: splashRadius,
        ),
      );
    }
  }

  int _applyDamage(
    int victimSlot,
    int rawDamage,
    int attackerTeam, {
    int attackerSpecIndex = -1,
    bool isSpecialWeapon = false,
    bool isHeroAbilityCast = false,
    bool ignoreArmor = false,
  }) {
    if (active[victimSlot] == 0) return 0;
    // Unstarted blueprints/crystals are completely invulnerable until a Builder/Sovereign starts them!
    if (isUnstartedBlueprint(victimSlot) && attackerTeam != teamIds[victimSlot]) {
      return 0;
    }
    final victimSpec = catalog.byIndex(specIndices[victimSlot]);
    // Permanent tectonic valley landmarks (`res_terravein_node` & `obs_crystal_water`) never collapse;
    // on `res_terravein_node`, it is the plugged `str_crystal_*` structure that absorbs damage & explodes.
    if (victimSpec.isResource || victimSpec.id == 'obs_crystal_water') return 0;
    final vTeam = teamIds[victimSlot];
    final vx = Fix32.fromRaw(posXRaw[victimSlot]);
    final vy = Fix32.fromRaw(posYRaw[victimSlot]);

    // Emit Under-Attack telemetry for distinct Unit vs Base audio alerts & flashing Lightning Bolt!
    if (vTeam != teamNeutral) {
      if (victimSpec.isStructure &&
          attackerTeam != vTeam &&
          attackerTeam != teamNeutral) {
        _aiProvoked[vTeam] = 1;
      }
      recentEvents.add(
        SimVfxEvent(
          type: victimSpec.isStructure
              ? SimEventType.baseUnderAttack
              : SimEventType.unitUnderAttack,
          tick: currentTick,
          teamId: vTeam,
          x: vx,
          y: vy,
          radius: victimSpec.isStructure ? Fix32.two : Fix32.one,
          specId: victimSpec.id,
        ),
      );
    }

    var remaining = rawDamage;
    var actualDealt = 0;
    if (shield[victimSlot] > 0) {
      final absorbed =
          remaining <= shield[victimSlot] ? remaining : shield[victimSlot];
      shield[victimSlot] -= absorbed;
      remaining -= absorbed;
      actualDealt += absorbed;
    }

    if (remaining > 0) {
      final mitigated = ignoreArmor ? remaining : (remaining - victimSpec.armor);
      final finalDmg = mitigated < 1 ? 1 : mitigated;
      final hpBefore = hp[victimSlot];
      hp[victimSlot] -= finalDmg;
      actualDealt += finalDmg <= hpBefore ? finalDmg : (hpBefore > 0 ? hpBefore : 0);
    }

    if (actualDealt > 0 && vTeam >= 0 && vTeam < 2) {
      teamTotalDamageTaken[vTeam] += actualDealt;
      final vIdx = specIndices[victimSlot];
      if (vIdx >= 0 && vIdx < catalog.objects.length) {
        specDamageTakenByTeam[vTeam * catalog.objects.length + vIdx] +=
            actualDealt;
      }
    }

    if (actualDealt > 0 &&
        attackerTeam >= 0 &&
        attackerTeam < 2 &&
        vTeam != attackerTeam &&
        vTeam != teamNeutral) {
      teamTotalDamageDealt[attackerTeam] += actualDealt;
      final specCount = catalog.objects.length;
      if (attackerSpecIndex >= 0 && attackerSpecIndex < specCount) {
        specDamageDealtByTeam[attackerTeam * specCount + attackerSpecIndex] +=
            actualDealt;
      }
      if (isHeroAbilityCast) {
        teamHeroAbilityDamage[attackerTeam] += actualDealt;
        teamDamageBySpecial[attackerTeam] += actualDealt;
      } else if (isSpecialWeapon) {
        if (attackerSpecIndex >= 0 && attackerSpecIndex < specCount) {
          specSpecialDamageByTeam[
              attackerTeam * specCount + attackerSpecIndex] += actualDealt;
        }
        teamDamageBySpecial[attackerTeam] += actualDealt;
      } else if (attackerSpecIndex >= 0 && attackerSpecIndex < specCount) {
        final aSpec = catalog.byIndex(attackerSpecIndex);
        if (aSpec.isBimodalArtillery ||
            aSpec.isUltimateReactor ||
            aSpec.isUltimateWeapon) {
          specSpecialDamageByTeam[
              attackerTeam * specCount + attackerSpecIndex] += actualDealt;
          teamDamageBySpecial[attackerTeam] += actualDealt;
        } else if (aSpec.isCommander) {
          teamDamageByHero[attackerTeam] += actualDealt;
        } else if (aSpec.isStructure) {
          teamDamageByDefense[attackerTeam] += actualDealt;
        } else {
          teamDamageByTroops[attackerTeam] += actualDealt;
        }
      } else {
        teamDamageByTroops[attackerTeam] += actualDealt;
      }
    }

    if (hp[victimSlot] <= 0) {
      active[victimSlot] = 0;
      final oldBrush = entityBrushZone[victimSlot];
      if (oldBrush != noStealthBrush &&
          vTeam >= 0 &&
          vTeam < 3 &&
          oldBrush < _brushCount) {
        final idx = vTeam * maxStealthBrushes + oldBrush;
        if (teamBrushPresence[idx] > 0) teamBrushPresence[idx]--;
      }
      entityBrushZone[victimSlot] = noStealthBrush;
      _unlinkEntitySpatialCell(victimSlot);
      if (victimSlot < _firstFreeSlot) _firstFreeSlot = victimSlot;
      if (victimSlot == _activeHighWater) {
        while (_activeHighWater >= 0 && active[_activeHighWater] == 0) {
          _activeHighWater--;
        }
      }
      if (vTeam < 3) {
        teamSupplyUsed[vTeam] =
            (teamSupplyUsed[vTeam] - victimSpec.supplyCost).clamp(0, 999);
        if (underConstruction[victimSlot] == 0) {
          teamSupplyCap[vTeam] =
              (teamSupplyCap[vTeam] - victimSpec.supplyProvided).clamp(0, 999);
        }
      }
      if (attackerTeam >= 0 &&
          attackerTeam < 3 &&
          vTeam != teamNeutral &&
          vTeam != attackerTeam) {
        teamEnemiesEliminated[attackerTeam]++;
        if (victimSpec.isStructure) {
          teamStructuresDestroyed[attackerTeam]++;
        } else if (victimSpec.isMobile) {
          teamTroopsEliminated[attackerTeam]++;
        }
        if (attackerSpecIndex >= 0 &&
            attackerSpecIndex < catalog.objects.length) {
          specKillsByTeam[
              attackerTeam * catalog.objects.length + attackerSpecIndex]++;
        }
      }
      if (victimSpec.isObstacle ||
          (victimSpec.isStructure &&
              (underConstruction[victimSlot] == 0 ||
                  constructionStarted[victimSlot] != 0))) {
        _stampStaticFootprint(
          vx.toIntRound(),
          vy.toIntRound(),
          victimSpec.collisionRadiusMilliCells,
          false,
        );
        _refreshActiveFlowFieldsAfterTerrainOpened();
      }
      _recomputeEconomyTelemetry();
      recentEvents.add(
        SimVfxEvent(
          type: SimEventType.entityDestroyed,
          tick: currentTick,
          teamId: vTeam,
          x: vx,
          y: vy,
          radius: (victimSpec.isStructure || victimSpec.isObstacle)
              ? Fix32.two
              : Fix32.one,
          specId: victimSpec.id,
        ),
      );
      if (victimSpec.isCommander && (vTeam == team0 || vTeam == team1)) {
        _evaluateMatchVictory();
      }
    }
    return actualDealt;
  }

  void _evaluateMatchVictory() {
    if (matchStatus != MatchStatus.ongoing) return;

    var team0HasHero = false;
    var team1HasHero = false;
    var team0HasStructures = false;
    var team1HasStructures = false;
    var team0StructCount = 0;
    var team1StructCount = 0;

    for (var i = 0; i <= _activeHighWater; i++) {
      if (active[i] == 0) continue;
      final t = teamIds[i];
      if (t != team0 && t != team1) continue;
      final spec = catalog.byIndex(specIndices[i]);
      if (spec.isCommander) {
        if (t == team0) team0HasHero = true;
        if (t == team1) team1HasHero = true;
      }
      if (spec.isStructure) {
        if (t == team0) {
          team0HasStructures = true;
          team0StructCount++;
        } else {
          team1HasStructures = true;
          team1StructCount++;
        }
      }
    }

    // Primary Regicide Rule: When a Main Sovereign Character dies, the match ends immediately!
    if (_teamHadCommander[team0] != 0 || _teamHadCommander[team1] != 0) {
      final t0LostHero = _teamHadCommander[team0] != 0 && !team0HasHero;
      final t1LostHero = _teamHadCommander[team1] != 0 && !team1HasHero;
      if (t1LostHero && !t0LostHero) {
        matchStatus = MatchStatus.team0Victory;
        winningCauseCode = winCauseCommanderEliminated;
        return;
      } else if (t0LostHero && !t1LostHero) {
        matchStatus = MatchStatus.team1Victory;
        winningCauseCode = winCauseCommanderEliminated;
        return;
      } else if (t0LostHero && t1LostHero) {
        matchStatus = team0StructCount >= team1StructCount
            ? MatchStatus.team0Victory
            : MatchStatus.team1Victory;
        winningCauseCode = winCauseCommanderEliminated;
        return;
      }
    }

    // Secondary Rule: Total structure annihilation
    if (_teamHadStructures[team0] == 0 || _teamHadStructures[team1] == 0) {
      return;
    }
    if (!team1HasStructures && team0HasStructures) {
      matchStatus = MatchStatus.team0Victory;
      winningCauseCode = winCauseStructuresAnnihilated;
    } else if (!team0HasStructures && team1HasStructures) {
      matchStatus = MatchStatus.team1Victory;
      winningCauseCode = winCauseStructuresAnnihilated;
    }
  }

  /// Computes a bit-exact 32-bit FNV-1a checksum of the entire deterministic simulation state.
  /// `O(E)` / bounded spatial helper returning nearest alive targetable enemy to raw `(rx, ry)`.
  int _findNearestEnemyToRaw(int myTeam, int rx, int ry, int radiusMilliCells) {
    final center = FixVec2.fromRaw(rx, ry);
    final maxDist = Fix32.fromMilli(radiusMilliCells);
    var bestSlot = -1;
    var bestDistSq = maxDist.raw * maxDist.raw;
    final minCx = (Fix32.fromRaw(rx).toIntFloor() - (radiusMilliCells ~/ 1000) - 2)
        .clamp(0, mapWidth - 1);
    final maxCx = (Fix32.fromRaw(rx).toIntFloor() + (radiusMilliCells ~/ 1000) + 2)
        .clamp(0, mapWidth - 1);
    final minCy = (Fix32.fromRaw(ry).toIntFloor() - (radiusMilliCells ~/ 1000) - 2)
        .clamp(0, mapHeight - 1);
    final maxCy = (Fix32.fromRaw(ry).toIntFloor() + (radiusMilliCells ~/ 1000) + 2)
        .clamp(0, mapHeight - 1);

    // If search window is small, iterate spatial hash; otherwise linear active high-water scan.
    if ((maxCx - minCx) * (maxCy - minCy) <= 640) {
      for (var cy = minCy; cy <= maxCy; cy++) {
        final rowBase = cy * mapWidth;
        for (var cx = minCx; cx <= maxCx; cx++) {
          var s = _cellHead[rowBase + cx];
          while (s >= 0) {
            if (active[s] != 0 &&
                teamIds[s] != myTeam &&
                teamIds[s] != teamNeutral &&
                !(underConstruction[s] != 0 && constructionStarted[s] == 0)) {
              final dx = posXRaw[s] - center.x.raw;
              final dy = posYRaw[s] - center.y.raw;
              final dSq = dx * dx + dy * dy;
              if (dSq <= bestDistSq) {
                bestDistSq = dSq;
                bestSlot = s;
              }
            }
            s = _cellNext[s];
          }
        }
      }
      return bestSlot;
    }

    for (var s = 0; s <= _activeHighWater; s++) {
      if (active[s] == 0) continue;
      final st = teamIds[s];
      if (st == myTeam || st == teamNeutral) continue;
      if (underConstruction[s] != 0 && constructionStarted[s] == 0) continue;
      final dx = posXRaw[s] - center.x.raw;
      final dy = posYRaw[s] - center.y.raw;
      final dSq = dx * dx + dy * dy;
      if (dSq <= bestDistSq) {
        bestDistSq = dSq;
        bestSlot = s;
      }
    }
    return bestSlot;
  }

  static int _imul32(int a, int b) {
    final ua = a & 0xFFFFFFFF;
    final ub = b & 0xFFFFFFFF;
    final lo = (ua & 0xFFFF) * ub;
    final hi = (((ua >>> 16) & 0xFFFF) * ub) & 0xFFFF;
    return (lo + (hi << 16)) & 0xFFFFFFFF;
  }

  static int _splitMix32(int x) {
    var z = (x + 0x9E3779B9) & 0xFFFFFFFF;
    z = _imul32(z ^ (z >>> 16), 0x85EBCA6B);
    z = _imul32(z ^ (z >>> 13), 0xC2B2AE35);
    return (z ^ (z >>> 16)) & 0xFFFFFFFF;
  }

  /// Picks a deterministic `[0..3]` `[Q]` storm variant using pure 32-bit integer
  /// mixing without advancing combat `rng`, filtering immediate back-to-back repeats.
  int _pickDeterministicAbilityVariant(int teamId, int casterEntityId) {
    final casts = (teamId >= 0 && teamId < 3) ? teamHeroAbilityCasts[teamId] : 0;
    final h = _splitMix32(
      initialSeed ^
          rng.state ^
          _imul32(teamId + 1, 0x9E3779B9) ^
          _imul32(casts, 0x85EBCA6B) ^
          _imul32(currentTick + 1, 0xC2B2AE35) ^
          casterEntityId,
    );
    var variant = h & 3;
    if (teamId >= 0 && teamId < 3) {
      final prev = lastHeroAbilityVariantByTeam[teamId];
      if (variant == prev) {
        variant = (variant + 1 + ((h >>> 4) % 3)) & 3;
      }
      lastHeroAbilityVariantByTeam[teamId] = variant;
    }
    return variant;
  }

  /// v6.4.0: Registers a permanent Sovereign `[Q]` crater scar in `O(1)`,
  /// coalescing within `2.2` cells of the same team to prevent clutter.
  void _recordAbilityCrater({
    required int teamId,
    required int factionIndex,
    required int xRaw,
    required int yRaw,
    required int radiusMilli,
    int variantIndex = 0,
  }) {
    final vIdx = variantIndex.clamp(0, 3);
    final mergeRaw = Fix32.fromMilli(2200).raw;
    for (var c = 0; c < maxAbilityCraters; c++) {
      if (abilityCraterActive[c] == 0) continue;
      if (abilityCraterTeam[c] == teamId &&
          FixVec2.distanceRaw(xRaw, yRaw, abilityCraterXRaw[c], abilityCraterYRaw[c]) <=
              mergeRaw) {
        abilityCraterFaction[c] = factionIndex;
        abilityCraterXRaw[c] = xRaw;
        abilityCraterYRaw[c] = yRaw;
        abilityCraterRadiusMilli[c] = radiusMilli > 0 ? radiusMilli : 2800;
        abilityCraterTickCreated[c] = currentTick;
        abilityCraterVariant[c] = vIdx;
        return;
      }
    }

    var slot = -1;
    for (var c = 0; c < maxAbilityCraters; c++) {
      if (abilityCraterActive[c] == 0) {
        slot = c;
        break;
      }
    }
    if (slot < 0) {
      slot = _abilityCraterHead;
      _abilityCraterHead = (_abilityCraterHead + 1) % maxAbilityCraters;
    } else if (abilityCraterCount < maxAbilityCraters) {
      abilityCraterCount++;
    }
    abilityCraterActive[slot] = 1;
    abilityCraterTeam[slot] = teamId;
    abilityCraterFaction[slot] = factionIndex;
    abilityCraterXRaw[slot] = xRaw;
    abilityCraterYRaw[slot] = yRaw;
    abilityCraterRadiusMilli[slot] = radiusMilli > 0 ? radiusMilli : 2800;
    abilityCraterTickCreated[slot] = currentTick;
    abilityCraterVariant[slot] = vIdx;
  }

  /// v6.4.0: Applies balanced 1 Hz residual tectonic hazard inside permanent `[Q]` craters
  /// starting at `created + 15` ticks (keeps initial cast tick bit-exact for burst tests).
  void _updateAbilityCraterZones() {
    if (abilityCraterCount <= 0) return;
    for (var c = 0; c < maxAbilityCraters; c++) {
      if (abilityCraterActive[c] == 0) continue;
      final created = abilityCraterTickCreated[c];
      if (currentTick < created + 15) continue;

      final cTeam = abilityCraterTeam[c];
      if (cTeam != team0 && cTeam != team1) continue;
      final radMilli = abilityCraterRadiusMilli[c];
      final radRaw = Fix32.fromMilli(radMilli).raw;
      final radSq = radRaw * radRaw;
      final cxRaw = abilityCraterXRaw[c];
      final cyRaw = abilityCraterYRaw[c];
      final dmg = teamPluggedCrystals[cTeam] >= 3 ? 28 : 22;

      final facIdx = abilityCraterFaction[c].clamp(0, FactionId.values.length - 1);
      final heroSpecIdx =
          catalog.indexOfId(catalog.factionById(FactionId.values[facIdx]).heroSpecId);

      final rCells = (radMilli + 999) ~/ 1000 + 1;
      final centerX = Fix32.fromRaw(cxRaw).toIntFloor().clamp(0, mapWidth - 1);
      final centerY = Fix32.fromRaw(cyRaw).toIntFloor().clamp(0, mapHeight - 1);
      final minY = (centerY - rCells).clamp(0, mapHeight - 1);
      final maxY = (centerY + rCells).clamp(0, mapHeight - 1);
      final minX = (centerX - rCells).clamp(0, mapWidth - 1);
      final maxX = (centerX + rCells).clamp(0, mapWidth - 1);

      for (var gy = minY; gy <= maxY; gy++) {
        final rowOff = gy * mapWidth;
        for (var gx = minX; gx <= maxX; gx++) {
          for (var j = _cellHead[rowOff + gx]; j >= 0; j = _cellNext[j]) {
            final jTeam = teamIds[j];
            if (jTeam == cTeam || jTeam == teamNeutral) continue;
            if (isUnstartedBlueprint(j)) continue;
            final jSpec = catalog.byIndex(specIndices[j]);
            if (jSpec.isFlying ||
                jSpec.isResource ||
                jSpec.id == 'obs_crystal_water') {
              continue;
            }
            final dx = posXRaw[j] - cxRaw;
            final dy = posYRaw[j] - cyRaw;
            if (dx * dx + dy * dy <= radSq) {
              _applyDamage(
                j,
                dmg,
                cTeam,
                attackerSpecIndex: heroSpecIdx,
                isSpecialWeapon: true,
                isHeroAbilityCast: true,
              );
            }
          }
        }
      }
    }
  }

  /// v7.0.0: Records a permanent tactical nuclear crater for `ult_solar_vance_helionova`
  /// without setting `terrainBlocked`, preserving smooth unit movement.
  void _recordNuclearCrater({
    required int teamId,
    required int factionIndex,
    required int xRaw,
    required int yRaw,
    required int radiusMilli,
  }) {
    var slot = -1;
    for (var i = 0; i < maxNuclearCraters; i++) {
      if (nuclearCraterActive[i] == 0) {
        slot = i;
        break;
      }
    }
    if (slot < 0) {
      slot = _nuclearCraterHead;
      _nuclearCraterHead = (_nuclearCraterHead + 1) % maxNuclearCraters;
    } else if (nuclearCraterCount < maxNuclearCraters) {
      nuclearCraterCount++;
    }
    nuclearCraterActive[slot] = 1;
    nuclearCraterTeam[slot] = teamId;
    nuclearCraterFaction[slot] = factionIndex;
    // Snap crater center to the nearest integer cell so relief at the exact center equals `-3200`.
    final snapX = ((xRaw + 0x8000) >> 16).clamp(0, mapWidth - 1);
    final snapY = ((yRaw + 0x8000) >> 16).clamp(0, mapHeight - 1);
    nuclearCraterXRaw[slot] = snapX << 16;
    nuclearCraterYRaw[slot] = snapY << 16;
    nuclearCraterRadiusMilli[slot] = nuclearCraterOuterRadiusMilli;
    nuclearCraterTickCreated[slot] = currentTick;
    _paintNuclearCraterRelief(snapX, snapY);
  }

  /// Paints the permanent signed relief (`-3200 .. +480` milli-cells) around [cx], [cy] in `O(R²)` once.
  /// The strongest relief wins on overlapping craters. `terrainBlocked` is NEVER modified.
  void _paintNuclearCraterRelief(int cx, int cy) {
    const reach = 7;
    final minY = (cy - reach).clamp(0, mapHeight - 1);
    final maxY = (cy + reach).clamp(0, mapHeight - 1);
    final minX = (cx - reach).clamp(0, mapWidth - 1);
    final maxX = (cx + reach).clamp(0, mapWidth - 1);
    for (var gy = minY; gy <= maxY; gy++) {
      for (var gx = minX; gx <= maxX; gx++) {
        final dx = gx - cx;
        final dy = gy - cy;
        final rMilli = Fix32.isqrt((dx * dx + dy * dy) * 1000000);
        final v = craterReliefProfileMilli(rMilli);
        if (v == 0) continue;
        final idx = gy * mapWidth + gx;
        final cur = craterReliefMilli[idx];
        if (v.abs() > cur.abs() || (v.abs() == cur.abs() && v < cur)) {
          craterReliefMilli[idx] = v;
        }
      }
    }
  }

  /// v7.1.0: Hydrogen-bomb radial blast (`Fix32`/int, deterministic ascending-slot order):
  /// Zone 1 `<= 8.5` cells `2800` • Zone 2 `<= 17.5` `2800 -> 950` + radial knockback (`3.0 -> 1.5` cells)
  /// • Zone 3 `<= 26.0` `950 -> 260` + shield drain. Skips flyers' knockback, blueprints and neutrals.
  void _applyHydrogenBlast(
    int attackerTeam,
    int cxRaw,
    int cyRaw,
    int attackerSpecIndex,
  ) {
    for (var s = 0; s <= _activeHighWater; s++) {
      if (active[s] == 0) continue;
      final st = teamIds[s];
      if (st == attackerTeam || st == teamNeutral) continue;
      if (underConstruction[s] != 0 && constructionStarted[s] == 0) continue;
      final spec = catalog.byIndex(specIndices[s]);
      if (spec.isResource || spec.id == 'obs_crystal_water') continue;
      final distRaw =
          FixVec2.distanceRaw(posXRaw[s], posYRaw[s], cxRaw, cyRaw);
      final dMilli = (distRaw * 1000) >> 16;
      final dmg = hBombDamageAtMilli(dMilli);
      if (dmg <= 0) continue;

      // Zone 3: energetic shield overload drain (`-40%`) on arrival of the supersonic front.
      if (dMilli > hBombZone2RadiusMilli && shield[s] > 0) {
        shield[s] -= (shield[s] * 40) ~/ 100;
      }
      _applyDamage(
        s,
        dmg,
        attackerTeam,
        attackerSpecIndex: attackerSpecIndex,
        isSpecialWeapon: true,
      );

      // Zone 2: sub-surface overpressure radial knockback of surviving mobile ground units.
      if (dMilli > hBombZone1RadiusMilli &&
          dMilli <= hBombZone2RadiusMilli &&
          active[s] != 0 &&
          hp[s] > 0 &&
          !spec.isStructure &&
          !spec.isObstacle &&
          spec.moveSpeedMilliCellsPerSec > 0 &&
          !_isEntityFlying(s, spec) &&
          distRaw > 0) {
        final span = hBombZone2RadiusMilli - hBombZone1RadiusMilli;
        final pushMilli = hBombKnockbackNearMilli -
            (((hBombKnockbackNearMilli - hBombKnockbackFarMilli) *
                    (dMilli - hBombZone1RadiusMilli)) ~/
                span);
        final pushRaw = (pushMilli << 16) ~/ 1000;
        final dxRaw = posXRaw[s] - cxRaw;
        final dyRaw = posYRaw[s] - cyRaw;
        // Normalize with Q16.16 integer math: unit = delta * 65536 / dist
        final ux = (dxRaw << 16) ~/ distRaw;
        final uy = (dyRaw << 16) ~/ distRaw;
        for (var frac = 100; frac >= 0; frac -= 34) {
          final f = frac < 0 ? 0 : frac;
          final nx = posXRaw[s] + (((ux * pushRaw) >> 16) * f) ~/ 100;
          final ny = posYRaw[s] + (((uy * pushRaw) >> 16) * f) ~/ 100;
          final ncx = nx >> 16;
          final ncy = ny >> 16;
          if (ncx < 1 || ncx >= mapWidth - 1 || ncy < 1 || ncy >= mapHeight - 1) {
            continue;
          }
          if (terrainBlocked[ncy * mapWidth + ncx] != 0) continue;
          posXRaw[s] = nx;
          posYRaw[s] = ny;
          break;
        }
      }
    }
  }

  /// v7.0.0: Applies balanced 1 Hz thermal hazard (`16` raw damage) inside the inner
  /// fissured basin (`radiusMilli * 780 ~/ 1000`) of permanent `ult_solar_vance_helionova`
  /// craters starting at `created + 36` ticks (`1.80s`), skipping flyers and blueprints.
  void _updateNuclearCraterZones() {
    if (nuclearCraterCount <= 0) return;
    final ultIdx = catalog.indexOfId('ult_solar_vance_helionova');
    for (var c = 0; c < maxNuclearCraters; c++) {
      if (nuclearCraterActive[c] == 0) continue;
      final created = nuclearCraterTickCreated[c];
      if (currentTick < created + 36) continue;

      final cTeam = nuclearCraterTeam[c];
      if (cTeam != team0 && cTeam != team1) continue;
      final radMilli = nuclearCraterResidualRadiusMilli;
      final radRaw = Fix32.fromMilli(radMilli).raw;
      final radSq = radRaw * radRaw;
      final cxRaw = nuclearCraterXRaw[c];
      final cyRaw = nuclearCraterYRaw[c];
      const dmg = nuclearCraterResidualDamage;

      final atkSpecIdx = ultIdx >= 0
          ? ultIdx
          : catalog.indexOfId(
              catalog
                  .factionById(
                    FactionId.values[nuclearCraterFaction[c]
                        .clamp(0, FactionId.values.length - 1)],
                  )
                  .heroSpecId,
            );

      final rCells = (radMilli + 999) ~/ 1000 + 1;
      final centerX = Fix32.fromRaw(cxRaw).toIntFloor().clamp(0, mapWidth - 1);
      final centerY = Fix32.fromRaw(cyRaw).toIntFloor().clamp(0, mapHeight - 1);
      final minY = (centerY - rCells).clamp(0, mapHeight - 1);
      final maxY = (centerY + rCells).clamp(0, mapHeight - 1);
      final minX = (centerX - rCells).clamp(0, mapWidth - 1);
      final maxX = (centerX + rCells).clamp(0, mapWidth - 1);

      for (var gy = minY; gy <= maxY; gy++) {
        final rowOff = gy * mapWidth;
        for (var gx = minX; gx <= maxX; gx++) {
          for (var j = _cellHead[rowOff + gx]; j >= 0; j = _cellNext[j]) {
            final jTeam = teamIds[j];
            if (jTeam == cTeam || jTeam == teamNeutral) continue;
            if (isUnstartedBlueprint(j)) continue;
            final jSpec = catalog.byIndex(specIndices[j]);
            if (jSpec.isFlying ||
                jSpec.isResource ||
                jSpec.id == 'obs_crystal_water') {
              continue;
            }
            final dx = (posXRaw[j] - cxRaw).abs();
            final dy = (posYRaw[j] - cyRaw).abs();
            if (dx <= radRaw &&
                dy <= radRaw &&
                dx * dx + dy * dy <= radSq) {
              _applyDamage(
                j,
                dmg,
                cTeam,
                attackerSpecIndex: atkSpecIdx,
                isSpecialWeapon: true,
              );
            }
          }
        }
      }
    }
  }

  /// Applies deterministic `Fix32` radial splash damage centered at `(cxRaw, cyRaw)`.
  void _applyAreaSplashDamage(
    int attackerTeam,
    int cxRaw,
    int cyRaw,
    int radiusMilli,
    int baseDamage, {
    int minEdgePercent = 50,
    int attackerSpecIndex = -1,
    bool isSpecialWeapon = false,
  }) {
    final radRaw = Fix32.fromMilli(radiusMilli).raw;
    if (radRaw <= 0 || baseDamage <= 0) return;
    final radSq = radRaw * radRaw;
    for (var s = 0; s <= _activeHighWater; s++) {
      if (active[s] == 0) continue;
      final st = teamIds[s];
      if (st == attackerTeam || st == teamNeutral) continue;
      if (underConstruction[s] != 0 && constructionStarted[s] == 0) continue;
      final dx = posXRaw[s] - cxRaw;
      final dy = posYRaw[s] - cyRaw;
      final dSq = dx * dx + dy * dy;
      if (dSq <= radSq) {
        final distRatioPct = ((dSq * 100) ~/ radSq).clamp(0, 100);
        final scalePct = 100 - (((100 - minEdgePercent) * distRatioPct) ~/ 100);
        final dmg = (baseDamage * scalePct) ~/ 100;
        if (dmg > 0) {
          _applyDamage(
            s,
            dmg,
            attackerTeam,
            attackerSpecIndex: attackerSpecIndex,
            isSpecialWeapon: isSpecialWeapon,
          );
        }
      }
    }
  }

  /// v6.0.0: Deterministic Dual-Mode Automated Siege Artillery (`wep_solar_siege_colossus` & 5 counterparts).
  /// - Priority 1 (Close Range `<= 3.2` cells): 0.6s (`12 ticks`) reaction -> 6 radial plasma bombs (`360°`, CD `6.0s`).
  /// - Priority 2 (Default Long Range `<= 15.5` cells): 1.5s (`30 ticks`) lock -> vertical orbital laser sky-strike (CD `10.0s`).
  void _stepBimodalArtillery(int slot, GameObjectSpec spec) {
    if (weaponCloseCooldownTicks[slot] > 0) {
      weaponCloseCooldownTicks[slot]--;
    }
    final myTeam = teamIds[slot];
    final closeRange = spec.closeDefenseRangeMilliCells > 0
        ? spec.closeDefenseRangeMilliCells
        : 3200;
    final enemyClose = _findNearestEnemyInSight(slot, closeRange);

    if (enemyClose >= 0) {
      // Enemy inside close perimeter -> immediately switch to SHORT-RANGE RADIAL BOMB BARRAGE!
      final aim = (FixVec2.fromRaw(posXRaw[enemyClose], posYRaw[enemyClose]) -
              FixVec2.fromRaw(posXRaw[slot], posYRaw[slot]))
          .normalized();
      if (aim != FixVec2.zero) {
        facingXRaw[slot] = aim.x.raw;
        facingYRaw[slot] = aim.y.raw;
      }
      if (weaponCloseCooldownTicks[slot] > 0) {
        if (weaponLockMode[slot] != 2) {
          weaponLockMode[slot] = 0;
          weaponLockTicksLeft[slot] = 0;
        }
        return;
      }
      if (weaponLockMode[slot] != 2) {
        weaponLockMode[slot] = 2;
        weaponLockTicksLeft[slot] =
            spec.closeDefenseLockTicks > 0 ? spec.closeDefenseLockTicks : 12;
        weaponLockTargetId[slot] = entityIds[enemyClose];
        weaponLockXRaw[slot] = posXRaw[slot];
        weaponLockYRaw[slot] = posYRaw[slot];
        return;
      }
      if (weaponLockTicksLeft[slot] > 1) {
        weaponLockTicksLeft[slot]--;
        return;
      }
      // Fire 6 radial solar-plasma bombs around base!
      weaponLockMode[slot] = 0;
      weaponLockTicksLeft[slot] = 0;
      final bombSplash = spec.closeDefenseSplashMilliCells > 0
          ? spec.closeDefenseSplashMilliCells
          : 2800;
      final bombDmg =
          spec.closeDefenseDamage > 0 ? spec.closeDefenseDamage : 105;
      _applyAreaSplashDamage(
        myTeam,
        posXRaw[slot],
        posYRaw[slot],
        closeRange + 600,
        bombDmg,
        minEdgePercent: 65,
        attackerSpecIndex: specIndices[slot],
        isSpecialWeapon: true,
      );
      weaponCloseCooldownTicks[slot] = spec.closeDefenseCooldownTicks > 0
          ? spec.closeDefenseCooldownTicks
          : 120;
      specSpecialShotsByTeam[myTeam * catalog.objects.length + specIndices[slot]]++;
      recentEvents.add(
        SimVfxEvent(
          type: SimEventType.radialBombBarrage,
          tick: currentTick,
          teamId: myTeam,
          x: Fix32.fromRaw(posXRaw[slot]),
          y: Fix32.fromRaw(posYRaw[slot]),
          radius: Fix32.fromMilli(bombSplash),
          specId: spec.id,
        ),
      );
      return;
    }

    // No enemy nearby -> default LONG-RANGE VERTICAL ORBITAL LASER mode!
    final enemyFar = _findNearestEnemyInSight(slot, spec.attackRangeMilliCells);
    if (enemyFar < 0) {
      weaponLockMode[slot] = 0;
      weaponLockTicksLeft[slot] = 0;
      return;
    }
    final aim = (FixVec2.fromRaw(posXRaw[enemyFar], posYRaw[enemyFar]) -
            FixVec2.fromRaw(posXRaw[slot], posYRaw[slot]))
        .normalized();
    if (aim != FixVec2.zero) {
      facingXRaw[slot] = aim.x.raw;
      facingYRaw[slot] = aim.y.raw;
    }
    if (cooldownTicks[slot] > 0) {
      weaponLockMode[slot] = 0;
      weaponLockTicksLeft[slot] = 0;
      return;
    }
    if (weaponLockMode[slot] != 1) {
      weaponLockMode[slot] = 1;
      weaponLockTicksLeft[slot] =
          spec.longRangeLockTicks > 0 ? spec.longRangeLockTicks : 30;
      weaponLockTargetId[slot] = entityIds[enemyFar];
      weaponLockXRaw[slot] = posXRaw[enemyFar];
      weaponLockYRaw[slot] = posYRaw[enemyFar];
      return;
    }
    // Track locked enemy smoothly during the 1.5s orbital charge
    final trackedSlot = findSlotByEntityId(weaponLockTargetId[slot]);
    final strikeSlot = trackedSlot >= 0 ? trackedSlot : enemyFar;
    weaponLockTargetId[slot] = entityIds[strikeSlot];
    weaponLockXRaw[slot] = posXRaw[strikeSlot];
    weaponLockYRaw[slot] = posYRaw[strikeSlot];

    if (weaponLockTicksLeft[slot] > 1) {
      weaponLockTicksLeft[slot]--;
      return;
    }
    // Execute vertical sky-laser launch OR (for Aurélio Vance's Obelisco Colossal MK-V)
    // launch a physical in-flight 3D Helioprism ballistic guided missile so impact, crater,
    // volumetric Helionova detonation, and mastered SFX synchronize at Δt = 0ms!
    final lockedTargetId = weaponLockTargetId[slot];
    final lockedX = weaponLockXRaw[slot];
    final lockedY = weaponLockYRaw[slot];
    weaponLockMode[slot] = 0;
    weaponLockTicksLeft[slot] = 0;
    final splashMilli =
        spec.splashRadiusMilliCells > 0 ? spec.splashRadiusMilliCells : 2400;
    cooldownTicks[slot] =
        spec.attackCooldownTicks > 0 ? spec.attackCooldownTicks : 200;

    if (spec.id == 'wep_solar_siege_colossus') {
      var freeIdx = -1;
      for (var m = 0; m < maxHomingIcbms; m++) {
        if (icbmActive[m] == 0) {
          freeIdx = m;
          break;
        }
      }
      if (freeIdx < 0) freeIdx = 0;
      icbmActive[freeIdx] = 1;
      icbmKind[freeIdx] = homingKindSolarObeliscoMissile;
      icbmTeam[freeIdx] = myTeam;
      icbmSpecIndex[freeIdx] = specIndices[slot];
      icbmStartXRaw[freeIdx] = posXRaw[slot];
      icbmStartYRaw[freeIdx] = posYRaw[slot];
      icbmXRaw[freeIdx] = posXRaw[slot];
      icbmYRaw[freeIdx] = posYRaw[slot];
      icbmTargetEntityId[freeIdx] = lockedTargetId;
      icbmTargetXRaw[freeIdx] = lockedX;
      icbmTargetYRaw[freeIdx] = lockedY;
      icbmFlightTick[freeIdx] = 0;
      icbmTotalTicks[freeIdx] = 44; // 2.20s cannon emergence -> apex turnover -> terminal dive
      icbmDamage[freeIdx] = spec.attackDamage;
      icbmSplashMilli[freeIdx] = splashMilli;
      icbmCraterMilli[freeIdx] = 2400;
      specSpecialShotsByTeam[myTeam * catalog.objects.length + specIndices[slot]]++;
      recentEvents.add(
        SimVfxEvent(
          type: SimEventType.nuclearMissileLaunch,
          tick: currentTick,
          teamId: myTeam,
          x: Fix32.fromRaw(lockedX),
          y: Fix32.fromRaw(lockedY),
          fromX: Fix32.fromRaw(posXRaw[slot]),
          fromY: Fix32.fromRaw(posYRaw[slot]),
          radius: Fix32.fromMilli(splashMilli),
          specId: spec.id,
        ),
      );
      return;
    }

    specSpecialShotsByTeam[myTeam * catalog.objects.length + specIndices[slot]]++;
    _applyAreaSplashDamage(
      myTeam,
      lockedX,
      lockedY,
      splashMilli,
      spec.attackDamage,
      minEdgePercent: 60,
      attackerSpecIndex: specIndices[slot],
      isSpecialWeapon: true,
    );
    recentEvents.add(
      SimVfxEvent(
        type: SimEventType.orbitalLaserStrike,
        tick: currentTick,
        teamId: myTeam,
        x: Fix32.fromRaw(lockedX),
        y: Fix32.fromRaw(lockedY),
        fromX: Fix32.fromRaw(posXRaw[slot]),
        fromY: Fix32.fromRaw(posYRaw[slot]),
        radius: Fix32.fromMilli(splashMilli),
        specId: spec.id,
      ),
    );
  }

  /// v6.0.0: 100% Manual Subterranean Nuclear Superweapon (`ult_solar_vance_helionova` & 5 counterparts).
  /// NEVER auto-fires! Only executes when triggered by [LaunchUltimateMissileCommand].
  void _stepUltimateReactor(int slot, GameObjectSpec spec) {
    if (weaponLockMode[slot] != 3 || weaponLockTicksLeft[slot] <= 0) return;

    // Continuously track moving target with optical designator laser during 1.8s (36 ticks) lock
    final myTeam = teamIds[slot];
    final tSlot = findSlotByEntityId(weaponLockTargetId[slot]);
    if (tSlot >= 0 && teamIds[tSlot] != myTeam) {
      weaponLockXRaw[slot] = posXRaw[tSlot];
      weaponLockYRaw[slot] = posYRaw[tSlot];
      final aim = (FixVec2.fromRaw(posXRaw[tSlot], posYRaw[tSlot]) -
              FixVec2.fromRaw(posXRaw[slot], posYRaw[slot]))
          .normalized();
      if (aim != FixVec2.zero) {
        facingXRaw[slot] = aim.x.raw;
        facingYRaw[slot] = aim.y.raw;
      }
    }

    if (weaponLockTicksLeft[slot] > 1) {
      weaponLockTicksLeft[slot]--;
      return;
    }

    // Optical lock complete -> launch infallible Active Homing ICBM straight upward!
    weaponLockMode[slot] = 0;
    weaponLockTicksLeft[slot] = 0;
    abilityCooldownLeft[slot] =
        spec.abilityCooldownTicks > 0 ? spec.abilityCooldownTicks : 900;

    var freeIdx = -1;
    for (var m = 0; m < maxHomingIcbms; m++) {
      if (icbmActive[m] == 0) {
        freeIdx = m;
        break;
      }
    }
    if (freeIdx < 0) freeIdx = 0;

    icbmActive[freeIdx] = 1;
    icbmKind[freeIdx] = homingKindUltimateReactor;
    icbmTeam[freeIdx] = myTeam;
    icbmSpecIndex[freeIdx] = specIndices[slot];
    icbmStartXRaw[freeIdx] = posXRaw[slot];
    icbmStartYRaw[freeIdx] = posYRaw[slot];
    icbmXRaw[freeIdx] = posXRaw[slot];
    icbmYRaw[freeIdx] = posYRaw[slot];
    icbmTargetEntityId[freeIdx] = weaponLockTargetId[slot];
    icbmTargetXRaw[freeIdx] = weaponLockXRaw[slot];
    icbmTargetYRaw[freeIdx] = weaponLockYRaw[slot];
    icbmFlightTick[freeIdx] = 0;
    icbmTotalTicks[freeIdx] = 54; // 2.7s dramatic vertical ascent + supersonic homing dive
    icbmDamage[freeIdx] = spec.abilityPower > 0 ? spec.abilityPower : 720;
    icbmSplashMilli[freeIdx] =
        spec.splashRadiusMilliCells > 0 ? spec.splashRadiusMilliCells : 6500;
    icbmCraterMilli[freeIdx] =
        spec.craterRadiusMilliCells > 0 ? spec.craterRadiusMilliCells : 5500;
    specSpecialShotsByTeam[myTeam * catalog.objects.length + specIndices[slot]]++;

    recentEvents.add(
      SimVfxEvent(
        type: SimEventType.nuclearMissileLaunch,
        tick: currentTick,
        teamId: myTeam,
        x: Fix32.fromRaw(icbmTargetXRaw[freeIdx]),
        y: Fix32.fromRaw(icbmTargetYRaw[freeIdx]),
        fromX: Fix32.fromRaw(posXRaw[slot]),
        fromY: Fix32.fromRaw(posYRaw[slot]),
        radius: Fix32.fromMilli(icbmSplashMilli[freeIdx]),
        specId: spec.id,
      ),
    );
  }

  /// v6.0.0: Steps all active homing ICBMs in `Fix32` Q16.16 — tracks moving targets infallibly
  /// and automatically re-acquires nearest live enemy if primary target dies mid-flight!
  void _updateHomingIcbms() {
    for (var m = 0; m < maxHomingIcbms; m++) {
      if (icbmActive[m] == 0) continue;
      final team = icbmTeam[m];
      final tId = icbmTargetEntityId[m];
      if (tId > 0) {
        final ts = findSlotByEntityId(tId);
        if (ts >= 0 && teamIds[ts] != team) {
          icbmTargetXRaw[m] = posXRaw[ts];
          icbmTargetYRaw[m] = posYRaw[ts];
        } else {
          // Primary target died mid-flight -> re-lock onto nearest live enemy automatically!
          final nextSlot = _findNearestEnemyToRaw(
            team,
            icbmTargetXRaw[m],
            icbmTargetYRaw[m],
            32000,
          );
          if (nextSlot >= 0) {
            icbmTargetEntityId[m] = entityIds[nextSlot];
            icbmTargetXRaw[m] = posXRaw[nextSlot];
            icbmTargetYRaw[m] = posYRaw[nextSlot];
          } else {
            icbmTargetEntityId[m] = 0;
          }
        }
      }

      icbmFlightTick[m]++;
      final ft = icbmFlightTick[m];
      final total = icbmTotalTicks[m] > 0 ? icbmTotalTicks[m] : 54;
      // Smooth integer easing: holds near silo during vertical climb (`ft <= 14`), then tracks live target!
      final climbTicks = (total * 26) ~/ 100;
      if (ft <= climbTicks) {
        icbmXRaw[m] = icbmStartXRaw[m];
        icbmYRaw[m] = icbmStartYRaw[m];
      } else {
        final remSpan = total - climbTicks;
        final prog = ((ft - climbTicks) * 1024) ~/ remSpan;
        final clamped = prog.clamp(0, 1024);
        icbmXRaw[m] = icbmStartXRaw[m] +
            (((icbmTargetXRaw[m] - icbmStartXRaw[m]) * clamped) >> 10);
        icbmYRaw[m] = icbmStartYRaw[m] +
            (((icbmTargetYRaw[m] - icbmStartYRaw[m]) * clamped) >> 10);
      }

      if (ft >= total) {
        var hitX = icbmTargetXRaw[m];
        var hitY = icbmTargetYRaw[m];
        final specIdx = icbmSpecIndex[m];
        final spec = catalog.byIndex(specIdx);
        final kind = icbmKind[m];
        icbmActive[m] = 0;

        final isObelisco = kind == homingKindSolarObeliscoMissile;
        final isHBomb = !isObelisco && spec.id == 'ult_solar_vance_helionova';
        if (isHBomb) {
          // Snap ground zero to the nearest cell center (crater center relief == -3200 exactly).
          hitX = (((hitX + 0x8000) >> 16).clamp(0, mapWidth - 1)) << 16;
          hitY = (((hitY + 0x8000) >> 16).clamp(0, mapHeight - 1)) << 16;
          _applyHydrogenBlast(team, hitX, hitY, specIdx);
        } else {
          _applyAreaSplashDamage(
            team,
            hitX,
            hitY,
            icbmSplashMilli[m],
            icbmDamage[m],
            minEdgePercent: isObelisco ? 60 : 48,
            attackerSpecIndex: specIdx,
            isSpecialWeapon: true,
          );
        }
        if (isHBomb) {
          _recordNuclearCrater(
            teamId: team,
            factionIndex: factionOfTeam(team).index,
            xRaw: hitX,
            yRaw: hitY,
            radiusMilli: nuclearCraterOuterRadiusMilli,
          );
        }
        recentEvents.add(
          SimVfxEvent(
            type: isObelisco
                ? SimEventType.orbitalLaserStrike
                : SimEventType.nuclearCataclysmImpact,
            tick: currentTick,
            teamId: team,
            x: Fix32.fromRaw(hitX),
            y: Fix32.fromRaw(hitY),
            fromX: Fix32.fromRaw(icbmStartXRaw[m]),
            fromY: Fix32.fromRaw(icbmStartYRaw[m]),
            radius: Fix32.fromMilli(isObelisco
                ? icbmSplashMilli[m]
                : (isHBomb ? nuclearCraterOuterRadiusMilli : icbmCraterMilli[m])),
            specId: spec.id,
          ),
        );
      }
    }
  }

  int computeStateHash() {
    int hash = 0x811C9DC5;
    void mix(int value) {
      for (var shift = 0; shift < 32; shift += 8) {
        hash ^= (value >> shift) & 0xFF;
        hash = (hash * 0x01000193) & 0xFFFFFFFF;
      }
    }

    mix(currentTick);
    mix(rng.state);
    mix(matchStatus.index);
    mix(team0Faction.index);
    mix(team1Faction.index);
    for (var t = 0; t < 2; t++) {
      mix(teamMinerals[t]);
      mix(teamPluggedCrystals[t]);
      mix(teamSupplyUsed[t]);
      mix(teamSupplyCap[t]);
      mix(teamUltimateReactorBuilt[t]);
      mix(teamCitadelTempleConsumed[t]);
      mix(_aiLastCrystalPlugTick[t]);
      mix(_aiWavesSent[t]);
      mix(_aiProvoked[t]);
    }
    for (var m = 0; m < maxHomingIcbms; m++) {
      if (icbmActive[m] == 0) continue;
      mix(icbmKind[m]);
      mix(icbmTeam[m]);
      mix(icbmSpecIndex[m]);
      mix(icbmXRaw[m]);
      mix(icbmYRaw[m]);
      mix(icbmTargetEntityId[m]);
      mix(icbmFlightTick[m]);
    }
    mix(abilityCraterCount);
    for (var c = 0; c < maxAbilityCraters; c++) {
      if (abilityCraterActive[c] == 0) continue;
      mix(abilityCraterTeam[c]);
      mix(abilityCraterFaction[c]);
      mix(abilityCraterXRaw[c]);
      mix(abilityCraterYRaw[c]);
      mix(abilityCraterRadiusMilli[c]);
      mix(abilityCraterTickCreated[c]);
      mix(abilityCraterVariant[c]);
    }
    for (var t = 0; t < 3; t++) {
      mix(lastHeroAbilityVariantByTeam[t]);
    }
    mix(nuclearCraterCount);
    for (var c = 0; c < maxNuclearCraters; c++) {
      if (nuclearCraterActive[c] == 0) continue;
      mix(nuclearCraterTeam[c]);
      mix(nuclearCraterFaction[c]);
      mix(nuclearCraterXRaw[c]);
      mix(nuclearCraterYRaw[c]);
      mix(nuclearCraterRadiusMilli[c]);
      mix(nuclearCraterTickCreated[c]);
    }
    for (var i = 0; i <= _activeHighWater; i++) {
      if (active[i] == 0) continue;
      mix(entityIds[i]);
      mix(specIndices[i]);
      mix(teamIds[i]);
      mix(posXRaw[i]);
      mix(posYRaw[i]);
      mix(hp[i]);
      mix(shield[i]);
      mix(orders[i]);
      mix(heroMounted[i]);
      mix(heroUltimateEquipped[i]);
      mix(equippedWeaponSpecIndex[i]);
      mix(underConstruction[i]);
      mix(constructionStarted[i]);
      mix(activeBuildersOnSlot[i]);
      mix(abandonedConstructionTicks[i]);
      mix(constructionTicksLeft[i]);
      mix(cooldownTicks[i]);
      mix(abilityCooldownLeft[i]);
      mix(weaponLockMode[i]);
      mix(weaponLockTicksLeft[i]);
      mix(weaponCloseCooldownTicks[i]);
      mix(troopAbilityCd0[i]);
      mix(troopAbilityCd1[i]);
      mix(troopAbilityCd2[i]);
      mix(troopFireBuffTicks[i]);
      mix(troopSpeedBuffTicks[i]);
      mix(producingSpecIndex[i]);
      mix(productionTicksLeft[i]);
      mix(prodQueueCount[i]);
      mix(resourceRemaining[i]);
    }
    return hash;
  }
}
