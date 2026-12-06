import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:exofront_core/exofront_core.dart';
import 'package:flutter/material.dart';

import '../../config/app_config.dart';

/// Canonical Sci-Fi 3021 Tactical Vector Icon Identifiers.
enum TerraVeinIconKind {
  // 6 Sovereign Arsenal Categories
  uniquePower,
  mount3d,
  citadelReactor,
  bioTitanMonster,
  heavyTank,
  airSupremacyUltimate,

  // HUD Resources & Telemetry
  primordialMana,
  energyCrystal,
  troopSupply,
  voicePtBr,
  liveBroadcast,
  combatOpponent,
  eloTrophy,

  // 8 Mode Dock Modules
  chronicles3021,
  customSkirmish,
  multiplayer1v1,
  deterministicReplays,
  codexEntities,
  connectSovereign,
  mobileDownload,
  replayIntro,

  // Command & Camera Actions
  launchEngage,
  cameraFocus,
  resetClimax,
}

/// Strict `O(1)` 2-way associative hash cache indexed by 32-bit ARGB color.
/// Best/common case = 1 array read; worst case = 2 array reads, zero allocations.
class _IconColorHashCache {
  static const int _capacity = 16; // Power of 2
  static const int _mask = _capacity - 1;
  final List<int> keys = List<int>.filled(_capacity, -1, growable: false);
  final List<ui.Picture?> pics =
      List<ui.Picture?>.filled(_capacity, null, growable: false);
  int _victimToggle = 0;

  @pragma('vm:prefer-inline')
  static int _slotFor(int argb) {
    final h = ((argb & 0xFFFFFFFF) * 0x9E3779B1) & 0x7FFFFFFF;
    return (h >> 15) & _mask;
  }

  @pragma('vm:prefer-inline')
  ui.Picture? lookup(int colorArgb) {
    final key = colorArgb & 0xFFFFFFFF;
    final s0 = _slotFor(key);
    if (keys[s0] == key) return pics[s0];
    final s1 = (s0 + 1) & _mask;
    if (keys[s1] == key) return pics[s1];
    return null;
  }

  void store(int colorArgb, ui.Picture pic) {
    final key = colorArgb & 0xFFFFFFFF;
    final s0 = _slotFor(key);
    if (pics[s0] == null || keys[s0] == key) {
      keys[s0] = key;
      pics[s0] = pic;
      return;
    }
    final s1 = (s0 + 1) & _mask;
    if (pics[s1] == null || keys[s1] == key) {
      keys[s1] = key;
      pics[s1] = pic;
      return;
    }
    final target = (_victimToggle & 1) == 0 ? s0 : s1;
    _victimToggle ^= 1;
    keys[target] = key;
    pics[target] = pic;
  }
}

/// Strict `O(1)` 2-way associative hash table for collision-free integer keys (`< 2^53`).
class _PictureKeyHashTable {
  static const int _capacity = 64; // Power of 2
  static const int _mask = _capacity - 1;
  final List<int> keys = List<int>.filled(_capacity, -1, growable: false);
  final List<ui.Picture?> pics =
      List<ui.Picture?>.filled(_capacity, null, growable: false);
  int _victimToggle = 0;

  @pragma('vm:prefer-inline')
  static int _slotFor(int key) {
    final lo = key & 0x7FFFFFFF;
    final hi = (key ~/ 0x80000000) & 0x7FFFFFFF;
    final mixed = ((lo ^ (hi * 0x5BD1E995)) * 0x9E3779B1) & 0x7FFFFFFF;
    return (mixed >> 15) & _mask;
  }

  @pragma('vm:prefer-inline')
  ui.Picture? lookup(int key) {
    final s0 = _slotFor(key);
    if (keys[s0] == key) return pics[s0];
    final s1 = (s0 + 1) & _mask;
    if (keys[s1] == key) return pics[s1];
    return null;
  }

  void store(int key, ui.Picture pic) {
    final s0 = _slotFor(key);
    if (pics[s0] == null || keys[s0] == key) {
      keys[s0] = key;
      pics[s0] = pic;
      return;
    }
    final s1 = (s0 + 1) & _mask;
    if (pics[s1] == null || keys[s1] == key) {
      keys[s1] = key;
      pics[s1] = pic;
      return;
    }
    final target = (_victimToggle & 1) == 0 ? s0 : s1;
    _victimToggle ^= 1;
    keys[target] = key;
    pics[target] = pic;
  }
}

/// Bespoke Heraldic Vector Crest for each of the 6 Playable Sovereigns (+ Neutral Nexus).
///
/// Pre-recorded in canonical `64x64` vector space and cached in strict `O(1)` array slots
/// indexed by `faction.index * 2 + (highlighted ? 1 : 0)` with Zero-GC during `paint()`.
class SovereignCrestWidget extends StatelessWidget {
  static const double _refSize = 64.0;
  static final List<ui.Picture?> _crestPictures = List<ui.Picture?>.filled(
    FactionId.values.length * 2,
    null,
    growable: false,
  );
  static int _crestCacheHits = 0;
  static int get crestCacheHits => _crestCacheHits;

  final FactionId faction;
  final double size;
  final bool highlighted;

  const SovereignCrestWidget({
    super.key,
    required this.faction,
    this.size = 36.0,
    this.highlighted = false,
  });

  static ui.Picture ensureCrestPicture(
    FactionId faction, {
    required bool highlighted,
  }) {
    final slot = faction.index * 2 + (highlighted ? 1 : 0);
    final existing = _crestPictures[slot];
    if (existing != null) {
      _crestCacheHits++;
      return existing;
    }

    final primary = AppConfig.factionPrimaryColor(faction);
    final accent = AppConfig.factionAccentColor(faction);
    final rec = ui.PictureRecorder();
    final c = Canvas(rec, const Rect.fromLTWH(0, 0, _refSize, _refSize));

    // Chamfered heraldic obsidian-shield backdrop
    final shield = _octPath(
      const Rect.fromLTWH(3.0, 3.0, 58.0, 58.0),
      11.5,
    );
    final bgShader = RadialGradient(
      center: const Alignment(0.0, -0.25),
      radius: 0.92,
      colors: <Color>[
        Color.lerp(const Color(0xFF14283D), primary, highlighted ? 0.36 : 0.22)!,
        const Color(0xFF060E18),
      ],
    ).createShader(const Rect.fromLTWH(3.0, 3.0, 58.0, 58.0));
    c.drawPath(shield, Paint()..shader = bgShader);
    c.drawPath(
      shield,
      Paint()
        ..color = primary.withValues(alpha: highlighted ? 0.92 : 0.62)
        ..style = PaintingStyle.stroke
        ..strokeWidth = highlighted ? 2.2 : 1.6,
    );
    final innerShield = _octPath(
      const Rect.fromLTWH(6.8, 6.8, 50.4, 50.4),
      9.2,
    );
    c.drawPath(
      innerShield,
      Paint()
        ..color = accent.withValues(alpha: highlighted ? 0.42 : 0.24)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.9,
    );

    switch (faction) {
      case FactionId.solarHuman:
        _drawSolarHelioprismCrest(c, primary, accent);
      case FactionId.axiomMachine:
        _drawAxiomTesseractCrest(c, primary, accent);
      case FactionId.chromeCyborg:
        _drawChromeValkyrieCrest(c, primary, accent);
      case FactionId.astralAlien:
        _drawAstralTriskelionCrest(c, primary, accent);
      case FactionId.gaiaMonster:
        _drawGaiaDraconicCrest(c, primary, accent);
      case FactionId.phageVirus:
        _drawPhageCapsidCrest(c, primary, accent);
      case FactionId.neutral:
        _drawNeutralNexusCrest(c, primary, accent);
    }

    final pic = rec.endRecording();
    _crestPictures[slot] = pic;
    return pic;
  }

