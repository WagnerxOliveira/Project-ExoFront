-- =============================================================================
-- TERRAVEIN: SOVEREIGNS OF 3021 (v5.1.0+27) - Official Mobile OTA Release Manifest
-- Verified SHA-256 Digests from GitHub Release v5.1.0+27 & Catalog cee1f8ec
-- =============================================================================

INSERT INTO public.game_catalog_versions (
  schema_version,
  checksum_hex,
  object_count,
  is_active
)
VALUES
  ('4.4.0', 'b1f361fa', 83, true),
  ('5.1.0', 'cee1f8ec', 83, true)
ON CONFLICT (schema_version) DO UPDATE
SET checksum_hex = EXCLUDED.checksum_hex,
    object_count = EXCLUDED.object_count,
    is_active = EXCLUDED.is_active;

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
  '5.1.0',
  27,
  'v5.1.0+27',
  'https://github.com/WagnerxOliveira/Project-ExoFront/releases/download/v5.1.0%2B27/terravein-v5.1.0-27-arm64-v8a.apk',
  'https://github.com/WagnerxOliveira/Project-ExoFront/releases/download/v5.1.0%2B27/terravein-v5.1.0-27-universal.apk',
  '375faa497961c6381793b88e11c77b5190669a505d1838ae15faf9140cf6937c',
  '7042d4405809de75daa3ea32be77851312ff7c5bbda0e66328b592cf2465e0d8',
  33244058,
  'https://github.com/WagnerxOliveira/Project-ExoFront/releases/download/v5.1.0%2B27/terravein-v5.1.0-27-ios-unsigned.ipa',
  'https://project-exofront.vercel.app',
  'Atualizacao v5.1.0+27: Colisao fisica solida estrita (zero atravessamento entre Soberanos, tropas e construcoes), rotacao 3D real em 360 graus para todas as unidades e 6 Soberanos, Soberanos Boss-Tier com regra de Regicidio imediato, combate equilibrado (Lanchester +-3%) com 7 animacoes unicas de ataque por categoria, construcao exclusiva por Construtores/Soberano com materializacao vertical fiel, camera instantanea (borda 36px, botao do meio, WASD, duplo-toque, minimapa 0ms), abertura 3D em 3 Atos, bioma vivo (agua animada, arvores 3D, grama 3 laminas) e motor Zero-Jank O(1).',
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
