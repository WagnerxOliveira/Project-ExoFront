-- =============================================================================
-- TERRAVEIN: SOVEREIGNS OF 3021 (v5.7.0+34) - Official Mobile OTA Release Manifest
-- Verified SHA-256 Digests from GitHub Release v5.7.0+34 & Catalog fa0f5136 (125 objects)
--   ARM64 APK     : 49c3c3139ab18ab6492736bdb1a4f87362871e65f0bdb913e737291a4812c063 (37189909 bytes)
--   Universal APK : bf2588404a0e2ac24d0849fd44cac705eae430a077f72d354b71ddd1e0b3e3c3 (76078971 bytes)
--   Unsigned IPA  : 812cc3d7f4603ed01c106f0123a2e2bbdb68d0bcf0009e06e130b2c88fbc03dc (26440830 bytes)
-- =============================================================================

INSERT INTO public.game_catalog_versions (
  schema_version,
  checksum_hex,
  object_count,
  is_active
)
VALUES
  ('4.4.0', 'b1f361fa', 83, true),
  ('5.1.0', 'cee1f8ec', 83, true),
  ('5.6.0', '394b9955', 119, true),
  ('5.7.0', 'fa0f5136', 125, true)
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
  '5.7.0',
  34,
  'v5.7.0+34',
  'https://github.com/WagnerxOliveira/Project-ExoFront/releases/download/v5.7.0%2B34/terravein-v5.7.0-34-arm64-v8a.apk',
  'https://github.com/WagnerxOliveira/Project-ExoFront/releases/download/v5.7.0%2B34/terravein-v5.7.0-34-universal.apk',
  '49c3c3139ab18ab6492736bdb1a4f87362871e65f0bdb913e737291a4812c063',
  'bf2588404a0e2ac24d0849fd44cac705eae430a077f72d354b71ddd1e0b3e3c3',
  37189909,
  'https://github.com/WagnerxOliveira/Project-ExoFront/releases/download/v5.7.0%2B34/terravein-v5.7.0-34-ios-unsigned.ipa',
  'https://project-exofront.vercel.app',
  'Atualizacao v5.7.0+34: 6 Muros Defensivos 3D exclusivos (wal_*, catalogo 125 entidades #fa0f5136) com auto-conexao cardinal O(1), tecla [K] + Shift-Click em cadeia e 5 estagios visuais de destruicao; plantas de construcoes e cristais 100% invisiveis e inatacaveis antes do inicio, degradacao progressiva por abandono e obra cooperativa ate 3.0x com martelo 3D animado ao passar o mouse; rodas 3D reais em perspectiva 360 graus integradas ao chassi; areia PBR organica ondulada com margens naturais e poeira discreta; selecao individual/grupo corrigida + RMB Hold & Drag-Follow; icones exclusivos ilustrados em [B]/[Q]/[W][E][R]; painel flutuante de inspecao ao passar o mouse nas tropas; Menu Inicial AAA com vitrine 3D/HD continua e dificuldades explicitas (Facil a Extremo).',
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
