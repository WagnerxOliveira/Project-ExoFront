import '../catalog/game_object_spec.dart';

/// Strategic AI difficulty tiers for TERRAVEIN: SOVEREIGNS OF 3021.
/// Recalibrated in v5.0.0 to eliminate unfair early rushes and deliver organic 3-phase pacing:
///   1. Foundation Pact (`currentTick < peaceGraceTicks`)
///   2. Central Sanctuary Contest (`peaceGraceTicks <= currentTick < totalWarTick`)
///   3. Sovereign War (`currentTick >= totalWarTick`)
enum AiDifficulty {
  pacifistSandbox(
    id: 'pacifist_sandbox',
    tierTag: 'FÁCIL',
    creativeName: 'Aprendiz do Vale',
    label: 'Fácil — Aprendiz do Vale',
    description:
        'Modo mais fácil e simples de jogar: IA pacífica e gentil que jamais faz ataques surpresa, ideal para aprender, cercar sua base e vencer no seu ritmo.',
    aiDecisionIntervalTicks: 140,
    waveIntervalTicks: 4800,
    minWaveSize: 99,
    startingBonusMinerals: 0,
    startingBonusPlasma: 0,
    peaceGraceTicks: 9999999,
    totalWarTick: 9999999,
    aiCrystalCooldownTicks: 1800,
    maxDesiredCrystals: 1,
    supplyFloor: 4,
    supplyAllowanceOverPlayer: 2,
    heroJoinsEarlyWaves: false,
  ),
  recruit(
    id: 'recruit',
    tierTag: 'NORMAL',
    creativeName: 'Sentinela das Veias',
    label: 'Normal — Sentinela das Veias',
    description:
        'Equilíbrio tático recomendado: 180s de Pacto de Fundação, disputa justa de Cristais e teto adaptativo de tropas.',
    aiDecisionIntervalTicks: 90,
    waveIntervalTicks: 1640,
    minWaveSize: 3,
    startingBonusMinerals: 0,
    startingBonusPlasma: 0,
    peaceGraceTicks: 3600, // 180s at 20Hz
    totalWarTick: 7000, // 350s at 20Hz (calibrated for 512x336 mega-continent)
    aiCrystalCooldownTicks: 1200, // 60s between plugs
    maxDesiredCrystals: 4,
    supplyFloor: 8,
    supplyAllowanceOverPlayer: 6,
    heroJoinsEarlyWaves: false,
  ),
  veteran(
    id: 'veteran',
    tierTag: 'DIFÍCIL',
    creativeName: 'Estrategista Soberano',
    label: 'Difícil — Estrategista Soberano',
    description:
        'IA tática coordenada com 105s de preparação, disputa ativa de Santuários centrais e exércitos multi-tier.',
    aiDecisionIntervalTicks: 50,
    waveIntervalTicks: 1120,
    minWaveSize: 5,
    startingBonusMinerals: 0,
    startingBonusPlasma: 0,
    peaceGraceTicks: 2100, // 105s at 20Hz
    totalWarTick: 4500, // 225s at 20Hz (calibrated for 512x336 mega-continent)
    aiCrystalCooldownTicks: 720, // 36s
    maxDesiredCrystals: 6,
    supplyFloor: 0,
    supplyAllowanceOverPlayer: -1, // uncapped
    heroJoinsEarlyWaves: false,
  ),
  archon(
    id: 'archon',
    tierTag: 'EXTREMO',
    creativeName: 'Arconte da Singularidade',
    label: 'Extremo — Arconte da Singularidade',
    description:
        'Desafio máximo para mestres de RTS: 55s de abertura, macro implacável, disputa feroz das Veias e Arma Suprema.',
    aiDecisionIntervalTicks: 24,
    waveIntervalTicks: 740,
    minWaveSize: 6,
    startingBonusMinerals: 120,
    startingBonusPlasma: 0,
    peaceGraceTicks: 1100, // 55s at 20Hz
    totalWarTick: 2400, // 120s at 20Hz (calibrated for 512x336 mega-continent)
    aiCrystalCooldownTicks: 360, // 18s
    maxDesiredCrystals: 8,
    supplyFloor: 0,
    supplyAllowanceOverPlayer: -1, // uncapped
    heroJoinsEarlyWaves: true,
  );

