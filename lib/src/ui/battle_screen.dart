import 'package:exofront_core/exofront_core.dart';
import 'package:flame/game.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../config/app_config.dart';
import '../game/exofront_flame_game.dart';
import '../services/commander_service.dart';
import 'codex_dialog.dart';

class BattleScreen extends StatefulWidget {
  final GameCatalog catalog;
  final CommanderService commanderService;

  const BattleScreen({
    super.key,
    required this.catalog,
    required this.commanderService,
  });

  @override
  State<BattleScreen> createState() => _BattleScreenState();
}

class _BattleScreenState extends State<BattleScreen> {
  late ExoFrontFlameGame _game;
  final FocusNode _focusNode = FocusNode();

  TacticalTouchMode _touchMode = TacticalTouchMode.select;
  bool _secondaryDown = false;
  int _activePointers = 0;
  double _lastScale = 1.0;
  bool _submittedResult = false;

  @override
  void initState() {
    super.initState();
    _game = ExoFrontFlameGame(
      catalog: widget.catalog,
      rngSeed: 44201,
    );
    _game.hudNotifier.addListener(_onHudTick);
  }

  void _onHudTick() {
    final status = _game.hudNotifier.value.matchStatus;
    if (status != MatchStatus.ongoing && !_submittedResult) {
      _submittedResult = true;
      widget.commanderService.submitMatchResult(
        faction: 'vanguard',
        won: status == MatchStatus.team0Victory,
        rngSeed: _game.rngSeed,
        catalogChecksum: widget.catalog.checksumHex,
        finalTick: _game.simWorld.currentTick,
        finalStateHash: _game.simWorld.stateHashHex,
        unitsTrained:
            _game.simWorld.teamUnitsTrained[SimulationWorld.teamVanguard],
        enemiesEliminated:
            _game.simWorld.teamEnemiesEliminated[SimulationWorld.teamVanguard],
      );
    }
  }

  @override
  void dispose() {
    _game.hudNotifier.removeListener(_onHudTick);
    _focusNode.dispose();
    super.dispose();
  }

  KeyEventResult _handleKeyEvent(FocusNode node, KeyEvent event) {
    final pressed = HardwareKeyboard.instance.logicalKeysPressed;
    var dx = 0.0;
    var dy = 0.0;
    if (pressed.contains(LogicalKeyboardKey.keyA) &&
        event is KeyDownEvent &&
        !pressed.contains(LogicalKeyboardKey.controlLeft)) {
      setState(() => _touchMode = TacticalTouchMode.attackMove);
    }
    if (pressed.contains(LogicalKeyboardKey.keyS) && event is KeyDownEvent) {
      _game.issueStopSelected();
    }
    if (pressed.contains(LogicalKeyboardKey.arrowLeft)) dx -= 1;
    if (pressed.contains(LogicalKeyboardKey.arrowRight)) dx += 1;
    if (pressed.contains(LogicalKeyboardKey.arrowUp)) dy -= 1;
    if (pressed.contains(LogicalKeyboardKey.arrowDown)) dy += 1;
    _game.keyboardPanDir = Offset(dx, dy);

    if (event is KeyDownEvent) {
      if (event.logicalKey == LogicalKeyboardKey.digit1) {
        _game.queueUnitProduction('unt_harvester_mule');
      } else if (event.logicalKey == LogicalKeyboardKey.digit2) {
        _game.queueUnitProduction('unt_exo_trooper');
      } else if (event.logicalKey == LogicalKeyboardKey.digit3) {
        _game.queueUnitProduction('unt_sabre_tank');
      }
    }
    return KeyEventResult.handled;
  }

