# UX, UI, Ergonomia Multiplataforma e Identidade Visual Oficial

> Guia visual e de experiência do usuário do **Project ExoFront**, detalhando o design do logo oficial **Exo-Vanguard Crest**, a paleta de cores, os controles híbridos (Celular e Navegador) e o botão discreto de atualização.

**Navegação rápida:** [Voltar ao README](../README.md) • [SVG Mestre do Logo (`exofront_logo.svg`)](../assets/branding/exofront_logo.svg) • [Configuração de Ícones (`flutter_launcher_icons.yaml`)](../flutter_launcher_icons.yaml) • [Tutorial Mobile](./MOBILE_INSTALL_AND_UPDATES.md)

---

## 1. Logo Oficial do Aplicativo: "Exo-Vanguard Crest"

Para que o jogo tenha presença imediata e profissional na grade de aplicativos do celular do jogador (Android e iOS) e na aba do navegador, criamos o emblema vetorial **Exo-Vanguard Crest**:

- **Significado Visual:** Um escudo octogonal de comando orbital emoldurando o horizonte curvo do planeta *Kepler-442c*, atravessado pelas asas de titânio da Vanguarda em formato de **"E"** e pelo losango central de energia *Exo-Âmbar*.
- **Engenharia de Safe-Zone (Zero Cortes):** Todo o emblema principal está contido dentro do círculo central de **66% da imagem (`1024x1024`)**, garantindo alinhamento perfeito em máscaras redondas (Pixel/Motorola), *squircle* (Samsung/iOS) e quadradas.
- **Variantes Geradas Automaticamente:**
  - **Android:** Ícone Adaptativo (`foreground` + `background`) + Ícone Temático Monocromático (Android 13/14/15+).
  - **iOS:** Ícone principal opaco (`1024x1024` sem canal alfa) + variantes *Dark* e *Tinted* (iOS 18+).
  - **Web / PWA:** Favicon e ícones `192x192` e `512x512` (*maskable*) para instalação na Tela de Início.

---

## 2. Paleta Oficial de Cores (Alto Contraste Sci-Fi)

| Token | Código Hex | Uso na Interface e no Campo de Batalha |
| :--- | :---: | :--- |
| `bgVoid` | `#070B14` | Fundo espacial profundo (economia de bateria em telas OLED e alto contraste para projéteis). |
| `bgPanel` | `#0D1729` | Barras táticas translúcidas superior e inferior. |
| `bgCard` | `#13223B` | Cartões do Menu Principal, Códice Técnico e gaveta de atualização. |
| `cyanTactical` | `#00E5FF` | Cor primária da **Vanguarda Helion**, seleção e ações principais. |
| `amberCore` | `#FFB800` | Alertas suaves de nova versão, suprimento e botões de produção militar. |
| `synapseCrimson` | `#FF3D71` | Cor hostil do **Coletivo Synapse** e modo *Atacar-Movendo*. |
| `emeraldOk` | `#10B981` | Íon-Plasma, confirmação de `SHA-256` íntegro e vitória tática. |

---

## 3. Ergonomia Dual: Navegador vs. Celular

| Ação Tática | No Navegador (Mouse + Teclado) | No Celular (Android & iOS Touch) |
| :--- | :--- | :--- |
| **Selecionar 1 Unidade / Estrutura** | Clique esquerdo sobre a unidade/estrutura | Toque simples no modo `Selecionar` |
| **Seleção em Caixa (Esquadrão)** | Arrastar com botão esquerdo pressionado | Arrastar com **1 dedo** no modo `Selecionar` |
| **Mover / Coletar / Focar Alvo** | **Clique direito** inteligente sobre chão, cristal ou inimigo | Ativar `Mover` na barra inferior e tocar no destino (ou tocar direto no alvo com tropa selecionada) |
| **Atacar-Movendo (*Attack-Move*)** | Tecla **`A`** + clique no mapa | Botão **`Atacar (A)`** na barra inferior + toque no mapa |
| **Parar Esquadrão** | Tecla **`S`** | Selecionar novo comando de posição |
| **Mover Câmera e Zoom** | Setas direcionais + roda do mouse (*scroll*) | Arrastar com **2 dedos** + gesto de **pinça** |
| **Produzir Unidades Rápido** | Teclas **`1`** (Sonda), **`2`** (Fuzileiro), **`3`** (Sabre) | Botões rápidos `+Sonda`, `+Fuzileiro` e `+Sabre` ao alcance do polegar |

---

## 4. UX do Botão Discreto de Atualização

- Posicionado no **canto superior direito do Menu Principal** (`DiscreteUpdateBadge`).
- Quando há atualização disponível, realiza apenas **3 pulsos suaves** em tom âmbar e permanece discreto — sem modais forçados e **jamais aparecendo durante uma partida**.
- Em 1 toque, abre a gaveta tática com changelog claro em português, tamanho em MB, resumo do hash `SHA-256` e botão direto de atualização.
