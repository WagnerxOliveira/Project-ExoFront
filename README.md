<div align="center">
  <img src="assets/branding/icon_master_1024.png" alt="Project ExoFront Official Crest" width="128" height="128" />

  # 🪐 Project ExoFront

  **Estratégia em Tempo Real (RTS) Sci-Fi Multiplataforma — Android, iOS e Navegador Web**

  [![Versão](https://img.shields.io/badge/Versão-v0.1.0%2B1-00E5FF)](https://github.com/WagnerxOliveira/Project-ExoFront/releases)
  [![Plataformas](https://img.shields.io/badge/Plataformas-Android%20%7C%20iOS%20%7C%20WebAssembly-FFB800)](./docs/SETUP_AND_STACK.md)
  [![Segurança Supabase](https://img.shields.io/badge/Supabase%20RLS-Zero--Trust%20100%25-10B981)](./docs/SECURITY_AND_SUPABASE.md)
  [![Licença](https://img.shields.io/badge/Licença-MIT-blue)](https://github.com/WagnerxOliveira/Project-ExoFront)
</div>

---

## 🚀 Jogue Agora ou Baixe no Celular

| Plataforma | Acesso Direto | Guia Rápido |
| :--- | :--- | :--- |
| **🌐 Jogar no Navegador (PC & Mobile)** | **[👉 Acessar Project ExoFront na Vercel](https://project-exofront.vercel.app)** | Abre instantaneamente em WebAssembly (`--wasm`) sem instalar nada. |
| **📱 Baixar no Celular (Android APK & iOS)** | **[👉 Baixar Última Versão em GitHub Releases](https://github.com/WagnerxOliveira/Project-ExoFront/releases/latest)** | Leia o **[Tutorial Passo a Passo de Download, Instalação e Atualização](./docs/MOBILE_INSTALL_AND_UPDATES.md)**. |

> **Atualização Fácil em 1 Toque:** Depois de instalado no celular, o **ExoFront** exibe o emblema oficial **Exo-Vanguard Crest** na sua área de aplicativos e conta com um **botão discreto de atualização** no canto superior direito do Menu Principal (com verificação criptográfica `SHA-256`) para você baixar todas as próximas versões com tranquilidade, sem perder sua conta nem progresso.

---

## 🎯 O Que é o Project ExoFront?

**Project ExoFront** é um jogo de Estratégia em Tempo Real (*RTS*) de ficção científica inspirado nos grandes clássicos do gênero (*Outlive* e *StarCraft*), projetado desde a base para rodar com altíssima fluidez tanto no navegador quanto na palma da mão.

No planeta tempestuoso **Kepler-442c**, comande a **Vanguarda Helion** ou enfrente o **Coletivo Synapse** coletando *Exocristal Bruto* e *Íon-Plasma*, expandindo seu suprimento logístico, produzindo esquadrões mecanizados e manobrando exércitos em tempo real.

### Destaques Técnicos
- **Simulação Determinística (`Fix32` Q16.16):** Núcleo puro em Dart rodando a `20 ticks/s` idêntico bit a bit em celulares ARM64 e navegadores WebAssembly.
- **Data-Oriented ECS & Flow Fields:** Centenas de entidades processadas em arrays contíguos (`Int32List`) e movimentação coletiva sem gargalos de CPU.
- **Controles Híbridos Nativos:** Caixa de seleção, clique direito e atalhos no navegador; gestos de toque, pinça e barra tática ergonômica no Android e iOS.
- **Backend Zero-Trust no Supabase:** `ENABLE` + `FORCE ROW LEVEL SECURITY` em 100% das tabelas, Edge Function anti-cheat autoritativa e canais Realtime privados.

---

## 📚 Mapa Completo da Documentação Oficial

Toda a documentação foi escrita em **linguagem simples, objetiva e extremamente detalhada**:

| Documento | O que você encontra nele |
| :--- | :--- |
| **[📖 História do Projeto (Do Começo ao Fim)](./docs/PROJECT_HISTORY.md)** | Linha do tempo real completa, desde o primeiro commit e protótipo Unity até a arquitetura atual e ADRs. |
| **[📲 Tutorial: Baixar, Instalar e Atualizar no Celular](./docs/MOBILE_INSTALL_AND_UPDATES.md)** | Passo a passo simples para instalar no Android (`.apk`) e iPhone/iOS (PWA / `.ipa`) e usar o botão discreto de atualização. |
| **[🛠️ Tutorial de Ferramentas, Arquitetura e Stack](./docs/SETUP_AND_STACK.md)** | Como instalar todas as ferramentas do zero (Flutter, Dart, Android SDK, Xcode, Node, Vercel, Supabase) e rodar o projeto. |
| **[⚖️ Regras de Negócio (`RN-001` a `RN-018`)](./docs/BUSINESS_RULES.md)** | Todas as regras oficiais de economia, combate, vitória, ranking ELO, segurança, ética anti-pay-to-win e atualizações. |
| **[🌌 História do Jogo (Lore & Universo)](./docs/GAME_LORE.md)** | A narrativa completa de Kepler-442c, linha do tempo (2184–2235), facções e os comandantes Kael Voss e Nyx-09. |
| **[🧬 Catálogo Técnico de Todos os Objetos (19 Entidades)](./docs/GAME_OBJECTS_CATALOG.md)** | Ficha técnica detalhada de cada estrutura, personagem, unidade, recurso, obstáculo físico e projétil, com links rápidos. |
| **[🏗️ Arquitetura de Software, ECS e Flow Fields](./docs/ARCHITECTURE.md)** | Diagramas Mermaid, separação entre `exofront_core` e Flame e fluxo completo de dados. |
| **[🛡️ Segurança Cibernética, Red Team e Supabase](./docs/SECURITY_AND_SUPABASE.md)** | Matriz completa de políticas RLS, privilégios por coluna, anti-cheat server-side e proteção OTA `SHA-256`. |
| **[🎨 UX/UI, Controles e Design do Logo Oficial](./docs/UX_UI_DESIGN_SYSTEM.md)** | Especificação geométrica do emblema *Exo-Vanguard Crest*, paleta de cores e ergonomia Mobile vs. Web. |
| **[🧭 Constituição Técnica e Prompt Mestre](./docs/GOVERNANCE_PROMPT.md)** | Diretrizes permanentes de qualidade e *Definition of Done* para todas as evoluções do jogo. |

---

## 🗂️ Acesso Rápido a Qualquer Parte do Código

### 1. Motor Determinístico RTS (`packages/exofront_core` — Dart Puro)
- [ Ponto de Entrada do Motor (`exofront_core.dart`)](./packages/exofront_core/lib/exofront_core.dart)
- [ Aritmética de Ponto Fixo `Fix32` & `FixVec2` (`fix32.dart`)](./packages/exofront_core/lib/src/math/fix32.dart)
- [ Gerador Determinístico `DeterministicRng` (`deterministic_rng.dart`)](./packages/exofront_core/lib/src/math/deterministic_rng.dart)
- [ Pathfinding em Massa `FlowFieldGrid` (`flow_field.dart`)](./packages/exofront_core/lib/src/pathfinding/flow_field.dart)
- [ Mundo ECS `SimulationWorld` (`simulation_world.dart`)](./packages/exofront_core/lib/src/ecs/simulation_world.dart)
- [ Parser e Checksum do Catálogo (`game_object_spec.dart`)](./packages/exofront_core/lib/src/catalog/game_object_spec.dart)
- [ Testes Unitários de Determinismo (`exofront_core_test.dart`)](./packages/exofront_core/test/exofront_core_test.dart)

### 2. Dados, Identidade Visual e Aplicativo Cliente (`lib/` & `assets/`)
- [ Catálogo JSON Oficial dos 19 Objetos (`game_objects.json`)](./assets/data/game_objects.json)
- [ Vetor Mestre do Logo Oficial (`exofront_logo.svg`)](./assets/branding/exofront_logo.svg)
- [ Inicialização Multiplataforma (`main.dart`)](./lib/main.dart) e [Configurações & Tema (`app_config.dart`)](./lib/src/config/app_config.dart)
- [ Renderizador Tático Flame 60–144 FPS (`exofront_flame_game.dart`)](./lib/src/game/exofront_flame_game.dart)
- [ Menu Principal (`main_menu_screen.dart`)](./lib/src/ui/main_menu_screen.dart), [Tela de Batalha (`battle_screen.dart`)](./lib/src/ui/battle_screen.dart) e [Códice In-Game (`codex_dialog.dart`)](./lib/src/ui/codex_dialog.dart)
- [ Botão Discreto de Atualização (`discrete_update_badge.dart`)](./lib/src/ui/widgets/discrete_update_badge.dart), [Controlador de Versão (`update_service.dart`)](./lib/src/services/update_service.dart) e [Instalador Verificado `SHA-256` (`apk_installer_io.dart`)](./lib/src/services/apk_installer_io.dart)
- [ Serviço de Comandante, Auth & Ranking (`commander_service.dart`)](./lib/src/services/commander_service.dart)
- [ Testes de Interface Flutter (`widget_test.dart`)](./test/widget_test.dart)

### 3. Banco de Dados Supabase, Deploy Web e Automação CI/CD
- [ Migração SQL Zero-Trust & RLS (`20261129130000_exofront_initial_schema.sql`)](./supabase/migrations/20261129130000_exofront_initial_schema.sql)
- [ Edge Function Anti-Cheat (`submit-match-result/index.ts`)](./supabase/functions/submit-match-result/index.ts)
- [ Configuração de Isolamento WebAssembly & Segurança (`vercel.json`)](./vercel.json)
- [ Configuração de Ícones Nativos (`flutter_launcher_icons.yaml`)](./flutter_launcher_icons.yaml)
- [ Pipeline CI & Deploy Vercel (`ci-and-deploy-web.yml`)](./.github/workflows/ci-and-deploy-web.yml)
- [ Pipeline de Releases Mobile Android/iOS (`release-mobile.yml`)](./.github/workflows/release-mobile.yml)
- [ Branch Histórica do Protótipo Inicial Unity 6.5 (`archive/unity-urp-prototype`)](https://github.com/WagnerxOliveira/Project-ExoFront/tree/archive/unity-urp-prototype)

---

## ⚡ Execução Rápida para Desenvolvedores

```powershell
# 1. Instalar dependencias
flutter pub get

# 2. Analisar codigo e rodar testes
dart analyze
flutter test

# 3. Executar no navegador Chrome
flutter run -d chrome
```

Para instruções completas de instalação do ambiente do zero, consulte **[`docs/SETUP_AND_STACK.md`](./docs/SETUP_AND_STACK.md)**.
