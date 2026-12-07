-- =============================================================================
-- TERRAVEIN: SOVEREIGNS OF 3021 (v5.3.0+29) - Official Mobile OTA Release Manifest
-- Verified SHA-256 Digests from GitHub Release v5.3.0+29 & Catalog cee1f8ec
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
  '5.3.0',
  29,
  'v5.3.0+29',
  'https://github.com/WagnerxOliveira/Project-ExoFront/releases/download/v5.3.0%2B29/terravein-v5.3.0-29-arm64-v8a.apk',
  'https://github.com/WagnerxOliveira/Project-ExoFront/releases/download/v5.3.0%2B29/terravein-v5.3.0-29-universal.apk',
  '5e34845898cee8c82b4464b856832c7c6f7588528cee9e95125c6b5ecd433b90',
  '639287418396f8b81c9dbce5d483be46b0b16ee7f2b2198fd5b3ea3f21a0798d',
  34966565,
  'https://github.com/WagnerxOliveira/Project-ExoFront/releases/download/v5.3.0%2B29/terravein-v5.3.0-29-ios-unsigned.ipa',
  'https://project-exofront.vercel.app',
  'Atualizacao v5.3.0+29: Mega-Continente 512x336 (172.032 celulas, 5 pontes simetricas, 37 Santuarios, 84 arvores HD, cache LRU O(1) <=28 chunks), Abertura AAA com Shader GLSL 3D da Terra 3021 + Cristal Primordial HD, Agua Realista GPU GLSL com batimetria/causticas/espuma, Terreno PBR multi-camada, Grama organica Canvas.drawAtlas com vento vivo, 4 especies de Arvores Botanicas 2.5D HD, Tela Cheia nativa Web (F11) e 10 Cursores Taticos zero-latency O(1).',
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
