import 'dart:ui' as ui;

import 'package:exofront_core/exofront_core.dart';
import 'package:flutter/material.dart';

import '../../config/app_config.dart';

/// Monumental Sci-Fi 3021 Wordmark for `TERRAVEIN: SOVEREIGNS OF 3021`.
///
/// Architectural & Semantic Invariants:
/// 1. Renders strictly ONE `Text('TERRAVEIN: SOVEREIGNS OF 3021')` widget (and single
///    paragraph shaper) in the tree for 100% screen-reader accessibility, `find.text(...)`
///    (`findsOneWidget`) parity, and zero subpixel double-text ghosting across all DPRs.
/// 2. Dual chromatic layer:
///    - Base layer (`_TerraVeinWordmarkCoronaPainter`, `O(1)` `ui.Picture` cached):
///      unclipped, unmodulated Sovereign `primary` & `accent` luminous corona behind the
///      glyphs (preventing `BlendMode.modulate` from crushing crimson/magenta glow channels)
///      paired with crisp 3D obsidian bevel extrusion steps locked to the exact `Text` glyphs;
///    - Front layer: `O(1)`-indexed metallic-prismatic `ShaderMask`
///      (solar platinum -> noospheric cyan -> faction primary/gold -> TerraVein emerald).
/// 3. Renders a Zero-GC sub-crustal TerraVein tri-filament & faceted 3D crystal node
///    ornament pre-recorded in an `O(1)` `ui.Picture` slot indexed by `FactionId.index`.
class TerraVeinTitleWordmark extends StatelessWidget {
  static const String canonicalTitle = AppConfig.appName;
  static const double _coronaRefW = 360.0;
  static const double _coronaRefH = 32.0;
  static const double _ornamentRefW = 320.0;
  static const double _ornamentRefH = 12.0;

  static final List<_CachedWordmarkShader?> _shaderSlots =
      List<_CachedWordmarkShader?>.filled(
        FactionId.values.length,
        null,
        growable: false,
      );

  static final List<ui.Picture?> _coronaPictures = List<ui.Picture?>.filled(
    FactionId.values.length * 2,
    null,
    growable: false,
  );

  static final List<ui.Picture?> _ornamentPictures = List<ui.Picture?>.filled(
    FactionId.values.length * 2,
    null,
    growable: false,
  );

  static int _shaderCacheHits = 0;
  static int _bevelCacheHits = 0;
  static int _ornamentCacheHits = 0;

  static int get shaderCacheHits => _shaderCacheHits;
  static int get bevelCacheHits => _bevelCacheHits;
  static int get ornamentCacheHits => _ornamentCacheHits;

  final FactionId faction;
  final double fontSize;
  final double letterSpacing;
  final bool centered;
  final bool showOrnament;
  final int maxLines;

  const TerraVeinTitleWordmark({
    super.key,
    this.faction = FactionId.solarHuman,
    this.fontSize = 18.0,
    this.letterSpacing = 1.9,
    this.centered = false,
    this.showOrnament = true,
    this.maxLines = 1,
  });

