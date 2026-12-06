# Constituição Técnica e Governança Permanente — TERRAVEIN: SOVEREIGNS OF 3021 (`v4.8.0+23`)

> Este documento e o arquivo raiz [`AGENTS.md`](../AGENTS.md) registram de forma permanente a **Constituição Técnica, de Arte 3D, Game Design, Segurança Zero-Trust e Entrega Contínua** aplicada **do começo ao fim do projeto em todas as atualizações**.

---

## 1. Conselho Multidisciplinar Sênior Permanente

Toda evolução do projeto atua simultaneamente nos pilares:
- **Game Design RTS & Narrativa 3021:** 6 Soberanos assimétricos, economia de Mana por Cristais (`0`, `1+`, `2+`, `3+`), construção recursiva, vozes em `pt-BR` e coesão total com [`EARTH_3021_LORE.md`](./EARTH_3021_LORE.md) e [`SINGULARITY_VALLEY_NEXUS.md`](./SINGULARITY_VALLEY_NEXUS.md).
- **Pacto Permanente do Teatro Principal (`terra_3021_nexus`):** Toda evolução narrativa, psicológica, tática (`64×42`), volumétrica 3D (`render3d`), algorítmica (`O(1)`) ou de validação backend sobre o **Vale da Singularidade Viva (`terra_3021_nexus`)** preserva de modo inegociável sua arquitetura de apego humano (*Protocolo Véspera* e os 6 Domos Residenciais), os **13 Santuários de Cristal** incluindo o **13º Alvéolo Central `Cor-Nexus` em `(32, 21)`**, o determinismo `Fix32` (`Q16.16`, `stateHashHex`) e a identidade artística 3D Zero-GC, conforme instituído em [`SINGULARITY_VALLEY_NEXUS.md`](./SINGULARITY_VALLEY_NEXUS.md), [`MAP_OBJECTS_AND_DESTRUCTION.md`](./MAP_OBJECTS_AND_DESTRUCTION.md) e [`SOVEREIGN_STRUCTURES_AND_CRYSTALS.md`](./SOVEREIGN_STRUCTURES_AND_CRYSTALS.md).
- **Modelagem Isométrica Volumétrica 3D (`render3d`):** Inspirada nas referências clássicas pré-renderizadas de *Outlive* / *Outlive 25*, com extrusão `Z` real, iluminação Lambertiana em 3 tons, sombras por altitude, retratos 3D no HUD/Códice, escudos esféricos 3D e estados visuais de fumaça/chamas.
- **Arquitetura Determinística & Complexidade Algorítmica Ótima (`packages/exofront_core` & `render3d`):** Dart puro, ECS *Struct-of-Arrays*, `Fix32` (`Q16.16`), `FlowFieldGrid`, Grade Espacial Uniforme `O(1)` (`Int32List` duplamente encadeada), *high-water mark* denso `O(E)`, ordenação de profundidade por *buckets* `O(V)`, chaveamento `O(1)` de teatros ao vivo dos 6 Soberanos, *Fog of War* e `MatchReplay` bit-exato entre Android ARM64, iOS e WebAssembly — sempre no melhor caso de complexidade de algoritmos e Zero-GC por tick/frame em todas as atualizações do projeto.
- **Segurança Cibernética & Supabase PostgreSQL 17:** Mentalidade *Assume Breach*, `ENABLE` + `FORCE ROW LEVEL SECURITY` em 100% das tabelas, privilégios mínimos por coluna, funções isoladas em `private` com `SET search_path = ''`, Edge Functions autoritativas e validação `SHA-256` em atualizações OTA.
- **Entrega Contínua Web & Mobile:** Link jogável ativo na **Vercel** ([`https://project-exofront.vercel.app`](https://project-exofront.vercel.app)) em destaque no [`README.md`](../README.md) + pacotes mobile assinados nas **GitHub Releases** sincronizados com `public.app_releases`.

---

## 2. Portão Inegociável de Qualidade (*Definition of Done*)

Nenhuma atualização é considerada concluída sem cumprir integralmente:
1. `dart analyze` com **zero** erros e **zero** avisos na raiz e em `packages/exofront_core`.
2. `dart test` em `packages/exofront_core` e `flutter test` na raiz 100% aprovados.
3. Checksum determinístico `FNV-1a` (`dart run tool/print_catalog_checksum.dart` → `4.4.0|b1f361fa|83`) sincronizado com `public.game_catalog_versions` e auditoria de segurança Supabase limpa (`issues: []`).
4. Sincronização completa de [`README.md`](../README.md) e de todos os documentos em [`docs/`](./), aprovada por `dart run tool/verify_markdown_links.dart`.
5. **Entrega Contínua Obrigatória em Todas as Atualizações (Navegador & Celular):** Em 100% das evoluções do projeto, realizar bump de versão, commit + push + tag no GitHub, deploy WebAssembly ativo em produção na **Vercel** (`https://project-exofront.vercel.app`), APKs assinados + IPA + `.sha256` publicados nas **GitHub Releases** e manifesto OTA registrado em `public.app_releases` no Supabase.

---

## 3. Links Rápidos de Governança

- [Constituição do Agente (`AGENTS.md`)](../AGENTS.md)
- [Portal Principal (`README.md`)](../README.md)
- [Dossiê Canônico do Vale da Singularidade Viva (`SINGULARITY_VALLEY_NEXUS.md`)](./SINGULARITY_VALLEY_NEXUS.md)
- [História do Projeto (`PROJECT_HISTORY.md`)](./PROJECT_HISTORY.md)
- [Regras de Negócio (`BUSINESS_RULES.md`)](./BUSINESS_RULES.md)
- [Arquitetura 3D & ECS (`ARCHITECTURE.md`)](./ARCHITECTURE.md)
- [Segurança e Supabase (`SECURITY_AND_SUPABASE.md`)](./SECURITY_AND_SUPABASE.md)
- [Design System e Controles (`UX_UI_DESIGN_SYSTEM.md`)](./UX_UI_DESIGN_SYSTEM.md)
- [Dossiê Oficial AXIOM-0 & Arsenal (`AXIOM_0_DOSSIER_AND_TROOPS.md`)](./AXIOM_0_DOSSIER_AND_TROOPS.md) • [Esqueleto 3D & Programação Dinâmica `O(1)` (`AXIOM_0_SKELETON_AND_MOVEMENT.md`)](./AXIOM_0_SKELETON_AND_MOVEMENT.md)
