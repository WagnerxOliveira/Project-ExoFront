-- =============================================================================
-- TERRAVEIN: SOVEREIGNS OF 3021 (v4.3.0+13) — Official Mobile OTA Release Manifest
-- Verified SHA-256 Digests from GitHub Release `v4.3.0+13` & Catalog `212ebb38`
-- =============================================================================

INSERT INTO public.game_catalog_versions (
  schema_version,
  checksum_hex,
  object_count,
  is_active
)
VALUES ('4.2.0', '212ebb38', 83, true)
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
  '4.3.0',
  13,
  'v4.3.0+13',
  'https://github.com/WagnerxOliveira/Project-ExoFront/releases/download/v4.3.0%2B13/terravein-v4.3.0-13-arm64-v8a.apk',
  'https://github.com/WagnerxOliveira/Project-ExoFront/releases/download/v4.3.0%2B13/terravein-v4.3.0-13-universal.apk',
  'f56fc51e105bfd96183fb3f754f658791ebdbc2d2ea473a76f787f2f5f0c0acf',
  '08700db2cc13de5f4ec7b7ee678e72fb7ba70aa174d2d58eb867b533f8c9746e',
  24494385,
  'https://github.com/WagnerxOliveira/Project-ExoFront/releases/download/v4.3.0%2B13/terravein-v4.3.0-13-ios-unsigned.ipa',
  'https://project-exofront.vercel.app',
  'Tipografia Offline AAA (Orbitron + Rajdhani + JetBrainsMono), Wordmark Metalico-Prismatica, Iconografia Vetorial O(1) & Console Soberano Centralizado (v4.3.0+13): fontes sci-fi OFL locais com zero FOUT, TerraVeinTitleWordmark com ShaderMask O(1) e filamento cristalino TerraVein, 6 Brasoes Heraldicos Vetoriais, 24 Icones Taticos Vetoriais em ui.Picture O(1) e Console Holografico Octogonal Chanfrado no centro da tela com grade tatica 2x3 sem truncamento e gameplay 3D panoramico em 360 graus.',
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