  final String id;
  final String tierTag;
  final String creativeName;
  final String label;
  final String description;
  final int aiDecisionIntervalTicks;
  final int waveIntervalTicks;
  final int minWaveSize;
  final int startingBonusMinerals;
  final int startingBonusPlasma;
  final int peaceGraceTicks;
  final int totalWarTick;
  final int aiCrystalCooldownTicks;
  final int maxDesiredCrystals;
  final int supplyFloor;

  /// If `>= 0`, limits AI combat supply to `max(supplyFloor, playerCombatSupply + supplyAllowanceOverPlayer)`.
  /// If `< 0`, no dynamic supply cap is imposed.
  final int supplyAllowanceOverPlayer;
  final bool heroJoinsEarlyWaves;

  const AiDifficulty({
    required this.id,
    required this.tierTag,
    required this.creativeName,
    required this.label,
    required this.description,
    required this.aiDecisionIntervalTicks,
    required this.waveIntervalTicks,
    required this.minWaveSize,
    required this.startingBonusMinerals,
    required this.startingBonusPlasma,
    required this.peaceGraceTicks,
    required this.totalWarTick,
    required this.aiCrystalCooldownTicks,
    required this.maxDesiredCrystals,
    required this.supplyFloor,
    required this.supplyAllowanceOverPlayer,
    required this.heroJoinsEarlyWaves,
  });

  bool get isPacifist => this == AiDifficulty.pacifistSandbox;
  bool get hasDynamicSupplyCap => supplyAllowanceOverPlayer >= 0;

  /// 100% backwards-compatible parser for saved replays and Supabase telemetry.
  static AiDifficulty fromId(String id) {
    return switch (id) {
      'pacifist_sandbox' => AiDifficulty.pacifistSandbox,
      'recruit' => AiDifficulty.recruit,
      'veteran' => AiDifficulty.veteran,
      'archon' => AiDifficulty.archon,
      _ => AiDifficulty.recruit,
    };
  }
}

/// Visual/electrical channel color of a TerraVein ley-conduit segment on Earth 3021.
enum VeinCurrentChannel {
  cyanNoosphere,
  emeraldBiogenesis,
  solarMatter,
}

class TerraVeinSegment {
  final VeinCurrentChannel channel;
  final List<(double, double)> waypoints;

  const TerraVeinSegment({
    required this.channel,
    required this.waypoints,
  });
}

/// Strategic buildable 3D mountain landmark (`Planalto Bastilha Ocidental` / `Planalto Monólito Oriental`)
/// featuring steep perimeter cliffs, a wide sculpted stone ramp (`rampSide`: `-1` West / `+1` East),
/// and a spacious flat buildable summit plateau (`plateauHalfX × plateauHalfY`).
class TacticalMountainSpec {
  final String id;
  final String name;
  final int centerX;
  final int centerY;
  final int outerHalfX;
  final int outerHalfY;
  final int plateauHalfX;
  final int plateauHalfY;
  final int rampHalfWidth;
  final int rampSide;

  const TacticalMountainSpec({
    required this.id,
    required this.name,
    required this.centerX,
    required this.centerY,
    required this.outerHalfX,
    required this.outerHalfY,
    required this.plateauHalfX,
    required this.plateauHalfY,
    required this.rampHalfWidth,
    required this.rampSide,
  });
}

/// Flowering tall-brush stealth zone (`3` West + `3` East mirrors) providing mutual tactical concealment:
/// enemies outside cannot see or target concealed units inside unless an enemy physically enters the same brush.
class StealthBrushSpec {
  final int index;
  final int centerX;
  final int centerY;
  final int radiusMilli;
  final int sideTeam;

  const StealthBrushSpec({
    required this.index,
    required this.centerX,
    required this.centerY,
    required this.radiusMilli,
    required this.sideTeam,
  });
}

class TheaterMapSpec {
  final String id;
  final String name;
  final String subtitle;
  final String summary;
  final int width;
  final int height;
  final int team0BaseX;
  final int team0BaseY;
  final int team1BaseX;
  final int team1BaseY;

