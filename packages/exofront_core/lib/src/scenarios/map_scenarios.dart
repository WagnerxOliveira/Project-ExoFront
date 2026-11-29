import '../catalog/game_object_spec.dart';

enum AiDifficulty {
  recruit(
    id: 'recruit',
    label: 'Recruta',
    description: 'IA com cadência moderada, ideal para aprender construção e atalhos.',
    aiDecisionIntervalTicks: 40,
    waveIntervalTicks: 320,
    minWaveSize: 4,
    startingBonusMinerals: 0,
    startingBonusPlasma: 0,
  ),
  veteran(
    id: 'veteran',
    label: 'Veterano',
    description: 'IA equilibrada que expande estruturas Tier 2, aviação e usa habilidades.',
    aiDecisionIntervalTicks: 26,
    waveIntervalTicks: 220,
    minWaveSize: 5,
    startingBonusMinerals: 100,
    startingBonusPlasma: 50,
  ),
  archon(
    id: 'archon',
    label: 'Comandante Arconte',
    description: 'IA agressiva de alta pressão macroeconômica, frotas mistas e cerco contínuo.',
    aiDecisionIntervalTicks: 18,
    waveIntervalTicks: 170,
    minWaveSize: 6,
    startingBonusMinerals: 250,
    startingBonusPlasma: 125,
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
    return AiDifficulty.values.firstWhere(
      (d) => d.id == id,
      orElse: () => AiDifficulty.veteran,
    );
  }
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

class TheaterMaps {
  static const TheaterMapSpec sectorCinza = TheaterMapSpec(
    id: 'sector_cinza_01',
    name: 'Setor Cinza',
    subtitle: 'Vale Basáltico — 48x32',
    summary:
        'Cordilheira central de monólitos magnéticos dividindo dois corredores táticos com depósitos ricos em Exocristal.',
    width: 48,
    height: 32,
    team0BaseX: 8,
    team0BaseY: 8,
    team1BaseX: 39,
    team1BaseY: 23,
  );

  static const TheaterMapSpec fissuraNove = TheaterMapSpec(
    id: 'fissura_nove_02',
    name: 'Fissura Nove',
    subtitle: 'Caldeira Magmática — 56x36',
    summary:
        'Berço vulcânico onde fendas de lava bloqueiam blindados terrestres, favorecendo travessias aéreas com Valkyries e Mantas Espectrais.',
    width: 56,
    height: 36,
    team0BaseX: 9,
    team0BaseY: 18,
    team1BaseX: 46,
    team1BaseY: 18,
  );

  static const TheaterMapSpec crateraHelion = TheaterMapSpec(
    id: 'cratera_helion_03',
    name: 'Cratera Helion Prime',
    subtitle: 'Platô Orbital — 60x40',
    summary:
        'Teatro de guerra em larga escala com múltiplas expansões de Íon-Plasma e amplo espaço para manobras de artilharia e cercos.',
    width: 60,
    height: 40,
    team0BaseX: 9,
    team0BaseY: 9,
    team1BaseX: 50,
    team1BaseY: 30,
  );

  static const List<TheaterMapSpec> all = <TheaterMapSpec>[
    sectorCinza,
    fissuraNove,
    crateraHelion,
  ];

  static TheaterMapSpec byId(String id) {
    return all.firstWhere(
      (m) => m.id == id,
      orElse: () => sectorCinza,
    );
  }
}

class CampaignActSpec {
  final String id;
  final int actNumber;
  final String title;
  final String yearLabel;
  final String mapId;
  final FactionId playerFaction;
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
    required this.difficulty,
    required this.defaultSeed,
    required this.commanderSpeaker,
    required this.briefingText,
    required this.tacticalObjective,
  });
}

class CampaignActs {
  static const CampaignActSpec act1 = CampaignActSpec(
    id: 'act_1_grey_landing',
    actNumber: 1,
    title: 'Ato I — Pouso Sob Fogo',
    yearLabel: 'Kepler-442c • Ano 2235 (Setor Cinza)',
    mapId: 'sector_cinza_01',
    playerFaction: FactionId.vanguard,
    difficulty: AiDifficulty.recruit,
    defaultSeed: 44201,
    commanderSpeaker: 'Comandante Kael Voss (Égide-01)',
    briefingText:
        'Comandante, nossos sensores orbitais detectaram assinaturas biomecânicas emergindo a sudeste do Setor Cinza. '
        'Sem combustível de retorno para a Helion Prime, este Bastião é a última linha humana. '
        'Use suas Sondas M.U.L.E.-7 para erguer defesas e um Hangar Atlas, mobilize esquadrões e destrua as estruturas do Coletivo Synapse.',
    tacticalObjective:
        'Expanda sua base da Vanguarda Helion e destrua todas as estruturas do Coletivo Synapse no Setor Cinza.',
  );

  static const CampaignActSpec act2 = CampaignActSpec(
    id: 'act_2_rift_awakening',
    actNumber: 2,
    title: 'Ato II — Despertar da Fissura Nove',
    yearLabel: 'Kepler-442c • Ano 2235 (Fissura Nove)',
    mapId: 'fissura_nove_02',
    playerFaction: FactionId.synapse,
    difficulty: AiDifficulty.veteran,
    defaultSeed: 44202,
    commanderSpeaker: 'Arconte-Matriz Nyx-09',
    briefingText:
        'As perfuratrizes térmicas da Vanguarda Helion romperam os condutos arteriais da Fissura Nove. '
        'Assuma a malha neural do Coletivo Synapse: erga Pilares de Convergência e o Pináculo de Mutação Aérea, '
        'sobrevoe as fendas magmáticas com Mantas Espectrais e neutralize o complexo expedicionário humano.',
    tacticalObjective:
        'Comande o Coletivo Synapse e elimine todas as instalações da Vanguarda Helion na Fissura Nove.',
  );

  static const CampaignActSpec act3 = CampaignActSpec(
    id: 'act_3_helion_convergence',
    actNumber: 3,
    title: 'Ato III — Convergência na Cratera Helion',
    yearLabel: 'Kepler-442c • Desfecho Canônico (Cratera Helion)',
    mapId: 'cratera_helion_03',
    playerFaction: FactionId.vanguard,
    difficulty: AiDifficulty.archon,
    defaultSeed: 44203,
    commanderSpeaker: 'Comandante Kael Voss (Égide-01)',
    briefingText:
        'Nyx-09 concentrou a matriz suprema do enxame na Cratera Helion Prime para encerrar nossa presença no planeta. '
        'Esta é a operação decisiva da guerra: combine blindados Sabre, Artilharias Gauss Colossus, esquadrilhas Valkyrie '
        'e a Sobrecarga Égide para conquistar a fronteira em definitivo.',
    tacticalObjective:
        'Vença a ofensiva máxima de Nyx-09 na Cratera Helion Prime e assegure o futuro de Kepler-442c.',
  );

  static const List<CampaignActSpec> all = <CampaignActSpec>[
    act1,
    act2,
    act3,
  ];

  static CampaignActSpec? byId(String? id) {
    if (id == null) return null;
    for (final act in all) {
      if (act.id == id) return act;
    }
    return null;
  }
}
