import 'dart:convert';

enum FactionId {
  vanguard,
  synapse,
  neutral;

  static FactionId fromString(String value) {
    return FactionId.values.firstWhere(
      (e) => e.name == value,
      orElse: () => throw FormatException('Invalid FactionId: $value'),
    );
  }
}

enum ObjectCategory {
  commander,
  harvester,
  infantry,
  armoredVehicle,
  airUnit,
  structure,
  resourceNode,
  projectile,
  obstacle;

  static ObjectCategory fromString(String value) {
    return ObjectCategory.values.firstWhere(
      (e) => e.name == value,
      orElse: () => throw FormatException('Invalid ObjectCategory: $value'),
    );
  }
}

class FactionSpec {
  final FactionId id;
  final String name;
  final String motto;
  final String primaryColorHex;
  final String accentColorHex;
  final String summary;

  const FactionSpec({
    required this.id,
    required this.name,
    required this.motto,
    required this.primaryColorHex,
    required this.accentColorHex,
    required this.summary,
  });

  factory FactionSpec.fromJson(Map<String, dynamic> json) {
    return FactionSpec(
      id: FactionId.fromString(json['id'] as String),
      name: json['name'] as String,
      motto: json['motto'] as String,
      primaryColorHex: json['primaryColorHex'] as String,
      accentColorHex: json['accentColorHex'] as String,
      summary: json['summary'] as String,
    );
  }
}

class GameObjectSpec {
  final String id;
  final String name;
  final FactionId faction;
  final ObjectCategory category;
  final String roleSummary;
  final int maxHp;
  final int maxShield;
  final int armor;
  final int moveSpeedMilliCellsPerSec;
  final int attackDamage;
  final int attackRangeMilliCells;
  final int attackCooldownTicks;
  final int splashRadiusMilliCells;
  final int sightRangeMilliCells;
  final int collisionRadiusMilliCells;
  final int mineralCost;
  final int plasmaCost;
  final int supplyCost;
  final int supplyProvided;
  final int buildTicks;
  final int harvestCapacity;
  final int resourceYield;
  final bool isResourceDropoff;
  final String? requiresTechId;
  final String? projectileId;
  final List<String> producesIds;
  final List<String> buildsIds;
  final String? abilityId;
  final String? abilityName;
  final String? abilitySummary;
  final int abilityCooldownTicks;
  final int abilityRadiusMilliCells;
  final int abilityPower;
  final List<String> businessRuleRefs;

  const GameObjectSpec({
    required this.id,
    required this.name,
    required this.faction,
    required this.category,
    required this.roleSummary,
    required this.maxHp,
    required this.maxShield,
    required this.armor,
    required this.moveSpeedMilliCellsPerSec,
    required this.attackDamage,
    required this.attackRangeMilliCells,
    required this.attackCooldownTicks,
    this.splashRadiusMilliCells = 0,
    required this.sightRangeMilliCells,
    required this.collisionRadiusMilliCells,
    required this.mineralCost,
    required this.plasmaCost,
    required this.supplyCost,
    required this.supplyProvided,
    required this.buildTicks,
    required this.harvestCapacity,
    required this.resourceYield,
    this.isResourceDropoff = false,
    this.requiresTechId,
    required this.projectileId,
    required this.producesIds,
    this.buildsIds = const <String>[],
    this.abilityId,
    this.abilityName,
    this.abilitySummary,
    this.abilityCooldownTicks = 0,
    this.abilityRadiusMilliCells = 0,
    this.abilityPower = 0,
    required this.businessRuleRefs,
  });

  bool get isMobile => moveSpeedMilliCellsPerSec > 0;
  bool get isFlying => category == ObjectCategory.airUnit;
  bool get canAttack => attackDamage > 0 && attackCooldownTicks > 0;
  bool get isStructure => category == ObjectCategory.structure;
  bool get isHarvester => category == ObjectCategory.harvester;
  bool get isResource => category == ObjectCategory.resourceNode;
  bool get isObstacle => category == ObjectCategory.obstacle;
  bool get hasActiveAbility =>
      abilityId != null && abilityCooldownTicks > 0 && abilityPower > 0;

