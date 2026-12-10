import 'dart:convert';

enum FactionId {
  solarHuman,
  axiomMachine,
  chromeCyborg,
  astralAlien,
  gaiaMonster,
  phageVirus,
  neutral;

  static const List<FactionId> playable = <FactionId>[
    FactionId.solarHuman,
    FactionId.axiomMachine,
    FactionId.chromeCyborg,
    FactionId.astralAlien,
    FactionId.gaiaMonster,
    FactionId.phageVirus,
  ];

  bool get isPlayable => this != FactionId.neutral;

  static FactionId fromString(String value) {
    switch (value) {
      case 'vanguard':
        return FactionId.solarHuman;
      case 'synapse':
        return FactionId.phageVirus;
    }
    return FactionId.values.firstWhere(
      (e) => e.name == value,
      orElse: () => throw FormatException('Invalid FactionId: $value'),
    );
  }
}

enum ObjectCategory {
  commander,
  harvester,
  mount,
  monster,
  machine,
  aircraft,
  ultimateWeapon,
  structure,
  resourceNode,
  projectile,
  obstacle;

  static ObjectCategory fromString(String value) {
    switch (value) {
      case 'infantry':
        return ObjectCategory.monster;
      case 'armoredVehicle':
        return ObjectCategory.machine;
      case 'airUnit':
        return ObjectCategory.aircraft;
    }
    return ObjectCategory.values.firstWhere(
      (e) => e.name == value,
      orElse: () => throw FormatException('Invalid ObjectCategory: $value'),
    );
  }
}

class FactionSpec {
  final FactionId id;
  final String name;
  final String classTitle;
  final String speciesArchetype;
  final String motto;
  final String primaryColorHex;
  final String accentColorHex;
  final String summary;
  final String purposeSummary;
  final String battleCryPtBr;
  final double voicePitch;
  final double voiceRate;
  final String heroSpecId;
  final String baseSpecId;
  final String reactorSpecId;
  final String crystalSpecId;
  final String builderSpecId;
  final String mountSpecId;
  final String monsterSpecId;
  final String machineSpecId;
  final String aircraftSpecId;
  final String tacticalWeaponSpecId;
  final String ultimateWeaponSpecId;
  final String barracksSpecId;
  final String factorySpecId;
  final String hangarSpecId;
  final String vanguardSpecId;
  final String vehicleSpecId;
  final String eliteSpecId;
  final String wallSpecId;
  final String siegeArtillerySpecId;
  final String ultimateReactorSpecId;
  final String apexDragonASpecId;
  final String apexDragonBSpecId;

  const FactionSpec({
    required this.id,
    required this.name,
    required this.classTitle,
    required this.speciesArchetype,
    required this.motto,
    required this.primaryColorHex,
    required this.accentColorHex,
    required this.summary,
    required this.purposeSummary,
    this.battleCryPtBr = '',
    this.voicePitch = 1.0,
    this.voiceRate = 1.0,
    this.heroSpecId = '',
    this.baseSpecId = '',
    this.reactorSpecId = '',
    this.crystalSpecId = '',
    this.builderSpecId = '',
    this.mountSpecId = '',
    this.monsterSpecId = '',
    this.machineSpecId = '',
    this.aircraftSpecId = '',
    this.tacticalWeaponSpecId = '',
    this.ultimateWeaponSpecId = '',
    this.barracksSpecId = '',
    this.factorySpecId = '',
    this.hangarSpecId = '',
    this.vanguardSpecId = '',
    this.vehicleSpecId = '',
    this.eliteSpecId = '',
    this.wallSpecId = '',
    this.siegeArtillerySpecId = '',
    this.ultimateReactorSpecId = '',
    this.apexDragonASpecId = '',
    this.apexDragonBSpecId = '',
  });

  /// Canonical ordered list of all buildable structures & weapons for this Sovereign (`10` in v6.0.0).
  List<String> get allBuildableStructureIds => <String>[
        crystalSpecId,
        baseSpecId,
        reactorSpecId,
        tacticalWeaponSpecId,
        if (wallSpecId.isNotEmpty) wallSpecId,
        if (barracksSpecId.isNotEmpty) barracksSpecId,
        if (factorySpecId.isNotEmpty) factorySpecId,
        if (hangarSpecId.isNotEmpty) hangarSpecId,
        if (siegeArtillerySpecId.isNotEmpty) siegeArtillerySpecId,
        if (ultimateReactorSpecId.isNotEmpty) ultimateReactorSpecId,
      ];

