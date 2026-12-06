import '../catalog/game_object_spec.dart';

enum AiDifficulty {
  recruit(
    id: 'recruit',
    label: 'Iniciado',
    description:
        'IA com cadência moderada, ideal para explorar poderes, montarias e Cristais.',
    aiDecisionIntervalTicks: 38,
    waveIntervalTicks: 320,
    minWaveSize: 4,
    startingBonusMinerals: 0,
    startingBonusPlasma: 0,
  ),
  veteran(
    id: 'veteran',
    label: 'Soberano Veterano',
    description:
        'IA equilibrada que pluga Cristais pelas Veias, cria máquinas e usa poderes únicos.',
    aiDecisionIntervalTicks: 24,
    waveIntervalTicks: 220,
    minWaveSize: 5,
    startingBonusMinerals: 100,
    startingBonusPlasma: 0,
  ),
  archon(
    id: 'archon',
    label: 'Demiurgo 3021',
    description:
        'IA agressiva que disputa múltiplos Santuários de Cristal e forja sua Arma Suprema.',
    aiDecisionIntervalTicks: 16,
    waveIntervalTicks: 170,
    minWaveSize: 6,
    startingBonusMinerals: 220,
    startingBonusPlasma: 0,
  );

  final String id;
  final String label;
  final String description;
  final int aiDecisionIntervalTicks;
  final int waveIntervalTicks;
  final int minWaveSize;
  final int startingBonusMinerals;
  final int startingBonusPlasma;

  const AiDifficulty({
    required this.id,
    required this.label,
    required this.description,
    required this.aiDecisionIntervalTicks,
    required this.waveIntervalTicks,
    required this.minWaveSize,
    required this.startingBonusMinerals,
    required this.startingBonusPlasma,
  });

  static AiDifficulty fromId(String id) {
    return switch (id) {
      'recruit' => AiDifficulty.recruit,
      'archon' => AiDifficulty.archon,
      _ => AiDifficulty.veteran,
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

/// Canonical layout of the single Earth 3021 masterpiece theater (`terra_3021_nexus`).
/// Centralizes sockets, technological veins, lakes, photon bridges, trees, and 3021 domes
/// so deterministic simulation and 120 FPS Flame rendering align down to the sub-cell.
class Earth3021MapLayout {
  /// 13 Sacred TerraVein Crystal Sockets (including the central Cor-Nexus at `(32, 21)`)
  /// where builders plug Energy Crystals for Mana & Unlocks.
  static const List<(int, int)> crystalSockets = <(int, int)>[
    // West Cradle sockets (Team 0 natural expansions)
    (6, 13),
    (6, 29),
    (16, 9),
    (16, 33),
    // Central Singularity Valley contested sockets (high strategic value)
    (27, 19),
    (32, 7),
    (32, 21),
    (32, 35),
    (37, 23),
    // East Cradle sockets (Team 1 natural expansions)
    (48, 9),
    (48, 33),
    (58, 13),
    (58, 29),
  ];

  /// Crystal-clear water basins (walkable photon bridges remain open around y=20..22 and flanks).
  static const List<(int, int)> crystalWaterCells = <(int, int)>[
    (28, 12),
    (30, 12),
    (29, 14),
    (35, 12),
    (34, 14),
    (29, 28),
    (30, 30),
    (34, 28),
    (35, 30),
  ];

  /// Lush bioluminescent techno-botanical trees framing groves and lanes.
  static const List<(int, int)> technoTrees = <(int, int)>[
    (4, 6),
    (11, 5),
    (21, 5),
    (43, 5),
    (53, 5),
    (60, 6),
    (4, 36),
    (11, 37),
    (21, 37),
    (43, 37),
    (53, 37),
    (60, 36),
    (22, 15),
    (22, 27),
    (42, 15),
    (42, 27),
  ];

  /// Futuristic Pearl-Solar Residential Domes (houses of Earth 3021).
  static const List<(int, int)> habitatDomes3021 = <(int, int)>[
    (13, 15),
    (13, 27),
    (51, 15),
    (51, 27),
    (25, 33),
    (39, 9),
  ];

  /// Monumental 3021 Quantum Resonance Tech Arches & Relics.
  static const List<(int, int)> techArches3021 = <(int, int)>[
    (25, 9),
    (39, 33),
    (20, 21),
    (44, 21),
  ];

  /// Discreet sub-crustal Veins of Technology carrying blue, green, and yellow electric currents.
  static const List<TerraVeinSegment> veinSegments = <TerraVeinSegment>[
    // Blue Noospheric Arterial Vein (West -> Center -> East)
    TerraVeinSegment(
      channel: VeinCurrentChannel.cyanNoosphere,
      waypoints: <(double, double)>[
        (2.0, 21.0),
        (6.0, 13.0),
        (16.0, 9.0),
        (27.0, 19.0),
        (32.0, 21.0),
        (37.0, 23.0),
        (48.0, 33.0),
        (58.0, 29.0),
        (62.0, 21.0),
      ],
    ),
    // Emerald Biogenesis Vein (South-West -> Heart -> North-East)
    TerraVeinSegment(
      channel: VeinCurrentChannel.emeraldBiogenesis,
      waypoints: <(double, double)>[
        (3.0, 33.0),
        (6.0, 29.0),
        (16.0, 33.0),
        (27.0, 19.0),
        (32.0, 7.0),
        (48.0, 9.0),
        (58.0, 13.0),
        (61.0, 9.0),
      ],
    ),
    // Solar Matter Vein (North-West -> Southern Basin -> East)
    TerraVeinSegment(
      channel: VeinCurrentChannel.solarMatter,
      waypoints: <(double, double)>[
        (3.0, 9.0),
        (6.0, 13.0),
        (9.0, 21.0),
        (16.0, 33.0),
        (32.0, 35.0),
        (37.0, 23.0),
        (54.0, 21.0),
        (58.0, 13.0),
      ],
    ),
    // Central Singularity Spine (North <-> Center <-> South)
    TerraVeinSegment(
      channel: VeinCurrentChannel.cyanNoosphere,
      waypoints: <(double, double)>[
        (32.0, 2.0),
        (32.0, 7.0),
        (32.0, 21.0),
        (32.0, 35.0),
        (32.0, 40.0),
      ],
    ),
    // Secondary Cross-Resonance Filaments
    TerraVeinSegment(
      channel: VeinCurrentChannel.emeraldBiogenesis,
      waypoints: <(double, double)>[
        (6.0, 13.0),
        (9.0, 21.0),
        (6.0, 29.0),
      ],
    ),
    TerraVeinSegment(
      channel: VeinCurrentChannel.solarMatter,
      waypoints: <(double, double)>[
        (58.0, 13.0),
        (54.0, 21.0),
        (58.0, 29.0),
      ],
    ),
  ];
}

class TheaterMaps {
  static const TheaterMapSpec terra3021Nexus = TheaterMapSpec(
    id: 'terra_3021_nexus',
    name: 'Vale da Singularidade Viva',
    subtitle: 'Planeta Terra • Ano 3021 — 64x42',
    summary:
        'Berço tecno-orgânico da Terra em 3021 onde Veias de Tecnologia azuis, verdes e amarelas alimentam 13 Santuários de Cristal entre florestas bioluminescentes, águas cristalinas e domos solares.',
    width: 64,
    height: 42,
    team0BaseX: 9,
    team0BaseY: 21,
    team1BaseX: 54,
    team1BaseY: 21,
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
