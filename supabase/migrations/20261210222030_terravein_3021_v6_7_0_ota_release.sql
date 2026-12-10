-- v6.7.0+45 OTA Release Manifest (verified GitHub Releases artifacts + SHA-256)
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
  '6.7.0',
  45,
  'v6.7.0+45',
  'https://github.com/WagnerxOliveira/Project-ExoFront/releases/download/v6.7.0%2B45/terravein-v6.7.0-45-arm64-v8a.apk',
  'https://github.com/WagnerxOliveira/Project-ExoFront/releases/download/v6.7.0%2B45/terravein-v6.7.0-45-universal.apk',
  'a9d5c4e13bbb3af19cde7fd385067bf67fd117e41cf2517e293399ef5c9f8acc',
  '372abe60cbd86e58794165db7c880ed9b7fcc4cf9a1ea4f8c25361aeced89037',
  55911536,
  'https://github.com/WagnerxOliveira/Project-ExoFront/releases/download/v6.7.0%2B45/terravein-v6.7.0-45-ios-unsigned.ipa',
  'https://project-exofront.vercel.app',
  'v6.7.0+45 — Remodelagem 3D completa no Blender 3.6.23 Filmic/EEVEE PBR de Aurélio Vance (SOLO hero_solar), Armature Rig 54+13 = 67 ossos (quadRatio 1.0), Hover Kinematics em 8 direções x 20 poses (atlas 2560x2048 SSAA BOX-premul), coroa solar oca com folga +0.194m e giro 15 deg/s, capa fotônica única 30x28 translúcida e renderizador V670HeroSolarRenderer O(1) Zero-GC.',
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