  /// Canonical ordered list of Special Invocations exclusively forged by the Main Sovereign (`v6.3.0+41`):
  /// strictly the **2 Unique Apex Flying Dragons** (`spc_*`) + **1 Unique Supreme Relic** (`ult_*`).
  List<String> get sovereignSpecialTroopIds => <String>[
        if (apexDragonASpecId.isNotEmpty) apexDragonASpecId,
        if (apexDragonBSpecId.isNotEmpty) apexDragonBSpecId,
        if (ultimateWeaponSpecId.isNotEmpty) ultimateWeaponSpecId,
      ];

  /// Canonical ordered list of all trainable troops, dragons & relics in this Sovereign's arsenal (`11` in v6.0.0).
  List<String> get allTrainableArsenalIds => <String>[
        mountSpecId,
        builderSpecId,
        monsterSpecId,
        if (vanguardSpecId.isNotEmpty) vanguardSpecId,
        machineSpecId,
        if (vehicleSpecId.isNotEmpty) vehicleSpecId,
        aircraftSpecId,
        if (eliteSpecId.isNotEmpty) eliteSpecId,
        if (apexDragonASpecId.isNotEmpty) apexDragonASpecId,
        if (apexDragonBSpecId.isNotEmpty) apexDragonBSpecId,
        ultimateWeaponSpecId,
      ];

  factory FactionSpec.fromJson(Map<String, dynamic> json) {
    return FactionSpec(
      id: FactionId.fromString(json['id'] as String),
      name: json['name'] as String,
      classTitle: (json['classTitle'] as String?) ?? (json['name'] as String),
      speciesArchetype: (json['speciesArchetype'] as String?) ?? '',
      motto: json['motto'] as String,
      primaryColorHex: json['primaryColorHex'] as String,
      accentColorHex: json['accentColorHex'] as String,
      summary: json['summary'] as String,
      purposeSummary:
          (json['purposeSummary'] as String?) ?? (json['summary'] as String),
      battleCryPtBr: (json['battleCryPtBr'] as String?) ?? '',
      voicePitch: (json['voicePitch'] as num?)?.toDouble() ?? 1.0,
      voiceRate: (json['voiceRate'] as num?)?.toDouble() ?? 1.0,
      heroSpecId: (json['heroSpecId'] as String?) ?? '',
      baseSpecId: (json['baseSpecId'] as String?) ?? '',
      reactorSpecId: (json['reactorSpecId'] as String?) ?? '',
      crystalSpecId: (json['crystalSpecId'] as String?) ?? '',
      builderSpecId: (json['builderSpecId'] as String?) ?? '',
      mountSpecId: (json['mountSpecId'] as String?) ?? '',
      monsterSpecId: (json['monsterSpecId'] as String?) ?? '',
      machineSpecId: (json['machineSpecId'] as String?) ?? '',
      aircraftSpecId: (json['aircraftSpecId'] as String?) ?? '',
      tacticalWeaponSpecId: (json['tacticalWeaponSpecId'] as String?) ?? '',
      ultimateWeaponSpecId: (json['ultimateWeaponSpecId'] as String?) ?? '',
      barracksSpecId: (json['barracksSpecId'] as String?) ?? '',
      factorySpecId: (json['factorySpecId'] as String?) ?? '',
      hangarSpecId: (json['hangarSpecId'] as String?) ?? '',
      vanguardSpecId: (json['vanguardSpecId'] as String?) ?? '',
      vehicleSpecId: (json['vehicleSpecId'] as String?) ?? '',
      eliteSpecId: (json['eliteSpecId'] as String?) ?? '',
      wallSpecId: (json['wallSpecId'] as String?) ?? '',
      siegeArtillerySpecId: (json['siegeArtillerySpecId'] as String?) ?? '',
      ultimateReactorSpecId: (json['ultimateReactorSpecId'] as String?) ?? '',
      apexDragonASpecId: (json['apexDragonASpecId'] as String?) ?? '',
      apexDragonBSpecId: (json['apexDragonBSpecId'] as String?) ?? '',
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
  final int manaCost;
  final int requiredCrystals;
  final int manaPerSec;
  final bool isEnergyCrystal;
  final bool isMainBase;
  final bool isWall;
  final bool isFlyingUnit;
  final bool autoAttack;
  final bool maxOnePerTeam;
  final bool isSubterraneanEmergence;
  final bool isBimodalArtillery;
  final int closeDefenseRangeMilliCells;
  final int closeDefenseDamage;
  final int closeDefenseSplashMilliCells;
  final int closeDefenseLockTicks;
  final int closeDefenseCooldownTicks;
  final int longRangeMinMilliCells;
  final int longRangeLockTicks;
  final int craterRadiusMilliCells;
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
  final String? passiveName;
  final String? passiveSummary;
  final String? battleCryPtBr;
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
    required this.manaCost,
    this.requiredCrystals = 0,
    this.manaPerSec = 0,
    this.isEnergyCrystal = false,
    this.isMainBase = false,
    this.isWall = false,
    this.isFlyingUnit = false,
    this.autoAttack = true,
    this.maxOnePerTeam = false,
    this.isSubterraneanEmergence = false,
    this.isBimodalArtillery = false,
    this.closeDefenseRangeMilliCells = 0,
    this.closeDefenseDamage = 0,
    this.closeDefenseSplashMilliCells = 0,
    this.closeDefenseLockTicks = 0,
    this.closeDefenseCooldownTicks = 0,
    this.longRangeMinMilliCells = 0,
    this.longRangeLockTicks = 0,
    this.craterRadiusMilliCells = 0,
    required this.supplyCost,
    required this.supplyProvided,
    required this.buildTicks,
    this.harvestCapacity = 0,
    this.resourceYield = 0,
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
    this.passiveName,
    this.passiveSummary,
    this.battleCryPtBr,
    required this.businessRuleRefs,
  });

