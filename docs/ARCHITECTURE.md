# Arquitetura de Software e Engenharia de Games — Project ExoFront

> Explicação clara e completa de como o código do **Project ExoFront** está organizado para rodar rápido no celular e no navegador sem perder precisão matemática.

**Navegação rápida:** [Voltar ao README](../README.md) • [Guia de Instalação e Stack](./SETUP_AND_STACK.md) • [Segurança e Supabase](./SECURITY_AND_SUPABASE.md) • [Catálogo de Objetos](./GAME_OBJECTS_CATALOG.md)

---

## 1. Diagrama Geral da Arquitetura

```mermaid
flowchart TD
    subgraph Client["Aplicativo Unico Flutter (Android, iOS e WebAssembly)"]
        UI["Telas & HUD Tatico (Material 3 Sci-Fi)"]
        Flame["Renderizador Flame 60-144 FPS (ExoFrontFlameGame)"]
        Input["Tradutor Dual de Comandos (Mouse/Teclado + Touch/Pinca)"]
        Updater["Auto-Atualizador Discreto (SHA-256 + OpenFilex / Web Reload)"]
    end

    subgraph Core["Pacote Puro Dart: packages/exofront_core"]
        ECS["SimulationWorld (Struct-of-Arrays ECS a 20 Hz)"]
        Fix32["Matematica Ponto Fixo Fix32 (Q16.16) + DeterministicRng"]
        Flow["FlowFieldGrid (Dijkstra + Vetores 8 Direcoes)"]
        Catalog["GameCatalog (Validacao JSON + Hash FNV-1a)"]
    end

    subgraph Cloud["Infraestrutura Cloud & Distribuicao"]
        Vercel["Vercel CDN Global (Build Web --wasm + Headers COOP/COEP)"]
        GH["GitHub Releases (APKs Assinados + .sha256 + iOS Bundle)"]
        Supa["Supabase PostgreSQL 17 (Auth + RLS Extremo + Edge Functions)"]
    end

    UI --> Input
    Input -->|"CommandIntent"| ECS
    ECS --> Fix32
    ECS --> Flow
    Catalog --> ECS
    ECS -->|"Leitura Direta de Arrays"| Flame
    Updater -->|"1. Consulta Versao"| Supa
    Updater -->|"2. Baixa APK Verificado"| GH
    UI -->|"Auth & Ranking & Anti-Cheat"| Supa
    Client -.->|"Hospedado na Web"| Vercel
```

---

## 2. Por Que Separamos `exofront_core` da Interface Flutter?

Em jogos RTS tradicionais feitos de forma ingênua, cada soldado vira um objeto visual pesado com dezenas de callbacks por quadro. Quando há centenas de unidades, o celular esquenta e o navegador trava.

No **Project ExoFront**, aplicamos três técnicas profissionais de estúdios de games:
1. **Struct-of-Arrays (Data-Oriented ECS):** Em [`simulation_world.dart`](../packages/exofront_core/lib/src/ecs/simulation_world.dart), todas as posições (`posXRaw`, `posYRaw`), vidas (`hp`), escudos (`shield`) e ordens ficam em blocos contíguos de memória (`Int32List` e `Uint8List`). O processador lê centenas de unidades em microssegundos sem acionar o coletor de lixo (*Garbage Collector*).
2. **Ponto Fixo `Fix32` (`Q16.16`):** Em [`fix32.dart`](../packages/exofront_core/lib/src/math/fix32.dart), representamos números reais usando inteiros escalados por `65536`. Isso garante que uma conta feita em um Android ARM64 dê **exatamente o mesmo bit** que no Chrome rodando WebAssembly.
3. **Flow Fields Compartilhados:** Em [`flow_field.dart`](../packages/exofront_core/lib/src/pathfinding/flow_field.dart), quando você manda 30 unidades avançarem, calculamos **um único mapa de direção** para o destino e todas as unidades apenas consultam a direção da célula onde estão (`O(1)`).

---

## 3. Mapa Completo de Pastas do Repositório

| Caminho | Responsabilidade |
| :--- | :--- |
| [`packages/exofront_core/`](../packages/exofront_core) | Motor determinístico puro em Dart (matemática `Fix32`, RNG, catálogo JSON, *Flow Fields*, ECS e testes unitários). |
| [`assets/data/game_objects.json`](../assets/data/game_objects.json) | Fonte única de verdade dos atributos das facções e dos 19 objetos do jogo. |
| [`assets/branding/`](../assets/branding) | Vetor SVG mestre e camadas `1024x1024` do logo oficial **Exo-Vanguard Crest**. |
| [`lib/src/game/`](../lib/src/game) | Renderizador tático Flame (`ExoFrontFlameGame`), câmera, seleção em caixa e telemetria HUD. |
| [`lib/src/services/`](../lib/src/services) | Serviços de auto-atualização verificada por `SHA-256` (`update_service.dart`, `apk_installer_*.dart`) e integração Supabase (`commander_service.dart`). |
| [`lib/src/ui/`](../lib/src/ui) | Menu Principal, Tela de Batalha Dual-Input, Códice Técnico e Botão Discreto de Atualização. |
| [`supabase/`](../supabase) | Migrações SQL Zero-Trust e código da Edge Function autoritativa [`submit-match-result`](../supabase/functions/submit-match-result/index.ts). |
| [`.github/workflows/`](../.github/workflows) | Pipelines automatizados de CI/Deploy Web (Vercel) e Release Mobile (GitHub Releases). |
| [`docs/`](./) | Toda a documentação viva do projeto, história, lore, catálogo e tutoriais. |