  // 0: Aurélio Vance — Coroa Helioprisma & Estrela Noosférica de 8 Pontas
  static void _drawSolarHelioprismCrest(Canvas c, Color primary, Color accent) {
    const center = Offset(32.0, 33.5);
    c.drawCircle(
      center,
      16.8,
      Paint()
        ..color = primary.withValues(alpha: 0.45)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );
    final crown = Path()
      ..moveTo(17.5, 21.0)
      ..lineTo(22.0, 12.5)
      ..lineTo(27.5, 18.0)
      ..lineTo(32.0, 9.5)
      ..lineTo(36.5, 18.0)
      ..lineTo(42.0, 12.5)
      ..lineTo(46.5, 21.0)
      ..close();
    c.drawPath(crown, Paint()..color = accent);
    c.drawPath(
      crown,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.80)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0,
    );

    final star = Path();
    for (var i = 0; i < 16; i++) {
      final r = i.isEven ? (i % 4 == 0 ? 19.5 : 14.5) : 6.2;
      final a = -math.pi * 0.5 + i * (math.pi / 8.0);
      final pt = Offset(center.dx + math.cos(a) * r, center.dy + math.sin(a) * r);
      if (i == 0) {
        star.moveTo(pt.dx, pt.dy);
      } else {
        star.lineTo(pt.dx, pt.dy);
      }
    }
    star.close();
    c.drawPath(star, Paint()..color = primary);
    c.drawPath(
      star,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.78)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0,
    );
    final core = Path()
      ..moveTo(32.0, 25.5)
      ..lineTo(39.0, 33.5)
      ..lineTo(32.0, 41.5)
      ..lineTo(25.0, 33.5)
      ..close();
    c.drawPath(core, Paint()..color = accent);
    c.drawCircle(center, 2.8, Paint()..color = Colors.white);
  }

  // 1: AXIOM-0 — Núcleo Hexa-Tesseract Isométrico
  static void _drawAxiomTesseractCrest(Canvas c, Color primary, Color accent) {
    const center = Offset(32.0, 32.0);
    c.save();
    c.translate(center.dx, center.dy);
    c.rotate(-0.42);
    c.drawOval(
      Rect.fromCenter(center: Offset.zero, width: 45.0, height: 15.5),
      Paint()
        ..color = accent.withValues(alpha: 0.68)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6,
    );
    c.restore();

    final outerHex = _regularPolygon(center, 18.5, 6, -math.pi * 0.5);
    c.drawPath(
      outerHex,
      Paint()..color = primary.withValues(alpha: 0.22),
    );
    c.drawPath(
      outerHex,
      Paint()
        ..color = primary
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0,
    );

    final innerHex = _regularPolygon(center, 9.8, 6, -math.pi * 0.5);
    c.drawPath(innerHex, Paint()..color = primary.withValues(alpha: 0.75));
    c.drawPath(
      innerHex,
      Paint()
        ..color = accent
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.3,
    );

    final strutPaint = Paint()
      ..color = accent.withValues(alpha: 0.85)
      ..strokeWidth = 1.35;
    for (var i = 0; i < 6; i++) {
      final a = -math.pi * 0.5 + i * (math.pi / 3.0);
      c.drawLine(
        Offset(center.dx + math.cos(a) * 9.8, center.dy + math.sin(a) * 9.8),
        Offset(center.dx + math.cos(a) * 18.5, center.dy + math.sin(a) * 18.5),
        strutPaint,
      );
    }
    c.drawCircle(center, 3.6, Paint()..color = Colors.white);
  }

  // 2: Valéria Kross — Insígnia Alada Cromo-Valquíria & Alabarda Termo-Cinética
  static void _drawChromeValkyrieCrest(Canvas c, Color primary, Color accent) {
    for (final dir in const <double>[-1.0, 1.0]) {
      final wingTop = Path()
        ..moveTo(32.0 + dir * 4.5, 26.0)
        ..lineTo(32.0 + dir * 22.5, 14.5)
        ..lineTo(32.0 + dir * 18.5, 24.5)
        ..lineTo(32.0 + dir * 5.0, 31.0)
        ..close();
      final wingMid = Path()
        ..moveTo(32.0 + dir * 4.5, 31.5)
        ..lineTo(32.0 + dir * 21.0, 26.5)
        ..lineTo(32.0 + dir * 16.0, 35.0)
        ..lineTo(32.0 + dir * 4.5, 37.5)
        ..close();
      final wingLow = Path()
        ..moveTo(32.0 + dir * 4.0, 38.0)
        ..lineTo(32.0 + dir * 14.5, 37.5)
        ..lineTo(32.0 + dir * 10.5, 45.0)
        ..lineTo(32.0 + dir * 3.5, 43.0)
        ..close();
      c.drawPath(wingTop, Paint()..color = primary);
      c.drawPath(wingMid, Paint()..color = accent);
      c.drawPath(wingLow, Paint()..color = primary.withValues(alpha: 0.85));
    }

    final halberd = Path()
      ..moveTo(32.0, 8.5)
      ..lineTo(37.5, 19.5)
      ..lineTo(34.0, 23.0)
      ..lineTo(34.0, 53.5)
      ..lineTo(32.0, 56.5)
      ..lineTo(30.0, 53.5)
      ..lineTo(30.0, 23.0)
      ..lineTo(26.5, 19.5)
      ..close();
    c.drawPath(halberd, Paint()..color = const Color(0xFFF8FAFC));
    c.drawPath(
      halberd,
      Paint()
        ..color = accent
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );
    c.drawCircle(const Offset(32.0, 20.5), 3.0, Paint()..color = accent);
  }

  // 3: Zha'Kael — Olho Quasar Triskelion de Veyr
  static void _drawAstralTriskelionCrest(Canvas c, Color primary, Color accent) {
    const center = Offset(32.0, 32.0);
    for (final rot in const <double>[0.58, -0.58]) {
      c.save();
      c.translate(center.dx, center.dy);
      c.rotate(rot);
      c.drawOval(
        Rect.fromCenter(center: Offset.zero, width: 44.0, height: 15.0),
        Paint()
          ..color = accent.withValues(alpha: 0.62)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.4,
      );
      c.restore();
    }

    for (var i = 0; i < 3; i++) {
      c.save();
      c.translate(center.dx, center.dy);
      c.rotate(i * (2.0 * math.pi / 3.0));
      final arm = Path()
        ..moveTo(0, -4.0)
        ..quadraticBezierTo(11.0, -14.0, 2.5, -21.5)
        ..quadraticBezierTo(16.5, -12.0, 5.5, 1.5)
        ..close();
      c.drawPath(arm, Paint()..color = primary);
      c.drawPath(
        arm,
        Paint()
          ..color = Colors.white.withValues(alpha: 0.65)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.85,
      );
      c.restore();
    }

    final eyeOuter = Path()
      ..moveTo(21.0, 32.0)
      ..quadraticBezierTo(32.0, 23.0, 43.0, 32.0)
      ..quadraticBezierTo(32.0, 41.0, 21.0, 32.0)
      ..close();
    c.drawPath(eyeOuter, Paint()..color = const Color(0xFF09081C));
    c.drawPath(
      eyeOuter,
      Paint()
        ..color = accent
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6,
    );
    final pupil = Path()
      ..moveTo(32.0, 25.5)
      ..lineTo(35.0, 32.0)
      ..lineTo(32.0, 38.5)
      ..lineTo(29.0, 32.0)
      ..close();
    c.drawPath(pupil, Paint()..color = Colors.white);
  }

  // 4: Krag'Mora — Brasão Dracônico Bio-Quitinoso & Veia Viva Esmeralda
  static void _drawGaiaDraconicCrest(Canvas c, Color primary, Color accent) {
    final horns = Path()
      ..moveTo(32.0, 17.5)
      ..lineTo(22.0, 9.5)
      ..lineTo(13.0, 13.0)
      ..lineTo(19.0, 24.5)
      ..lineTo(15.0, 33.5)
      ..lineTo(23.5, 46.5)
      ..lineTo(32.0, 54.0)
      ..lineTo(40.5, 46.5)
      ..lineTo(49.0, 33.5)
      ..lineTo(45.0, 24.5)
      ..lineTo(51.0, 13.0)
      ..lineTo(42.0, 9.5)
      ..close();
    c.drawPath(horns, Paint()..color = primary.withValues(alpha: 0.88));
    c.drawPath(
      horns,
      Paint()
        ..color = accent
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );

    final ridge = Path()
      ..moveTo(32.0, 15.0)
      ..lineTo(39.0, 26.0)
      ..lineTo(36.0, 44.5)
      ..lineTo(32.0, 50.5)
      ..lineTo(28.0, 44.5)
      ..lineTo(25.0, 26.0)
      ..close();
    c.drawPath(ridge, Paint()..color = const Color(0xFF072818));

    final leftEye = Path()
      ..moveTo(20.0, 29.0)
      ..lineTo(28.0, 32.5)
      ..lineTo(22.5, 34.5)
      ..close();
    final rightEye = Path()
      ..moveTo(44.0, 29.0)
      ..lineTo(36.0, 32.5)
      ..lineTo(41.5, 34.5)
      ..close();
    c.drawPath(leftEye, Paint()..color = const Color(0xFFFEF08A));
    c.drawPath(rightEye, Paint()..color = const Color(0xFFFEF08A));

    final vein = Path()
      ..moveTo(32.0, 18.0)
      ..lineTo(30.0, 28.0)
      ..lineTo(34.0, 36.5)
      ..lineTo(32.0, 48.0);
    c.drawPath(
      vein,
      Paint()
        ..color = accent
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2
        ..strokeCap = StrokeCap.round,
    );
  }

  // 5: Nyx-Phage — Capsídeo Icosaédrico Quântico & Dupla-Hélice Phage-Ω
  static void _drawPhageCapsidCrest(Canvas c, Color primary, Color accent) {
    const center = Offset(32.0, 32.0);
    final spikePaint = Paint()
      ..color = accent
      ..strokeWidth = 1.8
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < 6; i++) {
      final a = -math.pi * 0.5 + i * (math.pi / 3.0);
      final p0 = Offset(center.dx + math.cos(a) * 15.5, center.dy + math.sin(a) * 15.5);
      final p1 = Offset(center.dx + math.cos(a) * 21.5, center.dy + math.sin(a) * 21.5);
      c.drawLine(p0, p1, spikePaint);
      c.drawCircle(p1, 2.1, Paint()..color = primary);
    }

    final capsid = _regularPolygon(center, 15.5, 6, -math.pi * 0.5);
    c.drawPath(capsid, Paint()..color = primary.withValues(alpha: 0.28));
    c.drawPath(
      capsid,
      Paint()
        ..color = primary
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0,
    );
    final innerTri = _regularPolygon(center, 15.0, 3, -math.pi * 0.5);
    c.drawPath(
      innerTri,
      Paint()
        ..color = primary.withValues(alpha: 0.55)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0,
    );

    final strandA = Path()
      ..moveTo(25.5, 22.0)
      ..cubicTo(38.5, 27.0, 25.5, 37.0, 38.5, 42.0);
    final strandB = Path()
      ..moveTo(38.5, 22.0)
      ..cubicTo(25.5, 27.0, 38.5, 37.0, 25.5, 42.0);
    c.drawPath(
      strandA,
      Paint()
        ..color = accent
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0
        ..strokeCap = StrokeCap.round,
    );
    c.drawPath(
      strandB,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.7
        ..strokeCap = StrokeCap.round,
    );
  }

  static void _drawNeutralNexusCrest(Canvas c, Color primary, Color accent) {
    const center = Offset(32.0, 32.0);
    c.drawCircle(
      center,
      17.0,
      Paint()
        ..color = accent.withValues(alpha: 0.65)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6,
    );
    final crystal = Path()
      ..moveTo(32.0, 12.0)
      ..lineTo(44.0, 32.0)
      ..lineTo(32.0, 52.0)
      ..lineTo(20.0, 32.0)
      ..close();
    c.drawPath(crystal, Paint()..color = primary);
    c.drawCircle(center, 4.0, Paint()..color = const Color(0xFFFACC15));
  }

  static Path _regularPolygon(
    Offset center,
    double radius,
    int sides,
    double startAngle,
  ) {
    final p = Path();
    for (var i = 0; i < sides; i++) {
      final a = startAngle + i * (2.0 * math.pi / sides);
      final pt = Offset(
        center.dx + math.cos(a) * radius,
        center.dy + math.sin(a) * radius,
      );
      if (i == 0) {
        p.moveTo(pt.dx, pt.dy);
      } else {
        p.lineTo(pt.dx, pt.dy);
      }
    }
    p.close();
    return p;
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _SovereignCrestPainter(
          faction: faction,
          highlighted: highlighted,
        ),
      ),
    );
  }
}