  void _restartMatch() {
    setState(() {
      _game.hudNotifier.removeListener(_onHudTick);
      _submittedResult = false;
      _game = ExoFrontFlameGame(
        catalog: widget.catalog,
        rngSeed: DateTime.now().millisecondsSinceEpoch & 0x7FFFFFFF,
      );
      _game.hudNotifier.addListener(_onHudTick);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppConfig.bgVoid,
      body: Focus(
        focusNode: _focusNode,
        autofocus: true,
        onKeyEvent: _handleKeyEvent,
        child: Stack(
          children: [
            // 1. Interactive Dual-Input RTS Viewport (Mouse/Keyboard + Mobile Touch/Pinch)
            Positioned.fill(
              child: Listener(
                onPointerDown: (event) {
                  _activePointers++;
                  _secondaryDown =
                      (event.buttons & kSecondaryMouseButton) != 0;
                  if (_secondaryDown) {
                    _game.issueSmartContextOrderAtScreen(
                      event.localPosition,
                      forceAttackMove: false,
                    );
                  }
                },
                onPointerUp: (_) {
                  _activePointers = (_activePointers - 1).clamp(0, 10);
                  _secondaryDown = false;
                },
                onPointerCancel: (_) {
                  _activePointers = 0;
                  _secondaryDown = false;
                },
                onPointerSignal: (signal) {
                  if (signal is PointerScrollEvent) {
                    final factor = signal.scrollDelta.dy < 0 ? 1.12 : 0.89;
                    _game.zoomAtScreenPoint(factor, signal.localPosition);
                  }
                },
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTapUp: (details) {
                    if (_secondaryDown) return;
                    _game.handleTapSelectionOrCommand(
                      details.localPosition,
                      mode: _touchMode,
                    );
                    if (_touchMode == TacticalTouchMode.attackMove) {
                      setState(() => _touchMode = TacticalTouchMode.select);
                    }
                  },
                  onScaleStart: (details) {
                    _lastScale = 1.0;
                    if (details.pointerCount == 1 &&
                        !_secondaryDown &&
                        _touchMode == TacticalTouchMode.select) {
                      _game.dragSelectStartScreen = details.localFocalPoint;
                      _game.dragSelectCurrentScreen = details.localFocalPoint;
                    }
                  },
                  onScaleUpdate: (details) {
                    if (details.pointerCount >= 2 || _activePointers >= 2) {
                      _game.dragSelectStartScreen = null;
                      _game.dragSelectCurrentScreen = null;
                      _game.panCameraByScreenDelta(details.focalPointDelta);
                      if ((details.scale - _lastScale).abs() > 0.01) {
                        final ratio = details.scale / _lastScale;
                        _lastScale = details.scale;
                        _game.zoomAtScreenPoint(
                          ratio,
                          details.localFocalPoint,
                        );
                      }
                    } else if (_game.dragSelectStartScreen != null) {
                      _game.dragSelectCurrentScreen = details.localFocalPoint;
                    }
                  },
                  onScaleEnd: (_) {
                    if (_game.dragSelectStartScreen != null &&
                        _game.dragSelectCurrentScreen != null) {
                      _game.completeBoxSelection(
                        _game.dragSelectStartScreen!,
                        _game.dragSelectCurrentScreen!,
                      );
                    }
                    _game.dragSelectStartScreen = null;
                    _game.dragSelectCurrentScreen = null;
                  },
                  child: GameWidget(game: _game),
                ),
              ),
            ),

            // 2. Top Tactical Resource & Determinism Bar
            SafeArea(
              child: Align(
                alignment: Alignment.topCenter,
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  child: ValueListenableBuilder<HudTelemetry>(
                    valueListenable: _game.hudNotifier,
                    builder: (context, hud, _) {
                      return Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: AppConfig.bgPanel.withValues(alpha: 0.9),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color:
                                AppConfig.cyanTactical.withValues(alpha: 0.35),
                          ),
                        ),
                        child: Wrap(
                          spacing: 14,
                          runSpacing: 6,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            InkWell(
                              onTap: () => Navigator.of(context).pop(),
                              child: const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(Icons.arrow_back_ios_new,
                                      size: 15, color: AppConfig.cyanTactical),
                                  SizedBox(width: 4),
                                  Text(
                                    'Menu',
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w700,
                                      color: AppConfig.cyanTactical,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            _ResourceBadge(
                              icon: Icons.diamond_rounded,
                              color: const Color(0xFF38BDF8),
                              label: 'Exocristal',
                              value: '${hud.minerals}',
                            ),
                            _ResourceBadge(
                              icon: Icons.bolt_rounded,
                              color: AppConfig.emeraldOk,
                              label: 'Plasma',
                              value: '${hud.plasma}',
                            ),
                            _ResourceBadge(
                              icon: Icons.groups_rounded,
                              color: AppConfig.amberCore,
                              label: 'Suprimento',
                              value: '${hud.supplyUsed}/${hud.supplyCap}',
                            ),
                            Text(
                              'Tick ${hud.tick} • Hash ${hud.stateHashHex}',
                              style: const TextStyle(
                                fontSize: 11,
                                fontFamily: 'monospace',
                                color: AppConfig.textMuted,
                              ),
                            ),
                            InkWell(
                              onTap: () => showDialog<void>(
                                context: context,
                                builder: (_) =>
                                    CodexDialog(catalog: widget.catalog),
                              ),
                              child: const Icon(
                                Icons.info_outline_rounded,
                                size: 18,
                                color: AppConfig.textMuted,
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ),
            ),

            // 3. Bottom Ergonomic Dual-Control Command Bar (Thumb-friendly on Mobile + Hotkeys on Web)
            SafeArea(
              child: Align(
                alignment: Alignment.bottomCenter,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(10, 0, 10, 8),
                  child: ValueListenableBuilder<HudTelemetry>(
                    valueListenable: _game.hudNotifier,
                    builder: (context, hud, _) {
                      return Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: AppConfig.bgPanel.withValues(alpha: 0.92),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color:
                                AppConfig.cyanTactical.withValues(alpha: 0.35),
                          ),
                        ),
                        child: SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              _ModeButton(
                                icon: Icons.ads_click,
                                fallbackIcon: Icons.select_all_rounded,
                                label: 'Selecionar',
                                active:
                                    _touchMode == TacticalTouchMode.select,
                                onTap: () => setState(
                                    () => _touchMode = TacticalTouchMode.select),
                              ),
                              const SizedBox(width: 6),
                              _ModeButton(
                                icon: null,
                                fallbackIcon: Icons.open_with_rounded,
                                label: 'Mover',
                                active: _touchMode == TacticalTouchMode.move,
                                onTap: () => setState(
                                    () => _touchMode = TacticalTouchMode.move),
                              ),
                              const SizedBox(width: 6),
                              _ModeButton(
                                icon: null,
                                fallbackIcon: Icons.gps_fixed_rounded,
                                label: 'Atacar (A)',
                                active: _touchMode ==
                                    TacticalTouchMode.attackMove,
                                activeColor: AppConfig.synapseCrimson,
                                onTap: () => setState(() =>
                                    _touchMode = TacticalTouchMode.attackMove),
                              ),
                              const SizedBox(width: 6),
                              _ActionSmallButton(
                                icon: Icons.military_tech_rounded,
                                label: 'Tropas',
                                onTap: _game.selectAllCombatUnits,
                              ),
                              const SizedBox(width: 10),
                              Container(
                                width: 1,
                                height: 28,
                                color: Colors.white12,
                              ),
                              const SizedBox(width: 10),
                              _ActionSmallButton(
                                icon: Icons.precision_manufacturing_rounded,
                                label: '+Sonda (50)',
                                onTap: () => _game.queueUnitProduction(
                                    'unt_harvester_mule'),
                              ),
                              const SizedBox(width: 6),
                              _ActionSmallButton(
                                icon: Icons.shield_rounded,
                                label: '+Fuzileiro (75)',
                                onTap: () => _game
                                    .queueUnitProduction('unt_exo_trooper'),
                              ),
                              const SizedBox(width: 6),
                              _ActionSmallButton(
                                icon: Icons.local_shipping_rounded,
                                label: '+Sabre (150/50)',
                                onTap: () => _game
                                    .queueUnitProduction('unt_sabre_tank'),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
            ),

            // 4. Match Victory / Defeat Overlay
            ValueListenableBuilder<HudTelemetry>(
              valueListenable: _game.hudNotifier,
              builder: (context, hud, _) {
                if (hud.matchStatus == MatchStatus.ongoing) {
                  return const SizedBox.shrink();
                }
                final won = hud.matchStatus == MatchStatus.team0Victory;
                return Container(
                  color: Colors.black87,
                  alignment: Alignment.center,
                  child: Container(
                    constraints: const BoxConstraints(maxWidth: 420),
                    margin: const EdgeInsets.all(24),
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: AppConfig.bgCard,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: won
                            ? AppConfig.emeraldOk
                            : AppConfig.synapseCrimson,
                        width: 2,
                      ),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          won
                              ? Icons.emoji_events_rounded
                              : Icons.warning_amber_rounded,
                          size: 52,
                          color: won
                              ? AppConfig.amberCore
                              : AppConfig.synapseCrimson,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          won
                              ? 'VITORIA DA VANGUARDA HELION!'
                              : 'BASTIAO PERDIDO — DERROTA TATICA',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 19,
                            fontWeight: FontWeight.bold,
                            color: AppConfig.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Ticks simulados: ${hud.tick}  •  Hash final: ${hud.stateHashHex}',
                          style: const TextStyle(
                            fontSize: 12,
                            fontFamily: 'monospace',
                            color: AppConfig.textMuted,
                          ),
                        ),
                        const SizedBox(height: 18),
                        Wrap(
                          spacing: 12,
                          children: [
                            FilledButton.icon(
                              onPressed: _restartMatch,
                              icon: const Icon(Icons.replay_rounded),
                              label: const Text('Nova Operacao'),
                            ),
                            OutlinedButton(
                              onPressed: () => Navigator.of(context).pop(),
                              child: const Text('Menu Principal'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _ResourceBadge extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String label;
  final String value;

  const _ResourceBadge({
    required this.icon,
    required this.color,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 15, color: color),
        const SizedBox(width: 4),
        Text(
          '$label: ',
          style: const TextStyle(fontSize: 11.5, color: AppConfig.textMuted),
        ),
        Text(
          value,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
      ],
    );
  }
}

class _ModeButton extends StatelessWidget {
  final IconData? icon;
  final IconData fallbackIcon;
  final String label;
  final bool active;
  final Color activeColor;
  final VoidCallback onTap;

  const _ModeButton({
    required this.icon,
    required this.fallbackIcon,
    required this.label,
    required this.active,
    this.activeColor = AppConfig.cyanTactical,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        decoration: BoxDecoration(
          color: active
              ? activeColor.withValues(alpha: 0.22)
              : AppConfig.bgVoid,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: active ? activeColor : Colors.white12,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon ?? fallbackIcon,
              size: 16,
              color: active ? activeColor : AppConfig.textMuted,
            ),
            const SizedBox(width: 5),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: active ? FontWeight.bold : FontWeight.w500,
                color: active ? activeColor : AppConfig.textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ActionSmallButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _ActionSmallButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        decoration: BoxDecoration(
          color: AppConfig.bgCard,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: AppConfig.amberCore.withValues(alpha: 0.4),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 15, color: AppConfig.amberCore),
            const SizedBox(width: 5),
            Text(
              label,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppConfig.textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
