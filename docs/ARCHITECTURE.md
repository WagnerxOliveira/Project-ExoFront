# Arquitetura de Software e Modelagem 2.5D/3D — TERRAVEIN: SOVEREIGNS OF 3021 (`v5.0.0+25`)

> Explicação clara e completa de como o código de **TERRAVEIN: SOVEREIGNS OF 3021 (`v5.0.0+25`)** está estruturado para unir simulação RTS determinística bit a bit (`Fix32`) em mapa continental `16×` (`256×168`), motor híbrido `2.5D PBR Skinned-Atlas + Skeletal DP O(1)` (`HdIsometricAtlasRenderer`) e renderização volumétrica `render3d` Zero-GC a `60–144 FPS` no celular e no navegador.

**Navegação rápida:** [Voltar ao README](../README.md) • [Dossiê do Vale (`SINGULARITY_VALLEY_NEXUS.md`)](./SINGULARITY_VALLEY_NEXUS.md) • [Objetos 3D, SAT DP `O(1)`, Ventos & Crateras (`MAP_OBJECTS_AND_DESTRUCTION.md`)](./MAP_OBJECTS_AND_DESTRUCTION.md) • [Construções & Cristais 3D (`SOVEREIGN_STRUCTURES_AND_CRYSTALS.md`)](./SOVEREIGN_STRUCTURES_AND_CRYSTALS.md) • [Esqueleto & DP Aurélio Vance (`AURELIO_VANCE_SKELETON_AND_MOVEMENT.md`)](./AURELIO_VANCE_SKELETON_AND_MOVEMENT.md) • [Esqueleto & DP AXIOM-0 (`AXIOM_0_SKELETON_AND_MOVEMENT.md`)](./AXIOM_0_SKELETON_AND_MOVEMENT.md) • [Dossiê AXIOM-0 (`AXIOM_0_DOSSIER_AND_TROOPS.md`)](./AXIOM_0_DOSSIER_AND_TROOPS.md) • [Esqueleto & DP Zha'Kael (`ZHA_KAEL_SKELETAL_KINEMATICS_AND_DP.md`)](./ZHA_KAEL_SKELETAL_KINEMATICS_AND_DP.md) • [Esqueleto & DP Krag'Mora (`KRAG_MORA_KINEMATICS_AND_SKELETON.md`)](./KRAG_MORA_KINEMATICS_AND_SKELETON.md) • [Rigging & DP Nyx-Phage (`NYX_PHAGE_KINEMATICS_AND_RIGGING.md`)](./NYX_PHAGE_KINEMATICS_AND_RIGGING.md) • [Guia de Instalação e Stack](./SETUP_AND_STACK.md) • [Segurança e Supabase](./SECURITY_AND_SUPABASE.md) • [Catálogo 3D (83 Entidades)](./GAME_OBJECTS_CATALOG.md)

---

## 1. Diagrama Geral da Arquitetura

```mermaid
flowchart TD
    subgraph Client["Aplicativo Unico Flutter 3.47.5 (Android, iOS e WebAssembly)"]
        UI["Menu 6 Soberanos, Cronicas, Duelo, Replays & HUD com Retrato 3D"]
        Minimap["Minimapa Tatico Interativo + Alertas de Raio"]
        R3D["Motor Isometrico Volumetrico 3D (lib/src/game/render3d)"]
        Flame["ExoFrontFlameGame (60-144 FPS + Painter's Depth Sort Y)"]
        Audio["Trilha Musical + Sintese PCM 16-bit + Vozes PT-BR"]
        Lockstep["Cliente Lockstep 1v1 (LockstepRoomService)"]
        Updater["Auto-Atualizador Discreto 1 Toque (SHA-256 + OpenFilex)"]
    end

    subgraph Core["Pacote Puro Dart: packages/exofront_core"]
        ECS["SimulationWorld (Struct-of-Arrays ECS a 20 Hz + Fog of War)"]
        Fix32["Matematica Ponto Fixo Fix32 (Q16.16) + DeterministicRng"]
        Flow["FlowFieldGrid (Dijkstra + Vetores 8 Direcoes)"]
        Scenarios["Earth3021MapLayout (terra_3021_nexus) + CampaignActs + MatchReplay"]
        Catalog["GameCatalog v4.4.0 (83 Entidades 3D + Hash FNV-1a b1f361fa)"]
    end

    subgraph Cloud["Infraestrutura Cloud & Distribuicao"]
        Vercel["Vercel CDN Global (https://project-exofront.vercel.app)"]
        GH["GitHub Releases (APKs Assinados + .sha256 + iOS IPA)"]
        Supa["Supabase PG17 (Auth + FORCE RLS + Edge Functions + Realtime Privado)"]
    end

    UI -->|"CommandIntent"| ECS
    Minimap --> Flame
    ECS --> Fix32
    ECS --> Flow
    Scenarios --> ECS
    Catalog --> ECS
    ECS -->|"Arrays Contiguos + SimVfxEvent"| Flame
    Flame --> R3D
    UI --> R3D
    Flame --> Audio
    Lockstep <-->|"Canal Privado match:uuid"| Supa
    Lockstep -->|"CommandIntent Remoto"| ECS
    Updater -->|"1. Manifesto public.app_releases"| Supa
    Updater -->|"2. APK Verificado SHA-256"| GH
    UI -->|"Auth, Lobby & ELO"| Supa
    Client -.->|"Build Wasm Producao"| Vercel
```

