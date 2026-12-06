# Guia Completo de Instalação de Ferramentas, Arquitetura e Stack Tecnológica (`v5.0.0+25`)

> Este tutorial explica passo a passo, em linguagem simples e objetiva, **como preparar seu computador do zero** para desenvolver, testar e compilar **TERRAVEIN: SOVEREIGNS OF 3021 (`v5.0.0+25`)**, detalhando todas as ferramentas, bibliotecas, pipeline de Atlas HD `2.5D`, ponte opcional Unity 6, APIs, contratos JSON e bancos de dados utilizados.

**Navegação rápida:** [Voltar ao README](../README.md) • [Dossiê do Vale (`SINGULARITY_VALLEY_NEXUS.md`)](./SINGULARITY_VALLEY_NEXUS.md) • [Dossiê AXIOM-0 (`AXIOM_0_DOSSIER_AND_TROOPS.md`)](./AXIOM_0_DOSSIER_AND_TROOPS.md) • [Esqueleto & DP AXIOM-0 (`AXIOM_0_SKELETON_AND_MOVEMENT.md`)](./AXIOM_0_SKELETON_AND_MOVEMENT.md) • [Arquitetura 3D & ECS](./ARCHITECTURE.md) • [Segurança e Supabase](./SECURITY_AND_SUPABASE.md) • [Catálogo 3D (83 Entidades)](./GAME_OBJECTS_CATALOG.md)

---

## 1. Visão Geral da Stack Tecnológica

