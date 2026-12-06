-- =============================================================================
-- TERRAVEIN: SOVEREIGNS OF 3021 (v4.7.0+19) — Official Mobile OTA Release Manifest
-- Verified SHA-256 Digests from GitHub Release `v4.7.0+19` & Catalog `b1f361fa`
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
  '4.7.0',
  19,
  'v4.7.0+19',
  'https://github.com/WagnerxOliveira/Project-ExoFront/releases/download/v4.7.0%2B19/terravein-v4.7.0-19-arm64-v8a.apk',
  'https://github.com/WagnerxOliveira/Project-ExoFront/releases/download/v4.7.0%2B19/terravein-v4.7.0-19-universal.apk',
  'f313d081587148354408c39fd96e2a4655804df0e0754b6915df26963a595766',
  '2cc2c35583e315bb01ba18430793fabcc26d5360a4d7c7b63932e758cc241f8a',
  24821361,
  'https://github.com/WagnerxOliveira/Project-ExoFront/releases/download/v4.7.0%2B19/terravein-v4.7.0-19-ios-unsigned.ipa',
  'https://project-exofront.vercel.app',
  'Arquitetura Ambiental 3D AAA do Vale da Singularidade Viva (terra_3021_nexus • v4.7.0+19): pracas e cabeceiras em alvenaria chanfrada de basalto, estradas taticas simetricas com sulcos de rodagem e postes luminosos, pedras campestres facetadas Lambertianas e flores silvestres pre-gravadas em ui.Picture O(1) Zero-GC; fissuras tectonicas ramificadas das TerraVeins; Ponte Aco-Fotonica com parapeitos ambar-ouro, pilares submersos, escadarias metalicas e 4 balizas iluminadas; 13 Plintos Circulares Dodecagonais de Santuario com anel indicador dourado, espiral zenital luminosa e holo-malha tatica; Domos Residenciais com escadaria frontal e janelas acesas do Protocolo Vespera; e suite 3D 360 graus completa de Valeria Kross.',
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
