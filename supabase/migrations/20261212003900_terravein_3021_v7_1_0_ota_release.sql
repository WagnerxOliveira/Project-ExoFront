-- v7.1.0+49 OTA Release Manifest (verified GitHub Releases artifacts + SHA-256)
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
  '7.1.0',
  49,
  'v7.1.0+49',
  'https://github.com/WagnerxOliveira/Project-ExoFront/releases/download/v7.1.0%2B49/terravein-v7.1.0-49-arm64-v8a.apk',
  'https://github.com/WagnerxOliveira/Project-ExoFront/releases/download/v7.1.0%2B49/terravein-v7.1.0-49-universal.apk',
  '9eeda00fe5af97ba3b28f70b91968f984c2616d2c22cb6ae09081dbe38ca3405',
  '4dbc01d5820b4ccf0374fff4c470682e06be9e54d9e9f3285e8e6832d8bec8f6',
  70482193,
  'https://github.com/WagnerxOliveira/Project-ExoFront/releases/download/v7.1.0%2B49/terravein-v7.1.0-49-ios-unsigned.ipa',
  'https://project-exofront.vercel.app',
  'v7.1.0+49 - Bomba de hidrogenio Helionova Vance-Omega corrigida: cogumelo 3D Blender monumental (26 x 32,5 celulas) na camada de alta altitude, clarao radial sem faixa branca, raio de dano de 26 celulas em 3 zonas com empuxo radial, cratera profunda navegavel (-3,2 m) com fogo eterno, reticle de mira nuclear rente ao terreno e tremor sismico atenuado por distancia, mantendo o som original da bomba.',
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
