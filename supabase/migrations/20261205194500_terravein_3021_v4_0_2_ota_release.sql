-- =============================================================================
-- TERRAVEIN: SOVEREIGNS OF 3021 (v4.0.2+8) — Official Mobile OTA Release Manifest
-- Verified SHA-256 Digests from GitHub Release `v4.0.2+8` & Catalog `9768c01e`
-- =============================================================================

INSERT INTO public.game_catalog_versions (
  schema_version,
  checksum_hex,
  object_count,
  is_active
)
VALUES ('4.0.0', '9768c01e', 83, true)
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
  '4.0.2',
  8,
  'v4.0.2+8',
  'https://github.com/WagnerxOliveira/Project-ExoFront/releases/download/v4.0.2%2B8/terravein-v4.0.2-8-arm64-v8a.apk',
  'https://github.com/WagnerxOliveira/Project-ExoFront/releases/download/v4.0.2%2B8/terravein-v4.0.2-8-universal.apk',
  'e80079ec3db7bb903f595de92e50c778475adc11acd2febabda3feb2b86444fc',
  '0f3daca104c317403e6683faaecbee39850e69dd18f1e991d314b97aec9e2fcf',
  23431452,
  'https://github.com/WagnerxOliveira/Project-ExoFront/releases/download/v4.0.2%2B8/terravein-v4.0.2-8-ios-unsigned.ipa',
  'https://project-exofront.vercel.app',
  'Aceleracao extrema 60-144 FPS no motor 3D Zero-GC (v4.0.2+8): display-list caching ui.Picture escalonado para construcoes, tropas e VFX volumetricos, shaders unitarios cacheados, loteamento vetorial de relva/TerraVeins e validacao criptografica OTA SHA-256 fail-closed.',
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
