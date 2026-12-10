-- =============================================================================
-- TERRAVEIN: SOVEREIGNS OF 3021 (v6.5.0+43) - Official Mobile OTA Release Manifest
-- Verified SHA-256 Digests from GitHub Release v6.5.0+43 & Catalog 6.5.0|eb81e3c9 (149 objects)
--   ARM64 APK     : cbdc78dfced68106b07461c1148f6f2f219a38f9d5484c43943987857966ff01 (52913913 bytes)
--   Universal APK : 49601822a3c28b570b37cf26b1d65cefd31577d9f401a28d3f1ce2a5db6d79cd (93359451 bytes)
--   Unsigned IPA  : f21ef00d9e74013dc4a9e6e1ff9280da35ba1d611bbc98b2407e81b471044429 (41756838 bytes)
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
  '6.5.0',
  43,
  'v6.5.0+43',
  'https://github.com/WagnerxOliveira/Project-ExoFront/releases/download/v6.5.0%2B43/terravein-v6.5.0-43-arm64-v8a.apk',
  'https://github.com/WagnerxOliveira/Project-ExoFront/releases/download/v6.5.0%2B43/terravein-v6.5.0-43-universal.apk',
  'cbdc78dfced68106b07461c1148f6f2f219a38f9d5484c43943987857966ff01',
  '49601822a3c28b570b37cf26b1d65cefd31577d9f401a28d3f1ce2a5db6d79cd',
  52913913,
  'https://github.com/WagnerxOliveira/Project-ExoFront/releases/download/v6.5.0%2B43/terravein-v6.5.0-43-ios-unsigned.ipa',
  'https://project-exofront.vercel.app',
  'Atualizacao v6.5.0+43 (Catalogo 6.5.0 | #eb81e3c9 | 149 objetos): Remodelagem AAA exclusiva no Blender 3.6.23 Filmic PBR da Cidadela Noosferica Lumina (bas_solar — Aurelio Vance) com 3 patamares octogonais chanfrados, portais arqueados com passarelas suspensas, domo geodesico dourado refrativo com nucleo quente, pinaculo fotonico com astrolabio animado e runas cianas, 4 Torres Celestiais orbitadas por micro-aneis dourados, fundacao radial de 8 bracos e 6 frames RGBA (intact, overload, damaged, critical, ruin, icon). Nova defesa ativa deterministica de 4 esferas simultaneas (alcance 11.5 cel., visao 13.0, cadencia 1.0s, ate 4 alvos distintos sem cruzamento, respeito a furtividade em mato alto): -120 padrao ciano-branco, -135 CRIT (1.125x) e -145 CRIT (1.2083x) ouro-ambar com selo CRIT empilhado Zero-GC, arcos eletricos fractais com faiscas e fumaca, anel automatico de combate (11.5 cel. + sub-anel critico 7.5 cel.) e audio DSP exclusivo coalescido por salva. As outras 5 Cidadelas e as 6 tropas produzidas por bas_solar permanecem intactas.',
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