class _SovereignCrestPainter extends CustomPainter {
  final FactionId faction;
  final bool highlighted;

  const _SovereignCrestPainter({
    required this.faction,
    required this.highlighted,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 0 || size.height <= 0) return;
    final pic = SovereignCrestWidget.ensureCrestPicture(
      faction,
      highlighted: highlighted,
    );
    final s = math.min(size.width, size.height) / SovereignCrestWidget._refSize;
    canvas.save();
    canvas.scale(s, s);
    canvas.drawPicture(pic);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _SovereignCrestPainter oldDelegate) {
    return oldDelegate.faction != faction ||
        oldDelegate.highlighted != highlighted;
  }
}

/// Crisp Geometric Sci-Fi 3021 Vector Icon (`O(1)` `ui.Picture` cached, Zero-GC).
class TerraVeinIcon extends StatelessWidget {
  static const double _refSize = 24.0;
  static final List<_IconColorHashCache> _slots = List<_IconColorHashCache>.generate(
    TerraVeinIconKind.values.length,
    (_) => _IconColorHashCache(),
    growable: false,
  );
  static int _iconCacheHits = 0;
  static int get iconCacheHits => _iconCacheHits;

  final TerraVeinIconKind kind;
  final double size;
  final Color color;

  const TerraVeinIcon({
    super.key,
    required this.kind,
    this.size = 16.0,
    this.color = AppConfig.cyanTactical,
  });

