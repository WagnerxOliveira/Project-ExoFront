-- =============================================================================
-- TERRAVEIN: SOVEREIGNS OF 3021 (v4.7.2+21) — Official Mobile OTA Release Manifest
-- Verified SHA-256 Digests from GitHub Release v4.7.2+21 & Catalog b1f361fa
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
  '4.7.2',
  21,
  'v4.7.2+21',
  'https://github.com/WagnerxOliveira/Project-ExoFront/releases/download/v4.7.2%2B21/terravein-v4.7.2-21-arm64-v8a.apk',
  'https://github.com/WagnerxOliveira/Project-ExoFront/releases/download/v4.7.2%2B21/terravein-v4.7.2-21-universal.apk',
  'dd3a1257b1d4108cbc48b145a4cf15f6e54210ead8ba30ac4f98e07958ee2757',
  '0bf94dbda74f8be2f077e0a79668a86f5e447e5ae8dad303dc686c37e8018228',
  24402806,
  'https://github.com/WagnerxOliveira/Project-ExoFront/releases/download/v4.7.2%2B21/terravein-v4.7.2-21-ios-unsigned.ipa',
  'https://project-exofront.vercel.app',
  'Atualizacao v4.7.2+21: Arquitetura Ambiental 3D AAA do Vale da Singularidade Viva (basalto chanfrado, estradas simetricas, plintos dodecagonais de Santuario, Ponte Aco-Fotonica ambar-ouro e fissuras TerraVeins O(1) Zero-GC), ordenacao 3D 256-bucket Ciura-Shell, FlowFieldScratch lazy O(1) (-93% RAM), blindagem anti-flood map_id e 6 Soberanos Bespoke 360 completos.',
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