  /// Legacy compatibility getters mapped cleanly to Mana economy.
  int get mineralCost => manaCost;
  int get plasmaCost => 0;

  bool get isMobile => moveSpeedMilliCellsPerSec > 0;
  bool get isFlying => isFlyingUnit;
  bool get canAttack => attackDamage > 0 && attackCooldownTicks > 0;
  bool get isStructure => category == ObjectCategory.structure;
  bool get isDefensiveWall => isWall || id.startsWith('wal_');
  bool get isSovereignSpecialTroop => isApexDragon || isUltimateWeapon;

  /// Concise overhead tactical nameplate stripping parenthetical subtitle suffixes (`O(1)`).
  String get shortDisplayName {
    final paren = name.indexOf(' (');
    final base = paren > 0 ? name.substring(0, paren).trim() : name.trim();
    return base.length > 26 ? '${base.substring(0, 25).trimRight()}…' : base;
  }

  bool get isUltimateReactor =>
      isStructure && (maxOnePerTeam || isSubterraneanEmergence);
  bool get isApexDragon =>
      id == 'spc_solar_draco_eclipse' ||
      id == 'spc_solar_draco_solaris' ||
      id == 'spc_axiom_ouroboros_drake' ||
      id == 'spc_axiom_kronos_archon' ||
      id == 'spc_cyborg_helheim_wyvern' ||
      id == 'spc_cyborg_surtur_behemoth' ||
      id == 'spc_alien_nebula_dragon' ||
      id == 'spc_alien_quasar_serpent' ||
      id == 'spc_gaia_ignis_dragon' ||
      id == 'spc_gaia_abyssal_drake' ||
      id == 'spc_virus_necro_drake' ||
      id == 'spc_virus_virome_dragon';
  bool get isRedLaserDragon =>
      id == 'spc_solar_draco_eclipse' ||
      id == 'spc_axiom_ouroboros_drake' ||
      id == 'spc_cyborg_helheim_wyvern' ||
      id == 'spc_alien_nebula_dragon' ||
      id == 'spc_gaia_ignis_dragon' ||
      id == 'spc_virus_necro_drake';
  bool get isQuasarMeteorDragon =>
      id == 'spc_solar_draco_solaris' ||
      id == 'spc_axiom_kronos_archon' ||
      id == 'spc_cyborg_surtur_behemoth' ||
      id == 'spc_alien_quasar_serpent' ||
      id == 'spc_gaia_abyssal_drake' ||
      id == 'spc_virus_virome_dragon';
  bool get isCommander => category == ObjectCategory.commander;
  bool get isHarvester => category == ObjectCategory.harvester;
  bool get isBuilder => buildsIds.isNotEmpty;
  bool get isMount => category == ObjectCategory.mount;
  bool get isMonster => category == ObjectCategory.monster;
  bool get isMachine => category == ObjectCategory.machine;
  bool get isAircraft => category == ObjectCategory.aircraft;
  bool get isUltimateWeapon => category == ObjectCategory.ultimateWeapon;
  bool get isResource => category == ObjectCategory.resourceNode;
  bool get isObstacle => category == ObjectCategory.obstacle;
  bool get isDestructibleObstacle =>
      isObstacle && id != 'obs_crystal_water';
  bool get hasActiveAbility =>
      abilityId != null && abilityCooldownTicks > 0 && abilityPower > 0;

