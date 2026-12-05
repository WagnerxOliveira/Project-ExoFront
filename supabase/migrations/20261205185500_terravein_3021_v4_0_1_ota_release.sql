-- =============================================================================
-- TERRAVEIN: SOVEREIGNS OF 3021 (v4.0.1+7) — Official Mobile OTA Release Manifest
-- Verified SHA-256 Digests from GitHub Release `v4.0.1+7` & Catalog `9768c01e`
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
  '4.0.1',
  7,
  'v4.0.1+7',
  'https://github.com/WagnerxOliveira/Project-ExoFront/releases/download/v4.0.1%2B7/terravein-v4.0.1-7-arm64-v8a.apk',
  'https://github.com/WagnerxOliveira/Project-ExoFront/releases/download/v4.0.1%2B7/terravein-v4.0.1-7-universal.apk',
  '8baf2eaf0b1f9210a8eeb36a5a9441637d5584764ffb660996ea6efaf30aaa04',
  '52e01918aa89615a5090c0b69dee7281e56cbc9e0a64c81d2eb392f033c20cd9',
  23431452,
  'https://github.com/WagnerxOliveira/Project-ExoFront/releases/download/v4.0.1%2B7/terravein-v4.0.1-7-ios-unsigned.ipa',
  'https://project-exofront.vercel.app',
  'Refinamento 3D volumetrico (v4.0.1+7): selecao espacial de aeronaves por altitude real, sombras aereas no solo (Z=0), silhuetas 3D exclusivas (Serafim 4 Asas, Leviata 5 Segmentos, Hexa-Goliath 6 Patas, Manta Furtivo, Serpente Dupla-Helice), escudos esfericos 3D, frustum culling 60-144 FPS e validacao OTA SHA-256 fail-closed.',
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
