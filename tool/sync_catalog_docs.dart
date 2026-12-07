import 'dart:io';

import 'package:exofront_core/exofront_core.dart';

/// Synchronizes `docs/GAME_OBJECTS_CATALOG.md` directly from the canonical
/// `assets/data/game_objects.json` without mutating or downgrading the JSON source.
void main() {
  final jsonFile = File('assets/data/game_objects.json');
  final rawText = jsonFile.readAsStringSync();
  final catalog = GameCatalog.fromJsonString(rawText);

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
      '| ID | Nome | Facção | Categoria | Mana | Cristais Req. | HP / Escudo | Dano | Build Ticks |',
    )
    ..writeln(
      '| :--- | :--- | :--- | :--- | :---: | :---: | :---: | :---: | :---: |',
    );

  for (final o in catalog.objects) {
    md.writeln(
      '| `${o.id}` | **${o.name}** | `${o.faction.name}` | `${o.category.name}` | ${o.manaCost} | ${o.requiredCrystals} | ${o.maxHp} / ${o.maxShield} | ${o.attackDamage} | ${o.buildTicks} |',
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
