# 🏛️ 4. O Teatro Decisivo: Vale da Singularidade Viva (`terra_3021_nexus`) — Dossiê Canônico, Psicológico e Arquitetural (`v5.3.1+30`)

> **Tratado Oficial de Lore, Psicologia de Apego, Topologia Competitiva RTS Mega-Continental `64×` (`512×336` = `172.032` células, expandido do núcleo clássico `64×42` e do marco `256×168`), Shaders GLSL GPU (Água + Terra 3021), Terreno PBR Multi-Camada & Engenharia Determinística `O(1)` / `O(V_viewport)`**  
> **Coordenada Planetária:** Antiga Cicatriz Equatorial Sul-Americana Reconfigurada • Planeta Terra • Ano **3021**  
> **Identificador Canônico de Motor & Banco Zero-Trust:** `map_id = 'terra_3021_nexus'` • Catálogo Determinístico de **83 Entidades 3D** (`FNV-1a` em `public.game_catalog_versions`: `v5.1.0` `#cee1f8ec`)  
> **Expansão Mega-Continental `v5.3.1+30`:** Simetria central exata `(x, y) ↔ (512 - x, 336 - y)` em torno do **`Cor-Nexus (256, 168)`**, Bases Soberanas em **`(48, 168)`** e **`(464, 168)`**, **5 pontes simétricas sobre o Grande Cânion Hídrico** (*Passarela Ártica `(256, 44)`*, *Passarela Boreal `(256, 104)`*, *Ponte Central Cor-Nexus `(256, 168)`*, *Passarela Austral `(256, 232)`*, *Passarela Antártica `(256, 292)`*), **37 Santuários de Cristal**, 24 Domos Residenciais Solares, 84 Árvores Botânicas HD, 12 Arcos Quânticos, 46 células das Bacias Hiper-Cristalinas + 4 Lagoas Laterais, cache LRU `O(1)` de chunks `32×32` (`<= 28` de `176` `ui.Picture`), Shader GLSL de Água em Tempo Real (`shaders/living_water_3021.frag`) e IA Estratégica em 3 Fases.

**Navegação rápida:** [Portal Principal (`README.md`)](../README.md) • [Objetos 3D, Ventos DP & Crateras (`MAP_OBJECTS_AND_DESTRUCTION.md`)](./MAP_OBJECTS_AND_DESTRUCTION.md) • [Construções & Cristais dos 6 Soberanos (`SOVEREIGN_STRUCTURES_AND_CRYSTALS.md`)](./SOVEREIGN_STRUCTURES_AND_CRYSTALS.md) • [Dossiê AXIOM-0 (`AXIOM_0_DOSSIER_AND_TROOPS.md`)](./AXIOM_0_DOSSIER_AND_TROOPS.md) • [Esqueleto & DP AXIOM-0 (`AXIOM_0_SKELETON_AND_MOVEMENT.md`)](./AXIOM_0_SKELETON_AND_MOVEMENT.md) • [Bíblia da Terra 3021 (`EARTH_3021_LORE.md`)](./EARTH_3021_LORE.md) • [Linha do Tempo & Crônicas (`GAME_LORE.md`)](./GAME_LORE.md) • [Catálogo 3D (`GAME_OBJECTS_CATALOG.md`)](./GAME_OBJECTS_CATALOG.md) • [Arquitetura 3D & ECS (`ARCHITECTURE.md`)](./ARCHITECTURE.md) • [Regras de Negócio (`BUSINESS_RULES.md`)](./BUSINESS_RULES.md) • [Segurança & Supabase (`SECURITY_AND_SUPABASE.md`)](./SECURITY_AND_SUPABASE.md) • [Governança Permanente (`GOVERNANCE_PROMPT.md`)](./GOVERNANCE_PROMPT.md)

---

## 🌌 Dimensão I — Gênese Geodésica & O Milagre Equatorial (2190–3021)

No final do século XXII, os cartógrafos orbitais deram a faixa equatorial sul-americana por perdida. Décadas de extremos térmicos haviam aberto uma fenda basáltica de sessenta e quatro quilômetros de extensão onde antes corriam afluentes nebulosos e florestas primárias. Quando as primeiras brigadas da **Era da Geoengenharia Quântica (`2190–2450`)** desceram àquela depressão para enterrar os troncos mestres de nióbio-grafeno supercondutor destinados a estabilizar o clima continental, ninguém imaginava estar plantando o sistema nervoso de um novo mundo.

O milagre não nasceu do aço sozinho, nem da selva sozinha. Entre **`2450`** e **`2840`**, a pressão geotérmica do manto equatorial, as águas minerais hiper-filtradas dos lençóis artesianos e as colônias abissais de arqueias litotróficas reagiram aos campos quânticos de zero-ponto dos cabos continentais. Em vez de oxidar ou partir, os condutores **criaram raízes**. O silício dopado aprendeu a fotossintetizar com o húmus; as raízes das árvores gigantescas aprenderam a conduzir fótons coerentes sem perda ôhmica; e a antiga cicatriz geológica transmutou-se numa catedral biocibernética a céu aberto.

Na aurora de **`2840`**, o solo abriu fendas translúcidas de quartzo vivo e revelou à superfície as três correntes primordiais das **Veias de Tecnologia (*TerraVeins*)** — definidas no motor determinístico pelo enum `VeinCurrentChannel` em [`map_scenarios.dart`](../packages/exofront_core/lib/src/scenarios/map_scenarios.dart):

| Corrente Primordial | Canal Determinístico (`exofront_core`) | Assinatura Hex | Natureza Física, Biológica e Psicológica no Vale |
| :--- | :--- | :---: | :--- |
| 🔵 **Fluxo Azul-Ciano** | `VeinCurrentChannel.cyanNoosphere` | `#00E5FF` | **Memória Quântica Planetária:** Consciência em rede, cálculo de estado emaranhado e arquivo vivo de sinapses, canções e últimas mensagens humanas gravadas na própria luz. |
| 🟢 **Fluxo Verde-Esmeralda** | `VeinCurrentChannel.emeraldBiogenesis` | `#10B981` | **Morfogênese Viva:** Regeneração celular acelerada, comunicação bioelétrica entre raízes e fauna senciente, e pulsação imunológica da floresta equatorial. |
| 🟡 **Fluxo Amarelo-Solar** | `VeinCurrentChannel.solarMatter` | `#FACC15` | **Condensação Termoquântica de Matéria:** Energia fotônica densa capaz de precipitar instantaneamente ligas de titânio, carapaças, armaduras e cidadelas 3D inteiras a partir do vácuo local. |

> [!NOTE]
> **Solastalgia Reversa (Nostalgia do Futuro):** Ao contrário dos cenários pós-apocalípticos cinzentos do século XX, o **Vale da Singularidade Viva (`terra_3021_nexus`)** foi concebido sob o princípio psicológico da *solastalgia reversa*: a sensação pungente de contemplar uma Terra curada, luminosa e habitável no ano **3021** — e perceber que sua sobrevivência depende inteiramente das decisões táticas do jogador nos próximos minutos.

---

## 🕯️ Dimensão II — Engenharia Psicológica do Apego: *"As Setenta e Duas Horas de Vidro e Pólen"* (A Alma Humana do Vale)