| Camada | Tecnologia Escolhida | Versão | Papel no Projeto |
| :--- | :--- | :--- | :--- |
| **Linguagem Principal** | **Dart** | `^3.13.4` | Compila tanto para código nativo ARM64 (celular) quanto para WebAssembly no navegador. |
| **Framework Multiplataforma** | **Flutter** | `3.47.5` (Stable) | Mantém um único código-fonte para Android, iOS e Web com alta performance. |
| **Motor Visual & 2.5D/3D** | **Flame Engine** (`^1.38.2`) + **`HdIsometricAtlasRenderer`** + **`render3d`** | `5.0.0` | Renderização híbrida `2.5D PBR Skinned-Atlas + Skeletal DP O(1)` (`60–144 FPS` Zero-GC) com deformação de malha `4×4` (`Canvas.drawVertices`), chunks `32×32` `ui.Picture` e fallback volumétrico `Iso3D`. |
| **Pipeline de Atlas HD & Ponte Unity** | **Python `3.15` + Pillow** + **Unity `6000.x` URP (Opcional)** | `13.0.0` / `6000.x` | [`tool/build_hd_sovereign_atlases.py`](../tool/build_hd_sovereign_atlases.py) gera os 7 Atlas HD RGBA limpos (`assets/atlases/`) com *alpha matting* + *chroma de-spill* e manifesto tipado; [`tools/unity_turntable_exporter/SovereignTurntableBaker.cs`](../tools/unity_turntable_exporter/SovereignTurntableBaker.cs) oferece ponte opcional para *turntables* `.fbx`/`.glb`. |
| **Motor Determinístico RTS** | **`exofront_core`** (interno) | `1.0.0` | Núcleo puro em Dart com `Fix32` (`Q16.16`), ECS *Struct-of-Arrays*, *Flow Fields*, *Fog of War* e `MatchReplay`. |
| **Áudio, Música & Vozes** | Síntese PCM + `flutter_tts` + `audioplayers` | Estáveis | Trilha musical contínua, efeitos sonoros em memória e vozes táticas em `pt-BR`. |
| **Catálogo Data-Driven** | **JSON Estruturado** | Schema `4.4.0` | Define as **83 entidades 3D** e 6 Soberanos em [`assets/data/game_objects.json`](../assets/data/game_objects.json) (`checksumHex: b1f361fa`). |
| **Backend, Auth & Realtime** | **Supabase (PostgreSQL 17)** | `supabase_flutter ^2.18.3` | Autenticação, banco SQL com `FORCE RLS` (`sa-east-1`), canais Realtime privados Lockstep e Edge Functions autoritativas. |
| **Auto-Atualização & Segurança** | `dio` + `crypto` + `open_filex` + `package_info_plus` | Estáveis | Download HTTPS, validação `SHA-256` pré-instalação e acionamento nativo do instalador Android. |
| **Hospedagem Web & Releases** | **Vercel** + **GitHub Actions / Releases** | Vercel CLI / GH CLI | Publica a edição WebAssembly em [`https://project-exofront.vercel.app`](https://project-exofront.vercel.app) e distribui builds mobile assinados. |

---

## 2. Instalando Todas as Ferramentas do Zero

1. **Git:** Baixe em [https://git-scm.com/downloads](https://git-scm.com/downloads) e valide com `git --version`.
2. **VS Code:** Baixe em [https://code.visualstudio.com/](https://code.visualstudio.com/) e instale a extensão **Flutter**.
3. **Flutter SDK (`3.47.5`):** Siga [https://docs.flutter.dev/get-started/install](https://docs.flutter.dev/get-started/install), adicione `flutter\bin` ao `PATH` e valide com `flutter --version`.
4. **Java 21 + Android Studio:** Instale o **Temurin JDK 21** ([https://adoptium.net/](https://adoptium.net/)) e o **Android Studio** ([https://developer.android.com/studio](https://developer.android.com/studio)) com *Android SDK Command-line Tools*, depois execute `flutter doctor --android-licenses`.
5. **Google Chrome:** Necessário para depuração WebAssembly (`flutter run -d chrome`).
6. **Xcode (macOS para iOS):** Na nuvem, o workflow [`.github/workflows/release-mobile.yml`](../.github/workflows/release-mobile.yml) compila o `.ipa` automaticamente em `macos-latest`.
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

# 3. Executar testes deterministicos do motor e testes 3D/interface
cd packages/exofront_core && dart test && cd ../..
flutter test

# 4. Sincronizar catalogo/checksum e validar integridade dos links Markdown
dart run tool/sync_catalog_docs.dart
dart run tool/print_catalog_checksum.dart
dart run tool/verify_markdown_links.dart

# 4b. Reconstruir os 7 Atlas HD RGBA dos 6 Soberanos e Vale (opcional — ja versionados em assets/atlases/)
python tool/build_hd_sovereign_atlases.py

# 5. Compilar WebAssembly para producao (Vercel)
flutter build web --wasm --release

# 6. Compilar APKs Android assinados e ofuscados (GitHub Releases + OTA)
flutter build apk --release --split-per-abi --obfuscate --split-debug-info=symbols/abi
flutter build apk --release --obfuscate --split-debug-info=symbols/universal
```

---

## 4. Pipeline de Atlas HD (`Python + Pillow`) & Ponte Opcional Unity 6

- **Pipeline Local Determinístico (Zero Dependência Externa no CI):** [`tool/build_hd_sovereign_atlases.py`](../tool/build_hd_sovereign_atlases.py) lê os 82 recortes oficiais isolados de `REFERENCIAS/personagens_e_tropas/*/isolados/*.png` e os blocos ambientais de `REFERENCIAS/ambientes_do_mapa/`, executa *alpha matting* de borda limpa (BFS exterior estrito + remoção de fios de borda + filtragem por componentes conexos + *chroma de-spill* premultiplicado) e empacota 7 atlas RGBA em `assets/atlases/` com manifesto tipado [`assets/atlases/hd_atlas_manifest.json`](../assets/atlases/hd_atlas_manifest.json). Os artefatos gerados ficam versionados no repositório para que o CI do GitHub Actions compile WebAssembly, Android e iOS sem depender de Python ou Unity.
- **Ponte Opcional Unity 6 (`6000.x` URP Ortográfico Dimétrico `30°` / `tiltY = 0.64`):** Em estações com Unity Editor instalado, o script [`tools/unity_turntable_exporter/SovereignTurntableBaker.cs`](../tools/unity_turntable_exporter/SovereignTurntableBaker.cs) permite assar *turntables* multi-ângulo de modelos `.fbx`/`.glb` diretamente para o mesmo esquema de `hd_atlas_manifest.json`, sem alterar uma única linha do runtime Flutter/Flame.

---

## 5. Variáveis Públicas vs. Segredos Privados

- **Públicas no Cliente (`SUPABASE_URL` e `SUPABASE_PUBLISHABLE_KEY` `sb_publishable_...`):** Seguras para uso no app pois obedecem 100% às políticas `FORCE ROW LEVEL SECURITY`.
- **Segredos Privados (`SUPABASE_SERVICE_ROLE_KEY`, `EXOFRONT_KEYSTORE_BASE64` e senhas):** **Jamais** versionados no Git; restritos aos cofres do Supabase Edge Functions, GitHub Secrets e Vercel.
