# Guia Completo de Instalação de Ferramentas, Arquitetura e Stack Tecnológica

> Este tutorial explica passo a passo, em linguagem simples e objetiva, **como preparar seu computador do zero** para desenvolver, testar e compilar o **Project ExoFront**, além de detalhar **todas as ferramentas, bibliotecas, APIs, formatos JSON e bancos de dados** utilizados no projeto.

**Navegação rápida:** [Voltar ao README](../README.md) • [Arquitetura Detalhada](./ARCHITECTURE.md) • [Segurança e Supabase](./SECURITY_AND_SUPABASE.md) • [Catálogo de Objetos](./GAME_OBJECTS_CATALOG.md)

---

## 1. Visão Geral da Stack Tecnológica

| Camada | Tecnologia Escolhida | Versão de Referência | Por que escolhemos (Explicação Simples) |
| :--- | :--- | :--- | :--- |
| **Linguagem Principal** | **Dart** | `^3.13.4` | Compila tanto para código nativo rápido de celular (ARM64) quanto para WebAssembly no navegador, usando tipagem forte e segura. |
| **Framework Multiplataforma** | **Flutter** | `3.47.x` (Stable) | Permite manter **um único código-fonte** para Android, iOS e Navegador Web com interface fluida. |
| **Motor Gráfico de Jogo** | **Flame Engine** (`flame`) | `^1.38.2` | Motor 2D leve integrado ao Flutter que nos dá controle direto do `Canvas` a 60–144 quadros por segundo. |
| **Motor de Simulação RTS** | **`exofront_core`** (Pacote interno) | `0.1.0` | Pacote em Dart puro (sem depender de tela/UI) com matemática de ponto fixo (`Fix32`), ECS em arrays contíguos e *Flow Fields*. |
| **Gerenciamento de Estado & Rotas** | `flutter_riverpod` + `go_router` | `^3.5.0` / `^18.1.4` | Organiza estados reativos e rotas de forma previsível e desacoplada. |
| **Catálogo de Dados** | **JSON Estruturado** | Schema `1.0.0` | Define todos os atributos de unidades, estruturas e recursos em [`assets/data/game_objects.json`](../assets/data/game_objects.json) com verificação de integridade (`checksum`). |
| **Backend, Auth & Banco de Dados** | **Supabase (PostgreSQL 17)** | `supabase_flutter ^2.18.3` | Fornece login seguro, banco relacional SQL em São Paulo (`sa-east-1`), canais *Realtime* privados e *Edge Functions* anti-cheat. |
| **Equivalência SQL Relacional** | **PostgreSQL (Oficial) / Padrão SQL (MySQL)** | SQL ANSI / PG 17 | O banco em produção é **PostgreSQL no Supabase** (evitando custos e complexidade de múltiplos bancos), modelado em 3ª Forma Normal compatível com conceitos relacionais universais de SQL/MySQL. |
| **Auto-Atualização & Criptografia** | `dio` + `crypto` + `open_filex` + `package_info_plus` | Estáveis atuais | Baixa novas versões mobile via HTTPS, valida o hash `SHA-256` antes de instalar e aciona o instalador nativo do Android. |
| **Ícones Nativos Multiplataforma** | `flutter_launcher_icons` | `^0.14.4` | Gera automaticamente o logo **Exo-Vanguard Crest** nos padrões de Android (adaptativo + monocromático), iOS (opaco + Dark/Tinted) e Web/PWA. |
| **Hospedagem Web & CI/CD** | **Vercel** + **GitHub Actions** | Vercel CLI `58+` | Publica a versão Web (`--wasm`) em CDN global e automatiza a geração de Releases mobile no GitHub. |

---

## 2. Tutorial Passo a Passo: Instalando Todas as Ferramentas no Computador

