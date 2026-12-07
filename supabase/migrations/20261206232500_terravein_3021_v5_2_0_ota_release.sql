-- =============================================================================
-- TERRAVEIN: SOVEREIGNS OF 3021 (v5.2.0+28) - Official Mobile OTA Release Manifest
-- Verified SHA-256 Digests from GitHub Release v5.2.0+28 & Catalog cee1f8ec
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
  '5.2.0',
  28,
  'v5.2.0+28',
  'https://github.com/WagnerxOliveira/Project-ExoFront/releases/download/v5.2.0%2B28/terravein-v5.2.0-28-arm64-v8a.apk',
  'https://github.com/WagnerxOliveira/Project-ExoFront/releases/download/v5.2.0%2B28/terravein-v5.2.0-28-universal.apk',
  '5577c869e402d55724dc387a9f018c542397f288c88c7ebbea9c0435dbe82430',
  '70af28022edb123f6991ff30ed658e242a30891e216a0df1ffed0ccb5720ccae',
  33315410,
  'https://github.com/WagnerxOliveira/Project-ExoFront/releases/download/v5.2.0%2B28/terravein-v5.2.0-28-ios-unsigned.ipa',
  'https://project-exofront.vercel.app',
  'Atualizacao v5.2.0+28: Voz oficial de estudio Helioprisma de Aurelio Vance em pt-BR ("Pela mente humana eterna - avante as veias solares!") em baritono lirico solar com direcao em 3 micro-tempos, EQ cirurgico (HPF 85Hz + brilho solar > 6.5kHz), camada simbiotica da IA etica (+12 semitons a -18dB + chorus), Shimmer Reverb cristalino (25ms / 0.85s) e acorde neuro-solar Dadd9, integrada em O(1) para WebAssembly, Android e iOS.',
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
