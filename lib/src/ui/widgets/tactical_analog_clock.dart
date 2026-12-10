import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../config/app_config.dart';

/// Discreet, real-time circular analog clock (`v6.2.0+40`) anchored in the top-right corner
/// of `BattleScreen`.
///
/// Architectural guarantees:
/// - **Zero global widget rebuilds:** driven exclusively by an internal `1 Hz` timer notifying
///   a private `ValueNotifier<int>` passed directly into `CustomPainter(repaint: ...)` wrapped
///   in a `RepaintBoundary` (`O(1)` paint cost, zero allocations per frame at `60–144 FPS`).
/// - **Zero simulation coupling:** reads `DateTime.now()` strictly for display on the client UI
///   and never mutates `SimulationWorld`, `Fix32`, or `MatchReplay`.
class TacticalAnalogClockWidget extends StatefulWidget {
  final double size;
  final int Function()? matchTickProvider;
  final DateTime Function()? nowProvider;

  const TacticalAnalogClockWidget({
    super.key,
    this.size = 34.0,
    this.matchTickProvider,
    this.nowProvider,
  });

  @override
  State<TacticalAnalogClockWidget> createState() =>
      _TacticalAnalogClockWidgetState();
}

class _TacticalAnalogClockWidgetState extends State<TacticalAnalogClockWidget> {
  final ValueNotifier<int> _secondPulse = ValueNotifier<int>(0);
  Timer? _timer;

  DateTime _readNow() =>
      widget.nowProvider != null ? widget.nowProvider!() : DateTime.now();

  @override
  void initState() {
    super.initState();
    _secondPulse.value = _readNow().millisecondsSinceEpoch ~/ 1000;
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      _secondPulse.value = _readNow().millisecondsSinceEpoch ~/ 1000;
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _secondPulse.dispose();
    super.dispose();
  }

  String _formatTooltip() {
    final now = _readNow();
    final hh = now.hour.toString().padLeft(2, '0');
    final mm = now.minute.toString().padLeft(2, '0');
    final ss = now.second.toString().padLeft(2, '0');
    final tickFn = widget.matchTickProvider;
    if (tickFn != null) {
      final totalSec = (tickFn() ~/ 20).clamp(0, 359999);
      final bm = (totalSec ~/ 60).toString().padLeft(2, '0');
      final bs = (totalSec % 60).toString().padLeft(2, '0');
      return 'Horário Local: $hh:$mm:$ss • Partida: $bm:$bs';
    }
    return 'Horário Local: $hh:$mm:$ss';
  }

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: ValueListenableBuilder<int>(
        valueListenable: _secondPulse,
        builder: (_, _, _) => Tooltip(
          message: _formatTooltip(),
          preferBelow: true,
          child: SizedBox(
            key: const Key('tactical_analog_clock'),
            width: widget.size,
            height: widget.size,
            child: CustomPaint(
              painter: _AnalogClockDialPainter(
                repaint: _secondPulse,
                nowProvider: _readNow,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _AnalogClockDialPainter extends CustomPainter {
  final DateTime Function() nowProvider;

  _AnalogClockDialPainter({
    required super.repaint,
    required this.nowProvider,
  });

  static final Paint _bgPaint = Paint()
    ..color = const Color(0xAA071322)
    ..style = PaintingStyle.fill
    ..isAntiAlias = true;
  static final Paint _rimOuterPaint = Paint()
    ..color = AppConfig.cyanTactical.withValues(alpha: 0.42)
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1.15
    ..isAntiAlias = true;
  static final Paint _rimInnerPaint = Paint()
    ..color = const Color(0x28E2E8F0)
    ..style = PaintingStyle.stroke
    ..strokeWidth = 0.6
    ..isAntiAlias = true;
  static final Paint _majorTickPaint = Paint()
    ..color = const Color(0xB8E2E8F0)
    ..strokeWidth = 1.15
    ..strokeCap = StrokeCap.round
    ..isAntiAlias = true;
  static final Paint _minorTickPaint = Paint()
    ..color = const Color(0x4D94A3B8)
    ..strokeWidth = 0.7
    ..strokeCap = StrokeCap.round
    ..isAntiAlias = true;
  static final Paint _hourHandPaint = Paint()
    ..color = const Color(0xE6F8FAFC)
    ..strokeWidth = 1.7
    ..strokeCap = StrokeCap.round
    ..isAntiAlias = true;
  static final Paint _minuteHandPaint = Paint()
    ..color = const Color(0xD938BDF8)
    ..strokeWidth = 1.25
    ..strokeCap = StrokeCap.round
    ..isAntiAlias = true;
  static final Paint _secondHandPaint = Paint()
    ..color = const Color(0xCCFACC15)
    ..strokeWidth = 0.8
    ..strokeCap = StrokeCap.round
    ..isAntiAlias = true;
  static final Paint _pinPaint = Paint()
    ..color = const Color(0xFFFACC15)
    ..style = PaintingStyle.fill
    ..isAntiAlias = true;

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width * 0.5, size.height * 0.5);
    final r = math.min(size.width, size.height) * 0.5 - 0.8;
    if (r <= 4.0) return;

    canvas.drawCircle(c, r, _bgPaint);
    canvas.drawCircle(c, r, _rimOuterPaint);
    canvas.drawCircle(c, r - 2.0, _rimInnerPaint);

    // 12 radial hour indices (12, 3, 6, 9 subtly emphasized)
    for (var i = 0; i < 12; i++) {
      final a = (i * math.pi / 6.0) - math.pi * 0.5;
      final isCardinal = i % 3 == 0;
      final rIn = r * (isCardinal ? 0.72 : 0.82);
      final rOut = r * 0.90;
      final ca = math.cos(a);
      final sa = math.sin(a);
      canvas.drawLine(
        Offset(c.dx + ca * rIn, c.dy + sa * rIn),
        Offset(c.dx + ca * rOut, c.dy + sa * rOut),
        isCardinal ? _majorTickPaint : _minorTickPaint,
      );
    }

    final now = nowProvider();
    final sec = now.second.toDouble();
    final min = now.minute.toDouble() + sec / 60.0;
    final hour = (now.hour % 12).toDouble() + min / 60.0;

    final hAngle = (hour / 12.0) * math.pi * 2.0 - math.pi * 0.5;
    final mAngle = (min / 60.0) * math.pi * 2.0 - math.pi * 0.5;
    final sAngle = (sec / 60.0) * math.pi * 2.0 - math.pi * 0.5;

    // Hour hand
    canvas.drawLine(
      c,
      Offset(c.dx + math.cos(hAngle) * r * 0.46, c.dy + math.sin(hAngle) * r * 0.46),
      _hourHandPaint,
    );
    // Minute hand
    canvas.drawLine(
      c,
      Offset(c.dx + math.cos(mAngle) * r * 0.66, c.dy + math.sin(mAngle) * r * 0.66),
      _minuteHandPaint,
    );
    // Second hand with delicate tail counterweight
    canvas.drawLine(
      Offset(c.dx - math.cos(sAngle) * r * 0.16, c.dy - math.sin(sAngle) * r * 0.16),
      Offset(c.dx + math.cos(sAngle) * r * 0.74, c.dy + math.sin(sAngle) * r * 0.74),
      _secondHandPaint,
    );
    // Center pivot jewelled pin
    canvas.drawCircle(c, 1.55, _pinPaint);
  }

  @override
  bool shouldRepaint(covariant _AnalogClockDialPainter oldDelegate) => false;
}
