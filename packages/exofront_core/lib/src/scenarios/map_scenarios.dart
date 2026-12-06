import '../catalog/game_object_spec.dart';

/// Strategic AI difficulty tiers for TERRAVEIN: SOVEREIGNS OF 3021.
/// Recalibrated in v5.0.0 to eliminate unfair early rushes and deliver organic 3-phase pacing:
///   1. Foundation Pact (`currentTick < peaceGraceTicks`)
///   2. Central Sanctuary Contest (`peaceGraceTicks <= currentTick < totalWarTick`)
///   3. Sovereign War (`currentTick >= totalWarTick`)
enum AiDifficulty {
  pacifistSandbox(
    id: 'pacifist_sandbox',
    label: 'Construtor',
    description:
        'Modo explorador pacífico: a IA ergue e defende apenas a própria base sem invadir seu território.',
    aiDecisionIntervalTicks: 100,
    waveIntervalTicks: 3600,
    minWaveSize: 99,
    startingBonusMinerals: 0,
    startingBonusPlasma: 0,
    peaceGraceTicks: 9999999,
    totalWarTick: 9999999,
    aiCrystalCooldownTicks: 1400,
    maxDesiredCrystals: 2,
    supplyFloor: 6,
    supplyAllowanceOverPlayer: 4,
    heroJoinsEarlyWaves: false,
  ),
  recruit(
    id: 'recruit',
    label: 'Iniciado',
    description:
        'Padrão recomendado: 180s de Pacto de Fundação, zero bônus injusto de Mana e teto adaptativo de tropas.',
    aiDecisionIntervalTicks: 90,
    waveIntervalTicks: 1500,
    minWaveSize: 3,
    startingBonusMinerals: 0,
    startingBonusPlasma: 0,
    peaceGraceTicks: 3600, // 180s at 20Hz
    totalWarTick: 6600, // 330s at 20Hz
    aiCrystalCooldownTicks: 1200, // 60s between plugs
    maxDesiredCrystals: 3,
    supplyFloor: 8,
    supplyAllowanceOverPlayer: 6,
    heroJoinsEarlyWaves: false,
  ),
  veteran(
    id: 'veteran',
    label: 'Soberano Veterano',
    description:
        'IA tática equilibrada com 105s de preparação, disputa de Santuários centrais e zero bônus inicial de Mana.',
    aiDecisionIntervalTicks: 50,
    waveIntervalTicks: 1000,
    minWaveSize: 5,
    startingBonusMinerals: 0,
    startingBonusPlasma: 0,
    peaceGraceTicks: 2100, // 105s at 20Hz
    totalWarTick: 4200, // 210s at 20Hz
    aiCrystalCooldownTicks: 720, // 36s
    maxDesiredCrystals: 5,
    supplyFloor: 0,
    supplyAllowanceOverPlayer: -1, // uncapped
    heroJoinsEarlyWaves: false,
  ),
  archon(
    id: 'archon',
    label: 'Demiurgo 3021',
    description:
        'Desafio avançado para veteranos de RTS: 55s de abertura justa, disputa agressiva de Veias e Arma Suprema.',
    aiDecisionIntervalTicks: 24,
    waveIntervalTicks: 680,
    minWaveSize: 6,
    startingBonusMinerals: 120,
    startingBonusPlasma: 0,
    peaceGraceTicks: 1100, // 55s at 20Hz
    totalWarTick: 2200, // 110s at 20Hz
    aiCrystalCooldownTicks: 360, // 18s
    maxDesiredCrystals: 7,
    supplyFloor: 0,
    supplyAllowanceOverPlayer: -1, // uncapped
    heroJoinsEarlyWaves: true,
  );

  final String id;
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

/// Canonical Continental Layout of the Earth 3021 masterpiece theater (`terra_3021_nexus`).
/// Expanded exponentially 16× (`256×168 = 43,008` cells) with exact point-reflection symmetry
/// `(x, y) <-> (256 - x, 168 - y)` around the Central Cor-Nexus `(128, 84)`, triple crossings
/// across the Great Bioluminescent Hydro-Canyon (Central Steel-Photon Bridge + Passarela Boreal
/// `(128, 36)` + Passarela Austral `(128, 132)`), and 25 Sacred Crystal Sanctuaries.
class Earth3021MapLayout {
  static const int continentalWidth = 256;
  static const int continentalHeight = 168;
  static const int corNexusX = 128;
  static const int corNexusY = 84;

