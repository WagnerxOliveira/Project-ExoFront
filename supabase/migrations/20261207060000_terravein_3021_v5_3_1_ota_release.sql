-- =============================================================================
-- TERRAVEIN: SOVEREIGNS OF 3021 (v5.3.1+30) - Official Mobile OTA Release Manifest
-- Verified SHA-256 Digests from GitHub Release v5.3.1+30 & Catalog cee1f8ec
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
  '5.3.1',
  30,
  'v5.3.1+30',
  'https://github.com/WagnerxOliveira/Project-ExoFront/releases/download/v5.3.1%2B30/terravein-v5.3.1-30-arm64-v8a.apk',
  'https://github.com/WagnerxOliveira/Project-ExoFront/releases/download/v5.3.1%2B30/terravein-v5.3.1-30-universal.apk',
  '2c2c2bae93839c547d2d4c2b1b129c27ad27ec9ae3b8e9f951fc1fe68ae9c5ef',
  '3293f946dce63bf4a0c56b6c40b08339e41d80221283c88681c3dc7a2402bdea',
  34964933,
  'https://github.com/WagnerxOliveira/Project-ExoFront/releases/download/v5.3.1%2B30/terravein-v5.3.1-30-ios-unsigned.ipa',
  'https://project-exofront.vercel.app',
  'Atualizacao v5.3.1+30: Blindagem highp/fp16 nos shaders GLSL de agua e abertura da Terra 3021 (zero quantizacao em GPUs mobile), sobrescrita CSS <flutter-view> para os 10 cursores taticos Web, fallback seguro webkitRequestFullscreen no Safari, bitmask O(1) de grama excluindo todas as 10 estradas/pontes/lagoas, agua GLSL no Ato III da Abertura e Menu Principal, e FlowField de Dial em linha (<3.5ms de ponta a ponta em 512x336).',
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
