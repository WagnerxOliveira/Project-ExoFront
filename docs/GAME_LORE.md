# História do Jogo (Lore Oficial e Universo) — Project ExoFront

> Este documento reúne **toda a narrativa, linha do tempo fictícia, facções, planetas e personagens** do universo **Project ExoFront**. Sempre que qualquer elemento da campanha, facção ou unidade for criado ou alterado, este arquivo é atualizado imediatamente.

**Navegação rápida:** [Voltar ao README](../README.md) • [Catálogo Técnico de Objetos e Personagens](./GAME_OBJECTS_CATALOG.md) • [História do Projeto (Engenharia)](./PROJECT_HISTORY.md) • [Regras de Negócio](./BUSINESS_RULES.md)

---

## 1. Premissa Central

Século XXII. Após o esgotamento energético do Sistema Solar interno, a sobrevivência da civilização humana passou a depender de **Kepler-442c** — uma super-Terra tempestuosa situada na borda habitável de uma estrela anã laranja, rica em dois elementos que mudaram a física aplicada:
1. **Exocristal Bruto:** Um silicato supercondutor capaz de armazenar megawatts em temperatura ambiente e moldar blindagens moleculares em minutos.
2. **Íon-Plasma Geotérmico:** Um gás ionizado expelido pelas fendas tectônicas do planeta, indispensável para reatores gravíticos e armamentos de alta energia.

Mas a humanidade não estava sozinha nas profundezas basálticas daquele mundo.

---

## 2. Linha do Tempo do Universo ExoFront

| Ano | Evento Histórico no Universo |
| :--- | :--- |
| **2184** | **A Grande Estagnação Solar:** O colapso das reservas de hélio-3 lunar leva o Conselho Orbital Terrestre a lançar a *Frota Horizonte* em criogenia rumo ao sistema Kepler-442. |
| **2231** | **Pouso no Setor Cinza:** A nave-colônia *Helion Prime* entra na órbita de Kepler-442c e desce os primeiros **Bastiões Orbitais MK-IV** sobre as planícies vulcânicas ricas em Exocristal. |
| **2234** | **O Incidente da Fissura Nove:** Ao perfurar a crosta profunda para extrair Íon-Plasma em escala industrial, sondas humanas despertam uma rede subterrânea ancestral de máquinas biomecânicas auto-replicantes adormecidas há milênios. |
| **2235** | **A Guerra da Fronteira (*ExoFront*):** A rede alienígena — batizada pela inteligência militar de **Coletivo Synapse** — passa a enxergar a extração humana como uma infecção planetária. Sem rota de retorno para a Terra, a **Vanguarda Helion** precisa defender cada veio de Exocristal para sobreviver. |

---

## 3. As Facções em Conflito

### 3.1. Vanguarda Helion (Força Expedicionária Humana)
- **Lema:** *"Pela Sobrevivência da Fronteira Humana."*
- **Cores Táticas:** Ciano Tático (`#00E5FF`) e Âmbar Solar (`#FFB800`).
- **Doutrina Militar:** Engenharia modular pesada, exotrajes pressurizados, canhões eletromagnéticos *Gauss* de alta precisão e perímetros defensivos fortificados com *Torretas Aegis*. Suas unidades possuem alta integridade física (`HP`) e blindagem metálica superior.
- **Sede de Comando:** [Bastião Orbital MK-IV](./GAME_OBJECTS_CATALOG.md#cmd_bastion_vanguard).

### 3.2. Coletivo Synapse (Enxame Biomecânico Autônomo)
- **Lema:** *"Convergência. Adaptação. Silêncio."*
- **Cores Táticas:** Carmesim Neural (`#FF3D71`) e Violeta Iônico (`#A855F7`).
- **Doutrina Militar:** Organismo sintético-biológico distribuído que funde quitina mineralizada com campos de plasma. Suas forças são mais velozes no terreno, custam menos tempo de incubação e contam com **escudos energéticos densos** de rápida regeneração.
- **Sede de Comando:** [Núcleo Sináptico Primordial](./GAME_OBJECTS_CATALOG.md#cmd_nexus_synapse).

---

## 4. Teatro de Operações Inicial: O Setor Cinza (`sector_cinza_01`)

O **Setor Cinza** é um vale vulcânico plano dividido ao centro por uma cordilheira fraturada de **Monólitos Basálticos**.
- **Oeste / Noroeste:** Zona de pouso da Vanguarda Helion, protegida por depósitos naturais de Exocristal e uma fissura estável de Íon-Plasma.
- **Leste / Sudeste:** Berço emergente do Coletivo Synapse ao redor de fendas termais ativas.
- **Corredores Centrais:** Passagens estreitas entre os monólitos magnéticos onde ambos os exércitos disputam os veios centrais de alta riqueza mineral.

---

## 5. Personagens e Comandantes Centrais

### Comandante Kael Voss — Exotraje Protótipo *Égide-01* (Vanguarda Helion)
Ex-engenheiro-chefe de defesa orbital da *Helion Prime*, Kael assumiu o comando de campo após a perda da primeira colônia na Fissura Nove. Ele pilota pessoalmente o **Égide-01**, um exotraje pesado equipado com gerador de escudo defletor próprio e canhões duplos de hipervelocidade. Pragmático e protetor com seus esquadrões, Kael acredita que a humanidade só sobreviverá em Kepler-442c se dominar a logística do Setor Cinza sem repetir a ganância que arruinou a Terra.
- **Ficha técnica no jogo:** [`hero_commander_kael`](./GAME_OBJECTS_CATALOG.md#hero_commander_kael)

### Arconte-Matriz Nyx-09 — Nódulo de Guerra Consciente (Coletivo Synapse)
Diferente dos drones comuns guiados por instinto de enxame, **Nyx-09** é uma unidade sináptica de alta ordem criada pelo Núcleo Primordial especificamente para estudar e anular as táticas humanas. Capaz de projetar feixes iônicos disruptores e coordenar ondas simultâneas de *Espreitadores Lâmina* e *Tecelões de Pulso*, Nyx-09 enxerga o conflito não com ódio, mas como um cálculo frio de equilíbrio planetário.
- **Ficha técnica no jogo:** [`hero_matriarch_nyx`](./GAME_OBJECTS_CATALOG.md#hero_matriarch_nyx)

---

## 6. Registro de Atualizações da História (Changelog de Lore)

| Versão | Data | Alteração na História |
| :--- | :--- | :--- |
| **v0.1.0** | 29/11/2026 | Estabelecimento canônico do universo Kepler-442c, linha do tempo (2184–2235), facções *Vanguarda Helion* e *Coletivo Synapse*, cenário *Setor Cinza* e comandantes *Kael Voss* e *Nyx-09*. |