  static ui.Picture ensureIconPicture(TerraVeinIconKind kind, Color color) {
    final slot = _slots[kind.index];
    final argb = color.toARGB32();
    final cached = slot.lookup(argb);
    if (cached != null) {
      _iconCacheHits++;
      return cached;
    }

    final rec = ui.PictureRecorder();
    final c = Canvas(rec, const Rect.fromLTWH(0, 0, _refSize, _refSize));
    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.85
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final fill = Paint()
      ..color = color
      ..style = PaintingStyle.fill;
    final softFill = Paint()
      ..color = color.withValues(alpha: 0.24)
      ..style = PaintingStyle.fill;

    switch (kind) {
      case TerraVeinIconKind.uniquePower:
        c.drawPath(
          _octPath(const Rect.fromLTWH(2.5, 2.5, 19.0, 19.0), 4.5),
          softFill,
        );
        final bolt = Path()
          ..moveTo(13.5, 2.5)
          ..lineTo(6.5, 13.0)
          ..lineTo(11.8, 13.0)
          ..lineTo(10.2, 21.5)
          ..lineTo(17.8, 10.8)
          ..lineTo(12.5, 10.8)
          ..close();
        c.drawPath(bolt, fill);

      case TerraVeinIconKind.mount3d:
        final wing = Path()
          ..moveTo(3.0, 16.5)
          ..lineTo(7.5, 8.0)
          ..lineTo(13.5, 5.0)
          ..lineTo(20.5, 6.5)
          ..lineTo(16.8, 11.2)
          ..lineTo(21.0, 13.5)
          ..lineTo(13.5, 18.5)
          ..close();
        c.drawPath(wing, softFill);
        c.drawPath(wing, stroke);
        c.drawLine(const Offset(5.0, 19.5), const Offset(18.0, 19.5), stroke);

      case TerraVeinIconKind.citadelReactor:
        final base = Path()
          ..moveTo(3.0, 20.0)
          ..lineTo(3.0, 11.5)
          ..lineTo(7.0, 8.0)
          ..lineTo(7.0, 14.0)
          ..lineTo(17.0, 14.0)
          ..lineTo(17.0, 8.0)
          ..lineTo(21.0, 11.5)
          ..lineTo(21.0, 20.0)
          ..close();
        c.drawPath(base, softFill);
        c.drawPath(base, stroke);
        c.drawArc(
          const Rect.fromLTWH(8.2, 5.5, 7.6, 8.0),
          math.pi,
          math.pi,
          false,
          stroke,
        );
        c.drawCircle(const Offset(12.0, 4.2), 1.4, fill);

      case TerraVeinIconKind.bioTitanMonster:
        final titan = Path()
          ..moveTo(12.0, 4.0)
          ..lineTo(7.0, 9.0)
          ..lineTo(3.0, 5.5)
          ..lineTo(5.2, 14.5)
          ..lineTo(12.0, 20.5)
          ..lineTo(18.8, 14.5)
          ..lineTo(21.0, 5.5)
          ..lineTo(17.0, 9.0)
          ..close();
        c.drawPath(titan, softFill);
        c.drawPath(titan, stroke);
        c.drawCircle(const Offset(9.5, 13.0), 1.2, fill);
        c.drawCircle(const Offset(14.5, 13.0), 1.2, fill);

      case TerraVeinIconKind.heavyTank:
        final hull = _octPath(const Rect.fromLTWH(2.5, 13.0, 19.0, 6.5), 2.2);
        c.drawPath(hull, softFill);
        c.drawPath(hull, stroke);
        final turret = _octPath(const Rect.fromLTWH(6.5, 8.0, 9.5, 5.0), 1.6);
        c.drawPath(turret, stroke);
        c.drawLine(const Offset(16.0, 10.2), const Offset(22.0, 9.2), stroke);

      case TerraVeinIconKind.airSupremacyUltimate:
        final jet = Path()
          ..moveTo(12.0, 2.5)
          ..lineTo(20.5, 16.5)
          ..lineTo(14.2, 14.5)
          ..lineTo(12.0, 20.5)
          ..lineTo(9.8, 14.5)
          ..lineTo(3.5, 16.5)
          ..close();
        c.drawPath(jet, softFill);
        c.drawPath(jet, stroke);
        c.drawCircle(const Offset(12.0, 10.5), 1.6, fill);

      case TerraVeinIconKind.primordialMana:
        final conduit = Path()
          ..moveTo(12.0, 3.0)
          ..quadraticBezierTo(19.0, 11.0, 16.5, 16.5)
          ..arcToPoint(
            const Offset(7.5, 16.5),
            radius: const Radius.circular(5.2),
          )
          ..quadraticBezierTo(5.0, 11.0, 12.0, 3.0)
          ..close();
        c.drawPath(conduit, softFill);
        c.drawPath(conduit, stroke);
        c.drawCircle(const Offset(12.0, 14.5), 2.0, fill);

      case TerraVeinIconKind.energyCrystal:
        final crystal = Path()
          ..moveTo(12.0, 2.5)
          ..lineTo(18.5, 10.5)
          ..lineTo(12.0, 21.0)
          ..lineTo(5.5, 10.5)
          ..close();
        c.drawPath(crystal, softFill);
        c.drawPath(crystal, stroke);
        c.drawLine(const Offset(5.5, 10.5), const Offset(18.5, 10.5), stroke);
        c.drawLine(const Offset(12.0, 2.5), const Offset(12.0, 21.0), stroke);

      case TerraVeinIconKind.troopSupply:
        for (final dy in const <double>[6.0, 11.5, 17.0]) {
          final chev = Path()
            ..moveTo(5.5, dy + 3.0)
            ..lineTo(12.0, dy - 1.5)
            ..lineTo(18.5, dy + 3.0);
          c.drawPath(chev, stroke);
        }

      case TerraVeinIconKind.voicePtBr:
        c.drawLine(const Offset(4.0, 10.0), const Offset(4.0, 14.0), stroke);
        c.drawLine(const Offset(8.0, 7.0), const Offset(8.0, 17.0), stroke);
        c.drawLine(const Offset(12.0, 4.0), const Offset(12.0, 20.0), stroke);
        c.drawLine(const Offset(16.0, 7.5), const Offset(16.0, 16.5), stroke);
        c.drawLine(const Offset(20.0, 10.0), const Offset(20.0, 14.0), stroke);

      case TerraVeinIconKind.liveBroadcast:
        c.drawCircle(const Offset(12.0, 12.0), 2.4, fill);
        c.drawArc(
          const Rect.fromLTWH(6.0, 6.0, 12.0, 12.0),
          -math.pi * 0.75,
          math.pi * 0.5,
          false,
          stroke,
        );
        c.drawArc(
          const Rect.fromLTWH(6.0, 6.0, 12.0, 12.0),
          math.pi * 0.25,
          math.pi * 0.5,
          false,
          stroke,
        );
        c.drawArc(
          const Rect.fromLTWH(2.8, 2.8, 18.4, 18.4),
          -math.pi * 0.75,
          math.pi * 0.5,
          false,
          stroke,
        );
        c.drawArc(
          const Rect.fromLTWH(2.8, 2.8, 18.4, 18.4),
          math.pi * 0.25,
          math.pi * 0.5,
          false,
          stroke,
        );

      case TerraVeinIconKind.combatOpponent:
        c.drawLine(const Offset(4.5, 4.5), const Offset(19.5, 19.5), stroke);
        c.drawLine(const Offset(19.5, 4.5), const Offset(4.5, 19.5), stroke);
        c.drawLine(const Offset(5.5, 14.5), const Offset(9.5, 18.5), stroke);
        c.drawLine(const Offset(14.5, 18.5), const Offset(18.5, 14.5), stroke);

      case TerraVeinIconKind.eloTrophy:
        final cup = Path()
          ..moveTo(6.5, 4.5)
          ..lineTo(17.5, 4.5)
          ..lineTo(15.8, 12.5)
          ..quadraticBezierTo(12.0, 15.5, 8.2, 12.5)
          ..close();
        c.drawPath(cup, softFill);
        c.drawPath(cup, stroke);
        c.drawLine(const Offset(12.0, 14.2), const Offset(12.0, 19.5), stroke);
        c.drawLine(const Offset(8.0, 19.5), const Offset(16.0, 19.5), stroke);

      case TerraVeinIconKind.chronicles3021:
        final book = Path()
          ..moveTo(4.0, 5.5)
          ..lineTo(12.0, 7.5)
          ..lineTo(20.0, 5.5)
          ..lineTo(20.0, 18.5)
          ..lineTo(12.0, 20.5)
          ..lineTo(4.0, 18.5)
          ..close();
        c.drawPath(book, softFill);
        c.drawPath(book, stroke);
        c.drawLine(const Offset(12.0, 7.5), const Offset(12.0, 20.5), stroke);
        c.drawCircle(const Offset(12.0, 4.0), 1.4, fill);

      case TerraVeinIconKind.customSkirmish:
        c.drawLine(const Offset(4.0, 7.0), const Offset(20.0, 7.0), stroke);
        c.drawLine(const Offset(4.0, 12.0), const Offset(20.0, 12.0), stroke);
        c.drawLine(const Offset(4.0, 17.0), const Offset(20.0, 17.0), stroke);
        c.drawCircle(const Offset(9.0, 7.0), 2.1, fill);
        c.drawCircle(const Offset(15.5, 12.0), 2.1, fill);
        c.drawCircle(const Offset(10.5, 17.0), 2.1, fill);

      case TerraVeinIconKind.multiplayer1v1:
        c.drawCircle(const Offset(7.0, 12.0), 3.2, stroke);
        c.drawCircle(const Offset(17.0, 12.0), 3.2, stroke);
        c.drawArc(
          const Rect.fromLTWH(6.5, 5.0, 11.0, 14.0),
          -math.pi * 0.72,
          math.pi * 0.44,
          false,
          stroke,
        );
        c.drawArc(
          const Rect.fromLTWH(6.5, 5.0, 11.0, 14.0),
          math.pi * 0.28,
          math.pi * 0.44,
          false,
          stroke,
        );

      case TerraVeinIconKind.deterministicReplays:
        c.drawPath(
          _octPath(const Rect.fromLTWH(3.0, 4.0, 18.0, 16.0), 3.8),
          stroke,
        );
        final play = Path()
          ..moveTo(10.0, 8.2)
          ..lineTo(16.2, 12.0)
          ..lineTo(10.0, 15.8)
          ..close();
        c.drawPath(play, fill);

      case TerraVeinIconKind.codexEntities:
        final hex = SovereignCrestWidget._regularPolygon(
          const Offset(12.0, 12.0),
          8.8,
          6,
          -math.pi * 0.5,
        );
        c.drawPath(hex, softFill);
        c.drawPath(hex, stroke);
        c.drawLine(const Offset(12.0, 12.0), const Offset(12.0, 3.2), stroke);
        c.drawLine(const Offset(12.0, 12.0), const Offset(19.6, 16.4), stroke);
        c.drawLine(const Offset(12.0, 12.0), const Offset(4.4, 16.4), stroke);

      case TerraVeinIconKind.connectSovereign:
        final shield = Path()
          ..moveTo(12.0, 3.0)
          ..lineTo(19.5, 6.5)
          ..lineTo(18.2, 15.0)
          ..lineTo(12.0, 21.0)
          ..lineTo(5.8, 15.0)
          ..lineTo(4.5, 6.5)
          ..close();
        c.drawPath(shield, softFill);
        c.drawPath(shield, stroke);
        c.drawLine(const Offset(8.5, 10.8), const Offset(15.5, 10.8), stroke);
        c.drawCircle(const Offset(12.0, 14.8), 1.6, fill);

      case TerraVeinIconKind.mobileDownload:
        c.drawRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(6.5, 2.8, 11.0, 18.4),
            const Radius.circular(2.4),
          ),
          stroke,
        );
        c.drawLine(const Offset(12.0, 7.0), const Offset(12.0, 14.5), stroke);
        c.drawLine(const Offset(9.2, 12.0), const Offset(12.0, 14.8), stroke);
        c.drawLine(const Offset(14.8, 12.0), const Offset(12.0, 14.8), stroke);

