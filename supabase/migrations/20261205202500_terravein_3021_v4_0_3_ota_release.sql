-- =============================================================================
-- TERRAVEIN: SOVEREIGNS OF 3021 (v4.0.3+9) — Official Mobile OTA Release Manifest
-- Verified SHA-256 Digests from GitHub Release `v4.0.3+9` & Catalog `9768c01e`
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
  '4.0.3',
  9,
  'v4.0.3+9',
  'https://github.com/WagnerxOliveira/Project-ExoFront/releases/download/v4.0.3%2B9/terravein-v4.0.3-9-arm64-v8a.apk',
  'https://github.com/WagnerxOliveira/Project-ExoFront/releases/download/v4.0.3%2B9/terravein-v4.0.3-9-universal.apk',
  '0d59f7fd17f76e35e51ae449724824aae21353aec43b3718c733346341ae6962',
  'cd55b3b736df85b59b55a8812f1752903acc0d094bc7dacd71b1813b42dbb093',
  23431452,
  'https://github.com/WagnerxOliveira/Project-ExoFront/releases/download/v4.0.3%2B9/terravein-v4.0.3-9-ios-unsigned.ipa',
  'https://project-exofront.vercel.app',
  'Blindagem e refinamento 3D Zero-GC (v4.0.3+9): chaves inteiras 52-bit sem truncamento em Web JS/Wasm/VM, ciclos harmonicos 2pi continuos sem saltos de fase, VFX volumetricos sem corte em zoom maximo, terreno escalavel sem regravacao em pinch-zoom e descarte diferido frame-safe.',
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