  /// Triple symmetric crossings over the North-South Bioluminescent Hydro-Canyon (`x ≈ 128`).
  static const List<(int, int)> hydroBridgeCenters = <(int, int)>[
    (128, 36), // Passarela Boreal
    (128, 84), // Ponte Aço-Fotônica Central sobre Cor-Nexus
    (128, 132), // Passarela Austral
  ];

  /// 25 Sacred TerraVein Crystal Sockets (100% point-reflection symmetric around `Cor-Nexus (128, 84)`).
  /// Organized into Safe Home Cradles, Natural Expansions, Boreal/Austral Flanks, and Central Basin.
  static const List<(int, int)> crystalSockets = <(int, int)>[
    // West Cradle Safe Sockets near Team 0 Base (32, 84)
    (20, 66),
    (20, 102),
    (48, 52),
    (48, 116),
    // West Regional Expansions & Approaches
    (68, 84),
    (76, 30),
    (76, 138),
    (96, 62),
    (96, 106),
    // West-Central Contested & Flank Sockets
    (112, 36),
    (112, 132),
    (128, 18),
    // 13th/Central Heart Sanctuary — Cor-Nexus (128, 84)
    (128, 84),
    // Exact Point-Reflection Mirrors `(256 - x, 168 - y)` for East & South
    (128, 150),
    (144, 36),
    (144, 132),
    (160, 62),
    (160, 106),
    (180, 30),
    (180, 138),
    (188, 84),
    (208, 52),
    (208, 116),
    (236, 66),
    (236, 102),
  ];

  /// Hyper-Crystalline Water Basins (`obs_crystal_water`) dividing the Hydro-Canyon while leaving
  /// ALL 3 bridges (`y = 30..42`, `y = 76..92`, `y = 126..138`) and extreme flanks (`y < 14`, `y > 154`) wide open!
  /// 100% point-reflection symmetric `(x, y) <-> (256 - x, 168 - y)`.
  static const List<(int, int)> crystalWaterCells = <(int, int)>[
    // North-Central Canyon Basins (between Passarela Boreal y=36 and Cor-Nexus Bridge y=84)
    (124, 52),
    (128, 54),
    (132, 52),
    (125, 62),
    (131, 62),
    (126, 70),
    (130, 70),
    // Far Boreal Basin (north of Passarela Boreal, leaving far-north lane y<=12 open)
    (126, 22),
    (130, 24),
    // South-Central Canyon Basins (exact point-reflection mirrors of North-Central)
    (126, 98),
    (130, 98),
    (125, 106),
    (131, 106),
    (124, 116),
    (128, 114),
    (132, 116),
    // Far Austral Basin (exact point-reflection mirrors of Far Boreal)
    (126, 144),
    (130, 146),
  ];

  /// Lush bioluminescent techno-botanical groves (`obs_techno_tree`) framing continental lanes
  /// in exact point-reflection symmetry `(256 - x, 168 - y)`.
  static const List<(int, int)> technoTrees = <(int, int)>[
    // Perimeter Boreal Groves (West & East mirrors)
    (16, 22),
    (44, 18),
    (84, 18),
    (106, 16),
    (150, 16),
    (172, 18),
    (212, 18),
    (240, 22),
    // Perimeter Austral Groves (exact mirrors)
    (16, 146),
    (44, 150),
    (84, 150),
    (106, 152),
    (150, 152),
    (172, 150),
    (212, 150),
    (240, 146),
    // Mid-Valley Flank Woodlands framing Central & Passarela approaches
    (60, 62),
    (60, 106),
    (88, 46),
    (88, 122),
    (104, 70),
    (104, 98),
    (152, 70),
    (152, 98),
    (168, 46),
    (168, 122),
    (196, 62),
    (196, 106),
  ];

  /// Futuristic Pearl-Solar Residential Domes (`obs_habitat_dome_3021` — Protocolo Véspera),
  /// exact point-reflection symmetry `(256 - x, 168 - y)`.
  static const List<(int, int)> habitatDomes3021 = <(int, int)>[
    // West Settlement Domes
    (52, 70),
    (52, 98),
    (74, 54),
    (74, 114),
    (102, 46),
    (102, 122),
    // East Settlement Domes (exact mirrors)
    (154, 46),
    (154, 122),
    (182, 54),
    (182, 114),
    (204, 70),
    (204, 98),
  ];

