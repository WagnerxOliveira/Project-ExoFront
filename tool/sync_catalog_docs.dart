import 'dart:convert';
import 'dart:io';

import 'package:exofront_core/exofront_core.dart';

class _FactionV4Upgrade {
  final String suffix;
  final String factionId;
  final String reactorId;
  final String reactorName;
  final String reactorSummary;
  final String aircraftId;
  final String aircraftName;
  final String aircraftSummary;
  final int airHp;
  final int airShield;
  final int airArmor;
  final int airSpeed;
  final int airDamage;
  final int airRange;
  final int airCooldown;
  final int airSplash;
  final int airSight;

  const _FactionV4Upgrade({
    required this.suffix,
    required this.factionId,
    required this.reactorId,
    required this.reactorName,
    required this.reactorSummary,
    required this.aircraftId,
    required this.aircraftName,
    required this.aircraftSummary,
    required this.airHp,
    required this.airShield,
    required this.airArmor,
    required this.airSpeed,
    required this.airDamage,
    required this.airRange,
    required this.airCooldown,
    required this.airSplash,
    required this.airSight,
  });
}

const List<_FactionV4Upgrade> _upgrades = <_FactionV4Upgrade>[
  _FactionV4Upgrade(
    suffix: 'solar',
    factionId: 'solarHuman',
    reactorId: 'rea_solar',
    reactorName: 'Usina Helioprisma de Torres Gêmeas',
    reactorSummary:
        'Usina energética e hangar aeroespacial 3D com torres hiperbólicas gêmeas de resfriamento fotônico (Requer 1+ Cristal). Gera +9 Mana/s, provê +10 de suprimento e fabrica Colosso Prisma-Titã MK-IX, Interceptador Delta Hélios-V e Engenheiro Lúmen-4.',
    aircraftId: 'air_solar',
    aircraftName: 'Interceptador Delta Hélios-V',
    aircraftSummary:
        'Nave de Supremacia Aérea supersônica em asa-delta de Ordem Noosférica Helioprisma (Requer 2+ Cristais). Pós-combustores duplos fotônicos e mísseis solares de precisão.',
    airHp: 640,
    airShield: 320,
    airArmor: 2,
    airSpeed: 5400,
    airDamage: 56,
    airRange: 7200,
    airCooldown: 15,
    airSplash: 1100,
    airSight: 9200,
  ),
  _FactionV4Upgrade(
    suffix: 'axiom',
    factionId: 'axiomMachine',
    reactorId: 'rea_axiom',
    reactorName: 'Reator Quântico de Esferas Duplas',
    reactorSummary:
        'Complexo energético sintético 3D com esferas reatoras gêmeas em cromo espelhado e doca orbital (Requer 1+ Cristal). Gera +9 Mana/s, provê +10 de suprimento e fabrica Aniquilador Hexa-Goliath, Bombardeiro Manta Cálculo-Zero e Drone Arquimedes-X.',
    aircraftId: 'air_axiom',
    aircraftName: 'Bombardeiro Manta Cálculo-Zero',
    aircraftSummary:
        'Nave Autônoma furtiva em asa-manta de Domínio Soberano Axiom-Zero (Requer 2+ Cristais). Titânio negro escovado, reator quântico ciano e cargas gravitacionais em área.',
    airHp: 760,
    airShield: 260,
    airArmor: 3,
    airSpeed: 4900,
    airDamage: 66,
    airRange: 7000,
    airCooldown: 17,
    airSplash: 1550,
    airSight: 9000,
  ),
  _FactionV4Upgrade(
    suffix: 'cyborg',
    factionId: 'chromeCyborg',
    reactorId: 'rea_cyborg',
    reactorName: 'Heliporto Termo-Nuclear Valquíria-H',
    reactorSummary:
        'Plataforma couraçada 3D com convés elevado marcado "H", esferas termo-nucleares pressurizadas, radar rotativo ATC e aura da Forja Viva (+6 HP/s) (Requer 1+ Cristal). Gera +9 Mana/s, provê +10 de suprimento e lança Gunship Rotor-Duplo Valquíria-H, Mecha Centurião-Valkyr e Tecno-Forjador Vulcano-7.',
    aircraftId: 'air_cyborg',
    aircraftName: 'Gunship Rotor-Duplo Valquíria-H',
    aircraftSummary:
        'Helicóptero gunship blindado em tandem de Legião Cromo-Valquíria (Requer 2+ Cristais). Rotores duplos contra-rotativos 3D, canhão rotativo sob o queixo e casulos laterais de foguetes termobáricos.',
    airHp: 720,
    airShield: 210,
    airArmor: 3,
    airSpeed: 5200,
    airDamage: 62,
    airRange: 6600,
    airCooldown: 14,
    airSplash: 1350,
    airSight: 8900,
  ),
  _FactionV4Upgrade(
    suffix: 'alien',
    factionId: 'astralAlien',
    reactorId: 'rea_alien',
    reactorName: 'Matriz Anelar de Plasma-Veyr',
    reactorSummary:
        'Reator dimensional 3D em cromo escuro com cilindros luminosos de plasma violeta e anéis de dobra (Requer 1+ Cristal). Gera +9 Mana/s, provê +10 de suprimento e materializa Cruzador de Dobra Áuriga-IX, Trípode Arconte-Veyr e Tecelão Acólito-9.',
    aircraftId: 'air_alien',
    aircraftName: 'Cruzador de Dobra Áuriga-IX',
    aircraftSummary:
        'Nave Estelar em crescente cromo-violeta de Conclave Astral de Veyr (Requer 2+ Cristais). Escudo defletor esférico espesso e canhão proeiro de antimatéria.',
    airHp: 590,
    airShield: 430,
    airArmor: 2,
    airSpeed: 5500,
    airDamage: 60,
    airRange: 7600,
    airCooldown: 15,
    airSplash: 1250,
    airSight: 9400,
  ),
  _FactionV4Upgrade(
    suffix: 'gaia',
    factionId: 'gaiaMonster',
    reactorId: 'rea_gaia',
    reactorName: 'Abóbada Incubadora Trovão-Vivo',
    reactorSummary:
        'Hangar bio-arquitetônico 3D de costelas quitinosas duplas abobadadas e espirais bioelétricas (Requer 1+ Cristal). Gera +9 Mana/s, provê +10 de suprimento e desperta Wyvern Bio-Elétrico Trovão-Verde, Morteiro Carapaça-Titã e Simbionte Larva-Mestre.',
    aircraftId: 'air_gaia',
    aircraftName: 'Wyvern Bio-Elétrico Trovão-Verde',
    aircraftSummary:
        'Criatura/Nave aérea alada senciente de Prole Senciente Gaia-Feral (Requer 2+ Cristais). Sobrevoa lagos e escarpas disparando relâmpagos bioelétricos.',
    airHp: 860,
    airShield: 140,
    airArmor: 3,
    airSpeed: 5100,
    airDamage: 64,
    airRange: 6400,
    airCooldown: 15,
    airSplash: 1300,
    airSight: 8900,
  ),
  _FactionV4Upgrade(
    suffix: 'virus',
    factionId: 'phageVirus',
    reactorId: 'rea_virus',
    reactorName: 'Silo Pandêmico Nanoviral-Ω',
    reactorSummary:
        'Silo subterrâneo blindado 3D com torre treliçada de lançamento e comportas bio-quânticas (Requer 1+ Cristal). Gera +9 Mana/s, provê +10 de suprimento e expele Dispersor Aéreo Nuvem-Negra, Devastador Químico Cápside-Pesada e Vetor Cápside-Alfa.',
    aircraftId: 'air_virus',
    aircraftName: 'Dispersor Aéreo Nuvem-Negra',
    aircraftSummary:
        'Nave-enxame aérea bio-sintética de Enxame Consciente Phage-Omega (Requer 2+ Cristais). Sobrevoa defesas terrestres despejando nuvens volumétricas de nanovírus corrosivos.',
    airHp: 680,
    airShield: 310,
    airArmor: 2,
    airSpeed: 5600,
    airDamage: 58,
    airRange: 7100,
    airCooldown: 15,
    airSplash: 1650,
    airSight: 9100,
  ),
];