---

## 2. Pilares de Engenharia do Motor RTS & Renderização 3D

1. **Struct-of-Arrays (Data-Oriented ECS), Escala Continental `256×168` & Grade Espacial Uniforme `O(1)`:** Em [`simulation_world.dart`](../packages/exofront_core/lib/src/ecs/simulation_world.dart), posições (`posXRaw`, `posYRaw`), vidas (`hp`), escudos (`shield`), estado de montaria (`heroMounted`), Arma Suprema (`heroUltimateEquipped`), filas de produção (`prodQueueSpecs`) e grades de **Névoa de Guerra (`fogTeam0`, `fogTeam1`, `fogGeneration` a `4 Hz`)** residem em arrays contíguos (`Int32List` / `Uint8List`) escalados para **`maxEntities = 2048`**, **`maxProjectiles = 768`**, **`maxFlowFields = 48`** (com `Uint8List _flowRefreshMark` seguro em JS/Wasm), **`_socketSlots = Int32List(64)`** (25 Santuários), memoização `O(1)` de `FlowField` por `(goalKey, _terrainStamp)`, *high-water marks* densos (`activeHighWaterSlot`, `projHighWaterSlot`) e **Grade Espacial Uniforme duplamente encadeada (`O(1)`)**, preservando 100% do determinismo `stateHashHex` e do checksum `b1f361fa`.
2. **Motor Híbrido `2.5D PBR Skinned-Atlas + Skeletal DP O(1)` (`lib/src/game/render3d/`):**
   - [`hd_isometric_atlas_renderer.dart`](../lib/src/game/render3d/hd_isometric_atlas_renderer.dart): Carrega os 7 Atlas HD RGBA (`assets/atlases/`) em boot assíncrono `O(1)` e aplica deformação esquelética `2.5D` Zero-GC via grade articulada `4×4` em `Float32List` pré-alocados (`Canvas.drawVertices`), dirigida pelos 6 motores DP `O(1)`, com espelhamento `360°` limpo (`cos(yaw)`), sombras de contato em `Z = 0`, clarões balísticos, escudos 3D translúcidos, fumaça/chamas progressivas e fallback transparente em `Iso3D` para testes headless sem bundle.
   - **Renderização Continental `O(V_viewport)` por Chunks `32×32`, Fog RLE & Minimapa Geracional:** Em [`exofront_flame_game.dart`](../lib/src/game/exofront_flame_game.dart), o vale `256×168` (`43.008` células) é particionado em `8 × 6 = 48` chunks preguiçosos de `32×32` células (`ui.Picture` sob demanda, desenhando apenas `4–9` chunks visíveis por frame), com 3 pontes *frustum-culled*, *Fog of War* por **Scanline RLE** (`O(V_viewport)`) e [`tactical_minimap.dart`](../lib/src/ui/widgets/tactical_minimap.dart) cacheado em `ui.Picture` invalidado apenas quando `simWorld.fogGeneration` muda (`4 Hz`).
   - [`iso_volumetric_primitives.dart`](../lib/src/game/render3d/iso_volumetric_primitives.dart): Projeção axonométrica/dimétrica `(lx, ly, lz) -> (screenX, screenY)` com `tiltY = 0.64`, `zScale = 0.88`, *back-face culling* analítico (`ny > 0`), iluminação Lambertiana zenital-noroeste em 3 tons, domos com brilho especular, rampas com listras de alerta, patas articuladas 3D, escudos esféricos translúcidos e incêndios estruturais progressivos.
   - [`structures_3d_models.dart`](../lib/src/game/render3d/structures_3d_models.dart): Modelagem 3D exclusiva das Cidadelas Soberanas, Usinas-Hangares (torres hiperbólicas gêmeas, esferas reatoras, heliportos `H`, silos e abóbadas vivas), Cristais de Mana e Torres de Defesa com rotação `360°`.
   - [`units_3d_models.dart`](../lib/src/game/render3d/units_3d_models.dart): Modelagem 3D articulada dos 6 Soberanos, Construtores (incluindo caminhões de 6 e 8 rodas), Montarias, Monstros/Vírus (*Aracno-Chaos*), Tanks Pesados/Mechas e Naves Aéreas com sombra projetada deslocada por altitude.
   - [`solar_skeletal_rig.dart`](../lib/src/game/render3d/solar_skeletal_rig.dart): Motor esquelético hierárquico `solarHuman` (9 rigs topológicos `parentIndices[i] < i`) com **Programação Dinâmica bottom-up `SolarDpKinematics` em `Float64List` contíguo (`O(1)` lookup, fechamento periódico $S[64] = S[0]$, Zero-GC)** e interpolação sub-tick `20Hz -> 60–144 FPS` ([`AURELIO_VANCE_DOSSIER.md`](./AURELIO_VANCE_DOSSIER.md) • [`AURELIO_VANCE_SKELETON_AND_MOVEMENT.md`](./AURELIO_VANCE_SKELETON_AND_MOVEMENT.md)).
   - [`cyborg_skeletal_rig_3d.dart`](../lib/src/game/render3d/cyborg_skeletal_rig_3d.dart): Motor esquelético hierárquico `chromeCyborg` (13 rigs topológicos `parentIndex < index`) com **Programação Dinâmica bottom-up `CyborgKinematicDpTable` em `Float64List` estático (`O(1)` no melhor caso, `O(B)` no *cache miss*, Zero-GC)** e suavização sub-tick `60–144 FPS` ([`CHROME_VALKYRIE_DOSSIER.md`](./CHROME_VALKYRIE_DOSSIER.md) • [`CHROME_VALKYRIE_KINEMATICS_AND_RIGGING.md`](./CHROME_VALKYRIE_KINEMATICS_AND_RIGGING.md)).
   - [`astral_skeletal_kinematics_dp.dart`](../lib/src/game/render3d/astral_skeletal_kinematics_dp.dart): Motor esquelético hierárquico `astralAlien` (`12` arquétipos, `128` ossos topológicos `parentIndex < index`, `64` fases periódicas) com **`Tree-DP` bottom-up + Cinemática Inversa Analítica de 2 Ossos (`2-Bone IK`) tabulados em `Float64List` estático (`393,216` bytes, `O(1)` no melhor caso, Zero-GC)** e interpolação contínua Catmull-Rom `C¹` ([`ZHA_KAEL_CONCLAVE_VEYR.md`](./ZHA_KAEL_CONCLAVE_VEYR.md) • [`ZHA_KAEL_SKELETAL_KINEMATICS_AND_DP.md`](./ZHA_KAEL_SKELETAL_KINEMATICS_AND_DP.md)).
   - [`gaia_feral_skeleton_rig.dart`](../lib/src/game/render3d/gaia_feral_skeleton_rig.dart): Motor esquelético biomecânico `gaiaMonster` (`9` arquétipos `GaiaRigArchetype`, `16` fases canônicas alinhadas a `Iso3D.packModelKey.animQ`, `9.216` `double`s contíguos em `Float64List` Zero-GC) com **Programação Dinâmica viscoelástica periódica (`O(1)` estrito em tempo de renderização)**, ciclos terrestres *stance*/*swing* $C^1$, marcha hexápode em trípode alternado, acoplamento montado `2-Bone IK` e cinemática alar multi-falange ([`KRAG_MORA_DOSSIER.md`](./KRAG_MORA_DOSSIER.md) • [`KRAG_MORA_KINEMATICS_AND_SKELETON.md`](./KRAG_MORA_KINEMATICS_AND_SKELETON.md)).
   - [`phage_omega_skeleton_rig.dart`](../lib/src/game/render3d/phage_omega_skeleton_rig.dart): Motor esquelético topológico (`parentIndex[b] < b`) com **cinemática direta por Programação Dinâmica bottom-up `O(B)` sem recursão**, 18 LUTs harmônicas periódicas `Float64List(256)` pré-tabuladas em **`O(1)`** e chaves de pose de 52 bits Zero-GC ([`NYX_PHAGE_KINEMATICS_AND_RIGGING.md`](./NYX_PHAGE_KINEMATICS_AND_RIGGING.md)).
   - [`vfx_3d_models.dart`](../lib/src/game/render3d/vfx_3d_models.dart): Anéis elétricos concêntricos PEM, nuvens bio-pandêmicas volumétricas, explosões multi-estágio em cogumelo, feixes laser duplos contínuos e rastros de mísseis.
   - **Zero-GC Display-List Caching (`ui.Picture`), *Painter's Algorithm* & *Viewport Frustum Culling*:** Em [`iso_volumetric_primitives.dart`](../lib/src/game/render3d/iso_volumetric_primitives.dart) e [`exofront_flame_game.dart`](../lib/src/game/exofront_flame_game.dart), primitivas reutilizam `Paint`/`Path` estáticos, tabelas trigonométricas pré-calculadas, *shaders* unitários cacheados e *display lists* `ui.Picture` com fases fracionárias escalonadas e descarte diferido seguro, sustentando `170+` entidades 3D simultâneas + sombras aéreas (`Z = 0`) + projéteis + VFX volumétricos a `60–144 FPS` sem pausas de *Garbage Collector*.
3. **Aritmética `Fix32` (`Q16.16`):** Em [`fix32.dart`](../packages/exofront_core/lib/src/math/fix32.dart), números escalados por `65536` garantem que **Android ARM64**, **iOS** e **WebAssembly** produzam exatamente o mesmo `stateHashHex` em todos os ticks.
4. **Flow Fields Terrestres + Voo Livre Aéreo:** Esquadrões terrestres navegam em `O(1)` via [`flow_field.dart`](../packages/exofront_core/lib/src/pathfinding/flow_field.dart), enquanto unidades `aircraft` e montarias aladas cruzam lagos cristalinos e obstáculos com elevação `Z` real.

---

## 3. Mapa Completo de Pastas e Arquivos Principais

| Caminho | Responsabilidade |
| :--- | :--- |
| [`AGENTS.md`](../AGENTS.md) | Constituição permanente multidisciplinar ativa em todas as atualizações do projeto. |
| [`packages/exofront_core/`](../packages/exofront_core) | Motor determinístico puro em Dart (`fix32.dart`, `flow_field.dart`, `game_object_spec.dart`, `map_scenarios.dart`, `replay_data.dart` e `simulation_world.dart`). |
| [`assets/data/game_objects.json`](../assets/data/game_objects.json) | Fonte única de verdade (`v4.4.0`, checksum `b1f361fa`) das **83 entidades 3D** e das 6 classes de Soberanos. |
| [`lib/src/game/render3d/`](../lib/src/game/render3d) | Motor procedural isométrico volumétrico 3D (`iso_volumetric_primitives.dart`, `structures_3d_models.dart`, `units_3d_models.dart`, `vfx_3d_models.dart`). |
| [`lib/src/game/exofront_flame_game.dart`](../lib/src/game/exofront_flame_game.dart) | Renderizador Flame `60–144 FPS` com ordenação `Y`, *TerraVeins* elétricas, Névoa de Guerra e alertas de raio (`⚡`). |
| [`lib/src/ui/`](../lib/src/ui) | Intro Cinemática 3D, Console Soberano Centralizado `O(1)` com Gameplay Panorâmico ao Vivo ([`widgets/sovereign_live_backdrop.dart`](../lib/src/ui/widgets/sovereign_live_backdrop.dart)), Wordmark Metálico-Prismática ([`widgets/terravein_title_wordmark.dart`](../lib/src/ui/widgets/terravein_title_wordmark.dart)), Brasões/Ícones Vetoriais `O(1)` ([`widgets/terravein_icons.dart`](../lib/src/ui/widgets/terravein_icons.dart)), HUD de Batalha, Retrato 3D Rotativo ([`widgets/model_3d_preview_widget.dart`](../lib/src/ui/widgets/model_3d_preview_widget.dart)), Minimapa Tático e Códice 3D. |
| [`lib/src/services/`](../lib/src/services) | Orientação Paisagem (`screen_orientation_service.dart`), áudio/vozes `pt-BR` (`tactical_audio_service.dart`), Lockstep (`lockstep_room_service.dart`) e OTA `SHA-256` (`update_service.dart`). |
| [`supabase/`](../supabase) | Migrações SQL Zero-Trust e Edge Functions [`submit-match-result`](../supabase/functions/submit-match-result/index.ts) e [`matchmaking-lobby`](../supabase/functions/matchmaking-lobby/index.ts). |
| [`tool/`](../tool) | Utilitários de validação e sincronização (`print_catalog_checksum.dart`, `sync_catalog_docs.dart`, `verify_markdown_links.dart`). |