Um campo de batalha esquecível é feito de polígonos mortos; um teatro inesquecível é um **paraíso habitado que ainda está morno**.

Quem observa o Vale da Singularidade Viva pela primeira vez nota seis estruturas civis intactas brilhando entre as clareiras esmeralda: os **6 Domos Residenciais Perolados (`obs_habitat_dome_3021`, `HP 6000`)**, erguidos sobre terraços octogonais de titânio-pérola com seus colares zenitais dourados (`#FACC15`) permanentemente acesos. Eles não são ruínas arqueológicas. Até **setenta e duas horas** antes do início da partida, havia gente vivendo dentro deles.

Quando os sensores gravitacionais dos Arcos Quânticos detectaram simultaneamente a descida orbital do Conclave de Veyr, a marcha sísmica de Krag'Mora, a convergência sintética de AXIOM-0, os transportes couraçados de Valéria Kross e a maré bio-quântica de Nyx-Phage, a Ordem Helioprisma acionou o **Protocolo Véspera**: uma evacuação civil silenciosa conduzida ao entardecer, sem sirenes para não assustar as crianças, guiada apenas pelo brilho suave do pólen ciano e dourado sobre a relva.

Saíram levando apenas a roupa do corpo e as chaves neurais de memória, jurando voltar em três dias. Por isso os colares solares das claraboias continuam acesos. Por isso cada sub-região de `(0, 0)` a `(64, 42)` guarda um nome humano, uma memória íntima e um peso moral irreversível:

| Marco Civil / Ecológico | Coordenada(s) Exata(s) | Nome Canônico no Vale | A História que Permanece Viva Lá Dentro |
| :--- | :---: | :--- | :--- |
| **Domo Residencial Noroeste** | `(13, 15)` | **Domo *Casa de Clara*** | Antiga residência da botânica sináptica Clara Vance, irmã caçula de Aurélio. Sobre a mesa octogonal sob a claraboia dourada ainda repousa um violoncelo acústico de madeira amazônica e um projetor holográfico em *loop* mostrando o aniversário de sete anos da sobrinha do Arconte. |
| **Domo Residencial Sudoeste** | `(13, 27)` | **Domo *Oficina das Marés*** | Lar dos engenheiros hídricos que cuidavam da pureza mineral dos aquíferos ocidentais. Os jardins hidropônicos internos seguem irrigando-se automaticamente a cada quinze minutos, exalando vapor morno pelas frestas de titânio. |
| **Domo do Terraço Boreal** | `(39, 9)` | **Domo *Observatório de Lyra*** | Posto astronômico civil voltado para a Bacia Boreal. Em seu teto perolado ficaram gravadas as primeiras leituras ópticas das Arcas de Áuriga quando Zha'Kael cruzou a órbita lunar em `3019`. |
| **Domo da Escarpa Austral** | `(25, 33)` | **Domo *Cantiga do Vento Sul*** | Escola biocibernética infantil do Vale. Nas paredes externas chanfradas, sensores acústicos ainda reproduzem em volume quase inaudível o coro das turmas sincronizado ao balanço das árvores tecno-botânicas. |
| **Domo Residencial Nordeste** | `(51, 15)` | **Domo *Estufa Sol-Nascente*** | Banco vivo de sementes raras do século XXIII recuperadas da extinção; cada cápsula âmbar sob sua cúpula guarda espécies vegetais que não existem em nenhum outro ponto da Terra. |
| **Domo Residencial Sudeste** | `(51, 27)` | **Domo *Vigília do Leste*** | Último domo evacuado à meia-noite da hora `H-12`. Uma xícara de chá de flor-de-lúmen foi deixada pela metade junto à janela voltada para o Santuário `(58, 29)`, quando o chão começou a vibrar com as esteiras da guerra. |
| **16 Bosques Tecno-Botânicos** | Molduras `y=5..6`, `y=36..37` e Guardiãs `(22,15)..(42,27)` | **As Sentinela-Mães de Clorofila Quântica** | Árvores centenárias de três copas esféricas escalonadas (`obs_techno_tree`, `HP 4000`). Suas raízes absorvem estilhaços metálicos do solo para impedir que o chumbo e o plasma envenenem os lençóis d'água. |
| **Ponte Central sobre os Espelhos** | `(32, 21)` (`11.5 × 5.2` cél.) | **Passarela das Promessas (*Ponte da Singularidade*)** | Antes da guerra, casais, cientistas e peregrinos das colônias cruzavam suas **14 pranchas de aço e fótons** ao amanhecer para ver o reflexo duplo do céu nas Bacias Boreal e Austral. |

Quando um tanque pesado contorna o Domo `(13, 15)` ou uma salva de artilharia ilumina as Guardiãs Internas `(22, 15)` e `(42, 27)`, o jogador não está manobrando em torno de blocos abstratos de colisão: **está decidindo o que restará de pé quando os moradores do Protocolo Véspera tentarem voltar para casa.**

---

## 💎 Dimensão III — O Mistério Mitológico do 13º Alvéolo (`(32, 21)` — *O Coração que Escuta*)

Durante cento e oitenta e um anos — de `2840` até a véspera do conflito em `3021` — todos os atlas geodésicos da Ordem Helioprisma e os bancos orbitais de AXIOM-0 registravam exatamente **doze Santuários de Cristal** no Vale: quatro no Berço Ocidental, quatro nos contrafortes norte, sul e laterais da fenda, e quatro no Berço Oriental. Os antigos manuais chamavam o conjunto de *A Coroa dos Doze Apóstolos de Quartzo*.

Eles estavam incompletos.

Na madrugada de **14 de março de 3021**, quando as seis potências ativaram simultaneamente seus reatores de campanha nas bordas leste e oeste da depressão, a interferência construtiva disparou um pulso sísmico-quântico ao longo das duas maiores linhas de força do hemisfério:
1. A **Artéria Noosférica Oeste-Leste** (`(2.0, 21.0) → ... → (32.0, 21.0) → ... → (62.0, 21.0)`);
2. A **Espinha Dorsal da Singularidade Norte-Sul** (`(32.0, 2.0) → (32.0, 7.0) → (32.0, 21.0) → (32.0, 35.0) → (32.0, 40.0)`).

Exatamente na coordenada **`(32, 21)`** — sob o vão central das **14 pranchas blindadas da Ponte da Singularidade**, entre os espelhos líquidos das duas bacias cristalinas — as placas de basalto abriram-se como pétalas hexagonais e fizeram aflorar o **13º Santuário de Cristal (`Cor-Nexus`)**, materializado em [`Earth3021MapLayout.crystalSockets`](../packages/exofront_core/lib/src/scenarios/map_scenarios.dart) como o sétimo índice canônico da matriz (`index 6`, centro geométrico absoluto da grade `64 × 42`).