  const TheaterMapSpec({
    required this.id,
    required this.name,
    required this.subtitle,
    required this.summary,
    required this.width,
    required this.height,
    required this.team0BaseX,
    required this.team0BaseY,
    required this.team1BaseX,
    required this.team1BaseY,
  });
}

/// Canonical Mega-Continental Layout of the Earth 3021 masterpiece theater (`terra_3021_nexus`).
/// Expanded exponentially to `512×336 = 172,032` cells (`4×` area over `256×168` / `64×` original
/// prototype) with exact point-reflection symmetry `(x, y) <-> (512 - x, 336 - y)` around the
/// Central Cor-Nexus `(256, 168)`, 5 symmetric crossings across the Great Bioluminescent
/// Hydro-Canyon (Passarela Ártica `(256, 44)`, Passarela Boreal `(256, 104)`, Ponte Aço-Fotônica
/// Central Cor-Nexus `(256, 168)`, Passarela Austral `(256, 232)`, Passarela Antártica `(256, 292)`),
/// 37 Sacred Crystal Sanctuaries, 84 bioluminescent woodland trees, 24 Protocolo Véspera domes,
/// and 12 Quantum Resonance Arches.
class Earth3021MapLayout {
  static const int continentalWidth = 512;
  static const int continentalHeight = 336;
  static const int corNexusX = 256;
  static const int corNexusY = 168;

  /// 5 symmetric crossings over the North-South Bioluminescent Hydro-Canyon (`x ≈ 256`).
  static const List<(int, int)> hydroBridgeCenters = <(int, int)>[
    (256, 44), // Passarela Ártica
    (256, 104), // Passarela Boreal
    (256, 168), // Ponte Aço-Fotônica Central sobre Cor-Nexus
    (256, 232), // Passarela Austral
    (256, 292), // Passarela Antártica
  ];

  /// 37 Sacred TerraVein Crystal Sockets (100% point-reflection symmetric around `Cor-Nexus (256, 168)`).
  /// Organized into Rear Vaults, Safe Home Cradles, Natural Expansions, Highland Flanks,
  /// Bridgehead Outposts, and the Central Heart `Cor-Nexus`.
  static const List<(int, int)> crystalSockets = <(int, int)>[
    // West Sovereign Rear Vault & Cradle Safe Sockets near Team 0 Base (48, 168)
    (24, 168),
    (28, 136),
    (28, 200),
    (78, 112),
    (78, 224),
    // West Natural Expansions & Highland Flanks
    (108, 168),
    (64, 54),
    (64, 282),
    (136, 48),
    (136, 288),
    (154, 118),
    (154, 218),
    // West Forward & 4 Outer Bridgehead Approaches
    (196, 168),
    (222, 44),
    (222, 104),
    (222, 232),
    (222, 292),
    // Far Arctic Meridian Sanctuary
    (256, 18),
    // 19th/Central Heart Sanctuary — Cor-Nexus (256, 168)
    (256, 168),
    // Exact Point-Reflection Mirrors `(512 - x, 336 - y)` for South & East
    (256, 318),
    (290, 44),
    (290, 104),
    (290, 232),
    (290, 292),
    (316, 168),
    (358, 118),
    (358, 218),
    (376, 48),
    (376, 288),
    (448, 54),
    (448, 282),
    (404, 168),
    (434, 112),
    (434, 224),
    (484, 136),
    (484, 200),
    (488, 168),
  ];

