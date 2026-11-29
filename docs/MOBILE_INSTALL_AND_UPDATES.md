# Tutorial Completo: Como Baixar, Instalar e Atualizar o Project ExoFront no Celular

> Este guia foi escrito em linguagem simples e direta para que **qualquer pessoa** consiga instalar o **Project ExoFront** no seu celular (Android ou iPhone/iOS), ver o ícone oficial na sua área de aplicativos e atualizar facilmente em todas as próximas versões.

**Navegação rápida:** [Voltar ao README](../README.md) • [Baixar Agora nas Releases do GitHub](https://github.com/WagnerxOliveira/Project-ExoFront/releases/latest) • [Regras de Negócio](./BUSINESS_RULES.md)

---

## 1. Onde Baixar o Jogo Oficial para Celular

Todas as versões oficiais para celular ficam publicadas gratuitamente na página de **Releases** do nosso GitHub:

- **Link Direto de Download:** [https://github.com/WagnerxOliveira/Project-ExoFront/releases/latest](https://github.com/WagnerxOliveira/Project-ExoFront/releases/latest)

---

## 2. Passo a Passo para Celulares Android

### Passo 1 — Escolha o arquivo certo na página de Releases
Na seção **Assets** da última versão (por exemplo, `v0.1.0`), você verá dois arquivos `.apk`:
1. **`exofront-v0.1.0-arm64-v8a.apk` (RECOMENDADO):** Mais leve e rápido, ideal para 99% dos celulares Android modernos fabricados nos últimos anos.
2. **`exofront-v0.1.0-universal.apk`:** Versão compatível com qualquer aparelho ou emulador Android (se tiver dúvida, pode baixar este).

Toque sobre o arquivo escolhido para baixar.

### Passo 2 — Autorize a instalação (apenas na primeira vez)
Como o download vem diretamente do repositório oficial no GitHub (fora da Play Store), o Android pedirá sua confirmação na primeira instalação:
1. Ao terminar o download, toque em **Abrir** na notificação do navegador (ou abra o app **Arquivos / Downloads** do seu celular e toque no `.apk`).
2. Se aparecer a mensagem *"Para sua segurança, o smartphone não tem permissão para instalar apps desconhecidos desta fonte"*, toque em **Configurações**.
3. Ative a chave **"Permitir desta fonte"** e volte uma tela.
4. Toque em **Instalar** e aguarde alguns segundos.
5. Se o *Play Protect* perguntar se deseja verificar ou instalar mesmo assim (comum em jogos independentes recém-lançados), toque em **Mais detalhes → Instalar assim mesmo**.

### Passo 3 — Pronto! Encontre o Logo Oficial na sua grade de aplicativos
Assim que concluir, o aplicativo **ExoFront** aparecerá na tela inicial / gaveta de aplicativos do seu celular com o emblema oficial **Exo-Vanguard Crest** (escudo octogonal azul-ciano com núcleo energético âmbar).

---

## 3. Passo a Passo para iPhone e iPad (iOS)

A Apple restringe a instalação direta de arquivos avulsos fora da App Store em aparelhos comuns. Por isso, oferecemos **duas formas oficiais** no iOS:

### Opção A — Instalação Instantânea na Tela de Início (Recomendada — 15 segundos)
Você instala o jogo direto pelo navegador **Safari** com tela cheia nativa e o **mesmo logo oficial** na sua área de aplicativos:
1. Abra o link Web oficial do jogo (disponível no topo do [README.md](../README.md)) usando o **Safari** no seu iPhone ou iPad.
2. Toque no botão **Compartilhar** (ícone do quadrado com uma seta apontando para cima na barra inferior do Safari).
3. Role para baixo e toque em **"Adicionar à Tela de Início"** (*Add to Home Screen*).
4. Confirme o nome **ExoFront** e toque em **Adicionar** no canto superior direito.
5. Pronto! O ícone oficial **Exo-Vanguard Crest** estará junto aos seus demais aplicativos e abrirá em tela cheia, sem barras do navegador.

### Opção B — Instalação via Pacote `.ipa` (Usuários Avançados)
Para quem utiliza **AltStore**, **SideStore** ou **Sideloadly**:
1. Acesse [GitHub Releases](https://github.com/WagnerxOliveira/Project-ExoFront/releases/latest) quando o pacote `.ipa` da release estiver anexado.
2. Importe o arquivo `.ipa` na sua ferramenta de assinatura pessoal (AltStore/SideStore) usando seu Apple ID.

---

## 4. Como Atualizar o Jogo Facilmente pelo Botão Discreto

Sempre que lançarmos melhorias, novas unidades, balanceamentos ou correções, **você não precisa desinstalar o jogo nem procurar links manualmente**:

1. Abra o **ExoFront** normalmente no seu celular.
2. No **canto superior direito do Menu Principal**, existe um pequeno **botão discreto de versão**:
   - Quando você já está atualizado, ele mostra calmamente a sua versão (ex.: `v0.1.0+1`).
   - Quando sair uma atualização nova, ele mudará suavemente para **`Atualizar vX.Y.Z`** em tom âmbar — **nunca interrompendo uma partida sua no meio da ação**.
3. Toque nesse botão discreto. Uma aba tática se abrirá na parte inferior mostrando:
   - O resumo simples do que mudou na nova versão;
   - O tamanho do download;
   - O botão **"Baixar e Atualizar no Celular"** (no Android) ou **"Aplicar Nova Versão Web"** (no iPhone/PWA/Navegador).
4. No Android, o jogo baixa a atualização, **confere automaticamente o código de segurança `SHA-256`** para garantir que o arquivo é 100% autêntico e abre a tela do sistema para você apenas tocar em **Atualizar** — mantendo sua conta, Callsign e configurações intactos!

---

## 5. Verificação Opcional de Segurança (`SHA-256`)

Para usuários técnicos que desejam conferir manualmente a autenticidade de um `.apk` baixado no PC antes de passar para o celular:
1. Baixe também o arquivo `.sha256` correspondente na página da Release.
2. No Windows PowerShell, execute:
   ```powershell
   Get-FileHash .\exofront-v0.1.0-arm64-v8a.apk -Algorithm SHA256
   ```
3. Compare o código exibido com o código registrado no arquivo `.sha256` da Release. Eles devem ser idênticos.
