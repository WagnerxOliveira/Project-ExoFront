-- =============================================================================
-- TERRAVEIN: SOVEREIGNS OF 3021 (v4.6.0+18) — Official Mobile OTA Release Manifest
-- Verified SHA-256 Digests from GitHub Release `v4.6.0+18` & Catalog `b1f361fa`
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
  '4.6.0',
  18,
  'v4.6.0+18',
  'https://github.com/WagnerxOliveira/Project-ExoFront/releases/download/v4.6.0%2B18/terravein-v4.6.0-18-arm64-v8a.apk',
  'https://github.com/WagnerxOliveira/Project-ExoFront/releases/download/v4.6.0%2B18/terravein-v4.6.0-18-universal.apk',
  'dad431001258139db23d3b4914633b7887b46ac7b8087efdd1fd96daa05a98f7',
  '90fb5ec4f0fe105b8cc507b3fb33b0030a9a5e40f290b1d53b4169a15350dd42',
  24755825,
  'https://github.com/WagnerxOliveira/Project-ExoFront/releases/download/v4.6.0%2B18/terravein-v4.6.0-18-ios-unsigned.ipa',
  'https://project-exofront.vercel.app',
  'Dossie Canonico do Vale da Singularidade Viva (terra_3021_nexus) + Pacto Permanente + 6 Soberanos Bespoke 360 Unificados (v4.6.0+18): tratado completo docs/SINGULARITY_VALLEY_NEXUS.md em 9 Dimensoes (Protocolo Vespera dos 6 Domos Residenciais, 13o Alveolo Central Cor-Nexus em (32, 21), cartografia 64x42 e dramaturgia tatica), elenco 3D 360 graus completo dos 6 Soberanos (Aurelio Vance, AXIOM-0, Valeria Kross, Zha''Kael, Krag''Mora e Nyx-Phage), deduplicacao SPFA O(1) em FlowFieldGrid, ordenacao 3D em 64 buckets Y O(1) e validacao Zero-Trust de map_id no Supabase.',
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
