import 'package:exofront_core/exofront_core.dart';
import 'package:flame/game.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../config/app_config.dart';
import '../game/exofront_flame_game.dart';
import '../services/commander_service.dart';
import '../services/lockstep_room_service.dart';
import '../services/progression_and_replay_service.dart';
import '../services/screen_orientation_service.dart';
import '../services/tactical_audio_service.dart';
import '../services/tactical_cursor_service.dart';
import 'codex_dialog.dart';
import 'widgets/model_3d_preview_widget.dart';
import 'widgets/tactical_fullscreen_button.dart';
import 'widgets/tactical_minimap.dart';
import 'widgets/terravein_icons.dart';

class BattleLaunchConfig {
  final String mode;
  final String mapId;
  final FactionId playerFaction;
  final FactionId enemyFaction;
  final AiDifficulty difficulty;
  final int rngSeed;
  final CampaignActSpec? campaignAct;
  final MatchReplay? replay;
  final LockstepRoomService? lockstepService;
  final LockstepLobbyTicket? lockstepTicket;

  const BattleLaunchConfig({
    this.mode = 'skirmish_ai',
    this.mapId = 'terra_3021_nexus',
    this.playerFaction = FactionId.solarHuman,
    this.enemyFaction = FactionId.phageVirus,
    this.difficulty = AiDifficulty.recruit,
    this.rngSeed = 302101,
    this.campaignAct,
    this.replay,
    this.lockstepService,
    this.lockstepTicket,
  });
}

class BattleScreen extends StatefulWidget {
  final GameCatalog catalog;
  final CommanderService commanderService;
  final BattleLaunchConfig config;

  const BattleScreen({
    super.key,
    required this.catalog,
    required this.commanderService,
    this.config = const BattleLaunchConfig(),
  });

  @override
  State<BattleScreen> createState() => _BattleScreenState();
}