      case TerraVeinIconKind.replayIntro:
        c.drawCircle(const Offset(12.0, 12.0), 8.2, stroke);
        c.drawOval(
          const Rect.fromLTWH(3.8, 9.0, 16.4, 6.0),
          stroke,
        );
        c.drawCircle(const Offset(17.5, 6.5), 1.7, fill);

      case TerraVeinIconKind.launchEngage:
        final spear = Path()
          ..moveTo(21.0, 12.0)
          ..lineTo(6.0, 4.2)
          ..lineTo(9.8, 12.0)
          ..lineTo(6.0, 19.8)
          ..close();
        c.drawPath(spear, fill);
        c.drawLine(const Offset(2.5, 12.0), const Offset(7.5, 12.0), stroke);

      case TerraVeinIconKind.cameraFocus:
        for (final (sx, sy) in const <(double, double)>[
          (1.0, 1.0),
          (-1.0, 1.0),
          (1.0, -1.0),
          (-1.0, -1.0),
        ]) {
          final bx = 12.0 + sx * 8.0;
          final by = 12.0 + sy * 8.0;
          c.drawLine(Offset(bx, by), Offset(bx - sx * 4.2, by), stroke);
          c.drawLine(Offset(bx, by), Offset(bx, by - sy * 4.2), stroke);
        }
        c.drawCircle(const Offset(12.0, 12.0), 2.2, fill);

