-- =============================================================================
-- TERRAVEIN: SOVEREIGNS OF 3021 (v5.8.0+36) - Official Mobile OTA Release Manifest
-- Verified SHA-256 Digests from GitHub Release v5.8.0+36 & Catalog fa0f5136 (125 objects)
--   ARM64 APK     : e3e77bb59861aa79c6dc6a9f3cc48cbb855a5fa7f3921a3648bccabbfe6c5cfa (37189909 bytes)
--   Universal APK : fd4c2b73591458b84ca02d12d7c1c969d6a2a31e403193379d98f7b2c9ea7333 (76160891 bytes)
--   Unsigned IPA  : d152faa5bced28294f49c500c9efb8b9c93676113b441ca5c586b952d4332969 (26452931 bytes)
-- =============================================================================

INSERT INTO public.app_releases (
  version,
  build_number,
  tag_name,
  apk_arm64_url,
  apk_universal_url,
  sha256_arm64,
  sha256_universal,
  apk_size_bytes,
  ios_ipa_url,
  web_url,
  release_notes_pt,
  min_supported_build,
  is_critical
)
VALUES (
  '5.8.0',
  36,
  'v5.8.0+36',
  'https://github.com/WagnerxOliveira/Project-ExoFront/releases/download/v5.8.0%2B36/terravein-v5.8.0-36-arm64-v8a.apk',
  'https://github.com/WagnerxOliveira/Project-ExoFront/releases/download/v5.8.0%2B36/terravein-v5.8.0-36-universal.apk',
  'e3e77bb59861aa79c6dc6a9f3cc48cbb855a5fa7f3921a3648bccabbfe6c5cfa',
  'fd4c2b73591458b84ca02d12d7c1c969d6a2a31e403193379d98f7b2c9ea7333',
  37189909,
  'https://github.com/WagnerxOliveira/Project-ExoFront/releases/download/v5.8.0%2B36/terravein-v5.8.0-36-ios-unsigned.ipa',
  'https://project-exofront.vercel.app',
  'Atualizacao v5.8.0+36: Projecao cilindrica 3D real para todas as tropas de rodas e lagartas em 360 graus (envoltoria tangente exata sem circulos 2D planos nem camadas duplicadas), oclusao Painter Algorithm em 3 passes (Far-Side -> Chassi e Caixas de Roda -> Near-Side) com simetria perfeita em 90 graus Frente / 270 graus Costas, remocao das rodas fantasmas sob sprites HD no Menu Inicial, reclassificacao de mnt_cyborg/mac_cyborg e chassis 3D dedicados para todos os 10 veiculos (6x6, 8x8, 4x4 giro, bio-rodas e tanques de lagartas).',
  1,
  false
)
ON CONFLICT (version) DO UPDATE
SET build_number = EXCLUDED.build_number,
    tag_name = EXCLUDED.tag_name,
    apk_arm64_url = EXCLUDED.apk_arm64_url,
    apk_universal_url = EXCLUDED.apk_universal_url,
    sha256_arm64 = EXCLUDED.sha256_arm64,
    sha256_universal = EXCLUDED.sha256_universal,
    apk_size_bytes = EXCLUDED.apk_size_bytes,
    ios_ipa_url = EXCLUDED.ios_ipa_url,
    web_url = EXCLUDED.web_url,
    release_notes_pt = EXCLUDED.release_notes_pt;
