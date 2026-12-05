# UX, UI, Retratos 3D, Ergonomia Multiplataforma e Identidade Visual (`v4.0.4+10`)

> Guia visual e ergonômico oficial de **TERRAVEIN: SOVEREIGNS OF 3021 (`v4.0.4+10`)**, detalhando o brasão **TerraVein Crest**, a paleta das 6 facções soberanas, os retratos volumétricos 3D ao vivo, os controles híbridos (Navegador e Celular), o Minimapa Tático com alertas `⚡` e o botão discreto de atualização.

**Navegação rápida:** [Voltar ao README](../README.md) • [Retrato 3D (`model_3d_preview_widget.dart`)](../lib/src/ui/widgets/model_3d_preview_widget.dart) • [Minimapa Tático (`tactical_minimap.dart`)](../lib/src/ui/widgets/tactical_minimap.dart) • [Tutorial Mobile](./MOBILE_INSTALL_AND_UPDATES.md)

---

## 1. Identidade Visual & Retratos Volumétricos 3D

- **Brasão Oficial (`terravein_crest_1024.png`):** Presente nos ícones nativos Android, iOS e PWA, tela de abertura e cabeçalho principal.
- **Retratos 3D ao Vivo (`Model3DPreviewWidget`):** Inspirado nos consoles clássicos de *Outlive*, toda entidade selecionada no campo de batalha, no Menu Principal ou entre as **83 entidades do Códice Soberano** exibe seu modelo volumétrico 3D em tempo real sobre pedestal holográfico com indicador `HP/MaxHP`.

---

## 2. Paleta Oficial Sci-Fi 3021 & Cores dos 6 Soberanos

| Token / Facção | Primária | Acento | Uso na Interface e Modelagem 3D |
| :--- | :---: | :---: | :--- |
| `bgVoid` / `bgPanel` / `bgCard` | `#060D16` | `#0B1726` / `#112338` | Fundo espacial profundo e painéis táticos translúcidos. |
| `solarHuman` (*Aurélio Vance*) | `#00E5FF` | `#FACC15` | Torres brancas/ouro, domos fotônicos e feixes solares. |
| `axiomMachine` (*AXIOM-0*) | `#38BDF8` | `#E2E8F0` | Titânio escuro, runas neon ciano e esferas de cromo. |
| `chromeCyborg` (*Valéria Kross*) | `#FF3D71` | `#FB923C` | Aço industrial, fornalhas em brasa e chamas termobáricas. |
| `astralAlien` (*Zha'Kael*) | `#A855F7` | `#22D3EE` | Cromo-violeta dimensional, cilindros de plasma e quasar. |
| `gaiaMonster` (*Krag'Mora*) | `#10B981` | `#84CC16` | Carapaças quitinosas vivas e bioluminescência esmeralda. |
| `phageVirus` (*Nyx-Phage*) | `#EC4899` | `#14B8A6` | Cápsides nanovirais magenta-turquesa e névoas bio-quânticas. |

---

## 3. Matriz Completa de Controles: Navegador vs. Celular

| Ação Tática | No Navegador (Mouse + Teclado) | No Celular (Android & iOS Touch) |
| :--- | :--- | :--- |
| **Seleção Individual / Esquadrão** | Clique esquerdo / Arrastar caixa com botão esquerdo | Toque simples / Arrastar com **1 dedo** no modo `Selecionar` |
| **Mover / Plugar Cristal / Atacar / Rally** | **Clique direito** contextual sobre chão, Santuário de Cristal ou inimigo | Alternar `Mover` ou `Atacar (A)` na barra inferior e tocar no mapa (ou tocar direto no alvo) |
| **Construção 3D (`Cristal`, `Base`, `Usina`, `Arma`)** | Tecla **`B`** → escolher estrutura 3D → clicar em terreno/Santuário válido | Botão **`Construir (B)`** → escolher estrutura → tocar no local válido |
| **Treino / Forja Rápida (`1–6`)** | Teclas **`1..6`** (ou botões da barra inferior) | Botões rápidos de Montaria, Construtor, Monstro, Tank, Nave e Arma Suprema |
| **Poder Único do Soberano / Selecionar Herói** | Tecla **`Q`** (Poder) • Tecla **`H`** (Selecionar Soberano) | Botão **`⚡ Poder (Q)`** e botão **`👑 Soberano`** na barra inferior |
| **Grupos de Controle (`1–4`)** | **`Ctrl + 1..4`** grava esquadrão • **`1..4`** seleciona/centraliza | **Toque longo** em `G1..G4` grava • **Toque simples** seleciona/centraliza |
| **Minimapa Tático com Alertas `⚡`** | Clique/arraste esquerdo move câmera; clique direito move tropa | Toque ou arraste sobre o **Minimapa Tático** no canto superior esquerdo |
| **Câmera, Zoom, Som e Pausa** | Setas + Scroll • **`M`** (Som) • **`P`** (Pausa) | Arrastar com **2 dedos** + **Pinça** • Ícones de música e pausa no topo |

---

## 4. Orientação Paisagem Automática & Atualização Discreta em 1 Toque

- **Modo Paisagem Automático:** Força `sensorLandscape` + `immersiveSticky` nativamente em Android/iOS, `Fullscreen + Orientation Lock` na Web e Guarda Tática no Safari iOS, mantendo zero *overflow* em alturas compactas (`360px–430px`).
- **Botão Discreto de Atualização (`discrete_update_badge.dart`):** Posicionado exclusivamente no canto superior direito do Menu Principal, exibe **`Atualizar v4.0.4`** quando há nova versão em `public.app_releases` ou GitHub Releases e valida o `SHA-256` *fail-closed* antes de acionar o instalador.