      case TerraVeinIconKind.resetClimax:
        c.drawArc(
          const Rect.fromLTWH(4.2, 4.2, 15.6, 15.6),
          -math.pi * 0.35,
          math.pi * 1.55,
          false,
          stroke,
        );
        final arrow = Path()
          ..moveTo(15.2, 3.2)
          ..lineTo(19.5, 5.8)
          ..lineTo(15.0, 8.2)
          ..close();
        c.drawPath(arrow, fill);
    }

    final pic = rec.endRecording();
    slot.store(argb, pic);
    return pic;
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _TerraVeinIconPainter(kind: kind, color: color),
      ),
    );
  }
}

class _TerraVeinIconPainter extends CustomPainter {
  final TerraVeinIconKind kind;
  final Color color;

  const _TerraVeinIconPainter({required this.kind, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 0 || size.height <= 0) return;
    final pic = TerraVeinIcon.ensureIconPicture(kind, color);
    final s = math.min(size.width, size.height) / TerraVeinIcon._refSize;
    canvas.save();
    canvas.scale(s, s);
    canvas.drawPicture(pic);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _TerraVeinIconPainter oldDelegate) {
    return oldDelegate.kind != kind || oldDelegate.color != color;
  }
}

/// Structured Chamfered Micro-Frame (`24x24` / `28x28`) housing a `TerraVeinIcon` (`O(1)` cached).
class TacticalIconBox extends StatelessWidget {
  static const double _refBoxSize = 28.0;
  static final _IconColorHashCache _frameCache = _IconColorHashCache();
  static int _frameCacheHits = 0;
  static int get frameCacheHits => _frameCacheHits;

  final TerraVeinIconKind kind;
  final Color color;
  final double boxSize;
  final double iconSize;

  const TacticalIconBox({
    super.key,
    required this.kind,
    required this.color,
    this.boxSize = 28.0,
    this.iconSize = 15.5,
  });

  static ui.Picture ensureFramePicture(Color color) {
    final argb = color.toARGB32();
    final cached = _frameCache.lookup(argb);
    if (cached != null) {
      _frameCacheHits++;
      return cached;
    }

    final rec = ui.PictureRecorder();
    final c = Canvas(rec, const Rect.fromLTWH(0, 0, _refBoxSize, _refBoxSize));
    final path = _octPath(const Rect.fromLTWH(1.0, 1.0, 26.0, 26.0), 5.2);
    c.drawPath(
      path,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[
            color.withValues(alpha: 0.24),
            const Color(0xCC06101D),
          ],
        ).createShader(const Rect.fromLTWH(1.0, 1.0, 26.0, 26.0)),
    );
    c.drawPath(
      path,
      Paint()
        ..color = color.withValues(alpha: 0.72)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );
    c.drawLine(
      const Offset(7.5, 1.2),
      const Offset(20.5, 1.2),
      Paint()
        ..color = Colors.white.withValues(alpha: 0.55)
        ..strokeWidth = 1.1,
    );

    final pic = rec.endRecording();
    _frameCache.store(argb, pic);
    return pic;
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: boxSize,
      height: boxSize,
      child: CustomPaint(
        painter: _TacticalIconBoxFramePainter(color: color),
        child: Center(
          child: TerraVeinIcon(
            kind: kind,
            size: iconSize,
            color: color,
          ),
        ),
      ),
    );
  }
}

class _TacticalIconBoxFramePainter extends CustomPainter {
  final Color color;

  const _TacticalIconBoxFramePainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 0 || size.height <= 0) return;
    final pic = TacticalIconBox.ensureFramePicture(color);
    final s = math.min(size.width, size.height) / TacticalIconBox._refBoxSize;
    canvas.save();
    canvas.scale(s, s);
    canvas.drawPicture(pic);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _TacticalIconBoxFramePainter oldDelegate) {
    return oldDelegate.color != color;
  }
}

/// Octagonal `45°`-Chamfered Sci-Fi Holographic Console (`O(1)` `ui.Picture` cached, Zero-GC).
///
/// Uses an injective 39-bit positional integer key (`< 2^53`, zero collisions on VM, Wasm & JS)
/// backed by a 64-slot 2-way associative `O(1)` hash table.
class ChamferedHoloContainer extends StatelessWidget {
  static final _PictureKeyHashTable _cache = _PictureKeyHashTable();
  static int _consoleCacheHits = 0;
  static int get consoleCacheHits => _consoleCacheHits;

  final FactionId faction;
  final Widget child;
  final EdgeInsetsGeometry padding;
  final double chamfer;
  final double fillAlpha;
  final bool elevatedGlow;

  const ChamferedHoloContainer({
    super.key,
    required this.faction,
    required this.child,
    this.padding = const EdgeInsets.all(14),
    this.chamfer = 14.0,
    this.fillAlpha = 0.80,
    this.elevatedGlow = true,
  });

  /// Collision-free 39-bit mixed-radix positional key (`< 2^53` safe integer everywhere):
  /// `wQ` [0..4095], `hQ` [0..4095], `faction` [0..7], `cQ` [0..63], `aQ` [0..31], `glow` [0..1].
  @pragma('vm:prefer-inline')
  static int packConsoleKey({
    required int wQ,
    required int hQ,
    required FactionId faction,
    required int cQ,
    required int aQ,
    required bool elevatedGlow,
  }) {
    return ((((((wQ * 4096 + hQ) * 8 + faction.index) * 64 + cQ) * 32 + aQ) * 2) +
        (elevatedGlow ? 1 : 0));
  }