  /// 46 Hyper-Crystalline Water Basins (`obs_crystal_water`) dividing the Hydro-Canyon & lateral
  /// air-only highland lakes while leaving ALL 5 bridges (`y = 36..52`, `96..112`, `158..178`,
  /// `224..240`, `284..300`) and extreme polar lanes wide open!
  /// 100% point-reflection symmetric `(x, y) <-> (512 - x, 336 - y)`.
  static const List<(int, int)> crystalWaterCells = <(int, int)>[
    // Far Arctic Canyon Basin (north of Passarela Ártica y=44)
    (253, 28),
    (259, 28),
    // Arctic-to-Boreal Canyon Basin (between y=44 and y=104)
    (251, 62),
    (256, 64),
    (261, 62),
    (252, 74),
    (260, 74),
    (251, 86),
    (256, 84),
    (261, 86),
    // Boreal-to-CorNexus Canyon Basin (between y=104 and y=168)
    (251, 122),
    (256, 124),
    (261, 122),
    (252, 134),
    (260, 134),
    (253, 146),
    (259, 146),
    // West Lateral Highland Lakes (air-navigable tactical flanks)
    (176, 82),
    (180, 82),
    (178, 86),
    (176, 254),
    (180, 254),
    (178, 250),
    // Exact Point-Reflection Mirrors `(512 - x, 336 - y)` for South & East
    (334, 86),
    (332, 82),
    (336, 82),
    (334, 250),
    (332, 254),
    (336, 254),
    (253, 190),
    (259, 190),
    (252, 202),
    (260, 202),
    (251, 214),
    (256, 212),
    (261, 214),
    (251, 250),
    (256, 252),
    (261, 250),
    (252, 262),
    (260, 262),
    (251, 274),
    (256, 272),
    (261, 274),
    (253, 308),
    (259, 308),
  ];

  /// 84 Lush bioluminescent techno-botanical multi-tree groves (`obs_techno_tree`) framing
  /// mega-continental lanes, plateaus, and lake shores in exact point-reflection symmetry
  /// `(512 - x, 336 - y)`.
  static const List<(int, int)> technoTrees = <(int, int)>[
    // West Arctic & Boreal Perimeter Groves (12)
    (22, 24),
    (32, 28),
    (42, 22),
    (84, 26),
    (96, 30),
    (108, 24),
    (160, 26),
    (172, 22),
    (184, 28),
    (208, 22),
    (220, 26),
    (234, 24),
    // West Austral & Antarctic Perimeter Groves (12)
    (22, 312),
    (32, 308),
    (42, 314),
    (84, 310),
    (96, 306),
    (108, 312),
    (160, 310),
    (172, 314),
    (184, 308),
    (208, 314),
    (220, 310),
    (234, 312),
    // West Mid-Valley Forest Clusters (18)
    (44, 88),
    (54, 92),
    (44, 248),
    (54, 244),
    (96, 76),
    (106, 82),
    (96, 260),
    (106, 254),
    (128, 134),
    (138, 142),
    (128, 202),
    (138, 194),
    (162, 66),
    (162, 270),
    (194, 128),
    (206, 138),
    (194, 208),
    (206, 198),
    // Exact Point-Reflection Mirrors `(512 - x, 336 - y)` for East Hemisphere (42)
    (306, 138),
    (318, 128),
    (306, 198),
    (318, 208),
    (350, 66),
    (350, 270),
    (374, 142),
    (384, 134),
    (374, 194),
    (384, 202),
    (406, 82),
    (416, 76),
    (406, 254),
    (416, 260),
    (458, 92),
    (468, 88),
    (458, 244),
    (468, 248),
    (278, 24),
    (292, 26),
    (304, 22),
    (328, 28),
    (340, 22),
    (352, 26),
    (404, 24),
    (416, 30),
    (428, 26),
    (470, 22),
    (480, 28),
    (490, 24),
    (278, 312),
    (292, 310),
    (304, 314),
    (328, 308),
    (340, 314),
    (352, 310),
    (404, 312),
    (416, 306),
    (428, 310),
    (470, 314),
    (480, 308),
    (490, 312),
  ];

  /// 24 Futuristic Pearl-Solar Residential Domes (`obs_habitat_dome_3021` — Protocolo Véspera),
  /// exact point-reflection symmetry `(512 - x, 336 - y)`.
  static const List<(int, int)> habitatDomes3021 = <(int, int)>[
    // West Settlement Domes (12)
    (74, 142),
    (74, 194),
    (94, 88),
    (94, 248),
    (124, 96),
    (124, 240),
    (150, 148),
    (150, 188),
    (184, 54),
    (184, 282),
    (210, 140),
    (210, 196),
    // East Settlement Domes (12 exact mirrors)
    (302, 140),
    (302, 196),
    (328, 54),
    (328, 282),
    (362, 148),
    (362, 188),
    (388, 96),
    (388, 240),
    (418, 88),
    (418, 248),
    (438, 142),
    (438, 194),
  ];

