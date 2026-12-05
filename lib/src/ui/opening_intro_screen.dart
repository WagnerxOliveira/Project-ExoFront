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
  static const double _simStepSec = 1.0 / SimulationWorld.ticksPerSecond;

  late final Ticker _ticker;
  final ValueNotifier<double> _timelineSec = ValueNotifier<double>(0.0);
  final FocusNode _focusNode = FocusNode();
  final TacticalAudioService _audio = TacticalAudioService();

  late SimulationWorld _attractWorld;
  double _lastTickerSec = 0.0;
  double _simAccumulator = 0.0;
  double _timeOffsetSec = 0.0;
  int _currentPhaseBucket = 0;
  bool _checkedReducedMotion = false;
  bool _navigatingToMenu = false;

  @override
  void initState() {
    super.initState();
    ScreenOrientationService.instance.enforceLandscapeGameMode();
    _initAttractWorld(seed: 302199);

    _ticker = createTicker(_onTick)..start();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      widget.updateController.checkForUpdates();
      _audio.play(TacticalSfx.introTelemetry);
    });
  }

  void _initAttractWorld({required int seed}) {
    _attractWorld = SimulationWorld.forMap(
      catalog: widget.catalog,
      mapId: TheaterMaps.terra3021Nexus.id,
      seed: seed,
      team0Faction: FactionId.solarHuman,
      team1Faction: FactionId.phageVirus,
      enableEnemyAi: true,
      attractBothTeamsAi: true,
      aiDifficulty: AiDifficulty.archon,
    );
    for (var i = 0; i < 140; i++) {
      _attractWorld.stepTick();
    }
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

    if (effectiveSec >= 3.8) {
      _simAccumulator += dt;
      while (_simAccumulator >= _simStepSec) {
        _attractWorld.stepTick();
        _simAccumulator -= _simStepSec;
        if (_attractWorld.matchStatus != MatchStatus.ongoing ||
            _attractWorld.currentTick > 2800) {
          _initAttractWorld(seed: 302100 + (_attractWorld.currentTick % 97));
          break;
        }
      }
    }

    final nextBucket = _phaseBucketFor(effectiveSec);
    if (nextBucket != _currentPhaseBucket) {
      setState(() => _currentPhaseBucket = nextBucket);
    }
  }

  int _phaseBucketFor(double t) {
    if (t < 1.8) return 0;
    if (t < 4.2) return 1;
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
                      catalog: widget.catalog,
                      attractWorldProvider: () => _attractWorld,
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
                              style: const TextStyle(
                                fontSize: 10.5,
                                fontFamily: 'monospace',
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
                              icon: const Icon(
                                Icons.skip_next_rounded,
                                size: 16,
                                color: AppConfig.cyanTactical,
                              ),
                              label: const Text(
                                'PULAR INTRO',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.bold,
                                  letterSpacing: 0.8,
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
                            const Text(
                              'TERRAVEIN NEXUS 3021',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w800,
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
                              Text(
                                'TERRAVEIN: SOVEREIGNS OF 3021',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: compactH ? 22 : 36,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: compactH ? 1.8 : 3.2,
                                  color: AppConfig.textPrimary,
                                  shadows: const [
                                    Shadow(
                                      color: Color(0xAA00E5FF),
                                      blurRadius: 18,
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'TERRA • ANO 3021  •  6 CLASSES DE SOBERANOS CONSTRUTORES',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: compactH ? 10.5 : 12.5,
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
                                style: TextStyle(
                                  fontSize: compactH ? 9.5 : 11.0,
                                  fontFamily: 'monospace',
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
                                    style: const TextStyle(
                                      fontSize: 11,
                                      fontFamily: 'monospace',
                                      fontWeight: FontWeight.bold,
                                      letterSpacing: 1.4,
                                      color: AppConfig.amberCore,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    _narrativeSubtitle,
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontSize: compactH ? 12 : 13.5,
                                      height: 1.35,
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
                Icon(
                  Icons.play_arrow_rounded,
                  size: compact ? 26 : 30,
                  color: const Color(0xFF03101C),
                ),
                const SizedBox(width: 8),
                Text(
                  'START',
                  style: TextStyle(
                    fontSize: compact ? 20 : 24,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 4.5,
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
  final GameCatalog catalog;
  final SimulationWorld Function() attractWorldProvider;

  final List<_StarSpec> _stars = <_StarSpec>[];
  final List<Offset> _farPts = <Offset>[];
  final List<Offset> _midPts = <Offset>[];
  final List<Offset> _nearPts = <Offset>[];

  final Paint _bgPaint = Paint()..color = const Color(0xFF060E14);
  final Paint _farStarPaint = Paint()
    ..color = const Color(0x6694A3B8)
    ..strokeWidth = 1.4
    ..strokeCap = StrokeCap.round;
  final Paint _midStarPaint = Paint()
    ..color = const Color(0xAA67F3FF)
    ..strokeWidth = 2.1
    ..strokeCap = StrokeCap.round;
  final Paint _nearStarPaint = Paint()
    ..color = const Color(0xEEFFF8DC)
    ..strokeWidth = 2.8
    ..strokeCap = StrokeCap.round;
  final Paint _scanRingPaint = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1.6;
  final Paint _planetSurfacePaint = Paint();
  final Paint _planetAtmoPaint = Paint();
  final Paint _vignettePaint = Paint();
  final Paint _gridPaint = Paint()
    ..color = const Color(0x1610B981)
    ..strokeWidth = 1.0;

  _TerraVeinOpeningPainter({
    required this.timelineSec,
    required this.catalog,
    required this.attractWorldProvider,
  }) : super(repaint: timelineSec) {
    final rng = math.Random(3021);
    for (var i = 0; i < 180; i++) {
      _stars.add(
        _StarSpec(
          x: rng.nextDouble(),
          y: rng.nextDouble(),
          speed: 0.008 + rng.nextDouble() * 0.025,
          layer: i % 3,
        ),
      );
    }
  }

  @override
  void paint(Canvas canvas, Size size) {
    final t = timelineSec.value;
    canvas.drawRect(Offset.zero & size, _bgPaint);

    _farPts.clear();
    _midPts.clear();
    _nearPts.clear();
    for (var i = 0; i < _stars.length; i++) {
      final s = _stars[i];
      var sx = (s.x - t * s.speed) % 1.0;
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

    if (t < 2.4) {
      final fade = (1.0 - ((t - 1.7) / 0.7).clamp(0.0, 1.0));
      final center = Offset(size.width * 0.5, size.height * 0.5);
      final baseR = math.min(size.width, size.height) * 0.24;

      _scanRingPaint.color =
          const Color(0xFF00E5FF).withValues(alpha: 0.35 * fade);
      canvas.drawCircle(center, baseR + (t * 26), _scanRingPaint);

      _scanRingPaint.color =
          const Color(0xFF10B981).withValues(alpha: 0.32 * fade);
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: baseR * 1.32),
        t * 1.8,
        math.pi * 1.25,
        false,
        _scanRingPaint,
      );
    }

    // Act 2: Earth 3021 Emerald-Sapphire Globe crisscrossed by Blue, Green & Gold Veins
    if (t >= 1.4 && t < 5.0) {
      final enter = ((t - 1.4) / 0.9).clamp(0.0, 1.0);
      final exit = (1.0 - ((t - 4.0) / 1.0).clamp(0.0, 1.0));
      final vis = enter * exit;

      final planetRadius =
          math.min(size.width, size.height) * (0.42 + (t - 1.4) * 0.04);
      final planetCenter = Offset(
        size.width * 0.5,
        size.height * (0.76 - enter * 0.16),
      );

      final atmoRadius = planetRadius * 1.24;
      _planetAtmoPaint.shader = RadialGradient(
        colors: [
          const Color(0xFF10B981).withValues(alpha: 0.34 * vis),
          const Color(0xFF00E5FF).withValues(alpha: 0.15 * vis),
          const Color(0x00000000),
        ],
        stops: const [0.68, 0.86, 1.0],
      ).createShader(Rect.fromCircle(center: planetCenter, radius: atmoRadius));
      canvas.drawCircle(planetCenter, atmoRadius, _planetAtmoPaint);

      _planetSurfacePaint.shader = RadialGradient(
        center: const Alignment(-0.35, -0.55),
        radius: 1.1,
        colors: [
          const Color(0xFF114B3A).withValues(alpha: vis),
          const Color(0xFF0A2738).withValues(alpha: vis),
          const Color(0xFF040A12).withValues(alpha: vis),
        ],
        stops: const [0.0, 0.55, 1.0],
      ).createShader(
        Rect.fromCircle(center: planetCenter, radius: planetRadius),
      );
      canvas.drawCircle(planetCenter, planetRadius, _planetSurfacePaint);

      // Blue, Green, and Yellow TerraVeins glowing across Earth 3021!
      for (final (dyOff, col) in const <(double, Color)>[
        (-0.18, Color(0xFF00E5FF)),
        (-0.08, Color(0xFF10B981)),
        (0.03, Color(0xFFFACC15)),
      ]) {
        final vPath = Path()
          ..moveTo(
            planetCenter.dx - planetRadius * 0.42,
            planetCenter.dy + planetRadius * dyOff,
          )
          ..quadraticBezierTo(
            planetCenter.dx,
            planetCenter.dy + planetRadius * (dyOff - 0.14),
            planetCenter.dx + planetRadius * 0.40,
            planetCenter.dy + planetRadius * (dyOff + 0.04),
          );
        canvas.drawPath(
          vPath,
          Paint()
            ..color = col.withValues(alpha: 0.72 * vis)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.2,
        );
      }
    }

    if (t >= 3.9) {
      final battleAlpha = ((t - 3.9) / 1.3).clamp(0.0, 1.0);
      _paintAttractBattle(canvas, size, t, battleAlpha);
    }
  }

  void _paintAttractBattle(
    Canvas canvas,
    Size size,
    double t,
    double alpha,
  ) {
    final sim = attractWorldProvider();
    final cellPx = (size.width / 30.0).clamp(20.0, 38.0);
    final camWorldX = (sim.mapWidth * 0.5) + math.sin(t * 0.24) * 12.0;
    final camWorldY = (sim.mapHeight * 0.5) + math.cos(t * 0.18) * 5.0;
    final originX = camWorldX * cellPx - size.width * 0.5;
    final originY = camWorldY * cellPx - size.height * 0.5;

    canvas.save();
    canvas.translate(-originX, -originY);

    final mapW = sim.mapWidth * cellPx;
    final mapH = sim.mapHeight * cellPx;
    canvas.drawRect(
      Rect.fromLTWH(0, 0, mapW, mapH),
      Paint()..color = const Color(0xFF0C2A22),
    );
    for (var x = 0; x <= sim.mapWidth; x += 2) {
      canvas.drawLine(
        Offset(x * cellPx, 0),
        Offset(x * cellPx, mapH),
        _gridPaint,
      );
    }
    for (var y = 0; y <= sim.mapHeight; y += 2) {
      canvas.drawLine(
        Offset(0, y * cellPx),
        Offset(mapW, y * cellPx),
        _gridPaint,
      );
    }

    for (var i = 0; i < SimulationWorld.maxEntities; i++) {
      if (sim.active[i] == 0) continue;
      final px = Fix32.fromRaw(sim.posXRaw[i]).toDouble() * cellPx;
      final py = Fix32.fromRaw(sim.posYRaw[i]).toDouble() * cellPx;
      if (px < originX - 50 ||
          px > originX + size.width + 50 ||
          py < originY - 50 ||
          py > originY + size.height + 50) {
        continue;
      }

      final spec = catalog.byIndex(sim.specIndices[i]);
      final r =
          math.max(6.0, (spec.collisionRadiusMilliCells / 1000.0) * cellPx);

      if (spec.isObstacle || spec.isResource) {
        Structures3DModels.renderNeutralObject3D(
          canvas,
          specId: spec.id,
          cx: px,
          cy: py,
          radius: r,
          visualTime: t,
        );
      } else {
        final fac = sim.factionOfTeam(sim.teamIds[i]);
        final primary = AppConfig.factionPrimaryColor(fac);
        final accent = AppConfig.factionAccentColor(fac);
        final fx = Fix32.fromRaw(sim.facingXRaw[i]).toDouble();
        final fy = Fix32.fromRaw(sim.facingYRaw[i]).toDouble();
        final yaw = math.atan2(fy, fx);
        if (spec.isStructure) {
          Structures3DModels.renderFactionStructure3D(
            canvas,
            spec: spec,
            faction: fac,
            cx: px,
            cy: py,
            radius: r,
            turretYaw: yaw,
            primary: primary,
            accent: accent,
            visualTime: t,
            underConstruction: sim.underConstruction[i] != 0,
            seedSlot: i,
          );
        } else {
          Units3DModels.renderUnitOrWeapon3D(
            canvas,
            spec: spec,
            faction: fac,
            cx: px,
            cy: py,
            radius: r,
            yaw: yaw,
            primary: primary,
            accent: accent,
            visualTime: t,
            isMoving: true,
            heroMounted: sim.heroMounted[i] != 0,
            heroHasUltimate: sim.heroUltimateEquipped[i] != 0,
            seedSlot: i,
          );
        }
      }
    }

    canvas.restore();

    _vignettePaint.shader = RadialGradient(
      radius: 0.95,
      colors: [
        const Color(0xFF060E14).withValues(alpha: 0.44 + (1.0 - alpha) * 0.56),
        const Color(0xFF04080E).withValues(alpha: 0.86),
      ],
      stops: const [0.0, 1.0],
    ).createShader(Offset.zero & size);
    canvas.drawRect(Offset.zero & size, _vignettePaint);
  }

  @override
  bool shouldRepaint(covariant _TerraVeinOpeningPainter oldDelegate) => true;
}