  /// `O(1)` locomotion classification for armored caterpillar tanks & `30s` ground tread trails.
  /// Excludes bipedal mechs (`mac_cyborg`), 6-leg walkers (`mac_axiom`), tripods (`mac_alien`),
  /// and 4-leg organic mortars (`mac_gaia`).
  bool get hasTankTreads =>
      !isFlying &&
      (id == 'mac_solar' || id == 'veh_axiom' || id == 'mac_virus');

  /// `O(1)` classification for multi-wheel / gyro-wheel / bio-wheel ground vehicles & constructors.
  /// Excludes legged mounts (`mnt_cyborg` Fenrir-V8 cyber-wolf) and hovering units.
  bool get hasRotatingWheels =>
      !isFlying &&
      (id == 'bld_solar' ||
          id == 'bld_cyborg' ||
          id == 'veh_solar' ||
          id == 'veh_cyborg' ||
          id == 'veh_alien' ||
          id == 'veh_gaia' ||
          id == 'veh_virus');

  /// `O(1)` exact axle pair count for wheeled ground troops (`3` = 6×6, `4` = 8×8, `2` = 4×4 gyro).
  int get wheelAxleCount {
    if (isFlying) return 0;
    return switch (id) {
      'bld_solar' || 'veh_solar' || 'veh_gaia' || 'veh_virus' => 3,
      'bld_cyborg' || 'veh_cyborg' => 4,
      'veh_alien' => 2,
      _ => 0,
    };
  }

  /// True for every tank or wheeled troop across all 6 Sovereigns that leaves a `30s` trail.
  bool get leavesGroundWheelTrail => hasTankTreads || hasRotatingWheels;

  /// True for mechanical machines, tanks, walkers, and fighter aircraft that violently
  /// disassemble & explode with explosion SFX on death (`0 HP`).
  bool get isMechanicalExplosiveUnit =>
      faction == FactionId.axiomMachine ||
      isMachine ||
      isAircraft ||
      id == 'bld_solar' ||
      id == 'bld_cyborg' ||
      id == 'mnt_cyborg' ||
      id.startsWith('veh_');

  /// True if this unit leaves biological/synthetic blood (false for `axiomMachine` & unmanned tanks).
  bool get leavesBloodOnDeath {
    if (faction == FactionId.axiomMachine) return false;
    if (faction == FactionId.neutral) return false;
    if (isStructure || isObstacle || isResource || isUltimateWeapon) {
      return false;
    }
    if (faction == FactionId.solarHuman &&
        (isMachine || isAircraft || id == 'bld_solar' || id == 'veh_solar')) {
      return false;
    }
    return true;
  }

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
      sightRangeMilliCells: (json['sightRangeMilliCells'] as int?) ?? 4500,
      collisionRadiusMilliCells:
          (json['collisionRadiusMilliCells'] as int?) ?? 450,
      manaCost:
          (json['manaCost'] as int?) ?? (json['mineralCost'] as int?) ?? 0,
      requiredCrystals: (json['requiredCrystals'] as int?) ?? 0,
      manaPerSec: (json['manaPerSec'] as int?) ?? 0,
      isEnergyCrystal: (json['isEnergyCrystal'] as bool?) ?? false,
      isMainBase: (json['isMainBase'] as bool?) ?? false,
      isWall: (json['isWall'] as bool?) ?? id.startsWith('wal_'),
      isFlyingUnit: (json['isFlying'] as bool?) ?? false,
      autoAttack: (json['autoAttack'] as bool?) ?? true,
      maxOnePerTeam: (json['maxOnePerTeam'] as bool?) ?? false,
      isSubterraneanEmergence:
          (json['isSubterraneanEmergence'] as bool?) ?? false,
      isBimodalArtillery: (json['isBimodalArtillery'] as bool?) ?? false,
      closeDefenseRangeMilliCells:
          (json['closeDefenseRangeMilliCells'] as int?) ?? 0,
      closeDefenseDamage: (json['closeDefenseDamage'] as int?) ?? 0,
      closeDefenseSplashMilliCells:
          (json['closeDefenseSplashMilliCells'] as int?) ?? 0,
      closeDefenseLockTicks: (json['closeDefenseLockTicks'] as int?) ?? 0,
      closeDefenseCooldownTicks:
          (json['closeDefenseCooldownTicks'] as int?) ?? 0,
      longRangeMinMilliCells: (json['longRangeMinMilliCells'] as int?) ?? 0,
      longRangeLockTicks: (json['longRangeLockTicks'] as int?) ?? 0,
      craterRadiusMilliCells: (json['craterRadiusMilliCells'] as int?) ?? 0,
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
      passiveName: json['passiveName'] as String?,
      passiveSummary: json['passiveSummary'] as String?,
      battleCryPtBr: json['battleCryPtBr'] as String?,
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
  final Map<FactionId, FactionSpec> _factionById;
  final int checksum;