List<String> _ensureOrderedList(List<dynamic> raw, List<String> canonical) {
  final set = <String>{...raw.map((e) => e as String), ...canonical};
  return canonical.where(set.contains).toList(growable: false);
}

void main() {
  final jsonFile = File('assets/data/game_objects.json');
  final decoded =
      jsonDecode(jsonFile.readAsStringSync()) as Map<String, dynamic>;

  decoded['schemaVersion'] = '4.4.0';

  final factions = (decoded['factions'] as List<dynamic>)
      .cast<Map<String, dynamic>>();
  for (final f in factions) {
    final fId = f['id'] as String;
    final up = _upgrades.where((u) => u.factionId == fId).firstOrNull;
    if (up != null) {
      f['reactorSpecId'] = up.reactorId;
      f['aircraftSpecId'] = up.aircraftId;
    }
    if (fId == 'solarHuman') {
      f['battleCryPtBr'] =
          'Pela mente humana eterna — avante às veias solares!';
    } else if (fId == 'axiomMachine') {
      f['primaryColorHex'] = '#38BDF8';
      f['accentColorHex'] = '#E2E8F0';
      f['battleCryPtBr'] =
          'Cálculo concluído — a Terra curvar-se-á às máquinas!';
      f['voicePitch'] = 0.72;
      f['voiceRate'] = 0.94;
    } else if (fId == 'chromeCyborg') {
      f['primaryColorHex'] = '#FF3D71';
      f['accentColorHex'] = '#FB923C';
      f['summary'] =
          'Assalto relâmpago biomecânico de altíssimo impacto, forjas termo-nucleares, aura de sangue sintético pressurizado, frenesi adrenal e mechas de salva termobárica.';
      f['purposeSummary'] =
          'A Soberania da Forja Viva — dominar as TerraVeins para alimentar as Grandes Forjas de Ascensão, unindo paixão visceral e poder industrial na imortalidade biomecânica.';
      f['battleCryPtBr'] =
          'Sangue quente e aço frio — avancem sem piedade!';
      f['voicePitch'] = 1.18;
      f['voiceRate'] = 1.08;
    } else if (fId == 'astralAlien') {
      f['primaryColorHex'] = '#A855F7';
      f['accentColorHex'] = '#22D3EE';
      f['battleCryPtBr'] =
          'As estrelas reclamam este mundo — marchemos pelo cosmos!';
      f['voicePitch'] = 0.86;
      f['voiceRate'] = 0.96;
    } else if (fId == 'gaiaMonster') {
      f['battleCryPtBr'] =
          'A Terra ruge por nossas presas — esmaguem os invasores!';
      f['voicePitch'] = 0.65;
      f['voiceRate'] = 0.92;
    } else if (fId == 'phageVirus') {
      f['battleCryPtBr'] =
          'Nós somos o código vivo — espalhem a infecção perfeita!';
    }
  }

  final rawObjects = (decoded['objects'] as List<dynamic>)
      .cast<Map<String, dynamic>>();
  final byId = <String, Map<String, dynamic>>{
    for (final o in rawObjects) o['id'] as String: o,
  };

  // Canonical Character 1 — Aurélio Vance (`solarHuman`) & Helioprism Order definitions
  final heroSolar = byId['hero_solar']!;
  heroSolar['battleCryPtBr'] =
      'Pela mente humana eterna — avante às veias solares!';
  heroSolar['abilitySummary'] =
      'Ergue uma cúpula fotônica refrativa (5.2 cél.) que restaura escudos/HP aliados, reduz recarga de armas (Sincronia Sináptica) e incinera inimigos com luz coerente — escalonando por Cristais Solares plugados e disparando sobrecarga orbital com a Lança Alvorada-Ω.';
  heroSolar['passiveSummary'] =
      'Cristais Solares canalizam +2 Mana/s extras (~+15% de eficiência luminosa) enquanto Aurélio vive, e aliados próximos a Aurélio ou a Cristais Solares concluídos recebem regeneração luminosa adicional de escudos a cada segundo.';

  final prjStdSolar = byId['prj_std_solar']!;
  prjStdSolar['name'] = 'Pulso Energético Solar';
  prjStdSolar['roleSummary'] =
      'Pulso fotônico coerente disparado por Aurélio Vance e pelas forças da Ordem Noosférica Helioprisma.';

  final prjUltSolar = byId['prj_ult_solar']!;
  prjUltSolar['name'] = 'Disparo Supremo Orbital "Alvorada-Ω"';
  prjUltSolar['roleSummary'] =
      'Duplo feixe orbital contínuo de alta energia com ponto de ignição solar incandescente da Lança Orbital "Alvorada-Ω".';

  // Canonical Character 2 — AXIOM-0 (`axiomMachine`) & Sovereign Domain Axiom-Zero definitions
  final heroAxiom = byId['hero_axiom']!;
  heroAxiom['roleSummary'] =
      'O Demiurgo de Silício e Construtor Soberano (desperto em 2609). Blindagem titânica abissal, Compilação Matrioshka, Malha Auto-Reparadora e forjador exclusivo do Canhão de Horizonte "Kronos-Null".';
  heroAxiom['battleCryPtBr'] =
      'Cálculo concluído — a Terra curvar-se-á às máquinas!';
  heroAxiom['abilitySummary'] =
      'Detona pulso gravitacional-PEM (5.0 cél.) que restaura integridade/defletores aliados com Overclock de Cálculo-Zero, drena escudos inimigos, causa implosão gravitacional com travamento lógico PEM e converte entropia em escudo próprio — escalonando por Cristais Quânticos e sobrecarga Kronos-Null.';
  heroAxiom['passiveSummary'] =
      'Compilação Matrioshka (+2 Mana/s extras por Cristal Quântico enquanto AXIOM-0 vive) e Malha Auto-Reparadora (+7 HP/s base em todas as entidades sintéticas concluídas, mais +5 HP/s e +3 Escudo/s extras no raio matricial de 6.5 cél. de AXIOM-0 ou Cristais Quânticos).';

  final prjStdAxiom = byId['prj_std_axiom']!;
  prjStdAxiom['name'] = 'Pulso Gauss-Quântico Axiom';
  prjStdAxiom['roleSummary'] =
      'Projétil eletromagnético hiper-coerente disparado por AXIOM-0 e pela legião do Domínio Soberano Axiom-Zero.';

  final prjUltAxiom = byId['prj_ult_axiom']!;
  prjUltAxiom['name'] = 'Disparo Supremo Orbital/Horizonte "Kronos-Null"';
  prjUltAxiom['roleSummary'] =
      'Feixe duplo de horizonte de eventos e micro-singularidade implosiva em área do Canhão de Horizonte "Kronos-Null".';

  // Canonical Character 3 — Valéria Kross (`chromeCyborg`) & Legião Cromo-Valquíria definitions
  final heroCyborg = byId['hero_cyborg']!;
  heroCyborg['roleSummary'] =
      'Valquíria Biomecânica Soberana e Construtora de Guerra da Forja Viva. Couraça em titânio-cromo com asas dorsais termo-adrenais, acopla-se ao Lobo Blindado Fenrir-V8 e forja a Alabarda "Ragnarok-Prime".';
  heroCyborg['battleCryPtBr'] =
      'Sangue quente e aço frio — avancem sem piedade!';
  heroCyborg['abilityName'] = 'Impacto Adrenal-Titânio';
  heroCyborg['abilitySummary'] =
      'Detona onda de choque termo-sísmica rubra (4.6 cél.) que rasga formações inimigas, drena bio-energia e escudos para Valéria por alvo atingido, restaura HP/escudos aliados e acelera pela metade a recarga das armas (Assalto Implacável) — escalonando por Cristais Termo-Cromo e sobrecarregando com a Alabarda Ragnarok-Prime.';
  heroCyborg['passiveName'] = 'Reator Cromo-Fúria & Forja Viva';
  heroCyborg['passiveSummary'] =
      'Cristais Termo-Cromo canalizam +2 Mana/s extras enquanto Valéria vive; aliados próximos a Valéria ou às Forjas (Valhala-Prime e Valquíria-H) regeneram +6 HP/s de sangue sintético pressurizado; e tropas abaixo de 75% HP entram em frenesi (+20% velocidade e recarga acelerada).';

  final prjStdCyborg = byId['prj_std_cyborg']!;
  prjStdCyborg['name'] = 'Pulso Termo-Cinético Cromo';
  prjStdCyborg['roleSummary'] =
      'Disparo termo-cinético de alta pressão disparado por Valéria Kross e pela Legião Cromo-Valquíria.';

  final prjUltCyborg = byId['prj_ult_cyborg']!;
  prjUltCyborg['name'] =
      'Disparo Supremo — Alabarda Termo-Cinética "Ragnarok-Prime"';
  prjUltCyborg['roleSummary'] =
      'Feixe e crescente duplo termo-cinético incandescente rubro-solar com ponto de ignição vulcânico da Alabarda "Ragnarok-Prime".';

  // Canonical Character 4 — Zha'Kael (`astralAlien`) & Conclave Astral de Veyr definitions
  final heroAlien = byId['hero_alien']!;
  heroAlien['roleSummary'] =
      'Hierarca Estelar de Veyr e Tecelão de Pináculos (viajante da constelação de Áuriga). Escudos dimensionais espessos, levitação psíquica, comunhão aérea com a Arraia Celeste Nebulosa-X e forjador do Cetro de Quasar "Estrela de Veyr".';
  heroAlien['battleCryPtBr'] =
      'As estrelas reclamam este mundo — marchemos pelo cosmos!';
  heroAlien['abilityName'] = 'Tempestade Astral de Áuriga';
  heroAlien['abilitySummary'] =
      'Abre fendas orbitais num raio de 5.5 cél. que restauram escudos/HP aliados concluídos, precipitam fragmentos de quasar e aplicam Compressão Gravitacional nas armas de inimigos operacionais — escalonando até 4 Cristais Astrais plugados e em sobrecarga estelar com o Cetro de Quasar "Estrela de Veyr".';
  heroAlien['passiveName'] = 'Véu Dimensional';
  heroAlien['passiveSummary'] =
      'Ancoragem de Nova Veyr canaliza +1 Mana/s extra por Cristal Astral enquanto Zha\'Kael vive; toda a facção regenera escudos com o dobro da taxa basal (7/s), e aliados concluídos a até 6.5 cél. de Zha\'Kael ou de Cristais Astrais recebem +4 Escudo/s adicionais (11/s totais).';

  final prjStdAlien = byId['prj_std_alien']!;
  prjStdAlien['name'] = 'Pulso de Antimatéria Astral';
  prjStdAlien['roleSummary'] =
      'Pulso violeta-ciano de antimatéria com núcleo de estrela de nêutrons disparado por Zha\'Kael e pelo Conclave Astral de Veyr.';

  final prjUltAlien = byId['prj_ult_alien']!;
  prjUltAlien['name'] = 'Disparo Supremo Quasar "Estrela de Veyr"';
  prjUltAlien['roleSummary'] =
      'Feixes duplos contínuos de quasar violeta-magenta com colapso gravitacional ciano-branco em área do Cetro de Quasar "Estrela de Veyr".';

  // Canonical Character 5 — Krag'Mora (`gaiaMonster`) & Prole Senciente Gaia-Feral definitions
  final heroGaia = byId['hero_gaia']!;
  heroGaia['battleCryPtBr'] =
      'A Terra ruge por nossas presas — esmaguem os invasores!';
  heroGaia['roleSummary'] =
      'Titã Simbiótico da Terra Viva e Patriarca Alfa Bio-Senciente. Vitalidade titânica, florescimento celular selvagem, simbiose terrestre com o Behemoth Escama-Trovão e criador do Canhão Simbiótico "Coração de Gaia".';
  heroGaia['abilityName'] = 'Erupção Bio-Tectônica';
  heroGaia['abilitySummary'] =
      'Rompe a crosta num raio de 5.0 cél. com raízes quitinosas e magma neuro-ácido: cura profundamente HP/escudos aliados, acelera a prontidão de ataque (Instinto Alfa), entorpece armas inimigas (+30 ticks com teto determinístico) e sifona biomassa vital para Krag\'Mora — escalonando por Cristais Bio-Ressonantes e em sobrecarga vulcânica com o Canhão Simbiótico "Coração de Gaia".';
  heroGaia['passiveName'] = 'Fome Evolutiva';
  heroGaia['passiveSummary'] =
      'Cristais Bio-Ressonantes canalizam +2 Mana/s extras (Ressonância da Mãe Feral) enquanto Krag\'Mora vive; toda a prole/arquitetura regenera +9 HP/s organicamente, e aliados a até 6.5 cél. de Krag\'Mora ou de Cristais Bio-Esmeralda concluídos recebem +6 HP/s extras (+15 HP/s totais) e +3 escudo/s de Florescimento Selvagem.';

  final prjStdGaia = byId['prj_std_gaia']!;
  prjStdGaia['name'] = 'Espinho Bio-Elétrico Neuro-Ácido';
  prjStdGaia['roleSummary'] =
      'Disparo orgânico-voltaico revestido de plasma neuro-ácido disparado por Krag\'Mora e pela Prole Senciente de Gaia-Feral.';

  final prjUltGaia = byId['prj_ult_gaia']!;
  prjUltGaia['name'] = 'Meteoro Bio-Vulcânico "Coração de Gaia"';
  prjUltGaia['roleSummary'] =
      'Disparo cataclísmico de magma bio-ácido e relâmpagos verde-esmeralda da Arma Suprema Canhão Simbiótico "Coração de Gaia".';

  // Canonical Character 6 — Nyx-Phage (`phageVirus`) & Phage-Omega Conscious Swarm definitions
  final heroVirus = byId['hero_virus']!;
  heroVirus['battleCryPtBr'] =
      'Nós somos o código vivo — espalhem a infecção perfeita!';
  heroVirus['abilitySummary'] =
      'Libera nuvem pandêmica quântica de Transdução Ômega (5.4 cél.) que restaura escudos/HP aliados, corrói inimigos e retarda recarga de armas inimigas, além de sintetizar Mana extra e regenerar Nyx-Phage — escalonando por Cristais Virais plugados e disparando sobrecarga atômica com a Foice Paciente Zero-Ω.';
  heroVirus['passiveSummary'] =
      'Cada Cristal viral plugado canaliza +2 Mana/s extras enquanto Nyx-Phage vive (ou com 2+ Cristais ativos na colmeia), amplia a velocidade da colmeia quântica (+4% por Cristal até +16%) e projeta homeostase nanoviral (+5 escudo e +6 HP/s) aos aliados próximos a Nyx-Phage ou a Cristais Virais concluídos.';

  final prjStdVirus = byId['prj_std_virus']!;
  prjStdVirus['name'] = 'Esporo Quântico Nanoviral';
  prjStdVirus['roleSummary'] =
      'Cápsula molecular bioluminescente disparada por Nyx-Phage e pelas forças do Enxame Consciente Phage-Omega.';

  final prjUltVirus = byId['prj_ult_virus']!;
  prjUltVirus['name'] = 'Rasgo Molecular "Paciente Zero-Ω"';
  prjUltVirus['roleSummary'] =
      'Onda crescente helicoidal de clivagem atômica com filamentos magenta-esmeralda e ponto de ruptura cápside da Foice Molecular "Paciente Zero-Ω".';

  // Refine iconic Chaos spider-mech (`mon_axiom`) & heavy ground viral tank (`mac_virus`)
  final monAxiom = byId['mon_axiom']!;
  monAxiom['name'] = 'Aracno-Chaos Polimórfico';
  monAxiom['roleSummary'] =
      'Monstro Sintético quadrúpede de assalto de Domínio Soberano Axiom-Zero (Requer 1+ Cristal). Patas mecânicas articuladas em cromo-titânio inspiradas na linhagem Chaos e malha auto-reparadora.';
  monAxiom['maxHp'] = 700;
  monAxiom['maxShield'] = 140;
  monAxiom['armor'] = 3;
  monAxiom['attackDamage'] = 40;
  monAxiom['attackRangeMilliCells'] = 4400;

  final macVirus = byId['mac_virus']!;
  macVirus['name'] = 'Devastador Químico Cápside-Pesada';
  macVirus['category'] = 'machine';
  macVirus['roleSummary'] =
      'Tank Pesado Químico-Viral de Enxame Consciente Phage-Omega (Requer 2+ Cristais). Chassi couraçado sobre esteiras infectadas com cilindros gêmeos que disparam obuses de dissolução molecular em área.';
  macVirus['maxHp'] = 1020;
  macVirus['maxShield'] = 280;
  macVirus['armor'] = 4;
  macVirus['moveSpeedMilliCellsPerSec'] = 2650;
  macVirus['attackDamage'] = 80;
  macVirus['attackRangeMilliCells'] = 8100;
  macVirus['attackCooldownTicks'] = 22;
  macVirus['splashRadiusMilliCells'] = 2250;
  macVirus['isFlying'] = false;

  for (final up in _upgrades) {
    final s = up.suffix;
    byId[up.reactorId] = <String, dynamic>{
      'id': up.reactorId,
      'name': up.reactorName,
      'faction': up.factionId,
      'category': 'structure',
      'roleSummary': up.reactorSummary,
      'maxHp': 1320,
      'maxShield': 320,
      'armor': 3,
      'moveSpeedMilliCellsPerSec': 0,
      'attackDamage': 20,
      'attackRangeMilliCells': 6000,
      'attackCooldownTicks': 20,
      'splashRadiusMilliCells': 0,
      'sightRangeMilliCells': 8800,
      'collisionRadiusMilliCells': 1320,
      'manaCost': 195,
      'requiredCrystals': 1,
      'manaPerSec': 9,
      'isMainBase': false,
      'isResourceDropoff': true,
      'supplyCost': 0,
      'supplyProvided': 10,
      'buildTicks': 70,
      'projectileId': 'prj_std_$s',
      'producesIds': <String>['bld_$s', 'mac_$s', up.aircraftId],
      'buildsIds': <String>[],
      'businessRuleRefs': <String>['RN-002', 'RN-004'],
    };

    byId[up.aircraftId] = <String, dynamic>{
      'id': up.aircraftId,
      'name': up.aircraftName,
      'faction': up.factionId,
      'category': 'aircraft',
      'roleSummary': up.aircraftSummary,
      'maxHp': up.airHp,
      'maxShield': up.airShield,
      'armor': up.airArmor,
      'moveSpeedMilliCellsPerSec': up.airSpeed,
      'attackDamage': up.airDamage,
      'attackRangeMilliCells': up.airRange,
      'attackCooldownTicks': up.airCooldown,
      'splashRadiusMilliCells': up.airSplash,
      'sightRangeMilliCells': up.airSight,
      'collisionRadiusMilliCells': 640,
      'manaCost': 215,
      'requiredCrystals': 2,
      'isFlying': true,
      'supplyCost': 3,
      'supplyProvided': 0,
      'buildTicks': 56,
      'projectileId': 'prj_std_$s',
      'producesIds': <String>[],
      'buildsIds': <String>[],
      'businessRuleRefs': <String>['RN-007', 'RN-009'],
    };

    final hero = byId['hero_$s']!;
    hero['producesIds'] = _ensureOrderedList(
      hero['producesIds'] as List<dynamic>,
      <String>['mnt_$s', 'mon_$s', 'mac_$s', up.aircraftId, 'ult_$s'],
    );
    hero['buildsIds'] = _ensureOrderedList(
      hero['buildsIds'] as List<dynamic>,
      <String>['str_crystal_$s', 'bas_$s', up.reactorId, 'wep_$s'],
    );

    final base = byId['bas_$s']!;
    base['producesIds'] = _ensureOrderedList(
      base['producesIds'] as List<dynamic>,
      <String>['bld_$s', 'mon_$s', 'mac_$s', up.aircraftId, 'hero_$s'],
    );
    final bldName = byId['bld_$s']!['name'] as String;
    final monName = byId['mon_$s']!['name'] as String;
    final macName = byId['mac_$s']!['name'] as String;
    final facName = factions
        .firstWhere((f) => f['id'] == up.factionId)['name'] as String;
    base['roleSummary'] = s == 'cyborg'
        ? 'Cidadela-Forja Soberana 3D de $facName com chaminés industriais gêmeas, câmara arterial rubra e fornalha incandescente. Gera +6 Mana/s, provê +16 de suprimento, irradia aura da Forja Viva (+6 HP/s) e cria $bldName, $monName, $macName e ${up.aircraftName}.'
        : 'Base Soberana 3D de $facName. Gera fluxo basal de Mana (+6/s), provê suprimento (+16) e cria $bldName, $monName, $macName e ${up.aircraftName}.';

    final bld = byId['bld_$s']!;
    bld['producesIds'] = _ensureOrderedList(
      bld['producesIds'] as List<dynamic>,
      <String>['mon_$s', 'mac_$s', up.aircraftId],
    );
    bld['buildsIds'] = _ensureOrderedList(
      bld['buildsIds'] as List<dynamic>,
      <String>['str_crystal_$s', 'bas_$s', up.reactorId, 'wep_$s'],
    );
  }

  // Assemble deterministic canonical object order
  final orderedObjects = <Map<String, dynamic>>[];
  for (final o in rawObjects) {
    final id = o['id'] as String;
    if (id.startsWith('prj_') ||
        id.startsWith('res_') ||
        id.startsWith('obs_')) {
      orderedObjects.add(o);
    }
  }
  for (final up in _upgrades) {
    final s = up.suffix;
    for (final id in <String>[
      'hero_$s',
      'bas_$s',
      up.reactorId,
      'str_crystal_$s',
      'bld_$s',
      'mnt_$s',
      'mon_$s',
      'mac_$s',
      up.aircraftId,
      'wep_$s',
      'ult_$s',
    ]) {
      orderedObjects.add(byId[id]!);
    }
  }

  decoded['objects'] = orderedObjects;
  final formattedJson =
      '${const JsonEncoder.withIndent('  ').convert(decoded)}\n';
  jsonFile.writeAsStringSync(formattedJson);

  // Validate with GameCatalog & regenerate docs/GAME_OBJECTS_CATALOG.md
  final catalog = GameCatalog.fromJsonString(formattedJson);

  final md = StringBuffer()
    ..writeln(
      '# 🧬 Catálogo Técnico Completo — TERRAVEIN: SOVEREIGNS OF 3021 (`v${catalog.schemaVersion}`)',
    )
    ..writeln()
    ..writeln(
      '> Catálogo determinístico oficial ([`assets/data/game_objects.json`](../assets/data/game_objects.json), checksum FNV-1a `#${catalog.checksumHex}`) contendo **${catalog.objects.length} entidades modeladas em 3D** distribuídas entre as **6 Classes Jogáveis de Soberano** e o **Ecossistema da Terra 3021**.',
    )
    ..writeln()
    ..writeln('---')
    ..writeln()
    ..writeln('## 👑 Matriz 3D das 6 Classes Jogáveis (Soberanos da Terra 3021)')
    ..writeln()
    ..writeln(
      '| Classe / Facção | Soberano | Base 3D & Usina-Hangar 3D | Construtor 3D | Montaria 3D | Monstro / Vírus 3D | Tank Pesado 3D | Nave Aérea 3D | Arma Suprema (3+💎) |',
    )
    ..writeln(
      '| :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- |',
    );

  for (final f in catalog.playableFactions) {
    final hero = catalog.byId(f.heroSpecId).name;
    final heroCell = switch (f.id) {
      FactionId.solarHuman =>
        '**[$hero](./AURELIO_VANCE_DOSSIER.md)** ([Rig 3D DP](./AURELIO_VANCE_SKELETON_AND_MOVEMENT.md))',
      FactionId.axiomMachine =>
        '**[$hero](./AXIOM_0_DOSSIER_AND_TROOPS.md)** ([Rig 3D DP](./AXIOM_0_SKELETON_AND_MOVEMENT.md))',
      FactionId.chromeCyborg =>
        '**[$hero](./CHROME_VALKYRIE_DOSSIER.md)** ([Rig 3D DP](./CHROME_VALKYRIE_KINEMATICS_AND_RIGGING.md))',
      FactionId.astralAlien =>
        '**[$hero](./ZHA_KAEL_CONCLAVE_VEYR.md)** ([Rig 3D DP](./ZHA_KAEL_SKELETAL_KINEMATICS_AND_DP.md))',
      FactionId.gaiaMonster =>
        '**[$hero](./KRAG_MORA_DOSSIER.md)** ([Rig 3D DP](./KRAG_MORA_KINEMATICS_AND_SKELETON.md))',
      FactionId.phageVirus =>
        '**[$hero](./NYX_PHAGE_CHARACTER_AND_TROOPS.md)** ([Rig 3D DP](./NYX_PHAGE_KINEMATICS_AND_RIGGING.md))',
      _ => '**$hero**',
    };
    final base = catalog.byId(f.baseSpecId).name;
    final rea = catalog.byId(f.reactorSpecId).name;
    final bld = catalog.byId(f.builderSpecId).name;
    final mnt = catalog.byId(f.mountSpecId).name;
    final mon = catalog.byId(f.monsterSpecId).name;
    final mac = catalog.byId(f.machineSpecId).name;
    final air = catalog.byId(f.aircraftSpecId).name;
    final ult = catalog.byId(f.ultimateWeaponSpecId).name;
    md.writeln(
      '| **${f.classTitle}** | $heroCell | $base / $rea | $bld | $mnt | $mon | $mac | $air | **$ult** |',
    );
  }

  md
    ..writeln()
    ..writeln('---')
    ..writeln()
    ..writeln('## 🎙️ Gritos de Guerra em Português (`pt-BR`)')
    ..writeln();

  for (final f in catalog.playableFactions) {
    final hero = catalog.byId(f.heroSpecId).name;
    md.writeln('- **$hero** (*${f.name}*): *"${f.battleCryPtBr}"*');
  }

  md
    ..writeln()
    ..writeln('---')
    ..writeln()
    ..writeln(
      '## 📋 Lista Técnica Completa (${catalog.objects.length} Objetos • Checksum `#${catalog.checksumHex}`)',
    )
    ..writeln()
    ..writeln(
      '| ID | Nome | Facção | Categoria | Mana | Cristais Req. | HP / Escudo | Dano |',
    )
    ..writeln(
      '| :--- | :--- | :--- | :--- | :---: | :---: | :---: | :---: |',
    );

  for (final o in catalog.objects) {
    md.writeln(
      '| `${o.id}` | **${o.name}** | `${o.faction.name}` | `${o.category.name}` | ${o.manaCost} | ${o.requiredCrystals} | ${o.maxHp} / ${o.maxShield} | ${o.attackDamage} |',
    );
  }

  md
    ..writeln()
    ..writeln('---')
    ..writeln()
    ..writeln('## 🔗 Navegação')
    ..writeln('- [Portal Principal (`README.md`)](../README.md)')
    ..writeln(
      '- [Dossiê Aurélio Vance & Ordem Helioprisma (`AURELIO_VANCE_DOSSIER.md`)](./AURELIO_VANCE_DOSSIER.md)',
    )
    ..writeln(
      '- [Esqueleto 3D & Programação Dinâmica Helioprisma (`AURELIO_VANCE_SKELETON_AND_MOVEMENT.md`)](./AURELIO_VANCE_SKELETON_AND_MOVEMENT.md)',
    )
    ..writeln('- [Bíblia da Terra 3021 (`EARTH_3021_LORE.md`)](./EARTH_3021_LORE.md)')
    ..writeln('- [Dossiê Canônico do Vale da Singularidade Viva (`SINGULARITY_VALLEY_NEXUS.md`)](./SINGULARITY_VALLEY_NEXUS.md)')
    ..writeln('- [Regras de Negócio (`BUSINESS_RULES.md`)](./BUSINESS_RULES.md)');

  File('docs/GAME_OBJECTS_CATALOG.md').writeAsStringSync(md.toString());
  stdout.writeln(
    'Synced v${catalog.schemaVersion} | checksum=${catalog.checksumHex} | objects=${catalog.objects.length}',
  );
}