  /// Direct `O(1)` lookup by `faction.index` for the metallic-prismatic title shader.
  static Shader resolveMetallicPrismaticShader(
    FactionId faction,
    Rect bounds,
  ) {
    final idx = faction.index;
    final wBucket = ((bounds.width <= 1.0 ? 320.0 : bounds.width) / 8.0)
        .round()
        .clamp(16, 512);
    final hBucket = ((bounds.height <= 1.0 ? 28.0 : bounds.height) / 4.0)
        .round()
        .clamp(4, 64);

    final cached = _shaderSlots[idx];
    if (cached != null &&
        cached.wBucket == wBucket &&
        cached.hBucket == hBucket) {
      _shaderCacheHits++;
      return cached.shader;
    }

    final primary = AppConfig.factionPrimaryColor(faction);
    final accent = AppConfig.factionAccentColor(faction);
    final rect = Rect.fromLTWH(0, 0, wBucket * 8.0, hBucket * 4.0);

    final shader = LinearGradient(
      begin: const Alignment(-1.0, -0.35),
      end: const Alignment(1.0, 0.35),
      colors: <Color>[
        const Color(0xFFF8FAFC), // Solar Platinum
        Color.lerp(const Color(0xFF8BE9FD), primary, 0.30)!, // Noospheric Cyan + Faction
        Color.lerp(const Color(0xFFFFFFFF), primary, 0.56)!, // Active Sovereign Core
        Color.lerp(const Color(0xFFFEF08A), accent, 0.58)!, // Faction Gold/Accent
        Color.lerp(const Color(0xFF6EE7B7), primary, 0.32)!, // TerraVein Emerald + Faction
        const Color(0xFFF8FAFC), // Specular Platinum Rim
      ],
      stops: const <double>[0.0, 0.22, 0.46, 0.68, 0.87, 1.0],
    ).createShader(rect);

    _shaderSlots[idx] = _CachedWordmarkShader(
      wBucket: wBucket,
      hBucket: hBucket,
      shader: shader,
    );
    return shader;
  }

  /// Direct `O(1)` lookup by `faction.index * 2 + (centered ? 1 : 0)` for the
  /// pure unmodulated Sovereign luminous corona behind the wordmark.
  static ui.Picture ensureBaseCoronaPicture(
    FactionId faction, {
    required bool centered,
  }) {
    final slot = faction.index * 2 + (centered ? 1 : 0);
    final existing = _coronaPictures[slot];
    if (existing != null) {
      _bevelCacheHits++;
      return existing;
    }

    final primary = AppConfig.factionPrimaryColor(faction);
    final accent = AppConfig.factionAccentColor(faction);
    const rect = Rect.fromLTWH(-24, -14, _coronaRefW + 48, _coronaRefH + 28);
    final rec = ui.PictureRecorder();
    final c = Canvas(rec, rect);

    final glowCenter = centered
        ? const Alignment(0.0, 0.0)
        : const Alignment(-0.42, 0.0);
    final auraRect = const Rect.fromLTWH(-18, -10, _coronaRefW + 36, _coronaRefH + 20);
    c.drawOval(
      auraRect,
      Paint()
        ..shader = RadialGradient(
          center: glowCenter,
          radius: centered ? 0.72 : 0.88,
          colors: <Color>[
            primary.withValues(alpha: 0.30),
            accent.withValues(alpha: 0.14),
            primary.withValues(alpha: 0.0),
          ],
          stops: const <double>[0.0, 0.52, 1.0],
        ).createShader(auraRect),
    );

    final pic = rec.endRecording();
    _coronaPictures[slot] = pic;
    return pic;
  }