  /// 12 Monumental 3021 Quantum Resonance Tech Arches (`obs_tech_arch_3021`),
  /// exact point-reflection symmetry `(512 - x, 336 - y)`.
  static const List<(int, int)> techArches3021 = <(int, int)>[
    // West Approaches (6)
    (142, 168),
    (218, 168),
    (168, 44),
    (168, 292),
    (194, 104),
    (194, 232),
    // East Approaches (6 exact mirrors)
    (318, 104),
    (318, 232),
    (344, 44),
    (344, 292),
    (294, 168),
    (370, 168),
  ];

  /// 2 Symmetric Buildable High-Ground Tactical Mountains (exact point-reflection mirror `(512 - x, 336 - y)`).
  static const List<TacticalMountainSpec> tacticalMountains = <TacticalMountainSpec>[
    TacticalMountainSpec(
      id: 'mountain_west_bastion',
      name: 'Planalto Bastilha Ocidental',
      centerX: 100,
      centerY: 130,
      outerHalfX: 11,
      outerHalfY: 8,
      plateauHalfX: 6,
      plateauHalfY: 4,
      rampHalfWidth: 2,
      rampSide: -1,
    ),
    TacticalMountainSpec(
      id: 'mountain_east_monolith',
      name: 'Planalto Monólito Oriental',
      centerX: 412,
      centerY: 206,
      outerHalfX: 11,
      outerHalfY: 8,
      plateauHalfX: 6,
      plateauHalfY: 4,
      rampHalfWidth: 2,
      rampSide: 1,
    ),
  ];

  /// 6 Flowering Tall-Brush Mutual-Stealth Sanctuaries (`3` Allied West + `3` Enemy East mirrors `(512 - x, 336 - y)`).
  static const List<StealthBrushSpec> stealthBrushZones = <StealthBrushSpec>[
    StealthBrushSpec(index: 0, centerX: 82, centerY: 160, radiusMilli: 3200, sideTeam: 0),
    StealthBrushSpec(index: 1, centerX: 174, centerY: 186, radiusMilli: 3200, sideTeam: 0),
    StealthBrushSpec(index: 2, centerX: 132, centerY: 72, radiusMilli: 3200, sideTeam: 0),
    StealthBrushSpec(index: 3, centerX: 430, centerY: 176, radiusMilli: 3200, sideTeam: 1),
    StealthBrushSpec(index: 4, centerX: 338, centerY: 150, radiusMilli: 3200, sideTeam: 1),
    StealthBrushSpec(index: 5, centerX: 380, centerY: 264, radiusMilli: 3200, sideTeam: 1),
  ];

