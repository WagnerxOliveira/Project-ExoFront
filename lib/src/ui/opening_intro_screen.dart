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
import '../services/tactical_cursor_service.dart';
import '../services/update_service.dart';
import 'main_menu_screen.dart';
import 'widgets/discrete_update_badge.dart';
import 'widgets/sovereign_live_backdrop.dart';
import 'widgets/tactical_fullscreen_button.dart';
import 'widgets/terravein_icons.dart';
import 'widgets/terravein_title_wordmark.dart';

/// Singleton GPU Shader + HD Texture Preloader for the 3-Act AAA Intro (`OpeningIntroScreen`).
class IntroCinematicAssets {
  IntroCinematicAssets._();

  static final IntroCinematicAssets instance = IntroCinematicAssets._();

  static const String earthEquirectAsset = 'assets/intro/earth_3021_equirect.png';
  static const String nebulaAsset = 'assets/intro/nebula_deep_space.png';
  static const String crystalAsset = 'assets/intro/primordial_crystal_hd.png';
  static const String earthShaderAsset = 'shaders/earth_3021_intro.frag';

  ui.Image? earthEquirectImage;
  ui.Image? nebulaImage;
  ui.Image? primordialCrystalImage;
  ui.FragmentProgram? _earthProgram;
  ui.FragmentShader? earthShader;

  bool _loaded = false;
  Future<void>? _pending;

  bool get isLoaded => _loaded;
  bool get isEarthShaderReady => earthShader != null && earthEquirectImage != null;

  Future<void> preloadFromBundle({AssetBundle? bundle}) {
    if (_loaded) return Future<void>.value();
    return _pending ??= _doLoad(bundle ?? rootBundle);
  }

  Future<ui.Image?> _decode(AssetBundle bundle, String path) async {
    try {
      final bd = await bundle.load(path);
      final codec = await ui.instantiateImageCodec(bd.buffer.asUint8List());
      final frame = await codec.getNextFrame();
      return frame.image;
    } on Object {
      return null;
    }
  }

  Future<void> _doLoad(AssetBundle bundle) async {
    final imgs = await Future.wait<ui.Image?>(<Future<ui.Image?>>[
      _decode(bundle, earthEquirectAsset),
      _decode(bundle, nebulaAsset),
      _decode(bundle, crystalAsset),
    ]);
    earthEquirectImage = imgs[0];
    nebulaImage = imgs[1];
    primordialCrystalImage = imgs[2];

    try {
      _earthProgram = await ui.FragmentProgram.fromAsset(earthShaderAsset);
      earthShader = _earthProgram!.fragmentShader();
    } on Object {
      _earthProgram = null;
      earthShader = null;
    }
    _loaded = true;
  }
}

/// AAA Sci-Fi RTS Opening Sequence (6.5s 3-Act Choreography + GLSL Earth 3021 Shader + HD Assets)
/// & Live Attract-Mode Title Screen for TERRAVEIN: SOVEREIGNS OF 3021.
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

  /// Paints an arbitrary timestamp `t` (`0.0..6.5+`) of the 3-Act intro for automated RGBA inspection.
  @visibleForTesting
  static void paintFrameForVerification(
    Canvas canvas,
    Size size, {
    required double timeSec,
    required SovereignShowcaseController showcase,
  }) {
    final notifier = ValueNotifier<double>(timeSec);
    final painter = _TerraVeinOpeningPainter(
      timelineSec: notifier,
      showcase: showcase,
    );
    painter.paint(canvas, size);
    notifier.dispose();
  }

  @override
  State<OpeningIntroScreen> createState() => _OpeningIntroScreenState();
}

