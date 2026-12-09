-- =============================================================================
-- TERRAVEIN: SOVEREIGNS OF 3021 (v6.0.0+38) - Official Catalog & Mobile OTA Release Manifest
-- Canonical Game Catalog : 6.0.0 | c0c621d8 | 149 objects (+24: 6 Bimodal Artillery, 6 ULTIMATE-Omega Reactors, 12 Apex Dragons)
-- Verified SHA-256 Digests from GitHub Release v6.0.0+38:
--   ARM64 APK     : c1fe3e0f8fddbe5e12ce55e178ce51f3e9c9022b21410e14bb793ad5b2300390 (46587787 bytes)
--   Universal APK : 546eb96b12715370c9cffebaf8195578b50c59eb095e9ea95c77cc4ecca24207 (85902833 bytes)
--   Unsigned IPA  : e7846457084372651de292a9d1799ab605ca5d50086bff3019a101d85f1600b2 (35745959 bytes)
-- =============================================================================

INSERT INTO public.game_catalog_versions (
  schema_version,
  checksum_hex,
  object_count,
  is_active
)
VALUES
  ('6.0.0', 'c0c621d8', 149, true)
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
  '6.0.0',
  38,
  'v6.0.0+38',
  'https://github.com/WagnerxOliveira/Project-ExoFront/releases/download/v6.0.0%2B38/terravein-v6.0.0-38-arm64-v8a.apk',
  'https://github.com/WagnerxOliveira/Project-ExoFront/releases/download/v6.0.0%2B38/terravein-v6.0.0-38-universal.apk',
  'c1fe3e0f8fddbe5e12ce55e178ce51f3e9c9022b21410e14bb793ad5b2300390',
  '546eb96b12715370c9cffebaf8195578b50c59eb095e9ea95c77cc4ecca24207',
  46587787,
  'https://github.com/WagnerxOliveira/Project-ExoFront/releases/download/v6.0.0%2B38/terravein-v6.0.0-38-ios-unsigned.ipa',
  'https://project-exofront.vercel.app',
  'Atualizacao v6.0.0+38 (149 entidades | #c0c621d8): 6 Super-Armas Nucleares Subterraneas ULTIMATE-Omega (1/1 MAX, emersao realista do chao em 5 estagios, disparo 100% manual [Q], missil teleguiado ativo que persegue tropas em movimento, cratera gigante 5.5 cel. e tremor sismico global de 1.6s), 6 Artilharias Gigantes Automaticas Bimodais (laser orbital longo alcance 1.5s + 6 bombas radiais curto alcance 0.6s), 12 Dragoes Especiais Apex em Blender 3.6.23 3D PBR (6 lasers vermelhos carmesim + 6 fogo quasar preto e roxo), 24/24 vozes de estudio em pt-BR, muros em todos os construtores e nova janela holografica ampla e centralizada (TacticalArsenalWindow).',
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