  /// Direct `O(1)` lookup by `faction.index * 2 + (centered ? 1 : 0)` for the
  /// vector sub-crustal TerraVein filament + faceted crystal node ornament.
  static ui.Picture ensureOrnamentPicture(
    FactionId faction, {
    required bool centered,
  }) {
    final slot = faction.index * 2 + (centered ? 1 : 0);
    final existing = _ornamentPictures[slot];
    if (existing != null) {
      _ornamentCacheHits++;
      return existing;
    }

    final primary = AppConfig.factionPrimaryColor(faction);
    final accent = AppConfig.factionAccentColor(faction);
    final rec = ui.PictureRecorder();
    final c =
        Canvas(rec, const Rect.fromLTWH(0, 0, _ornamentRefW, _ornamentRefH));

    final nodeX = centered ? _ornamentRefW * 0.50 : 22.0;
    const nodeY = 5.5;

    final cyanPaint = Paint()
      ..color = const Color(0xBE00E5FF)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.25
      ..strokeCap = StrokeCap.round;
    final emeraldPaint = Paint()
      ..color = const Color(0xAD10B981)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.05
      ..strokeCap = StrokeCap.round;
    final factionPaint = Paint()
      ..shader = LinearGradient(
        colors: <Color>[
          primary,
          accent,
          primary.withValues(alpha: 0.0),
        ],
        stops: const <double>[0.0, 0.45, 1.0],
      ).createShader(const Rect.fromLTWH(0, 0, _ornamentRefW, _ornamentRefH))
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round;

    if (centered) {
      final leftWing = Path()
        ..moveTo(nodeX - 8.0, nodeY)
        ..lineTo(nodeX - 68.0, nodeY)
        ..lineTo(nodeX - 76.0, nodeY + 3.0)
        ..lineTo(14.0, nodeY + 3.0);
      final rightWing = Path()
        ..moveTo(nodeX + 8.0, nodeY)
        ..lineTo(nodeX + 68.0, nodeY)
        ..lineTo(nodeX + 76.0, nodeY + 3.0)
        ..lineTo(_ornamentRefW - 14.0, nodeY + 3.0);
      final subVein = Path()
        ..moveTo(46.0, nodeY - 2.2)
        ..lineTo(nodeX - 12.0, nodeY - 2.2)
        ..moveTo(nodeX + 12.0, nodeY - 2.2)
        ..lineTo(_ornamentRefW - 46.0, nodeY - 2.2);

      c.drawPath(leftWing, factionPaint);
      c.drawPath(rightWing, factionPaint);
      c.drawPath(subVein, emeraldPaint);
      c.drawCircle(
        Offset(nodeX - 76.0, nodeY + 3.0),
        1.6,
        Paint()..color = cyanPaint.color,
      );
      c.drawCircle(
        Offset(nodeX + 76.0, nodeY + 3.0),
        1.6,
        Paint()..color = cyanPaint.color,
      );
    } else {
      final mainVein = Path()
        ..moveTo(2.0, nodeY)
        ..lineTo(nodeX - 7.0, nodeY)
        ..moveTo(nodeX + 7.0, nodeY)
        ..lineTo(142.0, nodeY)
        ..lineTo(152.0, nodeY + 2.8)
        ..lineTo(278.0, nodeY + 2.8);
      final bioBranch = Path()
        ..moveTo(nodeX + 10.0, nodeY + 2.4)
        ..lineTo(86.0, nodeY + 2.4)
        ..lineTo(94.0, nodeY - 1.8)
        ..lineTo(196.0, nodeY - 1.8);

      c.drawPath(bioBranch, emeraldPaint);
      c.drawPath(mainVein, factionPaint);
      c.drawLine(
        const Offset(28.0, nodeY - 2.4),
        const Offset(76.0, nodeY - 2.4),
        cyanPaint,
      );
      c.drawCircle(
        const Offset(152.0, nodeY + 2.8),
        1.5,
        Paint()..color = accent,
      );
    }

    c.drawCircle(
      Offset(nodeX, nodeY),
      6.2,
      Paint()..color = primary.withValues(alpha: 0.26),
    );
    final outerDiamond = Path()
      ..moveTo(nodeX, nodeY - 4.8)
      ..lineTo(nodeX + 6.4, nodeY)
      ..lineTo(nodeX, nodeY + 4.8)
      ..lineTo(nodeX - 6.4, nodeY)
      ..close();
    c.drawPath(outerDiamond, Paint()..color = primary);
    c.drawPath(
      outerDiamond,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.82)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.85,
    );

    final upperFacet = Path()
      ..moveTo(nodeX, nodeY - 4.4)
      ..lineTo(nodeX + 5.6, nodeY)
      ..lineTo(nodeX, nodeY - 0.5)
      ..lineTo(nodeX - 5.6, nodeY)
      ..close();
    c.drawPath(
      upperFacet,
      Paint()..color = Color.lerp(accent, Colors.white, 0.45)!,
    );
    c.drawCircle(
      Offset(nodeX - 1.2, nodeY - 1.3),
      1.1,
      Paint()..color = Colors.white,
    );