  GameCatalog._({
    required this.schemaVersion,
    required this.factions,
    required this.objects,
    required this._indexById,
    required this._factionById,
    required this.checksum,
  });

  String get checksumHex =>
      checksum.toUnsigned(32).toRadixString(16).padLeft(8, '0');

  List<FactionSpec> get playableFactions =>
      factions.where((f) => f.id.isPlayable).toList(growable: false);

  FactionSpec factionById(FactionId id) {
    final f = _factionById[id];
    if (f == null) {
      throw ArgumentError('Unknown FactionSpec for: $id');
    }
    return f;
  }

  int indexOfId(String id) {
    final idx = _indexById[id];
    if (idx == null) {
      throw ArgumentError('Unknown GameObjectSpec id: $id');
    }
    return idx;
  }

  bool containsId(String id) => _indexById.containsKey(id);

  GameObjectSpec? tryById(String id) {
    final idx = _indexById[id];
    return idx == null ? null : objects[idx];
  }

  GameObjectSpec byId(String id) => objects[indexOfId(id)];

  GameObjectSpec byIndex(int index) => objects[index];

  factory GameCatalog.fromJsonString(String rawJson) {
    final decoded = jsonDecode(rawJson) as Map<String, dynamic>;
    final schemaVersion = decoded['schemaVersion'] as String? ?? '4.0.0';
    final factionsRaw = decoded['factions'] as List<dynamic>? ?? const [];
    final objectsRaw = decoded['objects'] as List<dynamic>? ?? const [];

    final factions = factionsRaw
        .map((e) => FactionSpec.fromJson(e as Map<String, dynamic>))
        .toList(growable: false);
    final factionById = <FactionId, FactionSpec>{
      for (final f in factions) f.id: f,
    };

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

    // Validate all cross-references across objects & factions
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

    for (final f in factions) {
      if (!f.id.isPlayable) continue;
      for (final ref in <String>[
        f.heroSpecId,
        f.baseSpecId,
        f.reactorSpecId,
        f.crystalSpecId,
        f.builderSpecId,
        f.mountSpecId,
        f.monsterSpecId,
        f.machineSpecId,
        f.aircraftSpecId,
        f.tacticalWeaponSpecId,
        f.ultimateWeaponSpecId,
        if (f.barracksSpecId.isNotEmpty) f.barracksSpecId,
        if (f.factorySpecId.isNotEmpty) f.factorySpecId,
        if (f.hangarSpecId.isNotEmpty) f.hangarSpecId,
        if (f.vanguardSpecId.isNotEmpty) f.vanguardSpecId,
        if (f.vehicleSpecId.isNotEmpty) f.vehicleSpecId,
        if (f.eliteSpecId.isNotEmpty) f.eliteSpecId,
        if (f.wallSpecId.isNotEmpty) f.wallSpecId,
        if (f.siegeArtillerySpecId.isNotEmpty) f.siegeArtillerySpecId,
        if (f.ultimateReactorSpecId.isNotEmpty) f.ultimateReactorSpecId,
        if (f.apexDragonASpecId.isNotEmpty) f.apexDragonASpecId,
        if (f.apexDragonBSpecId.isNotEmpty) f.apexDragonBSpecId,
      ]) {
        if (ref.isEmpty || !indexById.containsKey(ref)) {
          throw FormatException(
            'Faction ${f.id.name} references missing entity id: "$ref"',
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
      mixInt(o.manaCost);
      mixInt(o.requiredCrystals);
      mixInt(o.manaPerSec);
      mixInt(o.buildTicks);
      mixInt(o.abilityCooldownTicks);
      mixInt(o.abilityPower);
    }

    return GameCatalog._(
      schemaVersion: schemaVersion,
      factions: List.unmodifiable(factions),
      objects: List.unmodifiable(objects),
      indexById: Map.unmodifiable(indexById),
      factionById: Map.unmodifiable(factionById),
      checksum: hash,
    );
  }
}