  static ui.Picture ensureConsolePicture({
    required Size size,
    required FactionId faction,
    required double chamfer,
    required double fillAlpha,
    required bool elevatedGlow,
  }) {
    final wQ = size.width.round().clamp(16, 4095);
    final hQ = size.height.round().clamp(16, 4095);
    final cQ = chamfer.round().clamp(2, 63);
    final aQ = (fillAlpha * 20).round().clamp(1, 31);
    final key = packConsoleKey(
      wQ: wQ,
      hQ: hQ,
      faction: faction,
      cQ: cQ,
      aQ: aQ,
      elevatedGlow: elevatedGlow,
    );

    final hit = _cache.lookup(key);
    if (hit != null) {
      _consoleCacheHits++;
      return hit;
    }

    final w = wQ.toDouble();
    final h = hQ.toDouble();
    final qAlpha = (aQ / 20.0).clamp(0.05, 0.96);
    final primary = AppConfig.factionPrimaryColor(faction);
    final accent = AppConfig.factionAccentColor(faction);
    final rect = Rect.fromLTWH(0, 0, w, h);
    final rec = ui.PictureRecorder();
    final c = Canvas(rec, Rect.fromLTWH(-18, -18, w + 36, h + 36));

    final cut = math.min(cQ.toDouble(), math.min(w, h) * 0.28);
    final outer = _octPath(rect, cut);

    if (elevatedGlow) {
      c.drawPath(
        outer,
        Paint()
          ..color = Colors.black.withValues(alpha: 0.52)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12.0),
      );
      c.drawPath(
        outer,
        Paint()
          ..color = primary.withValues(alpha: 0.18)
          ..maskFilter = const MaskFilter.blur(BlurStyle.outer, 10.0),
      );
    }

    // Multi-layer translucent obsidian glass subtly tinted by active Sovereign
    final glassShader = LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: <Color>[
        Color.lerp(const Color(0xFF0A1829), primary, 0.15)!
            .withValues(alpha: qAlpha),
        const Color(0xFF06101D)
            .withValues(alpha: (qAlpha + 0.03).clamp(0.0, 0.94)),
        Color.lerp(const Color(0xFF050B14), accent, 0.08)!
            .withValues(alpha: (qAlpha + 0.04).clamp(0.0, 0.95)),
      ],
      stops: const <double>[0.0, 0.54, 1.0],
    ).createShader(rect);
    c.drawPath(outer, Paint()..shader = glassShader);

    // Subtle upper holo-sheen band
    final sheenRect = Rect.fromLTWH(0, 0, w, math.min(h * 0.36, 68.0));
    c.save();
    c.clipPath(outer);
    c.drawRect(
      sheenRect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: <Color>[
            primary.withValues(alpha: 0.13),
            primary.withValues(alpha: 0.0),
          ],
        ).createShader(sheenRect),
    );
    c.restore();

    // Outer primary luminous border + inset double hairline border
    c.drawPath(
      outer,
      Paint()
        ..color = primary.withValues(alpha: 0.68)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4,
    );
    if (w > 24 && h > 24) {
      final inner = _octPath(
        rect.deflate(3.5),
        math.max(2.0, cut - 2.5),
      );
      c.drawPath(
        inner,
        Paint()
          ..color = accent.withValues(alpha: 0.24)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.85,
      );
    }

    // Top Specular Light Fillet
    final specMargin = cut + math.min(28.0, w * 0.08);
    if (w > specMargin * 2 + 16.0) {
      final specRect = Rect.fromLTWH(specMargin, 0.0, w - specMargin * 2, 2.2);
      c.drawLine(
        Offset(specMargin, 0.8),
        Offset(w - specMargin, 0.8),
        Paint()
          ..shader = LinearGradient(
            colors: <Color>[
              primary.withValues(alpha: 0.0),
              Color.lerp(primary, Colors.white, 0.65)!,
              accent,
              Color.lerp(primary, Colors.white, 0.65)!,
              primary.withValues(alpha: 0.0),
            ],
            stops: const <double>[0.0, 0.28, 0.50, 0.72, 1.0],
          ).createShader(specRect)
          ..strokeWidth = 2.0
          ..strokeCap = StrokeCap.round,
      );
    }

    // Precision 45° Corner HUD Brackets
    final bracketPaint = Paint()
      ..color = Color.lerp(primary, accent, 0.45)!.withValues(alpha: 0.92)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.1
      ..strokeCap = StrokeCap.square;
    final arm = math.min(12.0, w * 0.05);
    c.drawPath(
      Path()
        ..moveTo(0.7, cut + arm)
        ..lineTo(0.7, cut)
        ..lineTo(cut, 0.7)
        ..lineTo(cut + arm, 0.7),
      bracketPaint,
    );
    c.drawPath(
      Path()
        ..moveTo(w - cut - arm, 0.7)
        ..lineTo(w - cut, 0.7)
        ..lineTo(w - 0.7, cut)
        ..lineTo(w - 0.7, cut + arm),
      bracketPaint,
    );
    c.drawPath(
      Path()
        ..moveTo(0.7, h - cut - arm)
        ..lineTo(0.7, h - cut)
        ..lineTo(cut, h - 0.7)
        ..lineTo(cut + arm, h - 0.7),
      bracketPaint,
    );
    c.drawPath(
      Path()
        ..moveTo(w - cut - arm, h - 0.7)
        ..lineTo(w - cut, h - 0.7)
        ..lineTo(w - 0.7, h - cut)
        ..lineTo(w - 0.7, h - cut - arm),
      bracketPaint,
    );

    final pic = rec.endRecording();
    _cache.store(key, pic);
    return pic;
  }

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _ChamferedHoloPainter(
        faction: faction,
        chamfer: chamfer,
        fillAlpha: fillAlpha,
        elevatedGlow: elevatedGlow,
      ),
      child: Padding(
        padding: padding,
        child: child,
      ),
    );
  }
}

class _ChamferedHoloPainter extends CustomPainter {
  final FactionId faction;
  final double chamfer;
  final double fillAlpha;
  final bool elevatedGlow;

  const _ChamferedHoloPainter({
    required this.faction,
    required this.chamfer,
    required this.fillAlpha,
    required this.elevatedGlow,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 2 || size.height <= 2) return;
    final wQ = size.width.round().clamp(16, 4095);
    final hQ = size.height.round().clamp(16, 4095);
    final pic = ChamferedHoloContainer.ensureConsolePicture(
      size: size,
      faction: faction,
      chamfer: chamfer,
      fillAlpha: fillAlpha,
      elevatedGlow: elevatedGlow,
    );
    final sx = size.width / wQ;
    final sy = size.height / hQ;
    if ((sx - 1.0).abs() <= 0.002 && (sy - 1.0).abs() <= 0.002) {
      canvas.drawPicture(pic);
    } else {
      canvas.save();
      canvas.scale(sx, sy);
      canvas.drawPicture(pic);
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _ChamferedHoloPainter oldDelegate) {
    return oldDelegate.faction != faction ||
        oldDelegate.chamfer != chamfer ||
        oldDelegate.fillAlpha != fillAlpha ||
        oldDelegate.elevatedGlow != elevatedGlow;
  }
}

/// Subtle luminous horizontal gradient divider for holographic console sections.
class HoloGradientDivider extends StatelessWidget {
  final Color color;
  final double height;