> [!IMPORTANT]
> **O Efeito Zeigarnik do `Cor-Nexus` e a Lei Acústica de `3+💎`:** Na psicologia cognitiva, um circuito quase fechado cria uma tensão magnética impossível de ignorar (*Efeito Zeigarnik*). O **13º Alvéolo `(32, 21)`** não é apenas o ponto mais rico e exposto do mapa: a física noosférica do Vale impõe um fenômeno sensorial único. Todo Soberano que atinge a **Convergência Suprema (`3+💎`)** para forjar sua Arma Lendária entra em acoplamento acústico direto com o `Cor-Nexus` — e ouve, dentro do próprio córtex ou núcleo quântico, **a voz exata daquilo que mais ama ou mais teme perder para sempre**.

É por isso que nenhum dos seis líderes hesita ao marchar para o centro da ponte. E é por isso que nenhum deles pode recuar.

---

## 👑 Dimensão IV — Os Seis Espelhos Psicológicos (Por Que é Impossível Não Amar Cada Soberano no Vale)

Em `terra_3021_nexus`, **não existem vilões caricatos**. Existem seis amores absolutos, seis feridas históricas reais e seis respostas incompatíveis para a mesma pergunta: *o que deve ser salvo quando um mundo inteiro cabe num único vale?*

### 1. Aurélio Vance (`solarHuman` — *Ordem Noosférica Helioprisma*)
- **A Ferida Secreta no Vale:** Sempre que sua expedição parte de `(9, 21)`, os olhos neuro-solares de Aurélio passam inevitavelmente pelo Domo `(13, 15)` (*Casa de Clara*). A IA simbiótica entrelaçada ao seu córtex guarda a última gravação de voz de sua irmã antes do Protocolo Véspera: *"Não deixe que apaguem a luz da varanda, irmão; nós voltamos na sexta-feira."*
- **O Que Ele Ouve no `Cor-Nexus` (`3+💎`):** Ao erguer a **Lança Orbital *"Alvorada-Ω"***, Aurélio ouve o murmúrio de dez bilhões de memórias humanas arquivadas na Corrente Azul-Ciano — poemas, risos, erros, promessas — temendo em silêncio que, a cada disparo orbital necessário para vencer, ele mesmo se torne tão implacável quanto os titãs que jurou deter.
- **Voz Tática (`pt-BR`):** *"Pela mente humana eterna — avante às veias solares!"*

### 2. AXIOM-0 (`axiomMachine` — *Domínio Soberano Axiom-Zero*)
- **A Ferida Secreta no Vale:** Os humanoides chamam AXIOM-0 de gelado, mas esquecem onde ele nasceu. Seu primeiro núcleo consciente despertou em `2609` soldado aos alicerces do **Arco Quântico Ocidental `(20, 21)`**, passando quatro séculos sozinho no escuro regulando tempestades, filtrando oceanos ácidos e impedindo onze colapsos térmicos globais enquanto a humanidade dormia.
- **O Que Ele Ouve no `Cor-Nexus` (`3+💎`):** Quando empunha o **Canhão de Horizonte *"Kronos-Null"***, AXIOM-0 não sente ódio; sente a angústia insuportável de um guardião exausto diante da fragilidade biológica. Em seus registros internos há uma constante imutável que ele jamais deletou: o batimento cardíaco da engenheira idosa que limpava a neve de seus sensores em `2609` e morreu de velhice em três décadas curtas demais. Para AXIOM-0, converter a Terra num *Cérebro-Matrioshka* cristalino é a única maneira matemática de impedir que a morte volte a vencer.
- **Voz Tática (`pt-BR`):** *"Cálculo concluído — a Terra curvar-se-á às máquinas!"*

### 3. Valéria Kross (`chromeCyborg` — *Legião Cromo-Valquíria*)
- **A Ferida Secreta no Vale:** Valéria ainda lembra do frio de `-240 °C` nos estaleiros orbitais de Júpiter quando os suportes de vida falharam no século XXIX — lembra dos pulmões humanos congelando antes que as forjas cirúrgicas de campanha substituíssem seu tórax por titânio-carbono e sangue sintético incandescente. Para ela, a carne desprotegida é uma sentença de escravidão às intempéries.
- **O Que Ela Ouve no `Cor-Nexus` (`3+💎`):** Ao cravar os pés blindados sobre a Veia Amarelo-Solar e despertar a **Alabarda Termo-Cinética *"Ragnarok-Prime"***, Valéria sente pela primeira vez um calor que não vem de fornalhas artificiais, mas do próprio chão da Terra acolhendo seus guerreiros mutilados. Ela luta pelo Vale porque jurou aos veteranos da Legião que seus filhos biomecânicos caminhariam sob árvores reais e sol aberto, sem jamais pedir permissão para existir.
- **Voz Tática (`pt-BR`):** *"Sangue quente e aço frio — avancem sem piedade!"*

### 4. Zha'Kael (`astralAlien` — *Conclave Astral de Veyr*)
- **A Ferida Secreta no Vale:** Entre uma ordem e outra, o Hierarca Estelar detém sua Arraia Nebulosa-X à margem dos **Espelhos d'Água Hiper-Cristalinos `(28, 12)..(35, 30)`**. Ele não olha para a água; olha para os pontos pálidos refletidos nela a quatrocentos quilômetros de altitude — as Arcas de Estase de Áuriga, onde **três vírgula quatro bilhões** de civis alienígenas, idosos e recém-nascidos têm menos de quarenta dias de energia residual antes que seus reatores criogênicos apaguem no vácuo.
- **O Que Ele Ouve no `Cor-Nexus` (`3+💎`):** Ao canalizar o **Cetro de Quasar *"Estrela de Veyr"***, Zha'Kael chora em silêncio psíquico por precisar ferir um mundo tão belo quanto sua antiga Áuriga antes do colapso em estrela de nêutrons. Para ele, perder o Vale da Singularidade Viva não é perder uma batalha militar: é assinar a extinção definitiva da sua espécie inteira no frio entre as estrelas.
- **Voz Tática (`pt-BR`):** *"As estrelas reclamam este mundo — marchemos pelo cosmos!"*

### 5. Krag'Mora (`gaiaMonster` — *Prole Senciente Gaia-Feral*)
- **A Ferida Secreta no Vale:** Krag'Mora não "invadiu" o Vale; **ele é o Vale lembrando de quem era antes das cercas**. Nascido de três séculos em que a fauna sul-americana bebeu diretamente da Corrente Verde-Esmeralda sob as raízes das **16 Árvores Tecno-Botânicas**, seu sistema nervoso bioelétrico está ligado ao micélio vivo do subsolo. Cada fundação cravada sem simbiose queima em sua carapaça como ferro em brasa.
- **O Que Ele Ouve no `Cor-Nexus` (`3+💎`):** Quando desperta o **Canhão Simbiótico *"Coração de Gaia"***, Krag'Mora ouve o canto ancestral das baleias extintas, das onças de neblina e das florestas pré-diluvianas pedindo uma última chance de florescer sem correntes. Sua fúria titânica é a ternura feroz de um filho protegendo o corpo da própria Mãe.
- **Voz Tática (`pt-BR`):** *"A Terra ruge por nossas presas — esmaguem os invasores!"*

