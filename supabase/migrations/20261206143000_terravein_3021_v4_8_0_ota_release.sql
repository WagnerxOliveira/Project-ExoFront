-- =============================================================================
-- TERRAVEIN: SOVEREIGNS OF 3021 (v4.8.0+23) — Official Mobile OTA Release Manifest
-- Verified SHA-256 Digests from GitHub Release v4.8.0+23 & Catalog b1f361fa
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
  '4.8.0',
  23,
  'v4.8.0+23',
  'https://github.com/WagnerxOliveira/Project-ExoFront/releases/download/v4.8.0%2B23/terravein-v4.8.0-23-arm64-v8a.apk',
  'https://github.com/WagnerxOliveira/Project-ExoFront/releases/download/v4.8.0%2B23/terravein-v4.8.0-23-universal.apk',
  '9036a925ba620f1c2060ec80bba7d2c8813720102d4d77c376f1a792af86adda',
  'd7067c396343217ac5e6a17fc46e6afd0dbe441b9dbf43d604138cb02e959288',
  24927090,
  'https://github.com/WagnerxOliveira/Project-ExoFront/releases/download/v4.8.0%2B23/terravein-v4.8.0-23-ios-unsigned.ipa',
  'https://project-exofront.vercel.app',
  'Atualizacao v4.8.0+23: Modelagem 3D 1:1 fiel as pranchas oficiais, esqueletos articulados em Programacao Dinamica O(1) Zero-GC e interpolacao sub-tick 20Hz->60-144FPS para Aurelio Vance & Ordem Helioprisma (SolarSkeletalRig + 13 isolados) e todos os 6 Soberanos (Aurelio Vance, AXIOM-0, Valeria Kross, Zha''Kael, Krag''Mora e Nyx-Phage), canion hidrico bioluminescente, colisao SAT O(1), ventos DP, crateras 3D persistentes e dossies enciclopedicos oficiais.',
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