  /// Discreet sub-crustal Veins of Technology carrying blue, green, and yellow electric currents
  /// across the entire `512×336` mega-continental valley and intersecting at `Cor-Nexus (256, 168)`.
  static const List<TerraVeinSegment> veinSegments = <TerraVeinSegment>[
    // 0: Blue Noospheric Arterial Vein (West Vault -> Cor-Nexus -> East Vault)
    TerraVeinSegment(
      channel: VeinCurrentChannel.cyanNoosphere,
      waypoints: <(double, double)>[
        (12.0, 168.0),
        (24.0, 168.0),
        (28.0, 136.0),
        (78.0, 112.0),
        (154.0, 118.0),
        (196.0, 168.0),
        (256.0, 168.0),
        (316.0, 168.0),
        (358.0, 218.0),
        (434.0, 224.0),
        (484.0, 200.0),
        (488.0, 168.0),
        (500.0, 168.0),
      ],
    ),
    // 1: Emerald Biogenesis Vein (SW -> Arctic & Boreal Crossings -> NE)
    TerraVeinSegment(
      channel: VeinCurrentChannel.emeraldBiogenesis,
      waypoints: <(double, double)>[
        (18.0, 240.0),
        (28.0, 200.0),
        (78.0, 224.0),
        (108.0, 168.0),
        (64.0, 54.0),
        (136.0, 48.0),
        (222.0, 44.0),
        (256.0, 44.0),
        (290.0, 44.0),
        (376.0, 48.0),
        (448.0, 54.0),
        (484.0, 136.0),
        (494.0, 96.0),
      ],
    ),
    // 2: Solar Matter Vein (NW -> Austral & Antarctic Crossings -> SE)
    TerraVeinSegment(
      channel: VeinCurrentChannel.solarMatter,
      waypoints: <(double, double)>[
        (18.0, 96.0),
        (28.0, 136.0),
        (64.0, 282.0),
        (136.0, 288.0),
        (222.0, 292.0),
        (256.0, 292.0),
        (290.0, 292.0),
        (376.0, 288.0),
        (448.0, 282.0),
        (404.0, 168.0),
        (434.0, 112.0),
        (484.0, 136.0),
        (494.0, 240.0),
      ],
    ),
    // 3: Central Singularity Spine (North Pole <-> 5 Crossings <-> South Pole)
    TerraVeinSegment(
      channel: VeinCurrentChannel.cyanNoosphere,
      waypoints: <(double, double)>[
        (256.0, 8.0),
        (256.0, 18.0),
        (256.0, 44.0),
        (256.0, 104.0),
        (256.0, 168.0),
        (256.0, 232.0),
        (256.0, 292.0),
        (256.0, 318.0),
        (256.0, 328.0),
      ],
    ),
    // 4: Boreal-Austral Cross Loop (Emerald)
    TerraVeinSegment(
      channel: VeinCurrentChannel.emeraldBiogenesis,
      waypoints: <(double, double)>[
        (28.0, 136.0),
        (48.0, 168.0),
        (108.0, 168.0),
        (154.0, 218.0),
        (222.0, 232.0),
        (256.0, 232.0),
        (290.0, 232.0),
        (358.0, 218.0),
      ],
    ),
    // 5: Austral-Boreal Cross Loop (Solar mirror)
    TerraVeinSegment(
      channel: VeinCurrentChannel.solarMatter,
      waypoints: <(double, double)>[
        (484.0, 200.0),
        (464.0, 168.0),
        (404.0, 168.0),
        (358.0, 118.0),
        (290.0, 104.0),
        (256.0, 104.0),
        (222.0, 104.0),
        (154.0, 118.0),
      ],
    ),
  ];
}

class TheaterMaps {
  static const TheaterMapSpec terra3021Nexus = TheaterMapSpec(
    id: 'terra_3021_nexus',
    name: 'Vale da Singularidade Viva',
    subtitle: 'Planeta Terra • Ano 3021 — 512×336 Mega-Continente',
    summary:
        'Teatro mega-continental 64× expandido (512×336 = 172.032 células) onde Veias de Tecnologia alimentam 37 Santuários de Cristal entre 5 pontes sobre o Grande Cânion Hídrico, bosques bioluminescentes e 24 domos solares.',
    width: Earth3021MapLayout.continentalWidth,
    height: Earth3021MapLayout.continentalHeight,
    team0BaseX: 48,
    team0BaseY: 168,
    team1BaseX: 464,
    team1BaseY: 168,
  );

  // Legacy aliases map cleanly to the single Earth 3021 theater until future maps are commissioned
  static const TheaterMapSpec sectorCinza = terra3021Nexus;
  static const TheaterMapSpec fissuraNove = terra3021Nexus;
  static const TheaterMapSpec crateraHelion = terra3021Nexus;

  static const List<TheaterMapSpec> all = <TheaterMapSpec>[
    terra3021Nexus,
  ];

  /// Direct `O(1)` Zero-GC resolution for canonical and legacy theater map IDs.
  static TheaterMapSpec byId(String id) {
    return switch (id) {
      'terra_3021_nexus' ||
      'sector_cinza_01' ||
      'fissura_nove_02' ||
      'cratera_helion_03' =>
        terra3021Nexus,
      _ => terra3021Nexus,
    };
  }
}

class CampaignActSpec {
  final String id;
  final int actNumber;
  final String title;
  final String yearLabel;
  final String mapId;
  final FactionId playerFaction;
  final FactionId enemyFaction;
  final AiDifficulty difficulty;
  final int defaultSeed;
  final String commanderSpeaker;
  final String briefingText;
  final String tacticalObjective;