### Passo 1 — Instalar o Git
O Git baixa o código e controla todo o histórico de versões.
1. Acesse [https://git-scm.com/downloads](https://git-scm.com/downloads).
2. Baixe o instalador para seu sistema (Windows, macOS ou Linux) e avance com as opções padrão.
3. Abra o terminal (PowerShell no Windows) e confirme:
   ```powershell
   git --version
   ```

### Passo 2 — Instalar o Visual Studio Code (Editor Recomendado)
1. Baixe em [https://code.visualstudio.com/](https://code.visualstudio.com/).
2. Após abrir o VS Code, clique na aba **Extensões** (`Ctrl+Shift+X`) e instale:
   - **Flutter** (da equipe Dart Code — já instala a extensão **Dart** junto);
   - **Markdown All in One** (para visualizar os documentos `.md`).

### Passo 3 — Instalar o Flutter SDK (Inclui o Dart automaticamente)
1. Acesse o guia oficial [https://docs.flutter.dev/get-started/install](https://docs.flutter.dev/get-started/install).
2. No **Windows**: extraia o pacote do Flutter em `C:\flutter` e adicione `C:\flutter\bin` nas **Variáveis de Ambiente (`PATH`)** do Windows.
3. Feche e abra o terminal e teste:
   ```powershell
   flutter --version
   ```

### Passo 4 — Instalar Java JDK (17 ou 21) e Android Studio (Para gerar APK Android)
1. Instale o **Eclipse Temurin JDK 17 ou 21** em [https://adoptium.net/](https://adoptium.net/).
2. Instale o **Android Studio** em [https://developer.android.com/studio](https://developer.android.com/studio).
3. Dentro do Android Studio, abra **More Actions → SDK Manager**:
   - Na aba **SDK Platforms**, marque a versão mais recente do Android SDK.
   - Na aba **SDK Tools**, marque **Android SDK Command-line Tools (latest)**, **Android SDK Build-Tools** e **Android SDK Platform-Tools** e clique em **Apply**.
4. No terminal, aceite as licenças do Android:
   ```powershell
   flutter doctor --android-licenses
   ```

### Passo 5 — Instalar o Google Chrome (Para rodar e depurar no Navegador)
1. Instale o [Google Chrome](https://www.google.com/chrome/). O Flutter o utiliza automaticamente para testar a versão Web e WebAssembly.

### Passo 6 — Ferramentas para iOS (Apenas em computadores Mac / macOS)
> Para compilar localmente um pacote nativo `.ipa` de iOS, a Apple exige macOS. (No Windows/Linux, a nossa pipeline `.github/workflows/release-mobile.yml` já compila o pacote iOS na nuvem automaticamente!).
1. Em um Mac, instale o **Xcode** pela App Store.
2. No terminal do Mac, execute:
   ```bash
   sudo xcode-select --switch /Applications/Xcode.app/Contents/Developer
   sudo xcodebuild -runFirstLaunch
   sudo gem install cocoapods
   ```

### Passo 7 — Instalar Node.js, Vercel CLI e Supabase CLI
1. Instale o **Node.js (LTS)** em [https://nodejs.org/](https://nodejs.org/).
2. Instale a CLI da **Vercel** globalmente:
   ```powershell
   npm install -g vercel
   ```
3. (Opcional para migrações avançadas locais) Instale a **Supabase CLI** seguindo [https://supabase.com/docs/guides/local-development/cli/getting-started](https://supabase.com/docs/guides/local-development/cli/getting-started) ou utilize `npx supabase --help`.

### Passo 8 — Verificar se está tudo pronto
Execute no terminal:
```powershell
flutter doctor
```
Se **Flutter**, **Android toolchain** e **Chrome** estiverem marcados com `[√]`, seu ambiente está 100% pronto!

---

## 3. Como Baixar, Rodar, Testar e Compilar o Projeto

### 3.1. Clonar e instalar dependências
```powershell
git clone https://github.com/WagnerxOliveira/Project-ExoFront.git
cd Project-ExoFront
flutter pub get
cd packages/exofront_core
dart pub get
cd ../..
```

### 3.2. Rodar a análise estática e os testes automatizados
```powershell
# Verifica se nao existe nenhum erro ou aviso de codigo
dart analyze

# Roda os testes matematicos e de determinismo do motor RTS
cd packages/exofront_core
dart test
cd ../..

# Roda os testes de interface do aplicativo Flutter
flutter test
```

### 3.3. Rodar o jogo no Navegador ou Celular conectado via USB
```powershell
# Rodar no Google Chrome
flutter run -d chrome

# Rodar em um celular Android conectado com Depuracao USB ativa
flutter run
```

### 3.4. Regerar os Ícones Nativos (quando o logo for alterado)
```powershell
powershell -ExecutionPolicy Bypass -File scripts_or_renderer.ps1 # opcional se editar camadas PNG
dart run flutter_launcher_icons -f flutter_launcher_icons.yaml
```

### 3.5. Gerar Build de Produção Web (WebAssembly) e Publicar no Vercel
```powershell
flutter build web --wasm --release
vercel deploy --prod
```

### 3.6. Gerar APK de Produção Assinado para Android
> Nunca versione arquivos `.jks` nem `android/key.properties` no Git! Eles já estão protegidos pelo [`.gitignore`](../.gitignore).
```powershell
flutter build apk --release --split-per-abi --obfuscate --split-debug-info=symbols/abi
flutter build apk --release --obfuscate --split-debug-info=symbols/universal
```

---

## 4. Variáveis Públicas vs. Segredos (Regra de Ouro)

- **Chaves Públicas de Cliente** (`SUPABASE_URL` e `SUPABASE_PUBLISHABLE_KEY` no formato `sb_publishable_...`): São projetadas pelo Supabase para uso público no aplicativo e obedecem estritamente às políticas RLS do banco. Podem ser sobrescritas em qualquer build via `--dart-define=SUPABASE_URL=...`.
- **Segredos Estritamente Privados** (`SUPABASE_SERVICE_ROLE_KEY` / `sb_secret_...`, `VERCEL_TOKEN`, `EXOFRONT_KEYSTORE_BASE64` e senhas): **Jamais** entram no código-fonte ou documentação. Ficam guardados exclusivamente nos *Secrets* do GitHub Actions, painel da Vercel e ambiente interno das Edge Functions do Supabase.
