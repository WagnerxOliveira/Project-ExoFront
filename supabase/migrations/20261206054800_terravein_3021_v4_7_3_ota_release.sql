-- =============================================================================
-- TERRAVEIN: SOVEREIGNS OF 3021 (v4.7.3+22) — Official Mobile OTA Release Manifest
-- Verified SHA-256 Digests from GitHub Release v4.7.3+22 & Catalog b1f361fa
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
  '4.7.3',
  22,
  'v4.7.3+22',
  'https://github.com/WagnerxOliveira/Project-ExoFront/releases/download/v4.7.3%2B22/terravein-v4.7.3-22-arm64-v8a.apk',
  'https://github.com/WagnerxOliveira/Project-ExoFront/releases/download/v4.7.3%2B22/terravein-v4.7.3-22-universal.apk',
  '2661014c2796a6c8d5176bc4ddca8b7ceed52f48ad6303403165b80c6a71047f',
  'b2c83e38741aaa67300dcbb29225cc6bd4d4c9161b9fb3551831617f2952c579',
  24402802,
  'https://github.com/WagnerxOliveira/Project-ExoFront/releases/download/v4.7.3%2B22/terravein-v4.7.3-22-ios-unsigned.ipa',
  'https://project-exofront.vercel.app',
  'Atualizacao v4.7.3+22: Escala canonica O(1) sem corte ou colisao de zoom na Ponte Aco-Fotonica (specCode 950) e Santuarios, paridade 3D/Ciura-Shell/Vale nos 6 Teatros Ao Vivo (SovereignLiveBackdrop), invalidacao automatica de ui.Picture por dimensoes do mundo, rate-limit pre-insercao anti-flood nas Edge Functions em producao (version 7) e suite RGBA pixel a pixel.',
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