  const CampaignActSpec({
    required this.id,
    required this.actNumber,
    required this.title,
    required this.yearLabel,
    required this.mapId,
    required this.playerFaction,
    required this.enemyFaction,
    required this.difficulty,
    required this.defaultSeed,
    required this.commanderSpeaker,
    required this.briefingText,
    required this.tacticalObjective,
  });
}

class CampaignActs {
  static const CampaignActSpec act1 = CampaignActSpec(
    id: 'act_1_noosphere_dawn',
    actNumber: 1,
    title: 'Crônica I — Alvorada nas Veias Solares',
    yearLabel: 'Terra • Ano 3021 (Vale da Singularidade Viva)',
    mapId: 'terra_3021_nexus',
    playerFaction: FactionId.solarHuman,
    enemyFaction: FactionId.phageVirus,
    difficulty: AiDifficulty.recruit,
    defaultSeed: 302101,
    commanderSpeaker: 'Aurélio Vance (Ordem Noosférica Helioprisma)',
    briefingText:
        'As correntes azuis, verdes e amarelas do Vale da Singularidade Viva estão sob ameaça direta do enxame quântico Nyx-Phage. '
        'Plugue Cristais de Energia nos Santuários das Veias para canalizar Mana, invoque o Grifo Fotônico Aether-IX, forje a Lança Orbital Alvorada-Ω e purifique o setor leste!',
    tacticalObjective:
        'Plugue Cristais nas Veias, desbloqueie seu arsenal e destrua o Núcleo Incubador Cápside-Suprema de Nyx-Phage.',
  );

  static const CampaignActSpec act2 = CampaignActSpec(
    id: 'act_2_silicon_vs_chrome',
    actNumber: 2,
    title: 'Crônica II — A Forja Contra a Singularidade',
    yearLabel: 'Terra • Ano 3021 (Vale da Singularidade Viva)',
    mapId: 'terra_3021_nexus',
    playerFaction: FactionId.chromeCyborg,
    enemyFaction: FactionId.axiomMachine,
    difficulty: AiDifficulty.veteran,
    defaultSeed: 302102,
    commanderSpeaker: 'Valéria Kross (Legião Cromo-Valquíria)',
    briefingText:
        'AXIOM-0 pretende converter o manto vivo da Terra num processador gelado e sem alma. '
        'Mostre a força do sangue quente fundido ao titânio: domine pelo menos 3 Santuários de Cristal, erga o Bastião Valhala-Prime, forje a Alabarda Ragnarok-Prime e despedace a Forja Omni-Core!',
    tacticalObjective:
        'Comande Valéria Kross, supere os Hexa-Goliaths de AXIOM-0 e destrua todas as estruturas sintéticas inimigas.',
  );

  static const CampaignActSpec act3 = CampaignActSpec(
    id: 'act_3_stars_and_fangs',
    actNumber: 3,
    title: 'Crônica III — O Rugido de Gaia Contra as Estrelas',
    yearLabel: 'Terra • Ano 3021 (Vale da Singularidade Viva)',
    mapId: 'terra_3021_nexus',
    playerFaction: FactionId.gaiaMonster,
    enemyFaction: FactionId.astralAlien,
    difficulty: AiDifficulty.archon,
    defaultSeed: 302103,
    commanderSpeaker: "Krag'Mora (Prole Senciente Gaia-Feral)",
    briefingText:
        "O Hierarca alienígena Zha'Kael ancorou o Pináculo Zênite-Veyr para drenar nossas Veias e abrir um portal intergaláctico. "
        "Desperte os Behemoths Escama-Trovão, convoque Carnifexes Dracônicos, desperte o Canhão Simbiótico Coração de Gaia e expulse o Conclave Astral da Terra!",
    tacticalObjective:
        "Domine os Santuários Centrais de Cristal e derrube todas as estruturas dimensionais de Zha'Kael.",
  );

  static const List<CampaignActSpec> all = <CampaignActSpec>[
    act1,
    act2,
    act3,
  ];
}
