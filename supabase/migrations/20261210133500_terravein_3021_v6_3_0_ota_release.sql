-- =============================================================================
-- TERRAVEIN: SOVEREIGNS OF 3021 (v6.3.0+41) - Official Mobile OTA Release Manifest
-- Verified SHA-256 Digests from GitHub Release v6.3.0+41 & Catalog 6.0.0|c0c621d8 (149 objects)
--   ARM64 APK     : 2da9c6a9e3150156707951eda492ddc39c93cb476c213e37a88263339b95553d (49170730 bytes)
--   Universal APK : e88bf930441ee306a46376b29179cc55e6fd3de52933d6410db19db0e75a54ad (89141136 bytes)
--   Unsigned IPA  : ea6603644913e9d17ad3caa365020da7790bd8b3f8f4794cd9d2615c56901f67 (38179595 bytes)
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
  '6.3.0',
  41,
  'v6.3.0+41',
  'https://github.com/WagnerxOliveira/Project-ExoFront/releases/download/v6.3.0%2B41/terravein-v6.3.0-41-arm64-v8a.apk',
  'https://github.com/WagnerxOliveira/Project-ExoFront/releases/download/v6.3.0%2B41/terravein-v6.3.0-41-universal.apk',
  '2da9c6a9e3150156707951eda492ddc39c93cb476c213e37a88263339b95553d',
  'e88bf930441ee306a46376b29179cc55e6fd3de52933d6410db19db0e75a54ad',
  49170730,
  'https://github.com/WagnerxOliveira/Project-ExoFront/releases/download/v6.3.0%2B41/terravein-v6.3.0-41-ios-unsigned.ipa',
  'https://project-exofront.vercel.app',
  'Atualizacao v6.3.0+41: Nome, Escudo e HP reposicionados estritamente acima da cabeca/coroa/asas dos Soberanos e tropas (com anel tatico de escudo rente ao solo), Nevoa de Guerra pitch-dark (#020509) 100% opaca com borda Gaussiana suave e zero linhas cortando o mapa, Grab-and-Pan 360 graus ao clicar e arrastar areas vazias do mapa, correcao cirurgica de unidades presas no terreno/flow-field, trava de camera instantanea [H] (Soberano, tropa individual e estrategia inteligente multi-tropas), cadencia natural de vozes dos Soberanos (cooldown 24s) e forja exclusiva dos Soberanos (Construcoes + Tropas Especiais Dragoes Apex e Reliquia) com animacao dual-arm e Osteogenese 3D em 4 estagios desde os ossos do dragao ate o despertar.',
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