  const HoloGradientDivider({
    super.key,
    required this.color,
    this.height = 1.0,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: <Color>[
            color.withValues(alpha: 0.04),
            color.withValues(alpha: 0.48),
            Colors.white.withValues(alpha: 0.32),
            color.withValues(alpha: 0.48),
            color.withValues(alpha: 0.04),
          ],
          stops: const <double>[0.0, 0.25, 0.50, 0.75, 1.0],
        ),
      ),
    );
  }
}

/// Cohesive Chamfered Holographic Tactical Button (`O(1)` `ui.Picture` cached, Zero-GC).
class ChamferedTacticalButton extends StatelessWidget {
  static final _PictureKeyHashTable _buttonCache = _PictureKeyHashTable();
  static int _buttonCacheHits = 0;
  static int get buttonCacheHits => _buttonCacheHits;

  final TerraVeinIconKind icon;
  final String label;
  final VoidCallback onPressed;
  final Color accentColor;
  final bool highlighted;
  final bool compact;

  const ChamferedTacticalButton({
    super.key,
    required this.icon,
    required this.label,
    required this.onPressed,
    this.accentColor = AppConfig.cyanTactical,
    this.highlighted = false,
    this.compact = false,
  });

  static ui.Picture ensureButtonPicture({
    required Size size,
    required Color accentColor,
    required bool highlighted,
    required double chamfer,
  }) {
    final wQ = size.width.round().clamp(16, 1023);
    final hQ = size.height.round().clamp(12, 255);
    final cQ = (chamfer * 2.0).round().clamp(2, 63);
    // 24-bit RGB + highlighted (1 bit) + cQ (6 bits) + hQ (8 bits) + wQ (10 bits) = 49 bits (< 2^53 safe int!)
    final rgb24 = accentColor.toARGB32() & 0xFFFFFF;
    final key = (((((wQ * 256 + hQ) * 64 + cQ) * 2 + (highlighted ? 1 : 0)) *
            0x1000000) +
        rgb24);

    final hit = _buttonCache.lookup(key);
    if (hit != null) {
      _buttonCacheHits++;
      return hit;
    }

    final w = wQ.toDouble();
    final h = hQ.toDouble();
    final cut = cQ * 0.5;
    final rect = Rect.fromLTWH(0, 0, w, h);
    final rec = ui.PictureRecorder();
    final canvas = Canvas(rec, rect);
    final path = _octPath(rect.deflate(0.6), cut);

    final bgShader = LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: highlighted
          ? <Color>[
              accentColor.withValues(alpha: 0.28),
              const Color(0xEB0A1829),
              accentColor.withValues(alpha: 0.14),
            ]
          : <Color>[
              const Color(0xE00B1828),
              const Color(0xEA060E19),
            ],
    ).createShader(rect);

    canvas.drawPath(path, Paint()..shader = bgShader);
    canvas.drawPath(
      path,
      Paint()
        ..color = accentColor.withValues(alpha: highlighted ? 0.85 : 0.38)
        ..style = PaintingStyle.stroke
        ..strokeWidth = highlighted ? 1.35 : 1.0,
    );

    if (highlighted && w > cut * 2 + 12) {
      canvas.drawLine(
        Offset(cut + 4.0, 1.0),
        Offset(w - cut - 4.0, 1.0),
        Paint()
          ..color = Color.lerp(accentColor, Colors.white, 0.55)!
          ..strokeWidth = 1.4,
      );
    }

    final pic = rec.endRecording();
    _buttonCache.store(key, pic);
    return pic;
  }

  @override
  Widget build(BuildContext context) {
    final cut = compact ? 6.5 : 8.0;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onPressed,
        customBorder: _ChamferedShapeBorder(chamfer: cut),
        child: CustomPaint(
          painter: _ChamferedButtonPainter(
            accentColor: accentColor,
            highlighted: highlighted,
            chamfer: cut,
          ),
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: compact ? 9.5 : 12.5,
              vertical: compact ? 5.5 : 7.5,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                TerraVeinIcon(
                  kind: icon,
                  size: compact ? 14.0 : 15.5,
                  color: highlighted
                      ? Color.lerp(accentColor, Colors.white, 0.28)!
                      : accentColor,
                ),
                SizedBox(width: compact ? 5.5 : 7.0),
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppConfig.uiStyle(
                      fontSize: compact ? 12.0 : 13.2,
                      fontWeight:
                          highlighted ? FontWeight.w700 : FontWeight.w600,
                      letterSpacing: 0.50,
                      height: 1.2,
                      color: highlighted
                          ? AppConfig.textPrimary
                          : const Color(0xFFDCE7F5),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ChamferedButtonPainter extends CustomPainter {
  final Color accentColor;
  final bool highlighted;
  final double chamfer;

  const _ChamferedButtonPainter({
    required this.accentColor,
    required this.highlighted,
    required this.chamfer,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 2 || size.height <= 2) return;
    final wQ = size.width.round().clamp(16, 1023);
    final hQ = size.height.round().clamp(12, 255);
    final pic = ChamferedTacticalButton.ensureButtonPicture(
      size: size,
      accentColor: accentColor,
      highlighted: highlighted,
      chamfer: chamfer,
    );
    final sx = size.width / wQ;
    final sy = size.height / hQ;
    if ((sx - 1.0).abs() <= 0.005 && (sy - 1.0).abs() <= 0.005) {
      canvas.drawPicture(pic);
    } else {
      canvas.save();
      canvas.scale(sx, sy);
      canvas.drawPicture(pic);
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _ChamferedButtonPainter oldDelegate) {
    return oldDelegate.accentColor != accentColor ||
        oldDelegate.highlighted != highlighted ||
        oldDelegate.chamfer != chamfer;
  }
}

class _ChamferedShapeBorder extends OutlinedBorder {
  final double chamfer;

  const _ChamferedShapeBorder({required this.chamfer, super.side});

  @override
  OutlinedBorder copyWith({BorderSide? side}) =>
      _ChamferedShapeBorder(chamfer: chamfer, side: side ?? this.side);

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) =>
      _octPath(rect.deflate(side.width), math.max(1.0, chamfer - side.width));

  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) =>
      _octPath(rect, chamfer);

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {
    if (side.style == BorderStyle.none) return;
    canvas.drawPath(getOuterPath(rect), side.toPaint());
  }

  @override
  ShapeBorder scale(double t) =>
      _ChamferedShapeBorder(chamfer: chamfer * t, side: side.scale(t));
}

Path _octPath(Rect r, double c) {
  final cut = math.min(c, math.min(r.width, r.height) * 0.45);
  return Path()
    ..moveTo(r.left + cut, r.top)
    ..lineTo(r.right - cut, r.top)
    ..lineTo(r.right, r.top + cut)
    ..lineTo(r.right, r.bottom - cut)
    ..lineTo(r.right - cut, r.bottom)
    ..lineTo(r.left + cut, r.bottom)
    ..lineTo(r.left, r.bottom - cut)
    ..lineTo(r.left, r.top + cut)
    ..close();
}
