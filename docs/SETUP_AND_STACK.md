# Guia Completo de Instalação de Ferramentas, Arquitetura e Stack Tecnológica

> Este tutorial explica passo a passo, em linguagem simples e objetiva, **como preparar seu computador do zero** para desenvolver, testar e compilar o **Project ExoFront (`v1.0.0+2`)**, detalhando todas as ferramentas, bibliotecas, APIs, contratos JSON e bancos de dados utilizados.

**Navegação rápida:** [Voltar ao README](../README.md) • [Arquitetura Detalhada](./ARCHITECTURE.md) • [Segurança e Supabase](./SECURITY_AND_SUPABASE.md) • [Catálogo de Objetos (30 Entidades)](./GAME_OBJECTS_CATALOG.md)

---

## 1. Visão Geral da Stack Tecnológica

| Camada | Tecnologia Escolhida | Versão | Papel no Projeto (Explicação Simples) |
| :--- | :--- | :--- | :--- |
| **Linguagem Principal** | **Dart** | `^3.13.4` | Compila tanto para código nativo ARM64 (celular) quanto para WebAssembly no navegador. |
| **Framework Multiplataforma** | **Flutter** | `3.47.5` (Stable) | Mantém um único código-fonte para Android, iOS e Web com alta performance. |
| **Motor Visual 2D** | **Flame Engine** (`flame`) | `^1.38.2` | Renderização direta em `Canvas` de 60 a 144 FPS sem peso de widgets por unidade. |
| **Motor Determinístico RTS** | **`exofront_core`** (interno) | `1.0.0` | Núcleo puro em Dart com `Fix32` (`Q16.16`), ECS *Struct-of-Arrays*, *Flow Fields*, *Fog of War* e `MatchReplay`. |
| **Áudio & Persistência Local** | PCM WAV procedural + `shared_preferences` | `^2.5.6` | Sintetiza efeitos sonoros sci-fi em memória (zero peso de arquivos externos) e salva progresso da campanha e replays. |
| **Catálogo Data-Driven** | **JSON Estruturado** | Schema `2.0.0` | Define os 30 objetos e árvore tecnológica em [`assets/data/game_objects.json`](../assets/data/game_objects.json) (`checksumHex: ade2609a`). |
| **Backend, Auth & Realtime** | **Supabase (PostgreSQL 17)** | `supabase_flutter ^2.18.3` | Autenticação, banco SQL com RLS forçado (`sa-east-1`), canais Realtime privados Lockstep e Edge Functions (`submit-match-result` e `matchmaking-lobby`). |
| **Auto-Atualização & Segurança** | `dio` + `crypto` + `open_filex` + `package_info_plus` | Estáveis | Download HTTPS, validação `SHA-256` pré-instalação e acionamento nativo do instalador Android. |
| **Hospedagem Web & Releases** | **Vercel** + **GitHub Actions** | Vercel CLI / GH Actions | Publica a edição WebAssembly em `project-exofront.vercel.app` e automatiza builds mobile assinados. |

---

## 2. Instalando Todas as Ferramentas do Zero

1. **Git:** Baixe em [https://git-scm.com/downloads](https://git-scm.com/downloads) e valide com `git --version`.
2. **VS Code:** Baixe em [https://code.visualstudio.com/](https://code.visualstudio.com/) e instale a extensão **Flutter**.
3. **Flutter SDK (`3.47.5`):** Siga [https://docs.flutter.dev/get-started/install](https://docs.flutter.dev/get-started/install), adicione `flutter\bin` ao `PATH` e valide com `flutter --version`.
4. **Java 21 + Android Studio:** Instale o **Temurin JDK 21** ([https://adoptium.net/](https://adoptium.net/)) e o **Android Studio** ([https://developer.android.com/studio](https://developer.android.com/studio)) com *Android SDK Command-line Tools*, depois execute `flutter doctor --android-licenses`.
5. **Google Chrome:** Necessário para depuração WebAssembly (`flutter run -d chrome`).
6. **Xcode (apenas macOS para build local iOS):** Na nuvem, o workflow [`.github/workflows/release-mobile.yml`](../.github/workflows/release-mobile.yml) já compila o `.ipa` automaticamente em `macos-latest`.
7. **Node.js LTS + Vercel CLI:** Instale em [https://nodejs.org/](https://nodejs.org/) e rode `npm install -g vercel`.

---

## 3. Comandos Principais de Desenvolvimento, Testes e Build

```powershell
# 1. Instalar dependencias do cliente e do motor core
flutter pub get
cd packages/exofront_core && dart pub get && cd ../..

# 2. Analise estatica rigorosa (zero avisos)
dart analyze
cd packages/exofront_core && dart analyze && cd ../..

# 3. Executar testes deterministicos do motor e testes de interface
cd packages/exofront_core && dart test && cd ../..
flutter test

# 4. Validar checksum do catalogo JSON e integridade dos links Markdown
dart run tool/print_catalog_checksum.dart
dart run tool/verify_markdown_links.dart

# 5. Compilar WebAssembly para producao
flutter build web --wasm --release

# 6. Compilar APKs Android assinados e ofuscados
flutter build apk --release --split-per-abi --obfuscate --split-debug-info=symbols/abi
flutter build apk --release --obfuscate --split-debug-info=symbols/universal
```

---

## 4. Variáveis Públicas vs. Segredos Privados

- **Públicas no Cliente (`SUPABASE_URL` e `SUPABASE_PUBLISHABLE_KEY` `sb_publishable_...`):** Seguras para uso no app pois obedecem 100% às políticas `FORCE ROW LEVEL SECURITY`.
- **Segredos Privados (`SUPABASE_SERVICE_ROLE_KEY`, `EXOFRONT_KEYSTORE_BASE64` e senhas):** **Jamais** versionados no Git; restritos aos cofres do Supabase Edge Functions, GitHub Secrets e Vercel.
