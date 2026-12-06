# História do Projeto — TERRAVEIN: SOVEREIGNS OF 3021 (`v4.5.0+17`)

> Este documento conta, em linguagem simples, cronológica e transparente, **toda a trajetória real do projeto**, desde o primeiro commit experimental até a era isométrica volumétrica 3D Zero-GC, Console Soberano Centralizado `O(1)`, Tipografia/Iconografia Vetorial AAA e Personagens 1 (**Aurélio Vance**), 5 (**Krag'Mora**) e 6 (**Nyx-Phage**) completos de **TERRAVEIN: SOVEREIGNS OF 3021 (`v4.5.0+17`)**.

**Navegação rápida:** [Voltar ao README](../README.md) • [Bíblia da Terra 3021](./EARTH_3021_LORE.md) • [Arquitetura 3D & ECS](./ARCHITECTURE.md) • [Regras de Negócio](./BUSINESS_RULES.md)

---

## 1. Como Tudo Começou (A Inspiração nos Clássicos RTS)

O projeto nasceu da paixão pelos grandes clássicos da era de ouro dos jogos de Estratégia em Tempo Real (*RTS*), com destaque especial ao lendário **Outlive** / **Outlive 25** e **StarCraft** — buscando unir tática competitiva determinística, leitura clara de unidades 3D isométricas e acesso instantâneo na Web e nos celulares.

---

## 2. Linha do Tempo Completa de Engenharia

### Etapa 1 — Concepção e Protótipo em Unity (Agosto a Novembro de 2026)
- Criação do repositório `WagnerxOliveira/Project-ExoFront` (`d7f3d64`) definindo os pilares **ECS**, **Flow Fields** e **Deterministic Lockstep** (preservado historicamente em `archive/unity-urp-prototype`).

### Etapa 2 — Pivô Multiplataforma Flutter + Flame + Supabase Zero-Trust (`v0.1.0+1` a `v1.2.0+4`)
- Construção do motor puro Dart [`packages/exofront_core`](../packages/exofront_core) (`Fix32` Q16.16 + `FlowFieldGrid` + `MatchReplay`), blindagem extrema PostgreSQL 17 no Supabase (`FORCE RLS` + Edge Functions), orientação Paisagem automática (`sensorLandscape`), Abertura Cinemática sem flash branco e auto-atualizador mobile `SHA-256`.

### Etapa 3 — A Grande Refundação: `TERRAVEIN: SOVEREIGNS OF 3021` (`v3.0.0+5` — 05/12/2026)
- Criação do universo da **Terra no ano 3021**, das **Veias de Tecnologia (*TerraVeins*)** com correntes elétricas azuis, verdes e amarelas, da economia de **Mana por Cristais de Energia**, dos **6 Soberanos Jogáveis**, vozes em `pt-BR`, trilha musical contínua e alertas com raio piscando (`⚡`).

### Etapa 4 — Salto para Modelagem Isométrica Volumétrica 3D, Command Deck Ao Vivo `O(1)` & Soberanos Bespoke (`v4.0.0+6` a `v4.5.0+17` — 05–06/12/2026)
1. **Motor Isométrico Volumétrico 3D (`lib/src/game/render3d/`):**
   - Absorção cirúrgica da estética 3D pré-renderizada de *Outlive* / *Outlive 25* (`REFERENCIAS/`), implementando projeção axonométrica `(lx, ly, lz)`, iluminação Lambertiana zenital-noroeste em 3 tons, *Painter's Algorithm* (`Y` depth sorting), torres hiperbólicas gêmeas de resfriamento, reatores de esferas duplas, heliportos `H`, silos treliçados, caminhões coletores de 8 rodas (*Gatherer*), mechas aracnídeos (*Aracno-Chaos*), domos de escudo esférico 3D, ondas elétricas PEM, nuvens nanovirais volumétricas e explosões em cogumelo.
2. **Catálogo `v4.2.0` (83 Entidades 3D • Checksum `212ebb38`):**
   - Inclusão de **Usinas-Hangares 3D (`rea_*`)** e **Naves de Supremacia Aérea (`air_*`)** para todas as 6 facções, além do tank pesado químico-viral `Devastador Químico Cápside-Pesada` (`mac_virus`), do walker `Aracno-Chaos Polimórfico` (`mon_axiom`) e das definições canônicas da **Ordem Noosférica Helioprisma (`solarHuman`)**.
3. **Retratos 3D ao Vivo, Aceleração Zero-GC `v4.0.4+10`, Link Web Vercel no `README.md` & OTA Blindado:**
   - Pré-visualização volumétrica 3D (`Model3DPreviewWidget`) no HUD de batalha, Menu Principal e Códice Técnico; aceleração extrema `60–144 FPS` (`v4.0.4+10`) com *display-list caching* `ui.Picture` escalonado, *shaders* unitários cacheados, loteamento vetorial de relva/TerraVeins, passe dedicado de sombras aéreas no solo (`Z = 0`), *viewport frustum culling*, seleção 3D por altitude real, torretas independentes, domos esféricos 3D, silhuetas exclusivas (*Serafim 6 Asas*, *Leviatã 5 Segmentos*, *Hexa-Goliath 6 Patas*, *Manta Furtivo*, *Serpente Dupla-Hélice*) e verificação `SHA-256` *fail-closed* nas Releases do GitHub e na Vercel ([`https://project-exofront.vercel.app`](https://project-exofront.vercel.app)).
4. **Command Deck Assimétrico AAA com Gameplay 3D ao Vivo por Soberano (`O(1)`) & Grade Espacial Uniforme (`v4.1.0+11`):**
   - Redesign exponencial da Tela Inicial ([`main_menu_screen.dart`](../lib/src/ui/main_menu_screen.dart) + [`sovereign_live_backdrop.dart`](../lib/src/ui/widgets/sovereign_live_backdrop.dart)) com pool indexado `O(1)` de 6 teatros 3D de clímax instantâneo (`SimulationWorld.forSovereignShowcase`), 6 atmosferas cromáticas exclusivas, vitrine 3D rotativa Zero-GC, ordenação de profundidade por *buckets* `O(V)`, auto-hibernação de `Ticker` em batalha e **Grade Espacial Uniforme `O(1)`** (`_cellHead`/`_cellPrev`/`_cellNext`) em `packages/exofront_core` mantendo 100% do determinismo `stateHashHex`.
5. **Personagem 1 Completo — Aurélio Vance (`solarHuman` • Ordem Noosférica Helioprisma) (`v4.2.0+12`):**
   - Escultura 3D procedural exclusiva de **Aurélio Vance** nos 3 estados morfológicos (solo com grevas platina/ouro, manto fotônico bipartido e coroa noosférica levitante; acoplado anatomicamente ao *Grifo Fotônico Aether-IX* de 4 asas; e empunhando a *Lança Orbital "Alvorada-Ω"* em dupla hélice), 10 entidades 3D dedicadas de `solarHuman` sem geometrias genéricas compartilhadas, passiva determinística *Sinapse Iluminada* (`+2 Mana/s` por Cristal + recarga luminosa de escudos em raio tático de `6.5` células), poder ativo *Convergência Helioprisma* escalonado por Cristais Solares com *Sincronia Sináptica* e sobrecarga *Alvorada-Ω*, e grito de guerra oficial em `pt-BR` com acorde harmônico neuro-solar.
6. **Tipografia Offline AAA (`Orbitron` + `Rajdhani` + `JetBrainsMono`), Iconografia Heráldica Vetorial `O(1)`, Console Soberano Centralizado & Refinamento 360° de Aurélio Vance (`v4.3.0+13` a `v4.3.2+15`):**
   - Empacotamento local offline das famílias sci-fi licenciadas OFL em `assets/fonts/` (zero FOUT), wordmark monumental [`terravein_title_wordmark.dart`](../lib/src/ui/widgets/terravein_title_wordmark.dart) com `ShaderMask` `O(1)` e filamento cristalino *TerraVein*, sistema vetorial [`terravein_icons.dart`](../lib/src/ui/widgets/terravein_icons.dart) com 6 Brasões Heráldicos e 24 Ícones Táticos em `ui.Picture` `O(1)`, Console Holográfico Octogonal Chanfrado centralizado (`Alignment.center`, `maxWidth: 860px`) com estação 3D de 11 slots + 3 estados morfológicos do Soberano, Códice 3D giratório a `60–144 FPS`, ordenação estrita *Painter's Algorithm* 360° em todos os sub-volumes de `solarHuman` e blindagem anti-desync Lockstep de `cooldownTicks` (*Sincronia Sináptica*) + aura `Sinapse Iluminada` Zero-GC sem truncamento em `exofront_core`.
7. **Personagem 6 Completo — Nyx-Phage (`phageVirus` • Enxame Consciente Phage-Omega) (`v4.4.0+16`):**
   - Modelagem 3D volumétrica exclusiva e ordenada em `360°` (*Painter's Algorithm* sem *Z-popping*, Zero-GC) de todas as **11 entidades 3D** do Enxame Phage-Omega + **3 estados morfológicos de Nyx-Phage** (`Solo` com manto cápside escuro/magenta, câmara torácica de dupla-hélice e 4 tentáculos sinápticos dorsais; `Montado` acoplada à *Serpente Quântica Helicoide* em altitude aérea; e `Supremo` empunhando a *Foice Molecular "Paciente Zero-Ω"*) + VFX `virus_omega_outbreak` (*Transdução Ômega*) e `prj_ult_virus` (*Rasgo Molecular*); passiva determinística *Replicação Exponencial* (`+2 Mana/s` por Cristal, `+4%` de mobilidade `O(1)` por Cristal até `+16%` e homeostase nanoviral `O(1)` próxima a Nyx-Phage/Cristais Virais); poder ativo *Surto Nano-Viral Ômega* com corrosão de recarga inimiga e síntese de Mana; Códice `O(1)` com badges morfológicos por facção (`Solo | Serpente | Ω`); e catálogo `v4.4.0` (`#b1f361fa`) sincronizado em produção Web e Mobile OTA.
8. **Personagem 5 Completo — Krag'Mora (`gaiaMonster` • Prole Senciente de Gaia-Feral) (`v4.5.0+17`):**
   - Escultura 3D volumétrica isométrica ordenada em `360°` (*Painter's Algorithm*, Zero-GC) nos **3 estados morfológicos de Krag'Mora** (`Solo` com couraça quitinosa esmeralda-obsidiana, núcleo simbiótico das 3 *TerraVeins*, crânio dracônico marfim-fóssil coroado e halo telepático; `Montado` acoplado anatomicamente sobre o colosso terrestre *Behemoth Escama-Trovão* sem voo aéreo; e `Supremo` fundido ao *Canhão Simbiótico "Coração de Gaia"* de duplo bocal vulcânico) + **10 entidades 3D bio-arquitetônicas e dracônicas exclusivas** (*Catedral-Ninho Bio-Gênese*, *Abóbada Incubadora Trovão-Vivo*, *Cristal Bio-Esmeralda Vivo*, *Simbionte Construtor Larva-Mestre*, *Carnifex Dracônico Esmeralda*, *Morteiro Vivo Carapaça-Titã* com torreta vulcânica `360°`, *Wyvern Trovão-Verde* e *Espinho Cuspidor Neuro-Ácido*) + VFX `bioTectonicEruption` e `prj_ult_gaia` (`specCode: 922`); passiva *Fome Evolutiva / Ressonância da Mãe Feral* (`+2 Mana/s` por Cristal + aura Q16.16 `6.5` cél. de *Florescimento Selvagem* `+15 HP/s` e `+6 escudo/s`); poder *Erupção Bio-Tectônica* com *Instinto Alfa*, entorpecimento neuro-ácido Lockstep-safe (`cap = attackCooldownTicks + 45`) e sifão simbiótico de biomassa; e assinatura sonora bio-sísmica em `pt-BR`.

---

## 3. Registro de Decisões Arquiteturais (ADRs)

| ID | Decisão | Motivo Objetivo | Status |
| :--- | :--- | :--- | :--- |
| **ADR-001** | Código único **Flutter 3.47.5 + Flame + WebAssembly** | Jogo instantâneo no navegador (Vercel) e APKs leves Android/iOS. | Implementada |
| **ADR-002** | Isolamento estrito de `packages/exofront_core` em **`Fix32` (Q16.16)** | Determinismo bit a bit entre ARM64 e WebAssembly para replays e Lockstep. | Implementada |
| **ADR-003** | **Supabase PostgreSQL 17** com `FORCE RLS` e Edge Functions | Segurança Zero-Trust real sem expor chaves administrativas no cliente. | Implementada |
| **ADR-004** | Auto-atualização mobile em 1 toque com verificação **`SHA-256`** | Atualização segura e sem fricção direto pelo Menu Principal. | Implementada |
| **ADR-005** | Motor Procedural Isométrico Volumétrico 3D (**`render3d`**) | Entregar volumetria 3D rica estilo *Outlive* a `60–144 FPS` sem dezenas de megabytes de texturas pesadas. | Implementada |
| **ADR-006** | **Grade Espacial `O(1)` + Pool `O(1)` de 6 Teatros Ao Vivo na Tela Inicial** | Garantir melhor caso de complexidade algorítmica e fluidez Zero-GC do menu à batalha final. | Implementada |