class _OpeningIntroScreenState extends State<OpeningIntroScreen>
    with SingleTickerProviderStateMixin {
  static const double _introDurationSec = 6.35;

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
    TacticalCursorService.instance.resetToDefault();
    ScreenOrientationService.instance.enforceLandscapeGameMode();
    IntroCinematicAssets.instance.preloadFromBundle();
    _attractShowcase = SovereignShowcaseController(
      catalog: widget.catalog,
      initialFaction: FactionId.solarHuman,
    );

    _ticker = createTicker(_onTick)..start();
    _audio.ensureStudioVoicesLoaded();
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

    if (effectiveSec >= 2.6) {
      _attractShowcase.advanceFrame(dt);
    }

    final nextBucket = _phaseBucketFor(effectiveSec);
    if (nextBucket != _currentPhaseBucket) {
      setState(() => _currentPhaseBucket = nextBucket);
    }
  }

  int _phaseBucketFor(double t) {
    if (t < 2.25) return 0; // Act I: Terra 3021 em Órbita
    if (t < 4.7) return 1; // Act II: O Despertar das Veias
    if (t < _introDurationSec) return 2; // Act III: Soberanos de 3021
    return 3; // Interactive Start Stage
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
    _audio.stopVoiceClip();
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
    final pressed = HardwareKeyboard.instance.logicalKeysPressed;
    final altHeld = pressed.contains(LogicalKeyboardKey.altLeft) ||
        pressed.contains(LogicalKeyboardKey.altRight);
    if (key == LogicalKeyboardKey.f11 ||
        (altHeld &&
            (key == LogicalKeyboardKey.enter ||
                key == LogicalKeyboardKey.numpadEnter))) {
      ScreenOrientationService.instance.toggleFullscreen();
      return KeyEventResult.handled;
    }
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
        0 => 'TERRA • ANO 3021 // ÓRBITA NOOSFÉRICA',
        1 => 'VALE DA SINGULARIDADE VIVA • O DESPERTAR DAS VEIAS',
        _ => 'TERRAVEIN: SOVEREIGNS OF 3021 // VALE DA SINGULARIDADE VIVA',
      };

  String get _narrativeSubtitle => switch (_currentPhaseBucket) {
        0 =>
          'As três correntes das TerraVeins — Ciano Noosférico, Esmeralda Biogênese e Ouro Solar — pulsam sob a crosta da Terra.',
        1 =>
          'O Cristal Primordial desperta: seis civilizações soberanas convergem pelo trono de um planeta vivo.',
        _ =>
          'Plugue Cristais nas Veias, domine os 5 cruzamentos do Grande Cânion e forje sua Arma Suprema exclusiva.',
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
                          color: AppConfig.bgPanel.withValues(alpha: 0.72),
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
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          TacticalFullscreenButton(compact: compactH),
                          if (TacticalFullscreenButton.shouldShow)
                            const SizedBox(width: 8),
                          if (isStartReady)
                            DiscreteUpdateBadge(
                              controller: widget.updateController,
                            )
                          else
                            TextButton.icon(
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
                                color: AppConfig.bgVoid.withValues(alpha: 0.78),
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
        return MouseRegion(
          onEnter: (_) =>
              TacticalCursorService.instance.setCursor(TacticalCursorKind.pointer),
          onExit: (_) => TacticalCursorService.instance.resetToDefault(),
          child: InkWell(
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
  final Paint _imgPaint = Paint()..filterQuality = FilterQuality.medium;
  final Paint _earthShaderPaint = Paint();
  final Paint _farStarPaint = Paint()
    ..color = const Color(0x7094A3B8)
    ..strokeWidth = 1.4
    ..strokeCap = StrokeCap.round;
  final Paint _midStarPaint = Paint()
    ..color = const Color(0xBC67F3FF)
    ..strokeWidth = 2.0
    ..strokeCap = StrokeCap.round;
  final Paint _nearStarPaint = Paint()
    ..color = const Color(0xF5FFF8DC)
    ..strokeWidth = 2.8
    ..strokeCap = StrokeCap.round;
  final Paint _flarePaint = Paint();
  final Paint _vignettePaint = Paint();
  final Paint _fallbackAtmoPaint = Paint();
  final Paint _fallbackGlobePaint = Paint();

  Size? _cachedVignetteSize;
  int _cachedAlphaBucket = -1;
  Shader? _cachedVignetteShader;

  _TerraVeinOpeningPainter({
    required this.timelineSec,
    required this.showcase,
  }) : super(repaint: timelineSec) {
    final rng = math.Random(3021);
    for (var i = 0; i < 220; i++) {
      _stars.add(
        _StarSpec(
          x: rng.nextDouble(),
          y: rng.nextDouble(),
          speed: 0.005 + rng.nextDouble() * 0.018,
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

    // 1. Deep-Space HD Nebula Backdrop + 3-Layer Parallax Stars (Acts I & II: 0.0s–5.2s)
    if (t < 5.3) {
      final spaceFade = t < 4.5 ? 1.0 : (1.0 - ((t - 4.5) / 0.8).clamp(0.0, 1.0));
      final nebula = IntroCinematicAssets.instance.nebulaImage;
      if (nebula != null && spaceFade > 0.01) {
        final parallaxX = (t * 6.0).clamp(0.0, 42.0);
        final src = Rect.fromLTWH(
          0,
          0,
          nebula.width.toDouble(),
          nebula.height.toDouble(),
        );
        // Overscan cover rect for smooth parallax drift
        final scale = math.max(
          (size.width + 64.0) / nebula.width,
          (size.height + 36.0) / nebula.height,
        );
        final drawW = nebula.width * scale;
        final drawH = nebula.height * scale;
        final dst = Rect.fromLTWH(
          (size.width - drawW) * 0.5 - parallaxX * 0.5,
          (size.height - drawH) * 0.5,
          drawW,
          drawH,
        );
        _imgPaint.color = Color.fromARGB((spaceFade * 245).round(), 255, 255, 255);
        canvas.drawImageRect(nebula, src, dst, _imgPaint);
        _imgPaint.color = const Color(0xFFFFFFFF);
      }

      _farPts.clear();
      _midPts.clear();
      _nearPts.clear();
      final warpBoost = t > 2.6 ? (1.0 + (t - 2.6) * 2.5) : 1.0;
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

    // 2. Act III Live 3D Battlefield Cross-Dissolve (`t >= 4.4s`)
    if (t >= 4.35) {
      final revealP = ((t - 4.35) / 1.45).clamp(0.0, 1.0);
      final smoothReveal = Curves.easeOutCubic.transform(revealP);
      _paintFullScreenValleyAndClash(canvas, size, t, smoothReveal);
    }

    // 3. Act I & Act II Transition (`0.0s–3.7s`): Real-Time GLSL 3D Planet Earth 3021 + Orbital Ring
    if (t < 3.75) {
      final diveProgress = t < 2.6 ? 0.0 : ((t - 2.6) / 1.15).clamp(0.0, 1.0);
      final diveFade = 1.0 - Curves.easeInCubic.transform(diveProgress);
      final diveZoom = 1.0 + math.pow(diveProgress, 2.0) * 2.55;
      _paintGlslEarth3021Globe(
        canvas,
        size,
        t: t,
        vis: diveFade,
        zoomMult: diveZoom,
        zoomGlow: diveProgress,
      );
    }

    // 4. Act II (`2.6s–4.95s`): Anamorphic Atmospheric Dive + HD Primordial Crystal Convergence
    if (t >= 2.55 && t < 5.05) {
      _paintAct2CrystalConvergence(canvas, size, t);
    }

    // 5. Cross-dissolve Luminous Atmospheric Flash between Act II and Act III (`4.55s–5.25s`)
    if (t >= 4.55 && t < 5.35) {
      final flashBell = math.sin(((t - 4.55) / 0.80).clamp(0.0, 1.0) * math.pi);
      canvas.drawRect(
        Offset.zero & size,
        Paint()..color = Iso3D.withAlpha(const Color(0xFFCCFBF1), flashBell * 0.42),
      );
    }

    // 6. Act III Anamorphic Horizontal Lens Flare behind Title Wordmark (`t >= 4.8s`)
    if (t >= 4.8) {
      final flareAlpha = ((t - 4.8) / 1.0).clamp(0.0, 1.0) *
          (0.68 + 0.32 * math.sin(t * 2.6));
      final flareY = size.height * 0.44;
      final flareRect = Rect.fromCenter(
        center: Offset(size.width * 0.5, flareY),
        width: size.width * 0.88,
        height: 4.5,
      );
      _flarePaint.shader = LinearGradient(
        colors: <Color>[
          const Color(0x0000E5FF),
          Iso3D.withAlpha(const Color(0xFF00E5FF), 0.48 * flareAlpha),
          Iso3D.withAlpha(const Color(0xFFFEF08A), 0.76 * flareAlpha),
          Iso3D.withAlpha(const Color(0xFF10B981), 0.48 * flareAlpha),
          const Color(0x0010B981),
        ],
      ).createShader(flareRect);
      canvas.drawRect(flareRect, _flarePaint);
    }
  }

  void _paintGlslEarth3021Globe(
    Canvas canvas,
    Size size, {
    required double t,
    required double vis,
    required double zoomMult,
    required double zoomGlow,
  }) {
    if (vis <= 0.01) return;
    final enter = (t / 0.95).clamp(0.0, 1.0);
    final smoothEnter = Curves.easeOutCubic.transform(enter);
    final minDim = math.min(size.width, size.height);
    final planetR = minDim * (0.28 + smoothEnter * 0.075) * zoomMult;
    final center = Offset(
      size.width * 0.5,
      size.height * (0.48 - smoothEnter * 0.02),
    );

    // A. Back arc of tilted 3D orbital golden-cyan ring
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(-0.22);
    final ringRect = Rect.fromCenter(
      center: Offset.zero,
      width: planetR * 2.95,
      height: planetR * 0.76,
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
      math.pi * 1.06,
      math.pi * 0.88,
      Iso3D.withAlpha(const Color(0xFFFACC15), 0.32 * vis),
      1.3,
    );
    canvas.restore();

    // B. Real-Time GPU GLSL Ray-Sphere Planet Earth 3021 (`shaders/earth_3021_intro.frag`)
    final assets = IntroCinematicAssets.instance;
    final shader = assets.earthShader;
    final earthTex = assets.earthEquirectImage;
    final bounds = Rect.fromCircle(center: center, radius: planetR * 1.44);

    if (shader != null && earthTex != null) {
      shader
        ..setFloat(0, size.width)
        ..setFloat(1, size.height)
        ..setFloat(2, center.dx)
        ..setFloat(3, center.dy)
        ..setFloat(4, planetR)
        ..setFloat(5, t)
        ..setFloat(6, vis)
        ..setFloat(7, zoomGlow)
        ..setImageSampler(0, earthTex);
      _earthShaderPaint.shader = shader;
      canvas.drawRect(bounds.intersect(Offset.zero & size), _earthShaderPaint);
    } else if (earthTex != null) {
      // Texture-backed clipped sphere fallback if FragmentProgram is unavailable in headless VM
      _fallbackAtmoPaint.shader = RadialGradient(
        colors: <Color>[
          Iso3D.withAlpha(const Color(0xFF00E5FF), 0.48 * vis),
          const Color(0x00000000),
        ],
        stops: const <double>[0.68, 1.0],
      ).createShader(Rect.fromCircle(center: center, radius: planetR * 1.28));
      canvas.drawCircle(center, planetR * 1.28, _fallbackAtmoPaint);

      canvas.save();
      canvas.clipPath(Path()..addOval(Rect.fromCircle(center: center, radius: planetR)));
      final scrollU = ((t * 0.08) % 1.0) * earthTex.width;
      final src = Rect.fromLTWH(
        scrollU * 0.5,
        0,
        earthTex.width * 0.5,
        earthTex.height.toDouble(),
      );
      _imgPaint.color = Color.fromARGB((vis * 255).round(), 255, 255, 255);
      canvas.drawImageRect(
        earthTex,
        src,
        Rect.fromCircle(center: center, radius: planetR),
        _imgPaint,
      );
      _imgPaint.color = const Color(0xFFFFFFFF);
      _fallbackGlobePaint.shader = RadialGradient(
        center: const Alignment(-0.55, -0.50),
        radius: 1.22,
        colors: <Color>[
          const Color(0x00000000),
          Iso3D.withAlpha(const Color(0xFF020814), 0.42 * vis),
          Iso3D.withAlpha(const Color(0xFF01050C), 0.88 * vis),
        ],
        stops: const <double>[0.42, 0.74, 1.0],
      ).createShader(Rect.fromCircle(center: center, radius: planetR));
      canvas.drawCircle(center, planetR, _fallbackGlobePaint);
      canvas.restore();
    } else {
      // Bare headless fallback
      _fallbackGlobePaint.shader = RadialGradient(
        center: const Alignment(-0.4, -0.4),
        colors: <Color>[
          Iso3D.withAlpha(const Color(0xFF0E6495), vis),
          Iso3D.withAlpha(const Color(0xFF041428), vis),
        ],
      ).createShader(Rect.fromCircle(center: center, radius: planetR));
      canvas.drawCircle(center, planetR, _fallbackGlobePaint);
    }

    // C. Front arc of tilted 3D orbital ring + Golden Orbital Particles
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(-0.22);
    Iso3D.strokeArc(
      canvas,
      ringRect,
      0.0,
      math.pi,
      Iso3D.withAlpha(const Color(0xFF00E5FF), 0.74 * vis),
      2.4,
    );
    for (var k = 0; k < 5; k++) {
      final a = (t * (0.95 + k * 0.14) + k * 1.15) % math.pi;
      final pt = Offset(
        math.cos(a) * planetR * (1.46 - k * 0.025),
        math.sin(a) * planetR * (0.38 - k * 0.01),
      );
      Iso3D.fillCircle(
        canvas,
        pt,
        4.6,
        Iso3D.withAlpha(const Color(0xFFFACC15), 0.42 * vis),
      );
      Iso3D.fillCircle(
        canvas,
        pt,
        2.0,
        Iso3D.withAlpha(Colors.white, vis),
      );
    }
    canvas.restore();
  }

  void _paintAct2CrystalConvergence(Canvas canvas, Size size, double t) {
    final p = ((t - 2.55) / 2.25).clamp(0.0, 1.0);
    final fade = 1.0 - ((t - 4.45) / 0.55).clamp(0.0, 1.0);
    if (fade <= 0.01) return;

    final cx = size.width * 0.5;
    final cy = size.height * 0.48;
    final minDim = math.min(size.width, size.height);

    // Anamorphic cyan-gold atmospheric entry flare at start of Act II (`2.6s..3.5s`)
    if (t < 3.65) {
      final flareBell = math.sin(((t - 2.55) / 1.10).clamp(0.0, 1.0) * math.pi);
      final fRect = Rect.fromCenter(
        center: Offset(cx, cy),
        width: size.width * 0.96,
        height: 18.0 * flareBell + 4.0,
      );
      _flarePaint.shader = LinearGradient(
        colors: <Color>[
          const Color(0x0000E5FF),
          Iso3D.withAlpha(const Color(0xFF00E5FF), 0.65 * flareBell),
          Iso3D.withAlpha(const Color(0xFFFFFFFF), 0.92 * flareBell),
          Iso3D.withAlpha(const Color(0xFFFACC15), 0.65 * flareBell),
          const Color(0x00FACC15),
        ],
      ).createShader(fRect);
      canvas.drawRect(fRect, _flarePaint);
    }

    final dropT = Curves.easeOutBack.transform((p / 0.72).clamp(0.0, 1.0));
    final dropOffset = (1.0 - dropT) * minDim * 0.44;
    final crystalCenter = Offset(cx, cy - dropOffset);

    // Prismatic shockwave rings once the Primordial Crystal locks in
    if (p >= 0.36) {
      final waveP = ((p - 0.36) / 0.64).clamp(0.0, 1.0);
      final waveR = minDim * (0.10 + waveP * 0.65);
      Iso3D.strokeOval(
        canvas,
        Rect.fromCenter(center: crystalCenter, width: waveR * 2.0, height: waveR * 1.12),
        Iso3D.withAlpha(const Color(0xFF00E5FF), (1.0 - waveP) * 0.88 * fade),
        3.4,
      );
      Iso3D.strokeOval(
        canvas,
        Rect.fromCenter(center: crystalCenter, width: waveR * 1.48, height: waveR * 0.84),
        Iso3D.withAlpha(const Color(0xFFFACC15), (1.0 - waveP) * 0.82 * fade),
        2.2,
      );
    }

    // 6 Sovereign spectral energy beams converging onto the Primordial Crystal
    const sovereignCols = <Color>[
      Color(0xFF00E5FF), // Solar Human
      Color(0xFF38BDF8), // AXIOM-0
      Color(0xFFFF3D71), // Chrome Cyborg
      Color(0xFFA855F7), // Astral Alien
      Color(0xFF10B981), // Gaia Monster
      Color(0xFFEC4899), // Phage Virus
    ];
    for (var k = 0; k < 6; k++) {
      final a = k * (math.pi / 3.0) + t * 0.38;
      final src = Offset(
        cx + math.cos(a) * size.width * 0.56,
        cy + math.sin(a) * size.height * 0.48,
      );
      Iso3D.drawLineRound(
        canvas,
        src,
        crystalCenter,
        Iso3D.withAlpha(sovereignCols[k], 0.36 * fade),
        4.2,
      );
      Iso3D.drawLineRound(
        canvas,
        src,
        crystalCenter,
        Iso3D.withAlpha(Colors.white, 0.42 * fade),
        1.2,
      );
    }

    // Render HD Primordial Crystal (`assets/intro/primordial_crystal_hd.png`) with luminous halo!
    final crystalImg = IntroCinematicAssets.instance.primordialCrystalImage;
    final cSize = minDim * (0.34 + 0.06 * math.sin(t * 4.0));
    final haloR = cSize * 0.72;
    _fallbackAtmoPaint.shader = RadialGradient(
      colors: <Color>[
        Iso3D.withAlpha(const Color(0xFF67F3FF), 0.58 * fade),
        Iso3D.withAlpha(const Color(0xFF10B981), 0.28 * fade),
        const Color(0x00000000),
      ],
    ).createShader(Rect.fromCircle(center: crystalCenter, radius: haloR));
    canvas.drawCircle(crystalCenter, haloR, _fallbackAtmoPaint);

    if (crystalImg != null) {
      canvas.save();
      canvas.translate(crystalCenter.dx, crystalCenter.dy);
      canvas.rotate(math.sin(t * 1.6) * 0.08);
      _imgPaint.color = Color.fromARGB((fade * 255).round(), 255, 255, 255);
      canvas.drawImageRect(
        crystalImg,
        Rect.fromLTWH(
          0,
          0,
          crystalImg.width.toDouble(),
          crystalImg.height.toDouble(),
        ),
        Rect.fromCenter(center: Offset.zero, width: cSize, height: cSize),
        _imgPaint,
      );
      _imgPaint.color = const Color(0xFFFFFFFF);
      canvas.restore();
    } else {
      Iso3D.drawCrystalOctahedron3D(
        canvas,
        cx: cx,
        cy: cy,
        zCenter: dropOffset + cSize * 0.25,
        radius: cSize * 0.28,
        halfHeight: cSize * 0.42,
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
              .withValues(alpha: 0.20 + (1.0 - qAlpha) * 0.76),
          const Color(0xFF03070D).withValues(alpha: 0.76),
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
