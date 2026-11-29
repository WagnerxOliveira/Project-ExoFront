# Tutorial Completo: Como Baixar, Instalar e Atualizar o Project ExoFront no Celular

> Este guia foi escrito em linguagem simples e direta para que **qualquer pessoa** consiga instalar o **Project ExoFront** no seu celular (Android ou iPhone/iOS), ver o logo oficial na sua grade de aplicativos e atualizar facilmente em 1 toque em todas as versões.

**Navegação rápida:** [Voltar ao README](../README.md) • [Baixar Última Versão nas Releases do GitHub](https://github.com/WagnerxOliveira/Project-ExoFront/releases/latest) • [Regras de Negócio](./BUSINESS_RULES.md)

---

## 1. Onde Baixar o Jogo Oficial para Celular

Todas as versões oficiais ficam publicadas gratuitamente nas **Releases** do nosso GitHub:

- **Link Direto da Última Versão (`v1.1.0`):** [https://github.com/WagnerxOliveira/Project-ExoFront/releases/latest](https://github.com/WagnerxOliveira/Project-ExoFront/releases/latest)

---

## 2. Passo a Passo para Celulares Android

### Passo 1 — Baixe o APK recomendado
Na seção **Assets** da versão mais recente (`v1.1.0`), escolha:
1. **`exofront-v1.1.0-arm64-v8a.apk` (RECOMENDADO):** Mais leve e otimizado para 99% dos celulares Android modernos.
2. **`exofront-v1.1.0-universal.apk`:** Compatível com qualquer aparelho ou emulador Android.

### Passo 2 — Autorize a instalação (apenas na primeira vez)
1. Toque em **Abrir** ao concluir o download do `.apk`.
2. Caso o Android solicite permissão para instalar apps do navegador/arquivos, toque em **Configurações → Permitir desta fonte** e volte.
3. Toque em **Instalar** (se o *Play Protect* exibir aviso padrão de app independente novo, toque em **Mais detalhes → Instalar assim mesmo**).

### Passo 3 — Abra pelo Logo Oficial e Jogue na Horizontal Automaticamente
O aplicativo **ExoFront** estará na sua tela de aplicativos com o emblema oficial **Exo-Vanguard Crest**. **Assim que o jogo começar, a tela vira automaticamente para a horizontal (Modo Paisagem em tela cheia)** para você comandar suas bases e tropas com visão panorâmica completa!

---

## 3. Passo a Passo para iPhone e iPad (iOS)

### Opção A — Instalação Instantânea na Tela de Início via Safari (Recomendada — 15s)
1. Abra [https://project-exofront.vercel.app](https://project-exofront.vercel.app) no **Safari** do iPhone ou iPad.
2. Toque em **Compartilhar** (quadrado com seta para cima) → **"Adicionar à Tela de Início"** → **Adicionar**.
3. O jogo ficará instalado em tela cheia nativa com o mesmo ícone oficial **Exo-Vanguard Crest**.

### Opção B — Instalação via Pacote `.ipa` (AltStore / SideStore / Sideloadly)
1. Baixe `exofront-v1.0.0-ios-unsigned.ipa` em [GitHub Releases](https://github.com/WagnerxOliveira/Project-ExoFront/releases/latest) e assine na sua ferramenta favorita.

---

## 4. Como Atualizar Facilmente em 1 Toque pelo Botão Discreto

Se você já tinha uma versão anterior instalada (como a `v0.1.0`), **não precisa desinstalar nada**:
1. Abra o **ExoFront** no celular.
2. No **canto superior direito do Menu Principal**, o botão discreto exibirá **`Atualizar v1.0.0`** em destaque âmbar suave.
3. Toque nele e depois em **"Baixar e Atualizar no Celular"**.
4. O aplicativo baixa o novo APK oficial, **verifica automaticamente a assinatura criptográfica `SHA-256`** e abre a tela do Android para atualizar por cima, preservando sua conta, progresso da campanha, replays e Callsign!

---

## 5. Conferência Manual Opcional de `SHA-256` no Computador

```powershell
Get-FileHash .\exofront-v1.0.0-arm64-v8a.apk -Algorithm SHA256
```
Compare o resultado com o arquivo `.sha256` publicado junto à Release no GitHub.