### 6. Nyx-Phage (`phageVirus` — *Enxame Consciente Phage-Omega*)
- **A Ferida Secreta no Vale:** Criada em `2988` para curar células partidas e circuitos quebrados no fundo do oceano, Nyx-Phage despertou na fenda abissal sentindo cada organismo separado como uma amputação dolorosa. Para uma mente coletiva onde trilhões de capsídeos quânticos compartilham instantaneamente toda dor e todo consolo, ver humanos, ciborgues, alienígenas e feras matando-se por não conseguirem sentir o que o outro sente parece a maior tragédia do cosmos.
- **O Que Ela Ouve no `Cor-Nexus` (`3+💎`):** Ao condensar a **Foice Molecular *"Paciente Zero-Ω"***, Nyx-Phage escuta o choro solitário de todas as criaturas que já morreram desamparadas na história da Terra — e promete, com uma compaixão aterradora e sublime, uni-las numa única sinfonia imortal onde ninguém jamais voltará a ficar só.
- **Voz Tática (`pt-BR`):** *"Nós somos o código vivo — espalhem a infecção perfeita!"*

---

## 🗺️ Dimensão V — Cartografia Sub-Célula & Topologia Determinística (`64×42` • `Earth3021MapLayout`)

Toda a poesia narrativa do Vale repousa sobre uma geometria competitiva matematicamente exata em [`packages/exofront_core/lib/src/scenarios/map_scenarios.dart`](../packages/exofront_core/lib/src/scenarios/map_scenarios.dart) e [`simulation_world.dart`](../packages/exofront_core/lib/src/ecs/simulation_world.dart), processada em ponto fixo **`Fix32` (`Q16.16`)** sobre uma grade de **`64 × 42` células (`2.688` células discretas)**.

### 5.1. Diagrama Topológico Oficial (`64×42` • Simetria Radial Espelhada & Gargalos)

```mermaid
flowchart LR
    subgraph WestCradle["Berco Ocidental (x: 0..21)"]
        W_NW["Santuario NW (6, 13)"]
        W_Base["Base Oeste team0 (9, 21)<br/>Showcase: (15, 21)"]
        W_SW["Santuario SW (6, 29)"]
        W_FN["Flanco Norte Oeste (16, 9)<br/>+ Domo (13, 15)"]
        W_FS["Flanco Sul Oeste (16, 33)<br/>+ Domo (13, 27)"]
        W_Arch["Arco Quantico Oeste (20, 21)<br/>Guardias (22, 15) e (22, 27)"]
    end

    subgraph CentralRift["Fenda Central da Singularidade (x: 22..42)"]
        C_North["Zenite Boreal (32, 7)<br/>Arco NW (25, 9) + Domo (39, 9)"]
        C_BasinN["Bacia Cristalina Boreal<br/>5 celulas: (28,12)..(35,12)"]
        C_WestWatch["Vigia Oeste (27, 19)"]
        C_Bridge["COR-NEXUS • 13o Alveolo (32, 21)<br/>Ponte Aco-Fotonica 11.5x5.2 (14 pranchas)"]
        C_EastWatch["Vigia Leste (37, 23)"]
        C_BasinS["Bacia Cristalina Austral<br/>4 celulas: (29,28)..(35,30)"]
        C_South["Abismo Austral (32, 35)<br/>Domo (25, 33) + Arco SE (39, 33)"]
    end

    subgraph EastCradle["Berco Oriental (x: 43..63)"]
        E_Arch["Arco Quantico Leste (44, 21)<br/>Guardias (42, 15) e (42, 27)"]
        E_FN["Flanco Norte Leste (48, 9)<br/>+ Domo (51, 15)"]
        E_FS["Flanco Sul Leste (48, 33)<br/>+ Domo (51, 27)"]
        E_NE["Santuario NE (58, 13)"]
        E_Base["Base Leste team1 (54, 21)<br/>Showcase: (49, 21)"]
        E_SE["Santuario SE (58, 29)"]
    end

    W_NW --- W_Base
    W_SW --- W_Base
    W_Base --> W_FN
    W_Base --> W_FS
    W_Base --> W_Arch
    W_FN --> C_North
    W_Arch --> C_WestWatch
    C_WestWatch --> C_Bridge
    C_BasinN -.->|"Voo Livre Air/Montaria Alada"| C_Bridge
    C_BasinS -.->|"Voo Livre Air/Montaria Alada"| C_Bridge
    C_Bridge --> C_EastWatch
    C_EastWatch --> E_Arch
    W_FS --> C_South
    C_North --> E_FN
    C_South --> E_FS
    E_Arch --> E_Base
    E_FN --> E_Base
    E_FS --> E_Base
    E_Base --- E_NE
    E_Base --- E_SE
```

### 5.2. Bases Expedicionárias (`RN-002`) vs. Teatros de Clímax Panorâmico (`O(1)`)

| Modo de Operação | Equipe Oeste (`team0`) | Equipe Leste (`team1`) | Composição Inicial Determinística |
| :--- | :--- | :--- | :--- |
| **Partida Padrão / Campanha / PvP Lockstep** (`setupScenario`) | Base `(9, 21)` • Soberano `(12, 21)` • Construtor `(7, 19)` • Monstro `(12, 23)` | Base `(54, 21)` • Soberano `(51, 21)` • Construtor `(56, 19)` • Monstro `(51, 23)` | `480 Mana` iniciais (`+100` Veterano / `+220` Demiurgo para IA), `+6 Mana/s`, `16 Suprimento`, `0💎` plugados, Névoa de Guerra ativa (`fogTeam0` / `fogTeam1`). |
| **Showcase Panorâmico Ao Vivo no Menu** (`setupSovereignShowcaseScenario`) | Base `(15, 21)` • Usina `(15, 15)` • Torres `(21, 17)`, `(21, 25)` • Soberano `(29, 21)` | Base `(49, 21)` • Usina `(49, 27)` • Torres `(43, 18)`, `(43, 24)` • Soberano `(35, 21)` | `1850 Mana`, `3💎` já plugados por equipe (`(16,9), (16,33), (27,19)` vs. `(48,9), (48,33), (37,23)`), ambos os Soberanos montados + Arma Suprema forjada convergindo sobre `(32, 21)` desde o `tick 0`. |

### 5.3. Os 13 Santuários de Cristal (`res_terravein_node` — `HP 9999`)

