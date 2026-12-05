# Arquitetura de Software e Engenharia de Games — Project ExoFront

> Explicação clara e completa de como o código do **Project ExoFront (`v1.0.0+2`)** está estruturado para rodar de forma fluida e determinística no celular e no navegador.

**Navegação rápida:** [Voltar ao README](../README.md) • [Guia de Instalação e Stack](./SETUP_AND_STACK.md) • [Segurança e Supabase](./SECURITY_AND_SUPABASE.md) • [Catálogo de Objetos (30 Entidades)](./GAME_OBJECTS_CATALOG.md)

---

## 1. Diagrama Geral da Arquitetura

```mermaid
flowchart TD
    subgraph Client["Aplicativo Unico Flutter (Android, iOS e WebAssembly)"]
        UI["Menu, Campanha, Escaramuca, Replays & HUD Tatico"]
        Minimap["Minimapa Tatico Interativo (TacticalMinimap)"]
        Flame["Renderizador Vetorial Flame 60-144 FPS + VFX + Fog Shroud"]
        Audio["Sintetizador PCM 16-bit em Memoria + Haptics"]
        Lockstep["Cliente Lockstep 1v1 (LockstepRoomService)"]
        Updater["Auto-Atualizador Discreto (SHA-256 + OpenFilex / Web Reload)"]
    end

    subgraph Core["Pacote Puro Dart: packages/exofront_core"]
        ECS["SimulationWorld (Struct-of-Arrays ECS a 20 Hz + Fog of War)"]
        Fix32["Matematica Ponto Fixo Fix32 (Q16.16) + DeterministicRng"]
        Flow["FlowFieldGrid (Dijkstra + Vetores 8 Direcoes)"]
        Scenarios["TheaterMaps (3 Mapas) + CampaignActs (3 Atos) + MatchReplay"]
        Catalog["GameCatalog v2.0.0 (30 Objetos + Hash FNV-1a ade2609a)"]
    end

    subgraph Cloud["Infraestrutura Cloud & Distribuicao"]
        Vercel["Vercel CDN Global (Build Web --wasm + Headers COOP/COEP)"]
        GH["GitHub Releases (APKs Assinados + .sha256 + iOS Bundle)"]
        Supa["Supabase PG17 (Auth + RLS Extremo + Edge Functions + Realtime Privado)"]
    end

    UI -->|"CommandIntent"| ECS
    Minimap --> Flame
    ECS --> Fix32
    ECS --> Flow
    Scenarios --> ECS
    Catalog --> ECS
    ECS -->|"Arrays Contiguos + SimVfxEvent"| Flame
    Flame --> Audio
    Lockstep <-->|"Canal Privado match:uuid"| Supa
    Lockstep -->|"CommandIntent Remoto"| ECS
    Updater -->|"1. Manifesto Versao"| Supa
    Updater -->|"2. APK Verificado"| GH
    UI -->|"Auth, Lobby & ELO"| Supa
    Client -.->|"Hospedado na Web"| Vercel
```

---

## 2. Pilares de Engenharia do Motor RTS

1. **Struct-of-Arrays (Data-Oriented ECS):** Em [`simulation_world.dart`](../packages/exofront_core/lib/src/ecs/simulation_world.dart), todas as posições (`posXRaw`, `posYRaw`), vidas (`hp`), escudos (`shield`), filas de produção (`prodQueueSpecs`), estados de construção (`underConstruction`) e grades de **Névoa de Guerra (`fogTeam0`, `fogTeam1`)** residem em arrays contíguos (`Int32List` / `Uint8List`), evitando pausas de *Garbage Collector*.
2. **Aritmética `Fix32` (`Q16.16`):** Em [`fix32.dart`](../packages/exofront_core/lib/src/math/fix32.dart), números são escalados por `65536`, garantindo que **Android ARM64**, **iOS** e **WebAssembly** produzam exatamente o mesmo hash FNV-1a (`stateHashHex`) em todos os ticks.
3. **Flow Fields Terrestres + Voo Direto Aéreo:** Em [`flow_field.dart`](../packages/exofront_core/lib/src/pathfinding/flow_field.dart), esquadrões terrestres compartilham campos de direção em `O(1)` contornando monólitos e estruturas, enquanto unidades `airUnit` atravessam livremente formações rochosas e fendas magmáticas.
4. **Replays e Lockstep Sem Peso:** Em [`replay_data.dart`](../packages/exofront_core/lib/src/replay/replay_data.dart), como toda a simulação é determinística, gravar uma partida inteira ou sincronizá-la online exige apenas serializar os pequenos comandos `CommandIntent`.

---

## 3. Mapa Completo de Pastas e Arquivos Principais

| Caminho | Responsabilidade |
| :--- | :--- |
| [`packages/exofront_core/`](../packages/exofront_core) | Motor determinístico puro em Dart (`fix32.dart`, `flow_field.dart`, `game_object_spec.dart`, `map_scenarios.dart`, `replay_data.dart` e `simulation_world.dart`). |
| [`assets/data/game_objects.json`](../assets/data/game_objects.json) | Fonte única de verdade (`v2.0.0`, checksum `ade2609a`) dos atributos das 30 entidades e árvore tecnológica. |
| [`assets/branding/`](../assets/branding) | Vetor SVG mestre e camadas `1024x1024` do logo oficial **Exo-Vanguard Crest**. |
| [`lib/src/game/exofront_flame_game.dart`](../lib/src/game/exofront_flame_game.dart) | Renderizador vetorial direcional Flame, Névoa de Guerra, fantasma de construção e grupos de controle. |
| [`lib/src/services/`](../lib/src/services) | Rotação horizontal e tela cheia (`screen_orientation_service.dart`), áudio procedural (`tactical_audio_service.dart`), progressão/replays (`progression_and_replay_service.dart`), salas Lockstep (`lockstep_room_service.dart`), conta/ELO (`commander_service.dart`) e atualizador `SHA-256` (`update_service.dart`). |
| [`lib/src/ui/`](../lib/src/ui) | Abertura Cinemática & Attract Mode (`opening_intro_screen.dart`), Menu Principal em 2 colunas, Tela de Batalha Dual-Input, Minimapa Tático (`widgets/tactical_minimap.dart`), Códice Técnico e Botão Discreto de Atualização. |
| [`supabase/`](../supabase) | Migrações SQL Zero-Trust e Edge Functions [`submit-match-result`](../supabase/functions/submit-match-result/index.ts) e [`matchmaking-lobby`](../supabase/functions/matchmaking-lobby/index.ts). |
| [`.github/workflows/`](../.github/workflows) | Pipelines automatizados de CI/Deploy Web (Vercel) e Release Mobile (GitHub Releases). |
| [`docs/`](./) | Suíte completa de documentação viva verificada automaticamente por [`verify_markdown_links.dart`](../tool/verify_markdown_links.dart). |
