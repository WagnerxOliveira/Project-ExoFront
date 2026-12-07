import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:exofront_core/exofront_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';

import '../config/app_config.dart';
import '../game/render3d/render3d.dart';
import '../services/commander_service.dart';
import '../services/screen_orientation_service.dart';
import '../services/tactical_audio_service.dart';
import '../services/update_service.dart';
import 'main_menu_screen.dart';
import 'widgets/discrete_update_badge.dart';
import 'widgets/sovereign_live_backdrop.dart';
import 'widgets/terravein_icons.dart';
import 'widgets/terravein_title_wordmark.dart';

/// AAA Sci-Fi RTS Opening Sequence & Live Attract-Mode Title Screen for TERRAVEIN: SOVEREIGNS OF 3021.
class OpeningIntroScreen extends StatefulWidget {
  final GameCatalog catalog;
  final UpdateController updateController;
  final CommanderService commanderService;

  const OpeningIntroScreen({
    super.key,
    required this.catalog,
    required this.updateController,
    required this.commanderService,
  });

  @override
  State<OpeningIntroScreen> createState() => _OpeningIntroScreenState();
}

class _OpeningIntroScreenState extends State<OpeningIntroScreen>
    with SingleTickerProviderStateMixin {
  static const double _introDurationSec = 6.0;

  late final Ticker _ticker;
  final ValueNotifier<double> _timelineSec = ValueNotifier<double>(0.0);
  final FocusNode _focusNode = FocusNode();
  final TacticalAudioService _audio = TacticalAudioService();

  late final SovereignShowcaseController _attractShowcase;
  double _lastTickerSec = 0.0;
  double _timeOffsetSec = 0.0;
  int _currentPhaseBucket = 0;
  bool _checkedReducedMotion = false;
  bool _navigatingToMenu = false;

  @override
  void initState() {
    super.initState();
    ScreenOrientationService.instance.enforceLandscapeGameMode();
    _attractShowcase = SovereignShowcaseController(
      catalog: widget.catalog,
      initialFaction: FactionId.solarHuman,
    );

    _ticker = createTicker(_onTick)..start();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      widget.updateController.checkForUpdates();
      _audio.play(TacticalSfx.introTelemetry);
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_checkedReducedMotion) {
      _checkedReducedMotion = true;
      if (MediaQuery.disableAnimationsOf(context)) {
        _skipToStartStage();
      }
    }
  }

  void _onTick(Duration elapsed) {
    final rawSec = elapsed.inMicroseconds / 1000000.0;
    final dt = (rawSec - _lastTickerSec).clamp(0.0, 0.1);
    _lastTickerSec = rawSec;

    final effectiveSec = rawSec + _timeOffsetSec;
    _timelineSec.value = effectiveSec;

    if (effectiveSec >= 2.2) {
      _attractShowcase.advanceFrame(dt);
    }

    final nextBucket = _phaseBucketFor(effectiveSec);
    if (nextBucket != _currentPhaseBucket) {
      setState(() => _currentPhaseBucket = nextBucket);
    }
  }

  int _phaseBucketFor(double t) {
    if (t < 2.3) return 0;
    if (t < 4.5) return 1;
    if (t < _introDurationSec) return 2;
    return 3;
  }

  void _skipToStartStage() {
    if (_timelineSec.value >= _introDurationSec) return;
    _audio.play(TacticalSfx.orderAck);
    setState(() {
      _timeOffsetSec = _introDurationSec - _lastTickerSec + 0.05;
      _timelineSec.value = _introDurationSec + 0.05;
      _currentPhaseBucket = 3;
    });
  }

  Future<void> _handlePressStart() async {
    if (_navigatingToMenu) return;
    _navigatingToMenu = true;
    ScreenOrientationService.instance.enterBattleLandscapeFromGesture();
    _audio.play(TacticalSfx.startEngage);

    await Navigator.of(context).pushReplacement(
      PageRouteBuilder<void>(
        transitionDuration: const Duration(milliseconds: 420),
        pageBuilder: (_, _, _) => MainMenuScreen(
          catalog: widget.catalog,
          updateController: widget.updateController,
          commanderService: widget.commanderService,
        ),
        transitionsBuilder: (_, animation, _, child) {
          final curved = CurvedAnimation(
            parent: animation,
            curve: Curves.easeOutCubic,
          );
          return FadeTransition(
            opacity: curved,
            child: ScaleTransition(
              scale: Tween<double>(begin: 0.96, end: 1.0).animate(curved),
              child: child,
            ),
          );
        },
      ),
    );
  }

  KeyEventResult _handleKeyEvent(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;
    final key = event.logicalKey;
    if (key == LogicalKeyboardKey.escape ||
        key == LogicalKeyboardKey.enter ||
        key == LogicalKeyboardKey.numpadEnter ||
        key == LogicalKeyboardKey.space) {
      if (_currentPhaseBucket < 3) {
        _skipToStartStage();
      } else {
        _handlePressStart();
      }
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  void dispose() {
    _ticker.dispose();
    _attractShowcase.dispose();
    _timelineSec.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  String get _narrativeHeadline => switch (_currentPhaseBucket) {
        0 => 'ANO 3021 • PLANETA TERRA // CONVERGÊNCIA DAS TERRAVEINS',
        1 => 'VALE DA SINGULARIDADE VIVA • CORRENTES AZUL, VERDE E AMARELA',
        _ => 'A GUERRA DOS SEIS SOBERANOS // PROTOCOLO TERRAVEIN ATIVO',
      };

  String get _narrativeSubtitle => switch (_currentPhaseBucket) {
        0 =>
          'Sintonizando a malha sub-crustal de Mana Primordial e os Santuários de Cristal...',
        1 =>
          '"Humanos-IA, Máquinas, Ciborgues, Alienígenas, Monstros e Vírus colidem pelo trono da Terra."',
        _ =>
          'Plugue Cristais nas Veias, convoque Montarias e forje sua Arma Suprema exclusiva.',
      };

  @override
  Widget build(BuildContext context) {
    final screenSize = MediaQuery.sizeOf(context);
    final compactH = screenSize.height < 460;
    final isStartReady = _currentPhaseBucket >= 3;

    return Scaffold(
      backgroundColor: AppConfig.bgVoid,
      body: Focus(
        focusNode: _focusNode,
        autofocus: true,
        onKeyEvent: _handleKeyEvent,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: isStartReady ? null : _skipToStartStage,
          child: Stack(
            children: [
              Positioned.fill(
                child: RepaintBoundary(
                  child: CustomPaint(
                    painter: _TerraVeinOpeningPainter(
                      timelineSec: _timelineSec,
                      showcase: _attractShowcase,
                    ),
                  ),
                ),
              ),
              SafeArea(
                child: Stack(
                  children: [
                    Positioned(
                      top: compactH ? 8 : 14,
                      left: 14,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: AppConfig.bgPanel.withValues(alpha: 0.75),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: AppConfig.cyanTactical.withValues(alpha: 0.35),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 7,
                              height: 7,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: isStartReady
                                    ? AppConfig.emeraldOk
                                    : AppConfig.amberCore,
                              ),
                            ),
                            const SizedBox(width: 7),
                            Text(
                              isStartReady
                                  ? 'ATTRACT MODE AO VIVO • TERRA 3021'
                                  : 'UPLINK PLANETÁRIO // TERRA 3021',
                              style: AppConfig.monoStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 1.0,
                                color: AppConfig.textPrimary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    Positioned(
                      top: compactH ? 8 : 12,
                      right: 14,
                      child: isStartReady
                          ? DiscreteUpdateBadge(
                              controller: widget.updateController,
                            )
                          : TextButton.icon(
                              key: const Key('skip_intro_button'),
                              style: TextButton.styleFrom(
                                foregroundColor: AppConfig.textPrimary,
                                backgroundColor:
                                    AppConfig.bgPanel.withValues(alpha: 0.78),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 6,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(20),
                                  side: BorderSide(
                                    color: AppConfig.cyanTactical
                                        .withValues(alpha: 0.4),
                                  ),
                                ),
                              ),
                              onPressed: _skipToStartStage,
                              icon: const TerraVeinIcon(
                                kind: TerraVeinIconKind.launchEngage,
                                size: 14,
                                color: AppConfig.cyanTactical,
                              ),
                              label: Text(
                                'PULAR INTRO',
                                style: AppConfig.uiStyle(
                                  fontSize: 12.2,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 0.85,
                                  color: AppConfig.textPrimary,
                                ),
                              ),
                            ),
                    ),
                    if (_currentPhaseBucket == 0)
                      Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: compactH ? 78 : 98,
                              height: compactH ? 78 : 98,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(22),
                                boxShadow: [
                                  BoxShadow(
                                    color: AppConfig.cyanTactical
                                        .withValues(alpha: 0.35),
                                    blurRadius: 28,
                                  ),
                                ],
                              ),
                              clipBehavior: Clip.antiAlias,
                              child: Image.asset(
                                'assets/branding/terravein_crest_1024.png',
                                fit: BoxFit.cover,
                              ),
                            ),
                            const SizedBox(height: 12),
                            Text(
                              'TERRAVEIN NEXUS 3021',
                              style: AppConfig.displayStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 3.0,
                                color: AppConfig.cyanTactical,
                              ),
                            ),
                          ],
                        ),
                      ),
                    if (isStartReady)
                      Center(
                        child: SingleChildScrollView(
                          padding: EdgeInsets.symmetric(
                            horizontal: 20,
                            vertical: compactH ? 30 : 40,
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: compactH ? 70 : 106,
                                height: compactH ? 70 : 106,
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(
                                    compactH ? 16 : 24,
                                  ),
                                  border: Border.all(
                                    color: AppConfig.cyanTactical
                                        .withValues(alpha: 0.55),
                                    width: 1.5,
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: AppConfig.cyanTactical
                                          .withValues(alpha: 0.38),
                                      blurRadius: compactH ? 20 : 34,
                                    ),
                                  ],
                                ),
                                clipBehavior: Clip.antiAlias,
                                child: Image.asset(
                                  'assets/branding/terravein_crest_1024.png',
                                  fit: BoxFit.cover,
                                ),
                              ),
                              SizedBox(height: compactH ? 8 : 16),
                              TerraVeinTitleWordmark(
                                faction: FactionId.solarHuman,
                                fontSize: compactH ? 21.0 : 34.0,
                                letterSpacing: compactH ? 1.6 : 2.8,
                                centered: true,
                                maxLines: 2,
                              ),
                              const SizedBox(height: 6),
                              Text(
                                'TERRA • ANO 3021  •  6 CLASSES DE SOBERANOS CONSTRUTORES',
                                textAlign: TextAlign.center,
                                style: AppConfig.uiStyle(
                                  fontSize: compactH ? 11.5 : 14.0,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 1.8,
                                  color: AppConfig.amberCore,
                                ),
                              ),
                              SizedBox(height: compactH ? 14 : 24),
                              _PulsingStartButton(
                                key: const Key('exofront_start_button'),
                                timelineSec: _timelineSec,
                                compact: compactH,
                                onPressed: _handlePressStart,
                              ),
                              SizedBox(height: compactH ? 8 : 12),
                              Text(
                                'TOQUE EM START OU PRESSIONE [ENTER] PARA ESCOLHER SEU SOBERANO',
                                textAlign: TextAlign.center,
                                style: AppConfig.monoStyle(
                                  fontSize: compactH ? 9.5 : 11.0,
                                  letterSpacing: 1.1,
                                  color: AppConfig.textMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    if (!isStartReady)
                      Align(
                        alignment: Alignment.bottomCenter,
                        child: Padding(
                          padding: EdgeInsets.fromLTRB(
                            18,
                            0,
                            18,
                            compactH ? 10 : 20,
                          ),
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 680),
                            child: Container(
                              padding: EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: compactH ? 8 : 12,
                              ),
                              decoration: BoxDecoration(
                                color: AppConfig.bgVoid.withValues(alpha: 0.86),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: AppConfig.cyanTactical
                                      .withValues(alpha: 0.30),
                                ),
                              ),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    _narrativeHeadline,
                                    textAlign: TextAlign.center,
                                    style: AppConfig.monoStyle(
                                      fontSize: 11.0,
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: 1.3,
                                      color: AppConfig.amberCore,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    _narrativeSubtitle,
                                    textAlign: TextAlign.center,
                                    style: AppConfig.uiStyle(
                                      fontSize: compactH ? 13.0 : 14.6,
                                      fontWeight: FontWeight.w600,
                                      height: 1.38,
                                      color: AppConfig.textPrimary,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  ValueListenableBuilder<double>(
                                    valueListenable: _timelineSec,
                                    builder: (_, t, _) {
                                      return ClipRRect(
                                        borderRadius: BorderRadius.circular(4),
                                        child: LinearProgressIndicator(
                                          minHeight: 2.5,
                                          value: (t / _introDurationSec)
                                              .clamp(0.0, 1.0),
                                          backgroundColor: Colors.white10,
                                          color: AppConfig.emeraldOk,
                                        ),
                                      );
                                    },
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PulsingStartButton extends StatelessWidget {
  final ValueNotifier<double> timelineSec;
  final bool compact;
  final VoidCallback onPressed;

  const _PulsingStartButton({
    super.key,
    required this.timelineSec,
    required this.compact,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<double>(
      valueListenable: timelineSec,
      builder: (context, t, _) {
        final pulse = 0.5 + 0.5 * math.sin(t * 3.8);
        return InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onPressed,
          child: Container(
            width: compact ? 250 : 300,
            height: compact ? 50 : 60,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [
                  Color(0xFF00E5FF),
                  Color(0xFF10B981),
                ],
              ),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: Color.lerp(
                  const Color(0xFF67F3FF),
                  AppConfig.amberCore,
                  pulse * 0.65,
                )!,
                width: 2.0,
              ),
              boxShadow: [
                BoxShadow(
                  color: AppConfig.cyanTactical
                      .withValues(alpha: 0.30 + pulse * 0.35),
                  blurRadius: 16 + pulse * 14,
                  spreadRadius: pulse * 2.0,
                ),
              ],
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                TerraVeinIcon(
                  kind: TerraVeinIconKind.launchEngage,
                  size: compact ? 20 : 24,
                  color: const Color(0xFF03101C),
                ),
                const SizedBox(width: 10),
                Text(
                  'START',
                  style: AppConfig.displayStyle(
                    fontSize: compact ? 19 : 23,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 4.2,
                    color: const Color(0xFF03101C),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _StarSpec {
  final double x;
  final double y;
  final double speed;
  final int layer;

  const _StarSpec({
    required this.x,
    required this.y,
    required this.speed,
    required this.layer,
  });
}

class _TerraVeinOpeningPainter extends CustomPainter {
  final ValueNotifier<double> timelineSec;
  final SovereignShowcaseController showcase;

  final List<_StarSpec> _stars = <_StarSpec>[];
  final List<Offset> _farPts = <Offset>[];
  final List<Offset> _midPts = <Offset>[];
  final List<Offset> _nearPts = <Offset>[];

  final Paint _bgPaint = Paint()..color = const Color(0xFF040A12);
  final Paint _nebulaPaint = Paint();
  final Paint _farStarPaint = Paint()
    ..color = const Color(0x7094A3B8)
    ..strokeWidth = 1.4
    ..strokeCap = StrokeCap.round;
  final Paint _midStarPaint = Paint()
    ..color = const Color(0xBC67F3FF)
    ..strokeWidth = 2.1
    ..strokeCap = StrokeCap.round;
  final Paint _nearStarPaint = Paint()
    ..color = const Color(0xF5FFF8DC)
    ..strokeWidth = 2.9
    ..strokeCap = StrokeCap.round;
  final Paint _veinArcPaint = Paint()
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round;
  final Paint _planetSurfacePaint = Paint();
  final Paint _planetAtmoPaint = Paint();
  final Paint _planetTerminatorPaint = Paint();
  final Paint _continentPaint = Paint();
  final Paint _flarePaint = Paint();
  final Paint _vignettePaint = Paint();
  final Path _veinArcPath = Path();
  final Path _continentPath = Path();

  Size? _cachedBgSize;
  Shader? _cachedNebulaShader;
  Size? _cachedVignetteSize;
  int _cachedAlphaBucket = -1;
  Shader? _cachedVignetteShader;

  // Stylized spherical Earth 3021 continental landmass polygons `(latRad, lonRad)`
  static const List<List<(double, double)>> _continentsLatLon =
      <List<(double, double)>>[
    // Americas-inspired western landmass
    <(double, double)>[
      (0.72, -1.55),
      (0.54, -1.10),
      (0.24, -1.25),
      (0.05, -0.82),
      (-0.32, -0.68),
      (-0.72, -1.05),
      (-0.52, -1.35),
      (0.18, -1.62),
      (0.55, -1.85),
    ],
    // Afro-Eurasian landmass
    <(double, double)>[
      (0.78, 0.05),
      (0.84, 0.85),
      (0.60, 1.55),
      (0.18, 1.42),
      (0.14, 0.85),
      (-0.22, 0.62),
      (-0.56, 0.34),
      (-0.18, -0.08),
      (0.32, -0.18),
    ],
    // Pacific-Austral archipelagic landmass
    <(double, double)>[
      (-0.22, 1.98),
      (-0.18, 2.52),
      (-0.52, 2.65),
      (-0.62, 2.15),
    ],
  ];

  // 3 Global Sub-Crustal TerraVeins wrapping the 3D Earth (`(latBase, amp, freq, phase, color)`)
  static const List<(double, double, double, double, Color)> _globeVeins =
      <(double, double, double, double, Color)>[
    (0.18, 0.34, 1.8, 0.2, Color(0xFF00E5FF)), // Cyan Noosphere
    (-0.08, 0.30, 2.2, 1.7, Color(0xFF10B981)), // Emerald Biogenesis
    (-0.26, 0.28, 1.6, 3.4, Color(0xFFFACC15)), // Solar Matter
  ];

  _TerraVeinOpeningPainter({
    required this.timelineSec,
    required this.showcase,
  }) : super(repaint: timelineSec) {
    final rng = math.Random(3021);
    for (var i = 0; i < 240; i++) {
      _stars.add(
        _StarSpec(
          x: rng.nextDouble(),
          y: rng.nextDouble(),
          speed: 0.006 + rng.nextDouble() * 0.022,
          layer: i % 3,
        ),
      );
    }
  }

  @override
  void paint(Canvas canvas, Size size) {
    Iso3D.flushDeferredPictures();
    final t = timelineSec.value;
    canvas.drawRect(Offset.zero & size, _bgPaint);

    // 1. Deep-Space Nebula + 3-Layer Parallax Twinkling Starfield (Acts I & II)
    if (t < 4.7) {
      if (_cachedBgSize != size || _cachedNebulaShader == null) {
        _cachedBgSize = size;
        _cachedNebulaShader = RadialGradient(
          center: const Alignment(-0.28, -0.35),
          radius: 1.18,
          colors: const <Color>[
            Color(0x52124268),
            Color(0x362C1452),
            Color(0x220B3A2C),
            Color(0x00040A12),
          ],
          stops: const <double>[0.0, 0.38, 0.68, 1.0],
        ).createShader(Offset.zero & size);
      }
      _nebulaPaint.shader = _cachedNebulaShader;
      canvas.drawRect(Offset.zero & size, _nebulaPaint);

      _farPts.clear();
      _midPts.clear();
      _nearPts.clear();
      final warpBoost = t > 2.2 ? (1.0 + (t - 2.2) * 2.4) : 1.0;
      for (var i = 0; i < _stars.length; i++) {
        final s = _stars[i];
        var sx = (s.x - t * s.speed * warpBoost) % 1.0;
        if (sx < 0) sx += 1.0;
        final pt = Offset(sx * size.width, s.y * size.height);
        if (s.layer == 0) {
          _farPts.add(pt);
        } else if (s.layer == 1) {
          _midPts.add(pt);
        } else {
          _nearPts.add(pt);
        }
      }
      canvas.drawPoints(ui.PointMode.points, _farPts, _farStarPaint);
      canvas.drawPoints(ui.PointMode.points, _midPts, _midStarPaint);
      canvas.drawPoints(ui.PointMode.points, _nearPts, _nearStarPaint);
    }

    // 2. Act II & III Full-Bleed Live 3D Valley Panorama & Sovereign Clash (NO cramped dark box!)
    if (t >= 2.2) {
      final diveProgress = ((t - 2.2) / 2.2).clamp(0.0, 1.0);
      final smoothDive = Curves.easeOutCubic.transform(diveProgress);
      _paintFullScreenValleyAndClash(canvas, size, t, smoothDive);
    }

    // 3. Act I & II Transition: Rotating 3D Spherical Earth 3021 + Orbital Rings + Pulsing TerraVeins
    if (t < 3.4) {
      final diveFade = t < 2.2 ? 1.0 : (1.0 - ((t - 2.2) / 1.15).clamp(0.0, 1.0));
      final diveZoom = t < 2.2 ? 1.0 : (1.0 + math.pow((t - 2.2) / 1.15, 2.0) * 2.6);
      _paint3DEarthOrbitalGlobe(canvas, size, t, diveFade, diveZoom);
    }

    // 4. Act II Climax (`2.4s – 4.5s`): Descending 3D Primordial Crystal Lock-In & 6-Sovereign Convergence Shockwave!
    if (t >= 2.35 && t < 4.8) {
      _paintAct2CrystalConvergence(canvas, size, t);
    }

    // 5. Act III Cinematic Anamorphic Horizontal Lens Flare behind Title Wordmark
    if (t >= 4.4) {
      final flareAlpha = ((t - 4.4) / 1.2).clamp(0.0, 1.0) *
          (0.65 + 0.35 * math.sin(t * 2.6));
      final flareY = size.height * 0.44;
      final flareRect = Rect.fromCenter(
        center: Offset(size.width * 0.5, flareY),
        width: size.width * 0.86,
        height: 4.5,
      );
      _flarePaint.shader = LinearGradient(
        colors: <Color>[
          const Color(0x0000E5FF),
          Iso3D.withAlpha(const Color(0xFF00E5FF), 0.46 * flareAlpha),
          Iso3D.withAlpha(const Color(0xFFFEF08A), 0.72 * flareAlpha),
          Iso3D.withAlpha(const Color(0xFF10B981), 0.46 * flareAlpha),
          const Color(0x0010B981),
        ],
      ).createShader(flareRect);
      canvas.drawRect(flareRect, _flarePaint);
    }
  }

  void _paint3DEarthOrbitalGlobe(
    Canvas canvas,
    Size size,
    double t,
    double vis,
    double zoomMult,
  ) {
    if (vis <= 0.01) return;
    final enter = (t / 0.85).clamp(0.0, 1.0);
    final smoothEnter = Curves.easeOutCubic.transform(enter);
    final minDim = math.min(size.width, size.height);
    final planetR = minDim * (0.29 + smoothEnter * 0.08) * zoomMult;
    final center = Offset(
      size.width * 0.5,
      size.height * (0.56 - smoothEnter * 0.04),
    );
    final rotLon = t * 0.46 - 0.55;

    // A. Back half of tilted 3D orbital defense ring (`sin < 0`)
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(-0.24);
    final ringRect = Rect.fromCenter(
      center: Offset.zero,
      width: planetR * 2.95,
      height: planetR * 0.84,
    );
    Iso3D.strokeArc(
      canvas,
      ringRect,
      math.pi,
      math.pi,
      Iso3D.withAlpha(const Color(0xFF00E5FF), 0.38 * vis),
      2.2,
    );
    Iso3D.strokeArc(
      canvas,
      ringRect.deflate(10.0),
      math.pi * 1.08,
      math.pi * 0.84,
      Iso3D.withAlpha(const Color(0xFFFACC15), 0.30 * vis),
      1.2,
    );
    canvas.restore();

    // B. Outer Rayleigh Atmospheric Halo
    final atmoR = planetR * 1.28;
    _planetAtmoPaint.shader = RadialGradient(
      colors: <Color>[
        Iso3D.withAlpha(const Color(0xFF00E5FF), 0.45 * vis),
        Iso3D.withAlpha(const Color(0xFF10B981), 0.24 * vis),
        const Color(0x00000000),
      ],
      stops: const <double>[0.62, 0.82, 1.0],
    ).createShader(Rect.fromCircle(center: center, radius: atmoR));
    canvas.drawCircle(center, atmoR, _planetAtmoPaint);

    // C. Clipped 3D Planet Sphere: Deep Oceans -> Rotating Continents -> 3D TerraVeins -> Day/Night Terminator
    canvas.save();
    final sphereClip = Path()
      ..addOval(Rect.fromCircle(center: center, radius: planetR));
    canvas.clipPath(sphereClip);

    // Sunlit deep sapphire ocean base
    _planetSurfacePaint.shader = RadialGradient(
      center: const Alignment(-0.42, -0.45),
      radius: 1.15,
      colors: <Color>[
        Iso3D.withAlpha(const Color(0xFF0E6495), vis),
        Iso3D.withAlpha(const Color(0xFF082D4F), vis),
        Iso3D.withAlpha(const Color(0xFF030D1B), vis),
      ],
      stops: const <double>[0.0, 0.56, 1.0],
    ).createShader(Rect.fromCircle(center: center, radius: planetR));
    canvas.drawCircle(center, planetR, _planetSurfacePaint);

    // Rotating 3D Spherical Continents + Night-side Golden Habitat Lights
    for (var cIdx = 0; cIdx < _continentsLatLon.length; cIdx++) {
      final poly = _continentsLatLon[cIdx];
      _continentPath.reset();
      var visibleVerts = 0;
      for (var i = 0; i < poly.length; i++) {
        final lat = poly[i].$1;
        final lon = poly[i].$2 + rotLon;
        final cosLat = math.cos(lat);
        final x3 = cosLat * math.sin(lon);
        final y3 = -math.sin(lat);
        final z3 = cosLat * math.cos(lon);
        if (z3 > -0.15) visibleVerts++;
        final px = center.dx + x3 * planetR;
        final py = center.dy + y3 * planetR;
        if (i == 0) {
          _continentPath.moveTo(px, py);
        } else {
          _continentPath.lineTo(px, py);
        }
      }
      if (visibleVerts >= 3) {
        _continentPath.close();
        _continentPaint.color = Iso3D.withAlpha(
          cIdx == 1 ? const Color(0xFF1A6B46) : const Color(0xFF237A4B),
          0.86 * vis,
        );
        canvas.drawPath(_continentPath, _continentPaint);
        Iso3D.strokePath(
          canvas,
          _continentPath,
          Iso3D.withAlpha(const Color(0xFF4ADE80), 0.35 * vis),
          1.2,
          round: true,
        );
      }
    }

    // 3D Pulsing TerraVeins curving organically over the rotating sphere + Sanctuary Nodes!
    for (var vIdx = 0; vIdx < _globeVeins.length; vIdx++) {
      final (latBase, amp, freq, phase, col) = _globeVeins[vIdx];
      _veinArcPath.reset();
      var drawing = false;
      for (var step = 0; step <= 32; step++) {
        final lon = -math.pi * 0.48 + (step / 32.0) * math.pi * 0.96;
        final lat = (latBase + math.sin(lon * freq + phase + rotLon * 1.4) * amp)
            .clamp(-1.35, 1.35);
        final cosLat = math.cos(lat);
        final x3 = cosLat * math.sin(lon);
        final y3 = -math.sin(lat);
        final z3 = cosLat * math.cos(lon);
        if (z3 <= 0.05) {
          drawing = false;
          continue;
        }
        final px = center.dx + x3 * planetR;
        final py = center.dy + y3 * planetR;
        if (!drawing) {
          _veinArcPath.moveTo(px, py);
          drawing = true;
        } else {
          _veinArcPath.lineTo(px, py);
        }
      }
      _veinArcPaint
        ..color = Iso3D.withAlpha(col, 0.34 * vis)
        ..strokeWidth = 6.5;
      canvas.drawPath(_veinArcPath, _veinArcPaint);
      _veinArcPaint
        ..color = Iso3D.withAlpha(col, 0.92 * vis)
        ..strokeWidth = 2.1;
      canvas.drawPath(_veinArcPath, _veinArcPaint);

      // Traveling luminous energy pulse bead along each TerraVein
      final pulseT = (t * 0.55 + vIdx * 0.33) % 1.0;
      final pLon = -math.pi * 0.44 + pulseT * math.pi * 0.88;
      final pLat = (latBase + math.sin(pLon * freq + phase + rotLon * 1.4) * amp)
          .clamp(-1.35, 1.35);
      final pX = center.dx + math.cos(pLat) * math.sin(pLon) * planetR;
      final pY = center.dy - math.sin(pLat) * planetR;
      Iso3D.fillCircle(canvas, Offset(pX, pY), 6.2, Iso3D.withAlpha(col, 0.45 * vis));
      Iso3D.fillCircle(canvas, Offset(pX, pY), 2.8, Iso3D.withAlpha(Colors.white, vis));
    }

    // Directional Spherical Day/Night Terminator Shading & Rim Fresnel
    _planetTerminatorPaint.shader = RadialGradient(
      center: const Alignment(-0.55, -0.55),
      radius: 1.22,
      colors: <Color>[
        const Color(0x00000000),
        Iso3D.withAlpha(const Color(0xFF020814), 0.38 * vis),
        Iso3D.withAlpha(const Color(0xFF01050C), 0.86 * vis),
      ],
      stops: const <double>[0.42, 0.74, 1.0],
    ).createShader(Rect.fromCircle(center: center, radius: planetR));
    canvas.drawCircle(center, planetR, _planetTerminatorPaint);
    canvas.restore();

    // Specular Atmospheric Horizon Rim Arc (NW sunlit crescent)
    Iso3D.strokeArc(
      canvas,
      Rect.fromCircle(center: center, radius: planetR),
      math.pi * 0.88,
      math.pi * 0.72,
      Iso3D.withAlpha(const Color(0xFF67F3FF), 0.78 * vis),
      2.6,
    );

    // D. Front half of tilted 3D orbital defense ring (`sin >= 0`) + Orbiting Satellites
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(-0.24);
    Iso3D.strokeArc(
      canvas,
      ringRect,
      0.0,
      math.pi,
      Iso3D.withAlpha(const Color(0xFF00E5FF), 0.72 * vis),
      2.6,
    );
    final satAngle = (t * 1.4) % math.pi;
    final satPt = Offset(
      math.cos(satAngle) * planetR * 1.475,
      math.sin(satAngle) * planetR * 0.42,
    );
    Iso3D.fillCircle(canvas, satPt, 5.5, Iso3D.withAlpha(const Color(0xFFFACC15), 0.45 * vis));
    Iso3D.fillCircle(canvas, satPt, 2.6, Iso3D.withAlpha(Colors.white, vis));
    canvas.restore();
  }

  void _paintAct2CrystalConvergence(Canvas canvas, Size size, double t) {
    final p = ((t - 2.35) / 2.25).clamp(0.0, 1.0);
    final fade = (1.0 - ((t - 4.0) / 0.8).clamp(0.0, 1.0));
    final cx = size.width * 0.5;
    final cy = size.height * 0.54;
    final minDim = math.min(size.width, size.height);

    // Descending colossal 3D Primordial Crystal locking into Cor-Nexus!
    final dropZ = (1.0 - Curves.easeOutBack.transform(p.clamp(0.0, 0.72) / 0.72)) *
        minDim *
        0.55;
    final crystalR = minDim * 0.085;
    if (fade > 0.02) {
      // Convergence shockwave rings once Crystal locks (`p >= 0.45`)
      if (p >= 0.42) {
        final waveP = ((p - 0.42) / 0.58).clamp(0.0, 1.0);
        final waveR = minDim * (0.08 + waveP * 0.62);
        Iso3D.strokeOval(
          canvas,
          Rect.fromCenter(center: Offset(cx, cy), width: waveR * 2.0, height: waveR * 1.15),
          Iso3D.withAlpha(const Color(0xFF00E5FF), (1.0 - waveP) * 0.85 * fade),
          3.2,
        );
        Iso3D.strokeOval(
          canvas,
          Rect.fromCenter(center: Offset(cx, cy), width: waveR * 1.45, height: waveR * 0.82),
          Iso3D.withAlpha(const Color(0xFFFACC15), (1.0 - waveP) * 0.78 * fade),
          2.0,
        );
      }

      // 6 Sovereign faction light beams converging onto the Primordial Crystal
      const sovereignCols = <Color>[
        Color(0xFF00E5FF),
        Color(0xFF38BDF8),
        Color(0xFFFF3D71),
        Color(0xFFA855F7),
        Color(0xFF10B981),
        Color(0xFFEC4899),
      ];
      final targetPt = Offset(cx, cy - dropZ * Iso3D.zScale);
      for (var k = 0; k < 6; k++) {
        final a = k * (math.pi / 3.0) + t * 0.35;
        final src = Offset(
          cx + math.cos(a) * size.width * 0.52,
          cy + math.sin(a) * size.height * 0.42,
        );
        Iso3D.drawLineRound(
          canvas,
          src,
          targetPt,
          Iso3D.withAlpha(sovereignCols[k], 0.28 * fade),
          3.4,
        );
      }

      Iso3D.drawCrystalOctahedron3D(
        canvas,
        cx: cx,
        cy: cy,
        zCenter: dropZ + crystalR * 0.7,
        radius: crystalR,
        halfHeight: crystalR * 1.42,
        spinAngle: t * 2.1,
        primary: const Color(0xFF00E5FF),
        accent: const Color(0xFFFACC15),
      );
    }
  }

  void _paintFullScreenValleyAndClash(
    Canvas canvas,
    Size size,
    double t,
    double alpha,
  ) {
    final session = showcase.activeSession;
    final sim = session.world;
    final fac = session.sovereignFaction;
    // Scale cell size dynamically so the 3D Valley fills 100% of the screen cleanly!
    final cellPx = (math.max(size.width / 26.0, size.height / 15.0)).clamp(24.0, 52.0);

    SovereignLiveBackdropPainter.paintWorldScene(
      canvas: canvas,
      size: size,
      catalog: showcase.catalog,
      world: sim,
      biomeTheme: SovereignBiomeTheme.of(fac),
      groundPic: showcase.ensureBiomeGroundPicture(fac, sim.mapWidth, sim.mapHeight),
      veinPic: showcase.ensureVeinGroovesPicture(sim.mapWidth, sim.mapHeight),
      camWorldX: session.camWorldX,
      camWorldY: session.camWorldY,
      focalScreenX: 0.50,
      focalScreenY: 0.50,
      cellSize: cellPx,
      visualTime: t,
      volumetricVfxs: session.volumetricVfxs,
      pings: session.pings,
      combatAlerts: session.combatAlerts,
    );

    final alphaBucket = (alpha * 32.0).round();
    if (_cachedVignetteSize != size ||
        _cachedAlphaBucket != alphaBucket ||
        _cachedVignetteShader == null) {
      _cachedVignetteSize = size;
      _cachedAlphaBucket = alphaBucket;
      final qAlpha = alphaBucket / 32.0;
      _cachedVignetteShader = RadialGradient(
        radius: 1.05,
        colors: <Color>[
          const Color(0xFF040A12)
              .withValues(alpha: 0.24 + (1.0 - qAlpha) * 0.72),
          const Color(0xFF03070D).withValues(alpha: 0.78),
        ],
        stops: const <double>[0.18, 1.0],
      ).createShader(Offset.zero & size);
    }
    _vignettePaint.shader = _cachedVignetteShader;
    canvas.drawRect(Offset.zero & size, _vignettePaint);
  }

  @override
  bool shouldRepaint(covariant _TerraVeinOpeningPainter oldDelegate) =>
      oldDelegate.timelineSec != timelineSec ||
      oldDelegate.showcase != showcase;
}
