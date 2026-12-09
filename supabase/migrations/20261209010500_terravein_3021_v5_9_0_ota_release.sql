-- =============================================================================
-- TERRAVEIN: SOVEREIGNS OF 3021 (v5.9.0+37) - Official Mobile OTA Release Manifest
-- Verified SHA-256 Digests from GitHub Release v5.9.0+37 & Catalog fa0f5136 (125 objects)
--   ARM64 APK     : 058b3bafb3133ee5116c2c6e73548495a5639a862dc50dd1acd9d026dc62cf49 (42529953 bytes)
--   Universal APK : e0fb6093ae7554f51f39d3a717303477fb939c7417c5ac45ab76aea883caeffb (81615623 bytes)
--   Unsigned IPA  : 6f0bedcfd81f185b441b88409d7d1845129811976df61a3b03b7b361a3319ebb (31785809 bytes)
-- =============================================================================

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
  '5.9.0',
  37,
  'v5.9.0+37',
  'https://github.com/WagnerxOliveira/Project-ExoFront/releases/download/v5.9.0%2B37/terravein-v5.9.0-37-arm64-v8a.apk',
  'https://github.com/WagnerxOliveira/Project-ExoFront/releases/download/v5.9.0%2B37/terravein-v5.9.0-37-universal.apk',
  '058b3bafb3133ee5116c2c6e73548495a5639a862dc50dd1acd9d026dc62cf49',
  'e0fb6093ae7554f51f39d3a717303477fb939c7417c5ac45ab76aea883caeffb',
  42529953,
  'https://github.com/WagnerxOliveira/Project-ExoFront/releases/download/v5.9.0%2B37/terravein-v5.9.0-37-ios-unsigned.ipa',
  'https://project-exofront.vercel.app',
  'Atualizacao v5.9.0+37: Todos os 6 Soberanos Jogaveis (Aurelio Vance, AXIOM-0, Valeria Kross, Krag Mora, Nyx-Phage e Zha Kael) esculpidos e rigados em 3D real no Blender 3.6.23 (720 frames EEVEE PBR RGBA em 8 direcoes 1:1 com as pranchas oficiais), locomocao fluida 60-144 FPS acoplada a distancia percorrida (zero ice-skating/sliding), articulacao realista dos dois bracos ao construir com raios duplos saindo das maos 3D (Hand.L e Hand.R) e coreografia cinematografica de 4 estagios ao lancar poderes [Q].',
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