  /// Monumental 3021 Quantum Resonance Tech Arches (`obs_tech_arch_3021`),
  /// exact point-reflection symmetry `(256 - x, 168 - y)`.
  static const List<(int, int)> techArches3021 = <(int, int)>[
    (82, 84),
    (174, 84),
    (98, 36),
    (158, 132),
    (98, 132),
    (158, 36),
  ];

  /// Discreet sub-crustal Veins of Technology carrying blue, green, and yellow electric currents
  /// across the entire `256×168` continental valley and intersecting at `Cor-Nexus (128, 84)`.
  static const List<TerraVeinSegment> veinSegments = <TerraVeinSegment>[
    // 0: Blue Noospheric Arterial Vein (West Cradle -> Cor-Nexus -> East Cradle)
    TerraVeinSegment(
      channel: VeinCurrentChannel.cyanNoosphere,
      waypoints: <(double, double)>[
        (8.0, 84.0),
        (20.0, 66.0),
        (48.0, 52.0),
        (96.0, 62.0),
        (128.0, 84.0),
        (160.0, 106.0),
        (208.0, 116.0),
        (236.0, 102.0),
        (248.0, 84.0),
      ],
    ),
    // 1: Emerald Biogenesis Vein (South-West -> Boreal Crossing -> North-East)
    TerraVeinSegment(
      channel: VeinCurrentChannel.emeraldBiogenesis,
      waypoints: <(double, double)>[
        (12.0, 128.0),
        (20.0, 102.0),
        (48.0, 116.0),
        (68.0, 84.0),
        (76.0, 30.0),
        (112.0, 36.0),
        (128.0, 36.0),
        (144.0, 36.0),
        (180.0, 30.0),
        (208.0, 52.0),
        (236.0, 66.0),
        (244.0, 40.0),
      ],
    ),
    // 2: Solar Matter Vein (North-West -> Austral Crossing -> South-East)
    TerraVeinSegment(
      channel: VeinCurrentChannel.solarMatter,
      waypoints: <(double, double)>[
        (12.0, 40.0),
        (20.0, 66.0),
        (48.0, 52.0),
        (68.0, 84.0),
        (76.0, 138.0),
        (112.0, 132.0),
        (128.0, 132.0),
        (144.0, 132.0),
        (180.0, 138.0),
        (208.0, 116.0),
        (236.0, 102.0),
        (244.0, 128.0),
      ],
    ),
    // 3: Central Singularity Spine (North <-> Passarela Boreal <-> Cor-Nexus <-> Passarela Austral <-> South)
    TerraVeinSegment(
      channel: VeinCurrentChannel.cyanNoosphere,
      waypoints: <(double, double)>[
        (128.0, 6.0),
        (128.0, 18.0),
        (128.0, 36.0),
        (128.0, 84.0),
        (128.0, 132.0),
        (128.0, 150.0),
        (128.0, 162.0),
      ],
    ),
    // 4: West Cradle Resonance Loop
    TerraVeinSegment(
      channel: VeinCurrentChannel.emeraldBiogenesis,
      waypoints: <(double, double)>[
        (20.0, 66.0),
        (32.0, 84.0),
        (20.0, 102.0),
        (96.0, 106.0),
        (128.0, 84.0),
      ],
    ),
    // 5: East Cradle Resonance Loop (mirror)
    TerraVeinSegment(
      channel: VeinCurrentChannel.solarMatter,
      waypoints: <(double, double)>[
        (236.0, 102.0),
        (224.0, 84.0),
        (236.0, 66.0),
        (160.0, 62.0),
        (128.0, 84.0),
      ],
    ),
  ];
}

class TheaterMaps {
  static const TheaterMapSpec terra3021Nexus = TheaterMapSpec(
    id: 'terra_3021_nexus',
    name: 'Vale da Singularidade Viva',
    subtitle: 'Planeta Terra • Ano 3021 — 256×168 Continental',
    summary:
        'Teatro continental 16× expandido (256×168 = 43.008 células) onde Veias de Tecnologia alimentam 25 Santuários de Cristal entre 3 pontes sobre o Cânion Hídrico, florestas bioluminescentes e domos solares.',
    width: Earth3021MapLayout.continentalWidth,
    height: Earth3021MapLayout.continentalHeight,
    team0BaseX: 32,
    team0BaseY: 84,
    team1BaseX: 224,
    team1BaseY: 84,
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
