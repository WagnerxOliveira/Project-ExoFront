-- v7.0.0+48 OTA Release Manifest (verified GitHub Releases artifacts + SHA-256)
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
  '7.0.0',
  48,
  'v7.0.0+48',
  'https://github.com/WagnerxOliveira/Project-ExoFront/releases/download/v7.0.0%2B48/terravein-v7.0.0-48-arm64-v8a.apk',
  'https://github.com/WagnerxOliveira/Project-ExoFront/releases/download/v7.0.0%2B48/terravein-v7.0.0-48-universal.apk',
  '5b07a42aba1a8d3541a96f55611973e093384616698513e5f968d77103d9bea4',
  '2b8d4320ec8d973246306cb4ba4998d9256e05b25a4aec9b7ccd14b0bffd47a8',
  61941158,
  'https://github.com/WagnerxOliveira/Project-ExoFront/releases/download/v7.0.0%2B48/terravein-v7.0.0-48-ios-unsigned.ipa',
  'https://project-exofront.vercel.app',
  'v7.0.0+48 — Explosão termonuclear AAA da Ultimate: Reator Helionova Vance-Ω (ult_solar_vance_helionova) modelada em 6 fases + 8 octantes no Blender 3.6.23 com Armature de 42 ossos (HelionovaExplosionRig), cratera 3D profunda fixa (-3.2 m) com loop eterno de chamas sutis nas fendas (Canvas.drawAtlas Zero-GC), clarão solar atenuado, tremor sísmico continental atenuado por distância e motor DSP espacial em tempo real ao clicar no mapa (Biquad Low-Pass 18000 Hz -> 235 Hz, -18.5 dB e reforço sub-grave).',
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