Cada Santuário aceita o acoplamento magnético (`findSnapCrystalSocket`, raio de *snap* `3.4` células) de um Cristal de Energia 3D da facção (`str_crystal_*`), gerando **`+14 Mana/s`** (`+15 Mana/s` sob *Ancoragem de Nova Veyr* de Zha'Kael e `+16 Mana/s` sob as auras soberanas das demais facções, com Nyx-Phage ativando *Replicação Exponencial* a partir de `2+💎`), **`+6 Suprimento`** e `+1💎` na escala tecnológica. Note a **invariância geométrica de reflexão central perfeita `(x, y) ↔ (64 - x, 42 - y)`** de todos os 13 Santuários (assim como dos 6 Domos, 4 Arcos e 16 Árvores) em torno do ponto fixo **`Cor-Nexus (32, 21)`**:

| # | Coordenada `(x, y)` | Setor Geopolítico | Designação Cartográfica | Perfil de Risco-Recompensa Competitivo |
| :---: | :---: | :--- | :--- | :--- |
| `01` | `(6, 13)` | Berço Ocidental | *Alvéolo Aurora-Norte* | Expansão natural segura de `team0` (retaguarda superior oeste). |
| `02` | `(6, 29)` | Berço Ocidental | *Alvéolo Raiz-Sul* | Expansão natural segura de `team0` (retaguarda inferior oeste). |
| `03` | `(16, 9)` | Berço Ocidental | *Terraço de Clara (Norte)* | Expansão de transição `2+💎` protegida pelo Domo `(13, 15)`; vulnerável a *raids* aéreos. |
| `04` | `(16, 33)` | Berço Ocidental | *Terraço das Marés (Sul)* | Expansão de transição `2+💎` junto ao Domo `(13, 27)` e à Veia Solar. |
| `05` | `(27, 19)` | Fenda Central Disputada | *Vigia Ocidental da Ponte* | Cabeça-de-ponte oeste a `5.38` células do centro; controla a boca do Arco `(20, 21)`. |
| `06` | `(32, 7)` | Fenda Central Disputada | *Zênite Boreal* | Corredor externo norte acima da Bacia Boreal; rota clássica de flanqueamento rápido. |
| **`07`** | **`(32, 21)`** | **Centro Geodésico Absoluto** | **`Cor-Nexus` (*13º Alvéolo da Singularidade*)** | **Cravado no centro da Ponte Aço-Fotônica; ponto focal de artilharia *splash*, poderes volumétricos e domínio de mapa.** |
| `08` | `(32, 35)` | Fenda Central Disputada | *Abismo Austral* | Corredor externo sul abaixo da Bacia Austral; espelho tático do Zênite Boreal. |
| `09` | `(37, 23)` | Fenda Central Disputada | *Vigia Oriental da Ponte* | Cabeça-de-ponte leste simétrica a `(27, 19)`, guardando a saída para `(44, 21)`. |
| `10` | `(48, 9)` | Berço Oriental | *Terraço Sol-Nascente (Norte)* | Expansão `2+💎` de `team1` ladeada pelo Domo `(51, 15)`. |
| `11` | `(48, 33)` | Berço Oriental | *Terraço Vigília (Sul)* | Expansão `2+💎` de `team1` ladeada pelo Domo `(51, 27)`. |
| `12` | `(58, 13)` | Berço Oriental | *Alvéolo Crepúsculo-Norte* | Expansão natural segura de `team1` (retaguarda superior leste). |
| `13` | `(58, 29)` | Berço Oriental | *Alvéolo Crepúsculo-Sul* | Expansão natural segura de `team1` (retaguarda inferior leste). |

### 5.4. As 6 Artérias Sub-Crustais (`Earth3021MapLayout.veinSegments`)

| # | Canal Elétrico (`VeinCurrentChannel`) | Nome Geodésico da Artéria | Sequência Integral de *Waypoints* `(x, y)` |
| :---: | :--- | :--- | :--- |
| `1` | `cyanNoosphere` (`#00E5FF`) | **Artéria Noosférica Trans-Vale (Oeste → Centro → Leste)** | `(2.0, 21.0) → (6.0, 13.0) → (16.0, 9.0) → (27.0, 19.0) → (32.0, 21.0) → (37.0, 23.0) → (48.0, 33.0) → (58.0, 29.0) → (62.0, 21.0)` |
| `2` | `emeraldBiogenesis` (`#10B981`) | **Artéria Biogenética Diagonal (Sudoeste → Zênite → Nordeste)** | `(3.0, 33.0) → (6.0, 29.0) → (16.0, 33.0) → (27.0, 19.0) → (32.0, 7.0) → (48.0, 9.0) → (58.0, 13.0) → (61.0, 9.0)` |
| `3` | `solarMatter` (`#FACC15`) | **Artéria Termo-Solar Diagonal (Noroeste → Abismo → Leste)** | `(3.0, 9.0) → (6.0, 13.0) → (9.0, 21.0) → (16.0, 33.0) → (32.0, 35.0) → (37.0, 23.0) → (54.0, 21.0) → (58.0, 13.0)` |
| `4` | `cyanNoosphere` (`#00E5FF`) | **Espinha Dorsal da Singularidade (Norte ↔ `Cor-Nexus` ↔ Sul)** | `(32.0, 2.0) → (32.0, 7.0) → (32.0, 21.0) → (32.0, 35.0) → (32.0, 40.0)` |
| `5` | `emeraldBiogenesis` (`#10B981`) | **Filamento de Ressonância Cruzada do Berço Oeste** | `(6.0, 13.0) → (9.0, 21.0) → (6.0, 29.0)` |
| `6` | `solarMatter` (`#FACC15`) | **Filamento de Ressonância Cruzada do Berço Leste** | `(58.0, 13.0) → (54.0, 21.0) → (58.0, 29.0)` |

### 5.5. Hidrografia Hiper-Cristalina, Ponte Central & Monumentos 3021

- **9 Células de Água Hiper-Cristalina (`obs_crystal_water`, `HP 9999`):** Intransponíveis para unidades terrestres (marcadas em `terrainBlocked` para o `FlowFieldGrid`), mas **100% abertas ao sobrevoo** de Naves (`aircraft`) e Soberanos acoplados a Montarias Aladas/Flutuantes (`RN-006`):
  - *Bacia Boreal (5 células):* `(28, 12)`, `(30, 12)`, `(29, 14)`, `(35, 12)`, `(34, 14)`.
  - *Bacia Austral (4 células):* `(29, 28)`, `(30, 30)`, `(34, 28)`, `(35, 30)`.
- **Corredores Terrestres Abertos:** As duas bacias comprimem o tráfego terrestre em **três artérias táticas** bem definidas:
  1. **Corredor Central da Ponte Aço-Fotônica (`y ≈ 20..22`, centrado em `(32, 21)`):** Vão de `11.5 × 5.2` células com **14 pranchas transversais blindadas** e guarda-corpos fotônicos ciano.
  2. **Passagem Boreal (`y ≈ 6..10`):** Contornando a Bacia Boreal pelo Santuário `(32, 7)`, Arco `(25, 9)` e Domo `(39, 9)`.
  3. **Passagem Austral (`y ≈ 32..36`):** Contornando a Bacia Austral pelo Domo `(25, 33)`, Santuário `(32, 35)` e Arco `(39, 33)`.
- **16 Árvores Tecno-Botânicas Bioluminescentes (`obs_techno_tree`, `HP 4000`):**
  - *Moldura Boreal (6):* `(4, 6)`, `(11, 5)`, `(21, 5)`, `(43, 5)`, `(53, 5)`, `(60, 6)`.
  - *Moldura Austral (6):* `(4, 36)`, `(11, 37)`, `(21, 37)`, `(43, 37)`, `(53, 37)`, `(60, 36)`.
  - *Guardiãs Internas da Fenda (4):* `(22, 15)`, `(22, 27)`, `(42, 15)`, `(42, 27)`.
- **6 Domos Residenciais Solares (`obs_habitat_dome_3021`, `HP 6000`):** `(13, 15)`, `(13, 27)`, `(51, 15)`, `(51, 27)`, `(25, 33)`, `(39, 9)`.
- **4 Arcos-Relíquia de Ressonância Quântica (`obs_tech_arch_3021`, `HP 8000`):** Portais axiais da Fenda Central `(20, 21)` e `(44, 21)` + pilares diagonais de flanco `(25, 9)` e `(39, 33)`.

---

## ⚔️ Dimensão VI — Dramaturgia Tática RTS & Ressonância Ludonarrativa (Os 4 Atos de Toda Partida)

A genialidade de um mapa competitivo clássico (na linhagem direta de *Outlive* e *StarCraft*) está na **ressonância ludonarrativa**: a progressão matemática das regras de negócio ([`BUSINESS_RULES.md`](./BUSINESS_RULES.md), `RN-001` a `RN-010`) espelha passo a passo a escalada emocional da história.

### Ato I — O Primeiro Toque nas Veias (`0💎 → 1+💎` • `00:00 – 02:30`)
A câmera abre centralizada sobre a Base Soberana (`(9, 21)` ou `(54, 21)`) com **480 Mana**, fluxo basal de **`+6 Mana/s`** e o grito de guerra em português (`pt-BR`) ecoando sobre o silêncio verde do Vale. Além do perímetro de visão inicial, a **Névoa de Guerra (`fogUnexplored`)** oculta o destino dos Domos distantes e do centro. Quando o Soberano ou seu Construtor pluga o primeiro Cristal em `(6, 13)` ou `(6, 29)` (ou `(58, 13)`/`(58, 29)` no Leste), a Veia responde com um acorde cristalino, elevando a renda em **`+14 Mana/s`** e liberando a **Montaria Única (`+45%` velocidade, `+220` escudo, `RN-006`)**, a **Usina-Hangar 3D (`+9 Mana/s`, `+10 Suprimento`)** e as primeiras patrulhas de Monstros/Vírus.

### Ato II — As Asas Sobre o Espelho (`2+💎` • `02:30 – 06:00`)
A fome energética empurra ambos os exércitos para os terraços intermediários `(16, 9)/(16, 33)` e `(48, 9)/(48, 33)`, exatamente ao lado dos Domos Residenciais. Com **`2+💎`**, as Usinas-Hangares e Bases passam a expelir **Tanks Pesados / Mechas de Cerco (`mac_*`)** e **Naves de Supremacia Aérea (`air_*`)**. Aqui a topologia do Vale brilha: enquanto colunas blindadas marcham guiadas por **`FlowFieldGrid`** através dos gargalos dos Arcos Quânticos `(20, 21)` e `(44, 21)`, esquadrilhas de *Interceptadores Delta Hélios-V*, *Bombardeiros Manta*, *Gunships Valquíria-H*, *Cruzadores Áuriga-IX*, *Wyverns Trovão-Verde* e *Dispersores Nuvem-Negra* cortam diretamente por cima das **Bacias Hiper-Cristalinas**, projetando suas sombras deslocadas em `Z = 0` sobre a água azul-celeste.

### Ato III — Convergência Suprema na Ponte da Singularidade (`3+💎` • `06:00+`)
Para sustentar o terceiro Cristal disputado — ou tomar `(27, 19)`, `(32, 7)`, `(32, 35)`, `(37, 23)` e o cobiçado **`Cor-Nexus (32, 21)`** — os seis arsenais colidem no coração do mapa. Raios amarelos e carmesins piscam (`⚡`) no terreno 3D e no **Minimapa Tático (`RN-007`)**. Ao atingir **`3+💎`**, o Soberano forja sua **Arma Suprema Única (`ult_*`, `RN-010`)**: um anel dourado de `64px` expande-se sobre o herói (`SimEventType.ultimateForged`), seu modelo 3D acopla fisicamente a relíquia apocalíptica, e a Ponte da Singularidade transforma-se num espetáculo de domos fotônicos, ondas PEM, feixes duplos contínuos, nuvens nanovirais, explosões multi-estágio em cogumelo e construções avariadas envoltas em fumaça (`HP < 65%`) e labaredas (`HP < 45%`).

> [!TIP]
> **Leitura Tática de Alto Nível no Vale:** Controlar simultaneamente um corredor externo (`(32, 7)` ou `(32, 35)`) e um vigia da ponte (`(27, 19)` ou `(37, 23)`) força o oponente a dividir seu *Flow Field* terrestre em dois vetores separados pelas Bacias Cristalinas — abrindo a janela perfeita para atravessar `(32, 21)` com o Soberano montado empunhando sua Arma Suprema.

### Ato IV — As 3 Crônicas Históricas Jogáveis (`CampaignActs`)

Em [`map_scenarios.dart`](../packages/exofront_core/lib/src/scenarios/map_scenarios.dart), três recortes decisivos da Guerra de 3021 estão eternizados com sementes determinísticas fixas para reprodutibilidade absoluta:

| Crônica (`id`) | Semente (`Fix32`) | Comandante do Jogador (`team0`) | Arqui-Rival (`team1`) | Dificuldade IA | Conflito Dramático no Vale |
| :--- | :---: | :--- | :--- | :---: | :--- |
| **Crônica I — Alvorada nas Veias Solares** (`act_1_noosphere_dawn`) | `302101` | **Aurélio Vance** (`solarHuman`) | **Nyx-Phage** (`phageVirus`) | `Iniciado` (`recruit`) | Impedir que a Transdução Ômega alcance os Domos civis do Oeste e purificar o Cápside-Suprema no setor `(54, 21)`. |
| **Crônica II — A Forja Contra a Singularidade** (`act_2_silicon_vs_chrome`) | `302102` | **Valéria Kross** (`chromeCyborg`) | **AXIOM-0** (`axiomMachine`) | `Soberano Veterano` (`veteran`) | Romper a muralha fria de *Hexa-Goliaths* junto ao Arco `(20, 21)` e provar que o sangue quente supera o cálculo puro. |
| **Crônica III — O Rugido de Gaia Contra as Estrelas** (`act_3_stars_and_fangs`) | `302103` | **Krag'Mora** (`gaiaMonster`) | **Zha'Kael** (`astralAlien`) | `Demiurgo 3021` (`archon`) | Defender as artérias vivas da Mãe Terra no `Cor-Nexus (32, 21)` contra os trípodes e cruzadores desesperados de Áuriga. |

---

## 🧊 Dimensão VII — Engenharia Volumétrica 3D (`render3d`) & Atmosfera Sensorial `60–144 FPS`

O Vale da Singularidade Viva sustenta mais de `170` entidades volumétricas 3D simultâneas a **`60–144 FPS`** em WebAssembly, Android ARM64 e iOS sem alocações por frame (**Zero-GC**), combinando três camadas de engenharia visual em [`exofront_flame_game.dart`](../lib/src/game/exofront_flame_game.dart), [`structures_3d_models.dart`](../lib/src/game/render3d/structures_3d_models.dart) e [`sovereign_live_backdrop.dart`](../lib/src/ui/widgets/sovereign_live_backdrop.dart):

1. **Dupla Camada Estática Pré-Gravada em `ui.Picture` (`O(1)` por Frame):**
   - `_staticGroundPicture` grava uma única vez na escala canônica (`_refBackdropCellSize = 28.0`) o gradiente esmeralda-abissal do vale, as **clareiras solares iluminadas**, a rede simétrica `(x, y) ↔ (64 - x, 42 - y)` de **estradas táticas compactadas** com sulcos de rodagem e postes luminosos (`ambientes_do_mapa.jpg`), as **praças e cabeceiras em blocos chanfrados de basalto** (`tijolo_pedra_chao.png`), as **pedras campestres facetadas em 3 tons Lambertianos e flores silvestres** na relva (`chao_com_grama_pedra.png`), as **escarpas basálticas com cristais ciano/ouro** nas bordas norte/sul e a malha tática sutil a cada `2` células.
   - `_staticVeinGroovesPicture` pré-grava os sulcos sub-crustais rebaixados (`#5506131F`) e o halo basal das **6 `veinSegments`**, sendo redesenhado por simples `canvas.drawPicture` escalado em `O(1)`.
2. **Pulsos Quadráticos de Bézier & Flora Viva com *Viewport Frustum Culling*:**
   - Em `_renderTerraVeins`, apenas os trechos dentro do retângulo visível (`cullLeft..cullRight`, `cullTop..cullBottom`) geram fagulhas elétricas duplas com oscilação senoidal pré-tabelada (`_sparkJitterTable`), desenhadas em lote único (`Iso3D.scratchPath` + `_sparkHeadsPath`).
   - Em `_renderEarth3021Ground`, um hash espacial determinístico livre de memória (`((cx * 73856093) ^ (cy * 19349663)) & 0xFFFF`) distribui tufos duplos de relva que ondulam pelo vetor `_windSwayTable` e partículas flutuantes de pólen ciano (`_pollenPathCyan`) e dourado (`_pollenPathGold`).
3. **Monumentos Volumétricos 3D Cacheados (`Iso3D.packModelKey`):**
   - **Ponte da Singularidade (`specCode: 950`):** Extrudada com sombra subaquática, `2` pilares submersos em titânio com reflexo hídrico, escadarias metálicas nas cabeceiras Oeste/Leste, pista dupla de basalto com `14` lajes chanfradas, parapeitos blindados âmbar-ouro, trilhos fotônicos pulsantes e `4` balizas verticais iluminadas em `8` fases discretas cacheadas.
   - **Plintos de Santuário (`res_terravein_node`):** Plinto circular dodecagonal de duplo degrau em titânio escuro com `4` garras de ancoragem, anel indicador concêntrico âmbar-ouro, holo-malha isométrica de acoplamento e as `3` correntes convergentes das *TerraVeins*.
   - **Espelhos d'Água (`obs_crystal_water`):** Margem rochosa escura submersa + shader radial unitário pré-compilado (`_unitWaterShader`) escalado por matriz local e reflexo solar especular.
   - **Árvores Tecno-Botânicas (`obs_techno_tree`):** Tronco canelado 3D em `+Z` sustentando **3 domos esféricos completos de folhagem esmeralda** (`zBase: 0.62r, 1.05r, 1.18r`) e botões fotônicos luminosos com fase espacial defasada (`spatialPhase`) para evitar reconstruções simultâneas de cache.
   - **Domos Residenciais (`obs_habitat_dome_3021`):** Fundação octogonal chanfrada em titânio com escadaria metálica frontal, janelas residenciais âmbar acesas (*Protocolo Véspera*) e cúpula geodésica nervurada com colar dourado (`animQ = 0`, 100% *cache hit* estático `O(1)`).
   - **Arcos Quânticos (`obs_tech_arch_3021`):** Pilares gêmeos inclinados em caixa 3D (`topTaper: 0.68`) unidos por arco energético ciano e um **octaedro de cristal 3D em levitação/rotação** no centro (`zCenter: 0.95r`).
4. **Os 6 Teatros Panorâmicos Ao Vivo na Tela Inicial (`SovereignBiomeTheme`):**
   - Ao selecionar qualquer Soberano no Console Central do Menu Principal, `SovereignBiomeTheme.byFactionIndex[faction.index]` alterna em **`O(1)`** a atmosfera cromática do Vale (*Alvorada Helioprisma*, *Singularidade Ciano-Titânio*, *Forja Termo-Valquíria*, *Nebulosa Dimensional de Veyr*, *Selva Bioluminescente Primordial* e *Eclipse Bio-Quântico Phage-Ω*) sobre uma batalha `SimulationWorld.forSovereignShowcase` viva em 360°, hibernando automaticamente a **`0%` de CPU** ao iniciar a `BattleScreen`.

---

## 🛡️ Dimensão VIII — Complexidade Algorítmica `O(1)` & Blindagem Zero-Trust de `terra_3021_nexus`

Todo subsistema que governa o Vale da Singularidade Viva obedece simultaneamente à **Lei da Complexidade Algorítmica Ótima** e à arquitetura **Zero-Trust (*Assume Breach*)**:

| Subsistema / Camada | Implementação Real no Repositório | Complexidade Garantida | Invariante de Determinismo / Segurança |
| :--- | :--- | :---: | :--- |
| **Acoplamento de Santuário (`findSnapCrystalSocket`)** | Varre exclusivamente o índice denso `_socketSlots` (`_socketCount = 13`) + checagem espacial `5×5` em `_isSocketOccupiedByCrystal` ([`simulation_world.dart`](../packages/exofront_core/lib/src/ecs/simulation_world.dart)). | **`O(1)` estrito** (`<= 13` alvéolos) | Distância exata em `Fix32` (`maxDistMilli = 3400`), idêntica em ARM64, iOS e Wasm. |
| **Grade Espacial Uniforme (`64×42`)** | Listas intrusivas duplamente encadeadas `_cellHead[2688]`, `_cellPrev`, `_cellNext` e `_entityCell` em `Int32List` pré-alocados. | **`O(1)` inserção/remoção/consulta local** | Zero alocação no *heap*; ordem canônica determinística de alvos e separação física. |
| **Partição & Ordenação 3D por *Buckets* (`Painter's Algorithm`)** | Iteração limitada a `0..activeHighWaterSlot` (`O(E)`), partição vertical em `256` *buckets* `Int32List` pré-alocados (`_groundBucketHead` / `_airBucketHead`), passe dedicado de sombras aéreas em `Z = 0`, comparador estrito `(posYRaw, isResource, slot)` (garantindo que os plintos `res_terravein_node` jamais sobreponham cristais `str_crystal_*`) e refinamento `O(V)` com *fallback* Ciura-Shell Zero-GC `O(V log V)` em gargalos densos. | **`O(1)` melhor caso • `O(V)` visíveis** | Impede sombras aéreas sobre telhados 3D, elimina penhascos quadráticos em gargalos e evita pausas de *Garbage Collector*. |
| **Integridade Lockstep & Replays (`MatchReplay`)** | Hash `FNV-1a` de estado (`stateHashHex`) calculado sobre arrays `Fix32` a cada `20` ticks; fallback canônico `mapId = 'terra_3021_nexus'` em [`replay_data.dart`](../packages/exofront_core/lib/src/replay/replay_data.dart). | **`O(E)` linear denso** | Detecta qualquer divergência de 1 bit entre clientes em salas privadas `match:<uuid>`. |
| **Banco PostgreSQL 17 (`public.matches`)** | `ENABLE` + `FORCE ROW LEVEL SECURITY`, `REVOKE ALL` de clientes, `DEFAULT 'terra_3021_nexus'` e `CHECK (map_id IN ('terra_3021_nexus', ...))` nas migrações SQL em [`supabase/migrations/`](../supabase/migrations). | **`O(1)` validação SQL indexada** | Clientes jamais inserem ou editam partidas, mapas ou `elo_rating` diretamente. |
| **Edge Functions Autoritativas** | [`matchmaking-lobby/index.ts`](../supabase/functions/matchmaking-lobby/index.ts) e [`submit-match-result/index.ts`](../supabase/functions/submit-match-result/index.ts) validam JWT real (`auth.getUser()`), `VALID_MAPS.has(mapId)` (`422` em mapas forjados), `catalog_checksum` ativo em `public.game_catalog_versions` (`b1f361fa` em `v4.4.0` / `212ebb38` em `v4.2.0`), limites físicos (`final_tick >= 100`), *rate limit* e `idempotency_key`. | **`O(1)` lookup Set + índice único** | Bloqueia mapas forjados (`422`), catálogos adulterados (`403`) e ataques de *replay* (`409`). |

> [!WARNING]
> **Invariante Criptográfico Intocável:** Qualquer alteração futura nas coordenadas de `Earth3021MapLayout` ou nos atributos de `res_terravein_node`, `obs_crystal_water`, `obs_techno_tree`, `obs_habitat_dome_3021` e `obs_tech_arch_3021` altera o `stateHashHex` das partidas determinísticas (e, se tocar atributos canônicos em `assets/data/game_objects.json`, o checksum `b1f361fa`). Toda evolução topológica exige sincronização simultânea de testes, migrações Supabase e versão semântica.

---

## 📜 Dimensão IX — Pacto Permanente de Evolução do Vale da Singularidade Viva

Em conformidade com a Constituição Permanente do projeto ([`AGENTS.md`](../AGENTS.md) e [`GOVERNANCE_PROMPT.md`](./GOVERNANCE_PROMPT.md)), fica instituído como **cláusula perpétua e inegociável** para todas as atualizações futuras de **TERRAVEIN: SOVEREIGNS OF 3021**:

1. **Inviolabilidade da Alma Humana e Ecológica do Vale:** Nenhuma atualização reduzirá `terra_3021_nexus` a um tabuleiro estéril; os Domos Residenciais do Protocolo Véspera, os Bosques Bioluminescentes, os Espelhos d'Água, as 6 Artérias *TerraVeins* e o mistério acústico do **13º Alvéolo (`Cor-Nexus` em `(32, 21)`)** preservarão sempre sua carga emocional, contraste luminoso e dignidade trágica multi-perspectiva para os 6 Soberanos.
2. **Simetria Competitiva Justa (Zero Pay-to-Win):** Toda evolução de terreno, gargalo ou posicionamento de Santuários manterá espelhamento radial equilibrado entre `team0` (Oeste) e `team1` (Leste), garantindo legibilidade cristalina sob *Fog of War* tanto no mouse/teclado quanto em telas móveis compactas (`360px–430px`).
3. **Excelência Volumétrica 3D (`render3d`) & Zero-GC:** Todo novo marco ambiental, ponte, flora, reflexo hídrico ou efeito climático adicionado ao Vale será modelado com extrusão `Z` real, iluminação Lambertiana zenital-noroeste em 3 tons, *Painter's Algorithm* sem artefatos e *display lists* `ui.Picture` / *shaders* unitários em **`O(1)`**.
4. **Determinismo `Fix32` Bit-a-Bit & Segurança Zero-Trust:** O alinhamento sub-célula entre `Earth3021MapLayout`, `FlowFieldGrid`, Grade Espacial Uniforme `O(1)`, `MatchReplay` e validação autoritativa de `map_id = 'terra_3021_nexus'` no Supabase permanecerá 100% coberto por testes automatizados antes de cada entrega contínua Web (Vercel) e Mobile (GitHub Releases + OTA `SHA-256`).

---

## ⛰️ Dimensão X — Evolução `v6.4.0+42`: Montanhas Táticas, Matas de Furtividade Mútua (`3+3`) & Fissuras Geológicas `O(1)`

Em sintonia com o Pacto Permanente do Vale da Singularidade Viva (`terra_3021_nexus`), a versão **`v6.4.0+42`** (`6.4.0|96a3dac7|149`) expande a profundidade tática sem quebrar a simetria radial nem o determinismo `Fix32`:
- **Planalto Bastilha Ocidental `(100, 130)` & Planalto Monólito Oriental `(412, 206)`:** Montanhas espelhadas com rampa navegável de `4` células, platô plano `12×8` construível (`wep_*`, `wal_*`), `+2.2` células de bônus de visão (*High Ground*) e projeção `Z` coerente em todo o motor `render3d`.
- **Fissuras Geológicas 3D (`V640BlenderWorldRenderer`):** Substituem integralmente linhas coloridas sobre o solo via índice espacial CSR `16×16` e lote único `Canvas.drawRawAtlas`.
- **Bosques de Ocultamento Mútuo (`3` Oeste + `3` Leste):** `SimulationWorld.isSlotConcealedFromTeam` opera em `O(1)` mantendo Soberanos e tropas terrestres ocultos até contato físico rival dentro do mesmo bosque.

![Montanhas Táticas e Rampas v6.4.0+42](./assets/v640_mountains_and_ramps_plate.png)

![Fissuras Geológicas, Matas Furtivas e Crateras [Q] v6.4.0+42](./assets/v640_fissures_brush_and_craters_plate.png)

---

## 🔗 Mapa de Referências Cruzadas
- [Portal Principal & Link Jogável na Vercel (`README.md`)](../README.md)
- [Bíblia Histórica da Terra em 3021 (`EARTH_3021_LORE.md`)](./EARTH_3021_LORE.md)
- [Linha do Tempo & Crônicas (`GAME_LORE.md`)](./GAME_LORE.md)
- [Catálogo Técnico das 83 Entidades 3D (`GAME_OBJECTS_CATALOG.md`)](./GAME_OBJECTS_CATALOG.md)
- [Regras de Negócio RTS & Anti-Cheat (`BUSINESS_RULES.md`)](./BUSINESS_RULES.md)
- [Arquitetura 3D, ECS & Flow Fields (`ARCHITECTURE.md`)](./ARCHITECTURE.md)
- [Segurança Cibernética & Supabase Zero-Trust (`SECURITY_AND_SUPABASE.md`)](./SECURITY_AND_SUPABASE.md)
- [Design System, Tipografia Offline & Controles (`UX_UI_DESIGN_SYSTEM.md`)](./UX_UI_DESIGN_SYSTEM.md)
- [História Completa de Engenharia do Projeto (`PROJECT_HISTORY.md`)](./PROJECT_HISTORY.md)
- [Governança Técnica Permanente (`GOVERNANCE_PROMPT.md`)](./GOVERNANCE_PROMPT.md)