  factory GameObjectSpec.fromJson(Map<String, dynamic> json) {
    final id = json['id'] as String?;
    if (id == null || id.trim().isEmpty) {
      throw const FormatException('GameObjectSpec requires non-empty id.');
    }
    return GameObjectSpec(
      id: id,
      name: json['name'] as String,
      faction: FactionId.fromString(json['faction'] as String),
      category: ObjectCategory.fromString(json['category'] as String),
      roleSummary: json['roleSummary'] as String,
      maxHp: json['maxHp'] as int,
      maxShield: (json['maxShield'] as int?) ?? 0,
      armor: (json['armor'] as int?) ?? 0,
      moveSpeedMilliCellsPerSec:
          (json['moveSpeedMilliCellsPerSec'] as int?) ?? 0,
      attackDamage: (json['attackDamage'] as int?) ?? 0,
      attackRangeMilliCells: (json['attackRangeMilliCells'] as int?) ?? 0,
      attackCooldownTicks: (json['attackCooldownTicks'] as int?) ?? 0,
      splashRadiusMilliCells: (json['splashRadiusMilliCells'] as int?) ?? 0,
      sightRangeMilliCells: (json['sightRangeMilliCells'] as int?) ?? 4000,
      collisionRadiusMilliCells:
          (json['collisionRadiusMilliCells'] as int?) ?? 400,
      mineralCost: (json['mineralCost'] as int?) ?? 0,
      plasmaCost: (json['plasmaCost'] as int?) ?? 0,
      supplyCost: (json['supplyCost'] as int?) ?? 0,
      supplyProvided: (json['supplyProvided'] as int?) ?? 0,
      buildTicks: (json['buildTicks'] as int?) ?? 0,
      harvestCapacity: (json['harvestCapacity'] as int?) ?? 0,
      resourceYield: (json['resourceYield'] as int?) ?? 0,
      isResourceDropoff: (json['isResourceDropoff'] as bool?) ?? false,
      requiresTechId: json['requiresTechId'] as String?,
      projectileId: json['projectileId'] as String?,
      producesIds: ((json['producesIds'] as List<dynamic>?) ?? const [])
          .map((e) => e as String)
          .toList(growable: false),
      buildsIds: ((json['buildsIds'] as List<dynamic>?) ?? const [])
          .map((e) => e as String)
          .toList(growable: false),
      abilityId: json['abilityId'] as String?,
      abilityName: json['abilityName'] as String?,
      abilitySummary: json['abilitySummary'] as String?,
      abilityCooldownTicks: (json['abilityCooldownTicks'] as int?) ?? 0,
      abilityRadiusMilliCells: (json['abilityRadiusMilliCells'] as int?) ?? 0,
      abilityPower: (json['abilityPower'] as int?) ?? 0,
      businessRuleRefs:
          ((json['businessRuleRefs'] as List<dynamic>?) ?? const [])
              .map((e) => e as String)
              .toList(growable: false),
    );
  }
}

class GameCatalog {
  final String schemaVersion;
  final List<FactionSpec> factions;
  final List<GameObjectSpec> objects;
  final Map<String, int> _indexById;
  final int checksum;

  GameCatalog._({
    required this.schemaVersion,
    required this.factions,
    required this.objects,
    required this._indexById,
    required this.checksum,
  });

  String get checksumHex =>
      checksum.toUnsigned(32).toRadixString(16).padLeft(8, '0');

  int indexOfId(String id) {
    final idx = _indexById[id];
    if (idx == null) {
      throw ArgumentError('Unknown GameObjectSpec id: $id');
    }
    return idx;
  }

  GameObjectSpec byId(String id) => objects[indexOfId(id)];

  GameObjectSpec byIndex(int index) => objects[index];

  factory GameCatalog.fromJsonString(String rawJson) {
    final decoded = jsonDecode(rawJson) as Map<String, dynamic>;
    final schemaVersion = decoded['schemaVersion'] as String? ?? '1.0.0';
    final factionsRaw = decoded['factions'] as List<dynamic>? ?? const [];
    final objectsRaw = decoded['objects'] as List<dynamic>? ?? const [];

    final factions = factionsRaw
        .map((e) => FactionSpec.fromJson(e as Map<String, dynamic>))
        .toList(growable: false);

    final objects = <GameObjectSpec>[];
    final indexById = <String, int>{};

    for (var i = 0; i < objectsRaw.length; i++) {
      final spec =
          GameObjectSpec.fromJson(objectsRaw[i] as Map<String, dynamic>);
      if (indexById.containsKey(spec.id)) {
        throw FormatException('Duplicate GameObjectSpec id: ${spec.id}');
      }
      indexById[spec.id] = i;
      objects.add(spec);
    }

    // Validate cross-references (projectiles, production lists, tech deps, buildable structures)
    for (final spec in objects) {
      if (spec.projectileId != null &&
          !indexById.containsKey(spec.projectileId)) {
        throw FormatException(
          'Spec ${spec.id} references missing projectile ${spec.projectileId}',
        );
      }
      if (spec.requiresTechId != null &&
          !indexById.containsKey(spec.requiresTechId)) {
        throw FormatException(
          'Spec ${spec.id} references missing tech dependency ${spec.requiresTechId}',
        );
      }
      for (final prodId in spec.producesIds) {
        if (!indexById.containsKey(prodId)) {
          throw FormatException(
            'Spec ${spec.id} references missing producible object $prodId',
          );
        }
      }
      for (final buildId in spec.buildsIds) {
        if (!indexById.containsKey(buildId)) {
          throw FormatException(
            'Spec ${spec.id} references missing buildable structure $buildId',
          );
        }
      }
    }

    // Compute deterministic FNV-1a 32-bit checksum over canonical attributes
    int hash = 0x811C9DC5;
    void mixInt(int v) {
      for (var shift = 0; shift < 32; shift += 8) {
        hash ^= (v >> shift) & 0xFF;
        hash = (hash * 0x01000193) & 0xFFFFFFFF;
      }
    }

    void mixString(String s) {
      for (final codeUnit in s.codeUnits) {
        mixInt(codeUnit);
      }
    }

    mixString(schemaVersion);
    for (final o in objects) {
      mixString(o.id);
      mixInt(o.maxHp);
      mixInt(o.maxShield);
      mixInt(o.armor);
      mixInt(o.moveSpeedMilliCellsPerSec);
      mixInt(o.attackDamage);
      mixInt(o.attackRangeMilliCells);
      mixInt(o.attackCooldownTicks);
      mixInt(o.splashRadiusMilliCells);
      mixInt(o.mineralCost);
      mixInt(o.plasmaCost);
      mixInt(o.buildTicks);
      mixInt(o.abilityCooldownTicks);
      mixInt(o.abilityPower);
    }

    return GameCatalog._(
      schemaVersion: schemaVersion,
      factions: factions,
      objects: List.unmodifiable(objects),
      indexById: Map.unmodifiable(indexById),
      checksum: hash,
    );
  }
}
