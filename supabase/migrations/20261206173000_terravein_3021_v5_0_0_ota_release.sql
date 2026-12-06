-- =============================================================================
-- TERRAVEIN: SOVEREIGNS OF 3021 (v5.0.0+25) - Official Mobile OTA Release Manifest
-- Verified SHA-256 Digests from GitHub Release v5.0.0+25 & Catalog b1f361fa
-- =============================================================================

INSERT INTO public.game_catalog_versions (
  schema_version,
  checksum_hex,
  object_count,
  is_active
)
VALUES ('4.4.0', 'b1f361fa', 83, true)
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
  '5.0.0',
  25,
  'v5.0.0+25',
  'https://github.com/WagnerxOliveira/Project-ExoFront/releases/download/v5.0.0%2B25/terravein-v5.0.0-25-arm64-v8a.apk',
  'https://github.com/WagnerxOliveira/Project-ExoFront/releases/download/v5.0.0%2B25/terravein-v5.0.0-25-universal.apk',
  '40cf54f298856671e81d70f27ae9245897eaf9f417993135722229e543755495',
  'fb2a845b3d2945458c0c24c925ccb7a803a06df195c897a3a5fa64e3e3c63a2f',
  33062494,
  'https://github.com/WagnerxOliveira/Project-ExoFront/releases/download/v5.0.0%2B25/terravein-v5.0.0-25-ios-unsigned.ipa',
  'https://project-exofront.vercel.app',
  'Atualizacao v5.0.0+25: Fidelidade visual HD 1:1 com 7 Atlas RGBA limpos (HdIsometricAtlasRenderer + deformacao 4x4 Zero-GC guiada pelos 6 esqueletos DP O(1)), IA Estrategica em 3 Fases com 4 niveis de dificuldade (Construtor, Iniciado [padrao com 180s de paz], Veterano e Demiurgo) + seletor em 1 toque no Menu Principal e indicador no HUD, e Expansao Continental 16x do Vale da Singularidade Viva (256x168 = 43.008 celulas, 3 pontes, 25 Santuarios, 48 chunks 32x32 preguicosos, Fog Scanline RLE e minimapa 4 Hz). Catalogo deterministico b1f361fa preservado.',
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