    final pic = rec.endRecording();
    _ornamentPictures[slot] = pic;
    return pic;
  }

  @override
  Widget build(BuildContext context) {
    final primary = AppConfig.factionPrimaryColor(faction);
    final ornamentHeight = showOrnament ? (fontSize >= 24 ? 11.0 : 8.0) : 0.0;
    final ornamentWidth = centered
        ? (fontSize * 14.5).clamp(210.0, 520.0)
        : (fontSize * 15.0).clamp(170.0, 340.0);

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment:
          centered ? CrossAxisAlignment.center : CrossAxisAlignment.start,
      children: [
        Stack(
          alignment: centered ? Alignment.center : Alignment.centerLeft,
          clipBehavior: Clip.none,
          children: [
            Positioned.fill(
              child: CustomPaint(
                painter: _TerraVeinWordmarkCoronaPainter(
                  faction: faction,
                  centered: centered,
                ),
              ),
            ),
            ShaderMask(
              blendMode: BlendMode.modulate,
              shaderCallback: (bounds) =>
                  resolveMetallicPrismaticShader(faction, bounds),
              child: Text(
                canonicalTitle,
                maxLines: maxLines,
                overflow:
                    maxLines == 1 ? TextOverflow.ellipsis : TextOverflow.clip,
                textAlign: centered ? TextAlign.center : TextAlign.start,
                style: TextStyle(
                  fontFamily: AppConfig.fontDisplay,
                  fontFamilyFallback: AppConfig.fontFallbacks,
                  fontSize: fontSize,
                  fontWeight: FontWeight.w900,
                  letterSpacing: letterSpacing,
                  height: 1.24,
                  color: Colors.white,
                  shadows: <Shadow>[
                    const Shadow(
                      color: Color(0xF5020813),
                      offset: Offset(0, 1.9),
                      blurRadius: 0.5,
                    ),
                    Shadow(
                      color: Color.lerp(const Color(0xE0030B17), primary, 0.22)!,
                      offset: const Offset(0, 3.1),
                      blurRadius: 1.8,
                    ),
                    Shadow(
                      color: Colors.white.withValues(alpha: 0.34),
                      blurRadius: fontSize >= 24 ? 14.0 : 8.0,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        if (showOrnament) ...[
          SizedBox(height: fontSize >= 24 ? 3.0 : 1.5),
          SizedBox(
            width: ornamentWidth,
            height: ornamentHeight,
            child: CustomPaint(
              painter: _TerraVeinWordmarkOrnamentPainter(
                faction: faction,
                centered: centered,
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _CachedWordmarkShader {
  final int wBucket;
  final int hBucket;
  final Shader shader;

  const _CachedWordmarkShader({
    required this.wBucket,
    required this.hBucket,
    required this.shader,
  });
}

class _TerraVeinWordmarkCoronaPainter extends CustomPainter {
  final FactionId faction;
  final bool centered;

  const _TerraVeinWordmarkCoronaPainter({
    required this.faction,
    required this.centered,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 0 || size.height <= 0) return;
    final pic = TerraVeinTitleWordmark.ensureBaseCoronaPicture(
      faction,
      centered: centered,
    );
    final sx = size.width / TerraVeinTitleWordmark._coronaRefW;
    final sy = size.height / TerraVeinTitleWordmark._coronaRefH;
    canvas.save();
    canvas.scale(sx, sy);
    canvas.drawPicture(pic);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _TerraVeinWordmarkCoronaPainter oldDelegate) {
    return oldDelegate.faction != faction || oldDelegate.centered != centered;
  }
}

class _TerraVeinWordmarkOrnamentPainter extends CustomPainter {
  final FactionId faction;
  final bool centered;

  const _TerraVeinWordmarkOrnamentPainter({
    required this.faction,
    required this.centered,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 0 || size.height <= 0) return;
    final pic = TerraVeinTitleWordmark.ensureOrnamentPicture(
      faction,
      centered: centered,
    );
    final sx = size.width / TerraVeinTitleWordmark._ornamentRefW;
    final sy = size.height / TerraVeinTitleWordmark._ornamentRefH;
    canvas.save();
    canvas.scale(sx, sy);
    canvas.drawPicture(pic);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _TerraVeinWordmarkOrnamentPainter oldDelegate) {
    return oldDelegate.faction != faction || oldDelegate.centered != centered;
  }
}