class _BattleScreenState extends State<BattleScreen>
    with WidgetsBindingObserver {
  late ExoFrontFlameGame _game;
  late BattleLaunchConfig _activeConfig;
  final FocusNode _focusNode = FocusNode();
  final ProgressionAndReplayService _progressionService =
      ProgressionAndReplayService();

  TacticalTouchMode _touchMode = TacticalTouchMode.select;
  bool _showBuildMenu = false;
  bool _showCampaignBriefing = false;
  bool _userPaused = false;
  bool _dismissedPortraitGuard = false;
  bool _secondaryDown = false;
  bool _middleDown = false;
  Offset? _lastMiddlePos;
  Offset? _lastHoverPos;
  int _lastTapMs = 0;
  Offset _lastTapPos = Offset.zero;
  int _activePointers = 0;
  double _lastScale = 1.0;
  bool _submittedResult = false;
  int _lastHashBroadcastTick = -1;
  MatchReplay? _lastSavedReplay;

  static const double _edgePanMarginPx = 36.0;
  static const double _edgePanMinSpeedPx = 950.0;
  static const double _edgePanMaxSpeedPx = 1550.0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    ScreenOrientationService.instance.enforceLandscapeGameMode();
    _activeConfig = widget.config;
    _showCampaignBriefing = _activeConfig.campaignAct != null;
    _initGameInstance();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      ScreenOrientationService.instance.enforceLandscapeGameMode();
    }
  }

  void _initGameInstance() {
    final cfg = _activeConfig;
    final isLockstep =
        cfg.lockstepService != null && cfg.lockstepTicket != null;
    final localTeam =
        isLockstep ? cfg.lockstepTicket!.assignedTeam : SimulationWorld.team0;
    final pFac = cfg.campaignAct?.playerFaction ?? cfg.playerFaction;
    final eFac = cfg.campaignAct?.enemyFaction ?? cfg.enemyFaction;

    _game = ExoFrontFlameGame(
      catalog: widget.catalog,
      mapId: isLockstep ? cfg.lockstepTicket!.mapId : cfg.mapId,
      localTeam: localTeam,
      playerFaction: pFac,
      enemyFaction: eFac,
      rngSeed: isLockstep ? cfg.lockstepTicket!.rngSeed : cfg.rngSeed,
      aiDifficulty: cfg.difficulty,
      enableEnemyAi: !isLockstep && cfg.replay == null,
      replay: cfg.replay,
      commandDelayTicks: isLockstep ? 3 : 1,
      onLocalCommandDispatched: isLockstep
          ? (cmd) => cfg.lockstepService!.broadcastCommand(cmd)
          : null,
    );

    _syncPauseState(portraitGuardActive: false);

    if (isLockstep) {
      cfg.lockstepService!.connectPrivateChannel(
        matchId: cfg.lockstepTicket!.matchId,
        onPeerCommand: (cmd) => _game.receiveRemoteLockstepCommand(cmd),
      );
    }

    _game.hudNotifier.addListener(_onHudTick);
  }

  void _syncPauseState({required bool portraitGuardActive}) {
    if (_activeConfig.lockstepService != null) {
      _game.isPaused = false;
      return;
    }
    _game.isPaused =
        _showCampaignBriefing || _userPaused || portraitGuardActive;
  }

  void _onHudTick() {
    final hud = _game.hudNotifier.value;

    if (_activeConfig.lockstepService != null &&
        hud.tick > 0 &&
        hud.tick % 20 == 0 &&
        hud.tick != _lastHashBroadcastTick) {
      _lastHashBroadcastTick = hud.tick;
      _activeConfig.lockstepService!
          .verifyOrBroadcastStateHash(hud.tick, hud.stateHashHex);
    }

    if (hud.matchStatus != MatchStatus.ongoing && !_submittedResult) {
      _submittedResult = true;
      if (!_game.isReplayMode) {
        final won = hud.didLocalTeamWin;
        final factionStr = hud.localFaction.name;
        final mapSpec = TheaterMaps.byId(_game.mapId);
        final replay = _game.exportReplay(
          title: _activeConfig.campaignAct != null
              ? _activeConfig.campaignAct!.title
              : 'Terra 3021: ${mapSpec.name}',
          mode: _activeConfig.mode,
        );
        _lastSavedReplay = replay;
        _progressionService.saveReplay(replay);

        if (won && _activeConfig.campaignAct != null) {
          _progressionService
              .markCampaignActCompleted(_activeConfig.campaignAct!.id);
        }

        widget.commanderService.submitMatchResult(
          mode: _activeConfig.mode,
          mapId: _game.mapId,
          faction: factionStr,
          won: won,
          rngSeed: _game.rngSeed,
          catalogChecksum: widget.catalog.checksumHex,
          finalTick: _game.simWorld.currentTick,
          finalStateHash: _game.simWorld.stateHashHex,
          unitsTrained: _game.simWorld.teamUnitsTrained[_game.localTeam],
          enemiesEliminated:
              _game.simWorld.teamEnemiesEliminated[_game.localTeam],
        );
      }
    }
  }

  @override
  void dispose() {
    TacticalCursorService.instance.resetToDefault();
    WidgetsBinding.instance.removeObserver(this);
    _game.audio.stopBattleMusic();
    _game.hudNotifier.removeListener(_onHudTick);
    _activeConfig.lockstepService?.disconnect();
    _focusNode.dispose();
    super.dispose();
  }

  FactionSpec get _localFactionSpec =>
      widget.catalog.factionById(_game.simWorld.factionOfTeam(_game.localTeam));

  List<String> get _factionBuildStructures {
    final f = _localFactionSpec;
    return <String>[
      f.crystalSpecId,
      f.baseSpecId,
      f.reactorSpecId,
      f.tacticalWeaponSpecId,
    ];
  }

  List<String> get _factionCraftAndTrainIds {
    final f = _localFactionSpec;
    return <String>[
      f.mountSpecId,
      f.builderSpecId,
      f.monsterSpecId,
      f.machineSpecId,
      f.aircraftSpecId,
      f.ultimateWeaponSpecId,
    ];
  }

  KeyEventResult _handleKeyEvent(FocusNode node, KeyEvent event) {
    final pressed = HardwareKeyboard.instance.logicalKeysPressed;
    final ctrlHeld = pressed.contains(LogicalKeyboardKey.controlLeft) ||
        pressed.contains(LogicalKeyboardKey.controlRight);
    final shiftHeld = pressed.contains(LogicalKeyboardKey.shiftLeft) ||
        pressed.contains(LogicalKeyboardKey.shiftRight);

    var dx = 0.0;
    var dy = 0.0;
    if (pressed.contains(LogicalKeyboardKey.arrowLeft) ||
        (!ctrlHeld && !shiftHeld && pressed.contains(LogicalKeyboardKey.keyA))) {
      dx -= 1;
    }
    if (pressed.contains(LogicalKeyboardKey.arrowRight) ||
        (!ctrlHeld && !shiftHeld && pressed.contains(LogicalKeyboardKey.keyD))) {
      dx += 1;
    }
    if (pressed.contains(LogicalKeyboardKey.arrowUp) ||
        (!ctrlHeld && !shiftHeld && pressed.contains(LogicalKeyboardKey.keyW))) {
      dy -= 1;
    }
    if (pressed.contains(LogicalKeyboardKey.arrowDown) ||
        (!ctrlHeld && !shiftHeld && pressed.contains(LogicalKeyboardKey.keyS))) {
      dy += 1;
    }
    _game.keyboardPanDir = Offset(dx, dy);

    if (event is KeyDownEvent) {
      final altHeld = pressed.contains(LogicalKeyboardKey.altLeft) ||
          pressed.contains(LogicalKeyboardKey.altRight);
      if (event.logicalKey == LogicalKeyboardKey.f11 ||
          (altHeld &&
              (event.logicalKey == LogicalKeyboardKey.enter ||
                  event.logicalKey == LogicalKeyboardKey.numpadEnter))) {
        ScreenOrientationService.instance.toggleFullscreen();
        return KeyEventResult.handled;
      }
      if (event.logicalKey == LogicalKeyboardKey.escape) {
        setState(() {
          _game.cancelBuildingPlacement();
          _showBuildMenu = false;
          _touchMode = TacticalTouchMode.select;
        });
        _syncContextualCursor();
      } else if (event.logicalKey == LogicalKeyboardKey.space ||
          event.logicalKey == LogicalKeyboardKey.keyH) {
        _game.selectSovereignHero(centerCamera: true);
      } else if (event.logicalKey == LogicalKeyboardKey.keyF ||
          (shiftHeld && event.logicalKey == LogicalKeyboardKey.keyA)) {
        setState(() => _touchMode = TacticalTouchMode.attackMove);
        _syncContextualCursor();
      } else if (event.logicalKey == LogicalKeyboardKey.keyX) {
        _game.issueStopSelected();
      } else if (event.logicalKey == LogicalKeyboardKey.keyB) {
        setState(() => _showBuildMenu = !_showBuildMenu);
      } else if (event.logicalKey == LogicalKeyboardKey.keyQ) {
        _game.triggerCommanderAbility();
      } else if (event.logicalKey == LogicalKeyboardKey.tab ||
          event.logicalKey == LogicalKeyboardKey.keyE) {
        _game.selectIdleOrAnyWorker();
      } else if (event.logicalKey == LogicalKeyboardKey.keyM) {
        setState(() => _game.audio.muted = !_game.audio.muted);
      } else if (event.logicalKey == LogicalKeyboardKey.keyP &&
          _activeConfig.lockstepService == null) {
        setState(() => _userPaused = !_userPaused);
      } else {
        final slotNum = switch (event.logicalKey) {
          LogicalKeyboardKey.digit1 => 1,
          LogicalKeyboardKey.digit2 => 2,
          LogicalKeyboardKey.digit3 => 3,
          LogicalKeyboardKey.digit4 => 4,
          LogicalKeyboardKey.digit5 => 5,
          LogicalKeyboardKey.digit6 => 6,
          _ => 0,
        };
        if (slotNum > 0) {
          if (ctrlHeld && slotNum <= 4) {
            _game.assignControlGroup(slotNum);
          } else if (slotNum <= 4 &&
              (_game.controlGroups[slotNum]?.isNotEmpty ?? false)) {
            _game.selectControlGroup(slotNum);
          } else {
            final units = _factionCraftAndTrainIds;
            if (slotNum - 1 < units.length) {
              _game.queueUnitProduction(units[slotNum - 1]);
            }
          }
        }
      }
    }
    return KeyEventResult.handled;
  }

  void _syncContextualCursor([Offset? screenPos]) {
    if (_game.simWorld.matchStatus != MatchStatus.ongoing) {
      TacticalCursorService.instance.resetToDefault();
      return;
    }
    final pos = screenPos ?? _lastHoverPos;
    if (pos == null) {
      if (_middleDown) {
        TacticalCursorService.instance.setCursor(TacticalCursorKind.move);
      } else if (_touchMode == TacticalTouchMode.attackMove) {
        TacticalCursorService.instance.setCursor(TacticalCursorKind.attack);
      } else if (_touchMode == TacticalTouchMode.move) {
        TacticalCursorService.instance.setCursor(TacticalCursorKind.move);
      } else if (_game.pendingBuildSpecId != null) {
        TacticalCursorService.instance.setCursor(TacticalCursorKind.build);
      } else {
        TacticalCursorService.instance.resetToDefault();
      }
      return;
    }
    TacticalCursorService.instance.setCursor(
      _game.resolveContextualCursorAt(
        pos,
        isMiddleDragging: _middleDown,
        touchMode: _touchMode,
      ),
    );
  }

  void _updateMouseEdgePan(Offset localPos, Size screenSize) {
    if (screenSize.width < 200 || screenSize.height < 160) {
      _game.mouseEdgePanVelocityPx = Offset.zero;
      return;
    }
    double axisSpeed(double distFromEdge) {
      if (distFromEdge >= _edgePanMarginPx) return 0.0;
      final t =
          ((_edgePanMarginPx - distFromEdge) / _edgePanMarginPx).clamp(0.0, 1.0);
      return _edgePanMinSpeedPx +
          (_edgePanMaxSpeedPx - _edgePanMinSpeedPx) * t * t;
    }

    var vx = 0.0;
    var vy = 0.0;
    if (localPos.dx < _edgePanMarginPx) {
      vx = -axisSpeed(localPos.dx);
    } else if (localPos.dx > screenSize.width - _edgePanMarginPx) {
      vx = axisSpeed(screenSize.width - localPos.dx);
    }
    if (localPos.dy < _edgePanMarginPx) {
      vy = -axisSpeed(localPos.dy);
    } else if (localPos.dy > screenSize.height - _edgePanMarginPx) {
      vy = axisSpeed(screenSize.height - localPos.dy);
    }
    _game.mouseEdgePanVelocityPx = Offset(vx, vy);
  }

  void _relaunchWithConfig(BattleLaunchConfig nextConfig) {
    ScreenOrientationService.instance.enterBattleLandscapeFromGesture();
    setState(() {
      _game.audio.stopBattleMusic();
      _game.hudNotifier.removeListener(_onHudTick);
      _submittedResult = false;
      _lastSavedReplay = null;
      _activeConfig = nextConfig;
      _showCampaignBriefing = nextConfig.campaignAct != null;
      _userPaused = false;
      _showBuildMenu = false;
      _touchMode = TacticalTouchMode.select;
      _initGameInstance();
    });
  }

  CampaignActSpec? get _nextCampaignAct {
    final cur = _activeConfig.campaignAct;
    if (cur == null) return null;
    final idx = CampaignActs.all.indexWhere((a) => a.id == cur.id);
    if (idx >= 0 && idx + 1 < CampaignActs.all.length) {
      return CampaignActs.all[idx + 1];
    }
    return null;
  }

  String _tierLabelForCrystals(int count) {
    if (count >= 3) return 'Tier III • Arma Suprema!';
    if (count == 2) return 'Tier II • Tanks & Naves';
    if (count == 1) return 'Tier I • Montaria & Monstros';
    return 'Tier 0 • Plugue Cristais!';
  }

  Widget _buildStrategicPhasePill(HudTelemetry hud) {
    final String label;
    final Color col;
    if (hud.aiDifficulty.isPacifist) {
      label = 'Modo Construtor';
      col = AppConfig.emeraldOk;
    } else if (hud.aiStrategicPhase == AiStrategicPhase.foundationPact) {
      final remSec = (hud.peaceGraceTicksRemaining / SimulationWorld.ticksPerSecond)
          .ceil()
          .clamp(0, 9999);
      final mm = remSec ~/ 60;
      final ss = (remSec % 60).toString().padLeft(2, '0');
      label = 'Pacto de Fundação $mm:$ss';
      col = AppConfig.cyanTactical;
    } else if (hud.aiStrategicPhase == AiStrategicPhase.sanctuaryContest) {
      label = 'Disputa Central';
      col = AppConfig.amberCore;
    } else {
      label = 'Fronteira Ativa';
      col = AppConfig.synapseCrimson;
    }
    return Container(
      key: const Key('battle_strategic_phase_pill'),
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: col.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(7),
        border: Border.all(color: col.withValues(alpha: 0.55)),
      ),
      child: Text(
        label,
        style: AppConfig.monoStyle(
          fontSize: 10.2,
          fontWeight: FontWeight.w700,
          color: col,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final screenSize = MediaQuery.sizeOf(context);
    final screenW = screenSize.width;
    final screenH = screenSize.height;
    final isCompactLandscape = screenH < 460;
    final isMobilePortraitBrowser =
        screenSize.shortestSide < 560 && screenH > screenW;
    final showPortraitGuard =
        isMobilePortraitBrowser && !_dismissedPortraitGuard;

    _syncPauseState(portraitGuardActive: showPortraitGuard);

    final mapSpec = TheaterMaps.byId(_game.mapId);

    return Scaffold(
      backgroundColor: AppConfig.bgVoid,
      body: Focus(
        focusNode: _focusNode,
        autofocus: true,
        onKeyEvent: _handleKeyEvent,
        child: MouseRegion(
          onHover: (hover) {
            _lastHoverPos = hover.localPosition;
            if (!showPortraitGuard &&
                _game.simWorld.matchStatus == MatchStatus.ongoing) {
              _updateMouseEdgePan(hover.localPosition, screenSize);
              _syncContextualCursor(hover.localPosition);
            } else {
              _game.mouseEdgePanVelocityPx = Offset.zero;
              TacticalCursorService.instance.resetToDefault();
            }
          },
          onExit: (_) {
            _lastHoverPos = null;
            _game.mouseEdgePanVelocityPx = Offset.zero;
            TacticalCursorService.instance.resetToDefault();
          },
          child: Stack(
            children: [
              // 1. Interactive Dual-Input RTS Viewport
              Positioned.fill(
                child: MouseRegion(
                  onHover: (hover) {
                    if (_game.pendingBuildSpecId != null) {
                      _game.buildHoverWorldCell =
                          _game.screenToWorldCell(hover.localPosition);
                    }
                  },
                  child: Listener(
                    onPointerDown: (event) {
                      _activePointers++;
                      _secondaryDown =
                          (event.buttons & kSecondaryMouseButton) != 0;
                      _middleDown = (event.buttons & kMiddleMouseButton) != 0;
                      if (_middleDown) {
                        _lastMiddlePos = event.localPosition;
                        _lastHoverPos = event.localPosition;
                        _game.dragSelectStartScreen = null;
                        _game.dragSelectCurrentScreen = null;
                        TacticalCursorService.instance
                            .setCursor(TacticalCursorKind.move);
                        return;
                      }
                      if (_secondaryDown) {
                        if (_game.pendingBuildSpecId != null) {
                          setState(() => _game.cancelBuildingPlacement());
                          _syncContextualCursor(event.localPosition);
                        } else {
                          _game.issueSmartContextOrderAtScreen(
                            event.localPosition,
                            forceAttackMove: false,
                          );
                        }
                      }
                    },
                    onPointerMove: (event) {
                      if (_middleDown &&
                          (event.buttons & kMiddleMouseButton) != 0) {
                        final prev = _lastMiddlePos ?? event.localPosition;
                        final delta = event.localPosition - prev;
                        _lastMiddlePos = event.localPosition;
                        _lastHoverPos = event.localPosition;
                        _game.panCameraByScreenDelta(delta);
                      }
                    },
                    onPointerUp: (event) {
                      _activePointers = (_activePointers - 1).clamp(0, 10);
                      final wasMiddle = _middleDown;
                      _secondaryDown = false;
                      _middleDown = false;
                      _lastMiddlePos = null;
                      if (wasMiddle) {
                        _syncContextualCursor(event.localPosition);
                      }
                    },
                    onPointerCancel: (_) {
                      _activePointers = 0;
                      final wasMiddle = _middleDown;
                      _secondaryDown = false;
                      _middleDown = false;
                      _lastMiddlePos = null;
                      if (wasMiddle) {
                        _syncContextualCursor();
                      }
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
                        if (_secondaryDown || _middleDown) return;
                        if (_game.pendingBuildSpecId != null) {
                          _game.buildHoverWorldCell =
                              _game.screenToWorldCell(details.localPosition);
                          final placed = _game
                              .tryConfirmBuildingAtScreen(details.localPosition);
                          if (placed) {
                            setState(() {
                              _showBuildMenu = false;
                              _touchMode = TacticalTouchMode.select;
                            });
                          }
                          return;
                        }
                        // Alt+Click or zero-latency Double-Tap -> Instant Camera Jump!
                        final nowMs = DateTime.now().millisecondsSinceEpoch;
                        final isDoubleTap = nowMs - _lastTapMs <= 300 &&
                            (details.localPosition - _lastTapPos).distance <=
                                28.0;
                        _lastTapMs = nowMs;
                        _lastTapPos = details.localPosition;
                        if (HardwareKeyboard.instance.isAltPressed ||
                            isDoubleTap) {
                          final cell =
                              _game.screenToWorldCell(details.localPosition);
                          _game.centerCameraOnWorldCell(cell.dx, cell.dy);
                          if (HardwareKeyboard.instance.isAltPressed) return;
                        }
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
                            !_middleDown &&
                            _game.pendingBuildSpecId == null &&
                            _touchMode == TacticalTouchMode.select) {
                          _game.dragSelectStartScreen = details.localFocalPoint;
                          _game.dragSelectCurrentScreen =
                              details.localFocalPoint;
                        }
                      },
                      onScaleUpdate: (details) {
                        if (_middleDown) return;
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
                        } else if (_game.pendingBuildSpecId != null) {
                          _game.buildHoverWorldCell =
                              _game.screenToWorldCell(details.localFocalPoint);
                        } else if (_game.dragSelectStartScreen != null) {
                          _game.dragSelectCurrentScreen =
                              details.localFocalPoint;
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
              ),

            // 2. Top Tactical Mana, Plugged Crystals Tier & Voice Transmission Bar
            SafeArea(
              bottom: false,
              child: Align(
                alignment: Alignment.topCenter,
                child: Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: isCompactLandscape ? 4 : 6,
                  ),
                  child: ValueListenableBuilder<HudTelemetry>(
                    valueListenable: _game.hudNotifier,
                    builder: (context, hud, _) {
                      return Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            padding: EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: isCompactLandscape ? 5 : 7,
                            ),
                            decoration: BoxDecoration(
                              color: AppConfig.bgPanel.withValues(alpha: 0.92),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: AppConfig.cyanTactical
                                    .withValues(alpha: 0.35),
                              ),
                            ),
                            child: SingleChildScrollView(
                              scrollDirection: Axis.horizontal,
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  InkWell(
                                    onTap: () => Navigator.of(context).pop(),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        const Icon(
                                          Icons.arrow_back_ios_new,
                                          size: 14,
                                          color: AppConfig.cyanTactical,
                                        ),
                                        const SizedBox(width: 4),
                                        Text(
                                          'Menu',
                                          style: AppConfig.uiStyle(
                                            fontSize: 12.5,
                                            fontWeight: FontWeight.w700,
                                            color: AppConfig.cyanTactical,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  if (!hud.isReplay) ...[
                                    _ResourceBadge(
                                      icon: TerraVeinIconKind.primordialMana,
                                      color: AppConfig.cyanTactical,
                                      label: 'Mana',
                                      value: '${hud.mana} (+${hud.manaPerSec}/s)',
                                    ),
                                    const SizedBox(width: 12),
                                    _ResourceBadge(
                                      icon: TerraVeinIconKind.energyCrystal,
                                      color: AppConfig.amberCore,
                                      label: 'Cristais',
                                      value:
                                          '${hud.pluggedCrystals} (${_tierLabelForCrystals(hud.pluggedCrystals)})',
                                    ),
                                    const SizedBox(width: 12),
                                    _ResourceBadge(
                                      icon: TerraVeinIconKind.troopSupply,
                                      color: AppConfig.emeraldOk,
                                      label: 'Tropas',
                                      value:
                                          '${hud.supplyUsed}/${hud.supplyCap}',
                                    ),
                                    const SizedBox(width: 10),
                                    if (_activeConfig.lockstepService == null) ...[
                                      _buildStrategicPhasePill(hud),
                                      const SizedBox(width: 10),
                                    ],
                                  ] else ...[
                                    Text(
                                      'REPLAY',
                                      style: AppConfig.displayStyle(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w700,
                                        letterSpacing: 1.1,
                                        color: AppConfig.amberCore,
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    for (final spd in const [1.0, 2.0, 4.0]) ...[
                                      InkWell(
                                        onTap: () => setState(
                                          () => _game.playbackSpeed = spd,
                                        ),
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 7,
                                            vertical: 2,
                                          ),
                                          decoration: BoxDecoration(
                                            color: _game.playbackSpeed == spd
                                                ? AppConfig.cyanTactical
                                                    .withValues(alpha: 0.25)
                                                : Colors.transparent,
                                            borderRadius:
                                                BorderRadius.circular(6),
                                            border: Border.all(
                                              color: AppConfig.cyanTactical
                                                  .withValues(alpha: 0.4),
                                            ),
                                          ),
                                          child: Text(
                                            '${spd.toInt()}x',
                                            style: AppConfig.monoStyle(
                                              fontSize: 11.0,
                                              fontWeight: FontWeight.w700,
                                              color: AppConfig.textPrimary,
                                            ),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 6),
                                    ],
                                  ],
                                  Text(
                                    '${mapSpec.name} • T${hud.tick} • #${hud.stateHashHex}',
                                    style: AppConfig.monoStyle(
                                      fontSize: 10.6,
                                      color: AppConfig.textMuted,
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  InkWell(
                                    onTap: () => setState(() =>
                                        _game.audio.muted = !_game.audio.muted),
                                    child: Icon(
                                      _game.audio.muted
                                          ? Icons.volume_off_rounded
                                          : Icons.music_note_rounded,
                                      size: 18,
                                      color: _game.audio.muted
                                          ? AppConfig.textMuted
                                          : AppConfig.cyanTactical,
                                    ),
                                  ),
                                  if (TacticalFullscreenButton.shouldShow) ...[
                                    const SizedBox(width: 6),
                                    const TacticalFullscreenButton(
                                      compact: true,
                                      iconOnly: true,
                                    ),
                                  ],
                                  if (_activeConfig.lockstepService ==
                                      null) ...[
                                    const SizedBox(width: 8),
                                    InkWell(
                                      onTap: () => setState(
                                        () => _userPaused = !_userPaused,
                                      ),
                                      child: Icon(
                                        _userPaused
                                            ? Icons.play_arrow_rounded
                                            : Icons.pause_rounded,
                                        size: 19,
                                        color: _userPaused
                                            ? AppConfig.amberCore
                                            : AppConfig.textMuted,
                                      ),
                                    ),
                                  ],
                                  const SizedBox(width: 8),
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
                            ),
                          ),

                          // Placement Helper Pill
                          if (hud.pendingBuildSpecId != null)
                            Container(
                              margin: const EdgeInsets.only(top: 4),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: AppConfig.emeraldOk
                                    .withValues(alpha: 0.22),
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(color: AppConfig.emeraldOk),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const TerraVeinIcon(
                                    kind: TerraVeinIconKind.energyCrystal,
                                    size: 14,
                                    color: AppConfig.amberCore,
                                  ),
                                  const SizedBox(width: 6),
                                  Flexible(
                                    child: Text(
                                      widget.catalog
                                              .byId(hud.pendingBuildSpecId!)
                                              .isEnergyCrystal
                                          ? 'Plugando ${widget.catalog.byId(hud.pendingBuildSpecId!).name}: toque num Santuário brilhante nas Veias!'
                                          : 'Construindo ${widget.catalog.byId(hud.pendingBuildSpecId!).name}: toque em terreno livre',
                                      style: AppConfig.uiStyle(
                                        fontSize: 12.2,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  InkWell(
                                    onTap: () => setState(
                                      _game.cancelBuildingPlacement,
                                    ),
                                    child: Text(
                                      'Cancelar',
                                      style: AppConfig.uiStyle(
                                        fontSize: 12.2,
                                        fontWeight: FontWeight.w700,
                                        color: AppConfig.synapseCrimson,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),

                          // Portuguese Voice Subtitle Banner (visible for ~4.6s matching studio voice)
                          ValueListenableBuilder<HeroVoiceTransmission?>(
                            valueListenable: _game.audio.voiceNotifier,
                            builder: (_, tx, _) {
                              if (tx == null) return const SizedBox.shrink();
                              final ageMs =
                                  DateTime.now().millisecondsSinceEpoch -
                                      tx.timestampMs;
                              if (ageMs > 4600) return const SizedBox.shrink();
                              final col =
                                  AppConfig.factionPrimaryColor(tx.faction);
                              return Container(
                                margin: const EdgeInsets.only(top: 4),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: AppConfig.bgVoid.withValues(alpha: 0.88),
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                    color: col.withValues(alpha: 0.65),
                                  ),
                                ),
                                child: Text(
                                  '🎙️ ${tx.heroName}: "${tx.phrasePtBr}"',
                                  style: AppConfig.uiStyle(
                                    fontSize: 12.2,
                                    fontWeight: FontWeight.w600,
                                    color: col,
                                  ),
                                ),
                              );
                            },
                          ),
                        ],
                      );
                    },
                  ),
                ),
              ),
            ),

            // 3. Left Tactical Minimap (with Flashing Combat Lightning) + Control Groups
            SafeArea(
              bottom: false,
              child: Align(
                alignment: Alignment.topLeft,
                child: Padding(
                  padding: EdgeInsets.only(
                    left: 10,
                    top: isCompactLandscape ? 42 : 54,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      TacticalMinimap(
                        game: _game,
                        width: isCompactLandscape ? 120 : 168,
                        height: isCompactLandscape ? 80 : 112,
                      ),
                      if (!_game.isReplayMode) ...[
                        const SizedBox(height: 5),
                        ValueListenableBuilder<HudTelemetry>(
                          valueListenable: _game.hudNotifier,
                          builder: (context, hud, _) {
                            return Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                for (final g in const [1, 2, 3, 4])
                                  Padding(
                                    padding: const EdgeInsets.only(right: 4),
                                    child: GestureDetector(
                                      onTap: () {
                                        if ((hud.controlGroupCounts[g] ?? 0) >
                                            0) {
                                          _game.selectControlGroup(g);
                                        } else {
                                          _game.assignControlGroup(g);
                                        }
                                      },
                                      onLongPress: () =>
                                          _game.assignControlGroup(g),
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 6,
                                          vertical: 3,
                                        ),
                                        decoration: BoxDecoration(
                                          color: AppConfig.bgPanel
                                              .withValues(alpha: 0.88),
                                          borderRadius:
                                              BorderRadius.circular(7),
                                          border: Border.all(
                                            color: (hud.controlGroupCounts[g] ??
                                                        0) >
                                                    0
                                                ? AppConfig.cyanTactical
                                                : Colors.white12,
                                          ),
                                        ),
                                        child: Text(
                                          'G$g:${hud.controlGroupCounts[g] ?? 0}',
                                          style: AppConfig.monoStyle(
                                            fontSize: 10.2,
                                            fontWeight: FontWeight.w700,
                                            color: AppConfig.textPrimary,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                              ],
                            );
                          },
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),

            // 4. Bottom Sovereign Command, Crystal Construction & Ultimate Weapon Forge Bar
            if (!_game.isReplayMode)
              SafeArea(
                top: false,
                child: Align(
                  alignment: Alignment.bottomCenter,
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(
                      10,
                      0,
                      10,
                      isCompactLandscape ? 4 : 8,
                    ),
                    child: ValueListenableBuilder<HudTelemetry>(
                      valueListenable: _game.hudNotifier,
                      builder: (context, hud, _) {
                        return Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (_showBuildMenu)
                              Container(
                                margin: const EdgeInsets.only(bottom: 5),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color:
                                      AppConfig.bgPanel.withValues(alpha: 0.95),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: AppConfig.emeraldOk
                                        .withValues(alpha: 0.5),
                                  ),
                                ),
                                child: SingleChildScrollView(
                                  scrollDirection: Axis.horizontal,
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      for (final sId
                                          in _factionBuildStructures) ...[
                                        Builder(
                                          builder: (_) {
                                            final sSpec =
                                                widget.catalog.byId(sId);
                                            final unlocked = _game.simWorld
                                                .isSpecUnlockedForTeam(
                                              _game.localTeam,
                                              sSpec,
                                            );
                                            final canAfford =
                                                hud.mana >= sSpec.manaCost;
                                            final reqTag = sSpec
                                                        .requiredCrystals >
                                                    0
                                                ? ' [${sSpec.requiredCrystals}💎]'
                                                : '';
                                            return Padding(
                                              padding: const EdgeInsets.only(
                                                right: 6,
                                              ),
                                              child: _ActionSmallButton(
                                                vectorIcon: sSpec
                                                        .isEnergyCrystal
                                                    ? TerraVeinIconKind
                                                        .energyCrystal
                                                    : TerraVeinIconKind
                                                        .citadelReactor,
                                                label: unlocked
                                                    ? '${sSpec.name} (${sSpec.manaCost} Mana)'
                                                    : '🔒 ${sSpec.name}$reqTag',
                                                enabled: unlocked && canAfford,
                                                borderColor:
                                                    sSpec.isEnergyCrystal
                                                        ? AppConfig.amberCore
                                                        : AppConfig.emeraldOk,
                                                compact: isCompactLandscape,
                                                onTap: () {
                                                  setState(() {
                                                    _game.startBuildingPlacement(
                                                      sId,
                                                    );
                                                    _touchMode =
                                                        TacticalTouchMode
                                                            .buildPlace;
                                                  });
                                                },
                                              ),
                                            );
                                          },
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                              ),

                            Container(
                              padding: EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: isCompactLandscape ? 6 : 9,
                              ),
                              decoration: BoxDecoration(
                                color:
                                    AppConfig.bgPanel.withValues(alpha: 0.94),
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: AppConfig.cyanTactical
                                      .withValues(alpha: 0.35),
                                ),
                              ),
                              child: SingleChildScrollView(
                                scrollDirection: Axis.horizontal,
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    if (hud.selectedPrimarySpecId != null &&
                                        widget.catalog.containsId(
                                          hud.selectedPrimarySpecId!,
                                        )) ...[
                                      Builder(
                                        builder: (_) {
                                          final selSpec = widget.catalog
                                              .byId(hud.selectedPrimarySpecId!);
                                          return Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Model3DPreviewWidget(
                                                spec: selSpec,
                                                size:
                                                    isCompactLandscape ? 32 : 38,
                                                phase: hud.visualTime,
                                                heroMounted:
                                                    selSpec.isCommander &&
                                                        hud.heroMounted,
                                                heroHasUltimate:
                                                    selSpec.isCommander &&
                                                        hud.heroHasUltimateWeapon,
                                                hpRatio: (hud.selectedHp /
                                                        hud.selectedMaxHp)
                                                    .clamp(0.0, 1.0),
                                                shieldRatio:
                                                    hud.selectedMaxShield > 0
                                                        ? (hud.selectedShield /
                                                                hud.selectedMaxShield)
                                                            .clamp(0.0, 1.0)
                                                        : 0.0,
                                              ),
                                              const SizedBox(width: 6),
                                              Column(
                                                mainAxisSize: MainAxisSize.min,
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                children: [
                                                  Text(
                                                    hud.selectedCount > 1
                                                        ? '${selSpec.name.split(" ").first} (+${hud.selectedCount - 1})'
                                                        : selSpec.name
                                                            .split(' ')
                                                            .take(2)
                                                            .join(' '),
                                                    style: AppConfig.uiStyle(
                                                      fontSize:
                                                          isCompactLandscape
                                                              ? 11.2
                                                              : 12.2,
                                                      fontWeight:
                                                          FontWeight.w700,
                                                      color: AppConfig
                                                          .textPrimary,
                                                    ),
                                                  ),
                                                  Text(
                                                    '${hud.selectedHp}/${hud.selectedMaxHp} HP',
                                                    style: AppConfig.monoStyle(
                                                      fontSize: 9.8,
                                                      fontWeight:
                                                          FontWeight.w700,
                                                      color:
                                                          AppConfig.emeraldOk,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                              const SizedBox(width: 8),
                                              Container(
                                                width: 1,
                                                height: 24,
                                                color: Colors.white12,
                                              ),
                                              const SizedBox(width: 8),
                                            ],
                                          );
                                        },
                                      ),
                                    ],
                                    _ModeButton(
                                      icon: Icons.ads_click,
                                      fallbackIcon: Icons.select_all_rounded,
                                      label: 'Selecionar',
                                      compact: isCompactLandscape,
                                      active: _touchMode ==
                                          TacticalTouchMode.select,
                                      onTap: () => setState(() {
                                        _game.cancelBuildingPlacement();
                                        _touchMode = TacticalTouchMode.select;
                                      }),
                                    ),
                                    const SizedBox(width: 6),
                                    _ModeButton(
                                      icon: null,
                                      fallbackIcon: Icons.open_with_rounded,
                                      label: 'Mover',
                                      compact: isCompactLandscape,
                                      active:
                                          _touchMode == TacticalTouchMode.move,
                                      onTap: () => setState(() =>
                                          _touchMode = TacticalTouchMode.move),
                                    ),
                                    const SizedBox(width: 6),
                                    _ModeButton(
                                      icon: null,
                                      fallbackIcon: Icons.gps_fixed_rounded,
                                      label: 'Atacar (F)',
                                      compact: isCompactLandscape,
                                      active: _touchMode ==
                                          TacticalTouchMode.attackMove,
                                      activeColor: AppConfig.synapseCrimson,
                                      onTap: () => setState(() => _touchMode =
                                          TacticalTouchMode.attackMove),
                                    ),
                                    const SizedBox(width: 6),
                                    _ModeButton(
                                      icon: null,
                                      fallbackIcon: Icons.construction_rounded,
                                      label: 'Construir (B)',
                                      compact: isCompactLandscape,
                                      active: _showBuildMenu,
                                      activeColor: AppConfig.emeraldOk,
                                      onTap: () => setState(
                                        () => _showBuildMenu = !_showBuildMenu,
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    if (hud.commanderName != null) ...[
                                      _ActionSmallButton(
                                        leadingWidget: SovereignCrestWidget(
                                          faction: hud.localFaction,
                                          size: isCompactLandscape ? 14 : 16,
                                          highlighted: true,
                                        ),
                                        label:
                                            '${hud.commanderName}${hud.heroMounted ? " • Montado" : ""}${hud.heroHasUltimateWeapon ? " • Ω" : ""}',
                                        borderColor: AppConfig.amberCore,
                                        compact: isCompactLandscape,
                                        onTap: _game.selectSovereignHero,
                                      ),
                                      const SizedBox(width: 6),
                                    ],
                                    _ActionSmallButton(
                                      vectorIcon: TerraVeinIconKind.troopSupply,
                                      label: 'Exército',
                                      compact: isCompactLandscape,
                                      onTap: _game.selectAllCombatUnits,
                                    ),
                                    if (hud.commanderEntityId != null &&
                                        hud.commanderAbilityName != null) ...[
                                      const SizedBox(width: 6),
                                      _ActionSmallButton(
                                        vectorIcon:
                                            TerraVeinIconKind.uniquePower,
                                        label: hud.commanderCooldownTicks == 0
                                            ? '⚡ ${hud.commanderAbilityName} (Q)'
                                            : 'Poder ${(hud.commanderCooldownTicks / 20).ceil()}s',
                                        enabled:
                                            hud.commanderCooldownTicks == 0,
                                        borderColor: AppConfig.cyanTactical,
                                        compact: isCompactLandscape,
                                        onTap: _game.triggerCommanderAbility,
                                      ),
                                    ],
                                    if (hud.selectedProdQueueCount > 0) ...[
                                      const SizedBox(width: 6),
                                      _ActionSmallButton(
                                        icon: Icons.cancel_outlined,
                                        label:
                                            'Fila (${hud.selectedProdQueueCount}) ×',
                                        borderColor: AppConfig.synapseCrimson,
                                        compact: isCompactLandscape,
                                        onTap: _game.cancelSelectedProduction,
                                      ),
                                    ],
                                    const SizedBox(width: 8),
                                    Container(
                                      width: 1,
                                      height: 24,
                                      color: Colors.white12,
                                    ),
                                    const SizedBox(width: 8),
                                    for (final uId
                                        in _factionCraftAndTrainIds) ...[
                                      Builder(
                                        builder: (_) {
                                          final uSpec =
                                              widget.catalog.byId(uId);
                                          final isUlt = uSpec.isUltimateWeapon;
                                          final alreadyHasUlt = isUlt &&
                                              _game.simWorld
                                                  .teamHasUltimateWeaponOrQueued(
                                                _game.localTeam,
                                              );
                                          final unlocked = _game.simWorld
                                              .isSpecUnlockedForTeam(
                                            _game.localTeam,
                                            uSpec,
                                          );
                                          final canAfford =
                                              hud.mana >= uSpec.manaCost;
                                          final shortName =
                                              uSpec.name.split(' ').take(2).join(' ');
                                          final label = alreadyHasUlt
                                              ? '✅ $shortName'
                                              : (unlocked
                                                  ? '+$shortName (${uSpec.manaCost})'
                                                  : '🔒 $shortName [${uSpec.requiredCrystals}💎]');
                                          return Padding(
                                            padding: const EdgeInsets.only(
                                              right: 6,
                                            ),
                                            child: _ActionSmallButton(
                                              vectorIcon: isUlt ||
                                                      uSpec.isAircraft
                                                  ? TerraVeinIconKind
                                                      .airSupremacyUltimate
                                                  : (uSpec.isMachine
                                                      ? TerraVeinIconKind
                                                          .heavyTank
                                                      : (uSpec.isMount
                                                          ? TerraVeinIconKind
                                                              .mount3d
                                                          : (uSpec.isHarvester
                                                              ? TerraVeinIconKind
                                                                  .citadelReactor
                                                              : TerraVeinIconKind
                                                                  .bioTitanMonster))),
                                              label: label,
                                              enabled: unlocked &&
                                                  canAfford &&
                                                  !alreadyHasUlt,
                                              borderColor: isUlt
                                                  ? AppConfig.amberCore
                                                  : Colors.white24,
                                              compact: isCompactLandscape,
                                              onTap: () => _game
                                                  .queueUnitProduction(uId),
                                            ),
                                          );
                                        },
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                  ),
                ),
              ),

            // 5. Campaign Narrative Briefing Modal Overlay
            if (_showCampaignBriefing &&
                _activeConfig.campaignAct != null &&
                !showPortraitGuard)
              Container(
                color: Colors.black87,
                alignment: Alignment.center,
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(14),
                  child: Container(
                    constraints: const BoxConstraints(maxWidth: 540),
                    padding: EdgeInsets.all(isCompactLandscape ? 16 : 24),
                    decoration: BoxDecoration(
                      color: AppConfig.bgCard,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: AppConfig.cyanTactical,
                        width: 1.6,
                      ),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _activeConfig.campaignAct!.yearLabel,
                          style: AppConfig.monoStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: AppConfig.amberCore,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          _activeConfig.campaignAct!.title,
                          style: AppConfig.displayStyle(
                            fontSize: isCompactLandscape ? 16.5 : 19.0,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 1.0,
                            color: AppConfig.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Transmissão Soberana — ${_activeConfig.campaignAct!.commanderSpeaker}:',
                          style: AppConfig.uiStyle(
                            fontSize: 13.0,
                            fontWeight: FontWeight.w700,
                            color: AppConfig.cyanTactical,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          _activeConfig.campaignAct!.briefingText,
                          style: AppConfig.uiStyle(
                            fontSize: 13.8,
                            fontWeight: FontWeight.w500,
                            height: 1.44,
                            color: AppConfig.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: AppConfig.bgVoid,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.flag_rounded,
                                size: 17,
                                color: AppConfig.emeraldOk,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  _activeConfig.campaignAct!.tacticalObjective,
                                  style: AppConfig.uiStyle(
                                    fontSize: 12.8,
                                    fontWeight: FontWeight.w600,
                                    color: AppConfig.emeraldOk,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),
                        Align(
                          alignment: Alignment.centerRight,
                          child: FilledButton.icon(
                            onPressed: () {
                              ScreenOrientationService.instance
                                  .enterBattleLandscapeFromGesture();
                              setState(() => _showCampaignBriefing = false);
                            },
                            icon: const Icon(Icons.play_arrow_rounded),
                            label: const Text('ASSUMIR COMANDO'),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

            // 6. Match Victory / Defeat Overlay
            ValueListenableBuilder<HudTelemetry>(
              valueListenable: _game.hudNotifier,
              builder: (context, hud, _) {
                if (hud.matchStatus == MatchStatus.ongoing) {
                  return const SizedBox.shrink();
                }
                final won = hud.didLocalTeamWin;
                final nextAct = won ? _nextCampaignAct : null;
                return Container(
                  color: Colors.black87,
                  alignment: Alignment.center,
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(14),
                    child: Container(
                      constraints: const BoxConstraints(maxWidth: 480),
                      padding: EdgeInsets.all(isCompactLandscape ? 16 : 24),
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
                            size: isCompactLandscape ? 40 : 52,
                            color: won
                                ? AppConfig.amberCore
                                : AppConfig.synapseCrimson,
                          ),
                          const SizedBox(height: 10),
                          Text(
                            won
                                ? (hud.winningCauseCode ==
                                        SimulationWorld
                                            .winCauseCommanderEliminated
                                    ? 'SOBERANO INIMIGO ELIMINADO — VITÓRIA!'
                                    : 'SOBERANIA DA TERRA 3021 CONQUISTADA!')
                                : (hud.winningCauseCode ==
                                        SimulationWorld
                                            .winCauseCommanderEliminated
                                    ? 'SEU SOBERANO TOMBOU EM COMBATE!'
                                    : 'SANTUÁRIOS PERDIDOS — DERROTA TÁTICA'),
                            textAlign: TextAlign.center,
                            style: AppConfig.displayStyle(
                              fontSize: isCompactLandscape ? 16 : 18.5,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 1.2,
                              color: AppConfig.textPrimary,
                            ),
                          ),
                          if (hud.winningCauseCode ==
                              SimulationWorld.winCauseCommanderEliminated) ...[
                            const SizedBox(height: 6),
                            Text(
                              won
                                  ? 'O Personagem Principal inimigo foi derrotado. A partida encerra imediatamente com sua hegemonia!'
                                  : 'A queda do Personagem Principal encerra imediatamente a partida.',
                              textAlign: TextAlign.center,
                              style: AppConfig.uiStyle(
                                fontSize: 12.6,
                                fontWeight: FontWeight.w600,
                                color: won
                                    ? AppConfig.emeraldOk
                                    : AppConfig.amberCore,
                              ),
                            ),
                          ],
                          const SizedBox(height: 6),
                          Text(
                            'Ticks simulados: ${hud.tick}  •  Hash final: ${hud.stateHashHex}',
                            style: AppConfig.monoStyle(
                              fontSize: 11.5,
                              color: AppConfig.textMuted,
                            ),
                          ),
                          const SizedBox(height: 14),
                          Wrap(
                            spacing: 10,
                            runSpacing: 8,
                            alignment: WrapAlignment.center,
                            children: [
                              if (nextAct != null)
                                FilledButton.icon(
                                  onPressed: () => _relaunchWithConfig(
                                    BattleLaunchConfig(
                                      mode: 'campaign',
                                      mapId: nextAct.mapId,
                                      playerFaction: nextAct.playerFaction,
                                      enemyFaction: nextAct.enemyFaction,
                                      difficulty: nextAct.difficulty,
                                      rngSeed: nextAct.defaultSeed,
                                      campaignAct: nextAct,
                                    ),
                                  ),
                                  icon: const Icon(Icons.skip_next_rounded),
                                  label: Text('Avançar: ${nextAct.title}'),
                                ),
                              FilledButton.tonalIcon(
                                onPressed: () => _relaunchWithConfig(
                                  BattleLaunchConfig(
                                    mode: _activeConfig.mode,
                                    mapId: _activeConfig.mapId,
                                    playerFaction: _activeConfig.playerFaction,
                                    enemyFaction: _activeConfig.enemyFaction,
                                    difficulty: _activeConfig.difficulty,
                                    rngSeed:
                                        DateTime.now().millisecondsSinceEpoch &
                                            0x7FFFFFFF,
                                    campaignAct: _activeConfig.campaignAct,
                                  ),
                                ),
                                icon: const Icon(Icons.replay_rounded),
                                label: const Text('Nova Batalha'),
                              ),
                              if (_lastSavedReplay != null)
                                OutlinedButton.icon(
                                  onPressed: () => _relaunchWithConfig(
                                    BattleLaunchConfig(
                                      mode: 'replay',
                                      mapId: _lastSavedReplay!.mapId,
                                      replay: _lastSavedReplay,
                                    ),
                                  ),
                                  icon: const Icon(Icons.movie_outlined),
                                  label: const Text('Ver Replay'),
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
                  ),
                );
              },
            ),

            // 7. Mobile Browser Landscape Guard
            if (showPortraitGuard)
              Container(
                color: const Color(0xF0050A14),
                alignment: Alignment.center,
                padding: const EdgeInsets.all(24),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 360),
                  child: Container(
                    padding: const EdgeInsets.all(22),
                    decoration: BoxDecoration(
                      color: AppConfig.bgCard,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: AppConfig.cyanTactical,
                        width: 1.8,
                      ),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.screen_rotation_rounded,
                          size: 54,
                          color: AppConfig.cyanTactical,
                        ),
                        const SizedBox(height: 14),
                        Text(
                          'VIRE O CELULAR NA HORIZONTAL',
                          textAlign: TextAlign.center,
                          style: AppConfig.displayStyle(
                            fontSize: 16.5,
                            fontWeight: FontWeight.w900,
                            color: AppConfig.textPrimary,
                            letterSpacing: 1.1,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'O campo de batalha de TERRAVEIN: SOVEREIGNS OF 3021 opera em modo Paisagem (tela deitada) para visão panorâmica total das Veias de Tecnologia.',
                          textAlign: TextAlign.center,
                          style: AppConfig.uiStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w500,
                            height: 1.44,
                            color: AppConfig.textMuted,
                          ),
                        ),
                        const SizedBox(height: 16),
                        SizedBox(
                          width: double.infinity,
                          child: FilledButton.icon(
                            onPressed: () {
                              ScreenOrientationService.instance
                                  .enterBattleLandscapeFromGesture();
                            },
                            icon: const Icon(Icons.fullscreen_rounded),
                            label: const Text('Virar Automaticamente'),
                          ),
                        ),
                        const SizedBox(height: 6),
                        TextButton(
                          onPressed: () =>
                              setState(() => _dismissedPortraitGuard = true),
                          child: Text(
                            'Continuar mesmo assim',
                            style: AppConfig.uiStyle(
                              fontSize: 12.2,
                              color: AppConfig.textMuted,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
        ),
      ),
    );
  }
}

class _ResourceBadge extends StatelessWidget {
  final TerraVeinIconKind icon;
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
        TerraVeinIcon(kind: icon, size: 14, color: color),
        const SizedBox(width: 5),
        Text(
          '$label: ',
          style: AppConfig.uiStyle(
            fontSize: 12.0,
            fontWeight: FontWeight.w600,
            color: AppConfig.textMuted,
          ),
        ),
        Text(
          value,
          style: AppConfig.monoStyle(
            fontSize: 11.4,
            fontWeight: FontWeight.w700,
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
  final bool compact;
  final Color activeColor;
  final VoidCallback onTap;

  const _ModeButton({
    required this.icon,
    required this.fallbackIcon,
    required this.label,
    required this.active,
    this.compact = false,
    this.activeColor = AppConfig.cyanTactical,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: compact ? 8 : 10,
          vertical: compact ? 5 : 7,
        ),
        decoration: BoxDecoration(
          color: active ? activeColor.withValues(alpha: 0.24) : Colors.white10,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: active ? activeColor : Colors.white24,
            width: active ? 1.5 : 1.0,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon ?? fallbackIcon,
              size: compact ? 14 : 16,
              color: active ? activeColor : AppConfig.textPrimary,
            ),
            const SizedBox(width: 5),
            Text(
              label,
              style: AppConfig.uiStyle(
                fontSize: compact ? 11.5 : 12.5,
                fontWeight: FontWeight.w700,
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
  final IconData? icon;
  final TerraVeinIconKind? vectorIcon;
  final Widget? leadingWidget;
  final String label;
  final bool enabled;
  final bool compact;
  final Color borderColor;
  final VoidCallback onTap;

  const _ActionSmallButton({
    this.icon,
    this.vectorIcon,
    this.leadingWidget,
    required this.label,
    this.enabled = true,
    this.compact = false,
    this.borderColor = Colors.white24,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final fg = enabled ? AppConfig.textPrimary : AppConfig.textMuted;
    final iconDim = compact ? 13.5 : 15.0;
    return Opacity(
      opacity: enabled ? 1.0 : 0.45,
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: enabled ? onTap : null,
        child: Container(
          padding: EdgeInsets.symmetric(
            horizontal: compact ? 8 : 10,
            vertical: compact ? 5 : 7,
          ),
          decoration: BoxDecoration(
            color: Colors.white10,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: borderColor),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (leadingWidget != null)
                leadingWidget!
              else if (vectorIcon != null)
                TerraVeinIcon(kind: vectorIcon!, size: iconDim, color: fg)
              else if (icon != null)
                Icon(icon, size: iconDim, color: fg),
              const SizedBox(width: 5),
              Text(
                label,
                style: AppConfig.uiStyle(
                  fontSize: compact ? 11.4 : 12.2,
                  fontWeight: FontWeight.w600,
                  color: fg,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
