import 'package:flutter/foundation.dart';

import 'tactical_cursor_backend.dart';

/// Canonical set of 10 hardware-accelerated TerraVein RTS tactical cursors.
enum TacticalCursorKind {
  standard('cursor_default.png', 3, 3, 'default'),
  pointer('cursor_pointer.png', 3, 3, 'pointer'),
  attack('cursor_attack.png', 16, 16, 'crosshair'),
  move('cursor_move.png', 16, 16, 'move'),
  build('cursor_build.png', 16, 16, 'cell'),
  invalid('cursor_invalid.png', 16, 16, 'not-allowed'),
  panN('cursor_pan_n.png', 16, 16, 'n-resize'),
  panS('cursor_pan_s.png', 16, 16, 's-resize'),
  panE('cursor_pan_e.png', 16, 16, 'e-resize'),
  panW('cursor_pan_w.png', 16, 16, 'w-resize');

  final String fileName;
  final int hotspotX;
  final int hotspotY;
  final String fallbackCss;

  const TacticalCursorKind(
    this.fileName,
    this.hotspotX,
    this.hotspotY,
    this.fallbackCss,
  );

  String get webAssetPath => 'cursors/$fileName';
  String get cssValue => "url('cursors/$fileName') $hotspotX $hotspotY, $fallbackCss";
}

/// Zero-Latency `O(1)` Hardware Tactical Cursor Service.
/// Mutates the DOM CSS cursor strictly on state transition (`if (_current == next) return;`),
/// guaranteeing zero DOM churn per frame and instant compositor-level pointer tracking.
class TacticalCursorService {
  TacticalCursorService._();

  static final TacticalCursorService instance = TacticalCursorService._();

  TacticalCursorKind _current = TacticalCursorKind.standard;
  int _applyCount = 0;

  TacticalCursorKind get current => _current;

  /// Number of actual backend mutations performed (used to verify `O(1)` dedup).
  int get applyCount => _applyCount;

  /// Applies the default TerraVein pointer globally at boot.
  void initDefault() {
    _current = TacticalCursorKind.standard;
    _applyCount++;
    platformApplyTacticalCursor(_current.cssValue);
  }

  /// Updates the active hardware cursor strictly when [next] differs from [_current].
  void setCursor(TacticalCursorKind next) {
    if (_current == next) return;
    _current = next;
    _applyCount++;
    platformApplyTacticalCursor(next.cssValue);
  }

  /// Resets to the canonical TerraVein default pointer.
  void resetToDefault() {
    setCursor(TacticalCursorKind.standard);
  }

  @visibleForTesting
  void debugResetCounters() {
    _current = TacticalCursorKind.standard;
    _applyCount = 0;
  }
}
