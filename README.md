<div align="center">
  <img src="assets/branding/icon_master_1024.png" alt="Project ExoFront Official Crest" width="128" height="128" />

  # 🪐 Project ExoFront

  **Estratégia em Tempo Real (RTS) Sci-Fi Completo — Android, iOS e Navegador Web**

  [![Versão](https://img.shields.io/badge/Versão-v1.1.0%2B3-00E5FF)](https://github.com/WagnerxOliveira/Project-ExoFront/releases/latest)
  [![Plataformas](https://img.shields.io/badge/Plataformas-Android%20%7C%20iOS%20%7C%20WebAssembly-FFB800)](./docs/SETUP_AND_STACK.md)
  [![Segurança Supabase](https://img.shields.io/badge/Supabase%20RLS-Zero--Trust%20100%25-10B981)](./docs/SECURITY_AND_SUPABASE.md)
  [![Catálogo](https://img.shields.io/badge/Objetos%20RTS-30%20Entidades%20(v2.0.0)-A855F7)](./docs/GAME_OBJECTS_CATALOG.md)
</div>

---

## 🚀 Jogue Agora no Navegador ou Baixe no Celular

| Plataforma | Acesso Direto | Guia Rápido |
| :--- | :--- | :--- |
| **🌐 Jogar no Navegador (PC & Mobile)** | **[👉 Acessar Project ExoFront na Vercel](https://project-exofront.vercel.app)** | Abre instantaneamente em WebAssembly (`--wasm`) sem instalar nada. |
| **📱 Baixar no Celular (Android APK & iOS)** | **[👉 Baixar Última Versão em GitHub Releases](https://github.com/WagnerxOliveira/Project-ExoFront/releases/latest)** | Leia o **[Tutorial Passo a Passo de Download, Instalação e Atualização](./docs/MOBILE_INSTALL_AND_UPDATES.md)**. |

> **Atualização Fácil em 1 Toque:** Depois de instalado no celular, o **ExoFront** exibe o emblema oficial **Exo-Vanguard Crest** na sua grade de aplicativos e conta com um **botão discreto de atualização** no canto superior direito do Menu Principal (com verificação criptográfica `SHA-256`) para você atualizar em 1 toque sem perder sua conta, replays ou progresso da campanha.

---

## 🎯 O Que Você Encontra no Project ExoFront (`v1.0.0`)

Inspirado nos clássicos *Outlive* e *StarCraft*, **Project ExoFront** estrutura a experiência completa de um RTS sci-fi competitivo tanto para mouse/teclado quanto para toque no celular:

- **📖 Campanha Oficial em 3 Atos (*A Guerra de Kepler-442c*):** Viva a história do começo ao fim nos teatros *Setor Cinza*, *Fissura Nove* e *Cratera Helion Prime*, comandando tanto a **Vanguarda Helion** quanto o **Coletivo Synapse**.
- **🏗️ Construção Livre de Base & Árvore Tecnológica Tier 2:** Use Sondas e Operários para erguer Refinarias/Pilares, Quartéis/Matrizes, Torretas, **Hangares Aeroespaciais Atlas** e **Pináculos de Mutação Aérea** diretamente no mapa.
- **✈️ Unidades Aéreas, Artilharia Splash & Comandantes com Habilidades Ativas:** Cruze fendas de lava com caças *Valkyrie MK-V* e *Mantas Espectrais*, bombardeie bases com *Colossus* e *Devastadores Abissais* e ative *Sobrecarga Égide* (Kael Voss) ou *Tempestade Sináptica* (Nyx-09).
- **🌫️ Névoa de Guerra (*Fog of War*), Minimapa Interativo & Grupos de Controle (`1–4`):** Visão tática real em 3 estados, navegação instantânea por radar e controle ágil de esquadrões.
- **🎬 Teatro de Replays Determinísticos & Multiplayer Online 1v1 (*Lockstep*):** Reproduza partidas gravadas em `1x / 2x / 4x` ou crie salas 1v1 privadas sincronizadas via Supabase Realtime com checagem de integridade `FNV-1a`.

---

## 📚 Mapa Completo da Documentação Oficial

Toda a documentação foi escrita em **linguagem simples, objetiva e extremamente detalhada**:

| Documento | O que você encontra nele |
| :--- | :--- |
| **[📖 História do Projeto (Do Começo ao Fim)](./docs/PROJECT_HISTORY.md)** | Linha do tempo real completa, do protótipo inicial em Unity até o lançamento completo `v1.0.0+2` e ADRs. |
| **[📲 Tutorial: Baixar, Instalar e Atualizar no Celular](./docs/MOBILE_INSTALL_AND_UPDATES.md)** | Passo a passo simples para Android (`.apk`), iPhone/iOS (PWA / `.ipa`) e botão discreto de atualização. |
| **[🛠️ Tutorial de Ferramentas, Arquitetura e Stack](./docs/SETUP_AND_STACK.md)** | Como instalar todas as ferramentas do zero (Flutter, Dart, Android SDK, Xcode, Node, Vercel, Supabase) e compilar o projeto. |
| **[⚖️ Regras de Negócio (`RN-001` a `RN-025`)](./docs/BUSINESS_RULES.md)** | Todas as regras oficiais de economia, construção livre, árvore tech, aviação, Névoa de Guerra, modo Paisagem automático, ELO, segurança e OTA. |
| **[🌌 História do Jogo (Lore, Teatros e Campanha)](./docs/GAME_LORE.md)** | A narrativa completa de Kepler-442c, linha do tempo (2184–2235), os 3 Atos da Campanha e os comandantes Kael Voss e Nyx-09. |
| **[🧬 Catálogo Técnico de Todos os Objetos (30 Entidades)](./docs/GAME_OBJECTS_CATALOG.md)** | Ficha técnica detalhada de cada comandante, estrutura, coletor, infantaria, veículo, aeronave, recurso, obstáculo e projétil, com índice rápido. |
| **[🏗️ Arquitetura de Software, ECS e Flow Fields](./docs/ARCHITECTURE.md)** | Diagrama Mermaid completo, separação entre `exofront_core` e Flame, áudio procedural e replays. |
| **[🛡️ Segurança Cibernética, Red Team e Supabase](./docs/SECURITY_AND_SUPABASE.md)** | Matriz RLS Zero-Trust, Edge Functions `submit-match-result` e `matchmaking-lobby`, canais Lockstep privados e OTA `SHA-256`. |
| **[🎨 UX/UI, Minimapa, Controles e Logo Oficial](./docs/UX_UI_DESIGN_SYSTEM.md)** | Especificação do emblema *Exo-Vanguard Crest*, paleta sci-fi e tabela completa de atalhos Web vs. Mobile. |
| **[🧭 Constituição Técnica e Prompt Mestre](./docs/GOVERNANCE_PROMPT.md)** | Diretrizes permanentes de engenharia e *Definition of Done* de todas as evoluções do jogo. |

---

## 🗂️ Acesso Rápido a Qualquer Parte do Código

### 1. Motor Determinístico RTS (`packages/exofront_core` — Dart Puro)
- [Ponto de Entrada do Motor (`exofront_core.dart`)](./packages/exofront_core/lib/exofront_core.dart)
- [Aritmética de Ponto Fixo `Fix32` & `FixVec2` (`fix32.dart`)](./packages/exofront_core/lib/src/math/fix32.dart)
- [Gerador Determinístico `DeterministicRng` (`deterministic_rng.dart`)](./packages/exofront_core/lib/src/math/deterministic_rng.dart)
- [Pathfinding em Massa `FlowFieldGrid` (`flow_field.dart`)](./packages/exofront_core/lib/src/pathfinding/flow_field.dart)
- [Mundo ECS, Fog of War, Construção & IA `SimulationWorld` (`simulation_world.dart`)](./packages/exofront_core/lib/src/ecs/simulation_world.dart)
- [Teatros Planetários & Campanha em 3 Atos (`map_scenarios.dart`)](./packages/exofront_core/lib/src/scenarios/map_scenarios.dart)
- [Codec de Replay Determinístico (`replay_data.dart`)](./packages/exofront_core/lib/src/replay/replay_data.dart)
- [Parser e Checksum do Catálogo `v2.0.0` (`game_object_spec.dart`)](./packages/exofront_core/lib/src/catalog/game_object_spec.dart)
- [Testes Unitários do Motor (`exofront_core_test.dart`)](./packages/exofront_core/test/exofront_core_test.dart)

### 2. Dados, Identidade Visual e Aplicativo Cliente (`lib/` & `assets/`)
- [Catálogo JSON Oficial dos 30 Objetos (`game_objects.json`)](./assets/data/game_objects.json)
- [Vetor Mestre do Logo Oficial (`exofront_logo.svg`)](./assets/branding/exofront_logo.svg)
- [Inicialização (`main.dart`)](./lib/main.dart) e [Configurações & Tema (`app_config.dart`)](./lib/src/config/app_config.dart)
- [Renderizador Vetorial Flame 60–144 FPS (`exofront_flame_game.dart`)](./lib/src/game/exofront_flame_game.dart) e [Minimapa Interativo (`tactical_minimap.dart`)](./lib/src/ui/widgets/tactical_minimap.dart)
- [Menu Principal Completo (`main_menu_screen.dart`)](./lib/src/ui/main_menu_screen.dart), [Tela de Batalha (`battle_screen.dart`)](./lib/src/ui/battle_screen.dart) e [Códice Filtrado (`codex_dialog.dart`)](./lib/src/ui/codex_dialog.dart)
- [Rotação Paisagem & Tela Cheia (`screen_orientation_service.dart`)](./lib/src/services/screen_orientation_service.dart), [Sintetizador de Áudio Tático (`tactical_audio_service.dart`)](./lib/src/services/tactical_audio_service.dart), [Progressão & Replays (`progression_and_replay_service.dart`)](./lib/src/services/progression_and_replay_service.dart) e [Salas Lockstep (`lockstep_room_service.dart`)](./lib/src/services/lockstep_room_service.dart)
- [Botão Discreto de Atualização (`discrete_update_badge.dart`)](./lib/src/ui/widgets/discrete_update_badge.dart), [Controlador OTA (`update_service.dart`)](./lib/src/services/update_service.dart) e [Instalador `SHA-256` (`apk_installer_io.dart`)](./lib/src/services/apk_installer_io.dart)
- [Serviço de Comandante & Ranking (`commander_service.dart`)](./lib/src/services/commander_service.dart) e [Testes de Interface (`widget_test.dart`)](./test/widget_test.dart)

### 3. Banco de Dados Supabase, Deploy Web e Automação CI/CD
- [Migração SQL Inicial Zero-Trust (`20261129130000_exofront_initial_schema.sql`)](./supabase/migrations/20261129130000_exofront_initial_schema.sql)
- [Migração SQL Campanha, Catálogo v2.0.0 & Lobby (`20261129152500_exofront_v1_campaign_catalog_and_lobby.sql`)](./supabase/migrations/20261129152500_exofront_v1_campaign_catalog_and_lobby.sql)
- [Edge Function Anti-Cheat (`submit-match-result/index.ts`)](./supabase/functions/submit-match-result/index.ts)
- [Edge Function Salas 1v1 (`matchmaking-lobby/index.ts`)](./supabase/functions/matchmaking-lobby/index.ts)
- [Configuração WebAssembly & Segurança (`vercel.json`)](./vercel.json) e [Ícones Nativos (`flutter_launcher_icons.yaml`)](./flutter_launcher_icons.yaml)
- [Pipeline CI & Deploy Web (`ci-and-deploy-web.yml`)](./.github/workflows/ci-and-deploy-web.yml) e [Pipeline Releases Mobile (`release-mobile.yml`)](./.github/workflows/release-mobile.yml)
- [Branch Histórica do Protótipo Inicial Unity 6.5 (`archive/unity-urp-prototype`)](https://github.com/WagnerxOliveira/Project-ExoFront/tree/archive/unity-urp-prototype)

---

## ⚡ Execução Rápida para Desenvolvedores

```powershell
flutter pub get
dart analyze
flutter test
flutter run -d chrome
```

Para instruções completas de instalação das ferramentas do zero, consulte **[`docs/SETUP_AND_STACK.md`](./docs/SETUP_AND_STACK.md)**.
