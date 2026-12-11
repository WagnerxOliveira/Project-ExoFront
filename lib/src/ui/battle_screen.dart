import 'dart:math' as math;

import 'package:exofront_core/exofront_core.dart';
import 'package:flame/game.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../config/app_config.dart';
import '../game/exofront_flame_game.dart';
import '../services/commander_service.dart';
import '../services/lockstep_room_service.dart';
import '../services/match_download_service.dart';
import '../services/progression_and_replay_service.dart';
import '../services/screen_orientation_service.dart';
import '../services/tactical_audio_service.dart';
import '../services/tactical_cursor_service.dart';
import 'codex_dialog.dart';
import 'widgets/post_match_dossier_overlay.dart';
import 'widgets/tactical_analog_clock.dart';
import 'widgets/tactical_art_icons.dart';
import 'widgets/tactical_command_deck_hud.dart';
import 'widgets/tactical_fullscreen_button.dart';
import 'widgets/tactical_minimap.dart';
import 'widgets/terravein_icons.dart';

/// Locked at RMB press (`onPointerDown`) so `RMB Empty-Start Sweep Selection` never flips
/// mid-drag into movement commands after touching the first allied troop/Sovereign (`v6.6.0+44`).
enum RmbGestureMode {
  none,
  commandFollow,
  sweepSelect,
  structureRallyCandidate,
}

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
  bool _isHoldingKeyB = false;
  bool _suppressBuildMenuUntilKeyBRelease = false;
  bool _showCampaignBriefing = false;
  bool _userPaused = false;
  bool _dismissedPortraitGuard = false;
  bool _primaryDown = false;
  bool _primaryIsMouse = false;
  bool _primaryDraggingBox = false;
  bool _primaryStartedOnEmptyGround = false;
  bool _primaryPanningCamera = false;
  Offset? _lastPrimaryPanPos;
  bool _touchSingleFingerPanning = false;
  Offset? _primaryDownPos;
  bool _secondaryDown = false;
  RmbGestureMode _rmbGestureMode = RmbGestureMode.none;
  Offset? _rmbDownPos;
  int _lastRmbFollowMs = 0;
  Offset? _lastRmbFollowCell;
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
  MatchPostReport? _lastPostReport;

  void _cancelAllPendingPlacementAndTargetModes() {
    _game.cancelBuildingPlacement();
    _game.cancelIcbmTargetMode();
    _touchMode = TacticalTouchMode.select;
    _primaryDown = false;
    _primaryIsMouse = false;
    _primaryDraggingBox = false;
    _primaryStartedOnEmptyGround = false;
    _primaryPanningCamera = false;
    _lastPrimaryPanPos = null;
    _touchSingleFingerPanning = false;
    _primaryDownPos = null;
    _secondaryDown = false;
    _rmbGestureMode = RmbGestureMode.none;
    _rmbDownPos = null;
    _lastRmbFollowCell = null;
    _game.endRmbSweepSelection(cancelled: true);
  }

  static const double _edgePanMarginPx = 36.0;
  static const double _edgePanMinSpeedPx = 950.0;
  static const double _edgePanMaxSpeedPx = 1550.0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    HardwareKeyboard.instance.addHandler(_handleGlobalHardwareKey);
    ScreenOrientationService.instance.enforceLandscapeGameMode();
    _activeConfig = widget.config;
    _showCampaignBriefing = _activeConfig.campaignAct != null;
    _initGameInstance();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      ScreenOrientationService.instance.enforceLandscapeGameMode();
    } else if (_isHoldingKeyB || _showBuildMenu) {
      setState(() {
        _isHoldingKeyB = false;
        _suppressBuildMenuUntilKeyBRelease = false;
        _showBuildMenu = false;
      });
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
      _showBuildMenu = false;
      _isHoldingKeyB = false;
      _suppressBuildMenuUntilKeyBRelease = false;
      _cancelAllPendingPlacementAndTargetModes();
      final mapSpec = TheaterMaps.byId(_game.mapId);
      _lastPostReport = MatchPostReport.capture(
        world: _game.simWorld,
        localTeam: _game.localTeam,
        mapId: _game.mapId,
        mapName: mapSpec.name,
        mode: _activeConfig.mode,
      );
      if (!_game.isReplayMode) {
        final won = hud.didLocalTeamWin;
        final factionStr = hud.localFaction.name;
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
      } else {
        _lastSavedReplay = _activeConfig.replay;
      }
      if (mounted) {
        setState(() {});
      }
    }
  }

  @override
  void dispose() {
    HardwareKeyboard.instance.removeHandler(_handleGlobalHardwareKey);
    TacticalCursorService.instance.resetToDefault();
    WidgetsBinding.instance.removeObserver(this);
    _game.audio.stopAllActiveSfxAndLoops();
    _game.hudNotifier.removeListener(_onHudTick);
    _activeConfig.lockstepService?.disconnect();
    _focusNode.dispose();
    super.dispose();
  }

  bool _handleGlobalHardwareKey(KeyEvent event) {
    if (!mounted) return false;
    final route = ModalRoute.of(context);
    if (route != null && !route.isCurrent) return false;
    return _handleKeyEvent(_focusNode, event) == KeyEventResult.handled;
  }

  FactionSpec get _localFactionSpec =>
      widget.catalog.factionById(_game.simWorld.factionOfTeam(_game.localTeam));

  List<String> get _factionBuildStructures =>
      _localFactionSpec.allBuildableStructureIds;

  List<String> get _factionCraftAndTrainIds =>
      _localFactionSpec.sovereignSpecialTroopIds;

  int? _currentSelectedArsenalEntityId(HudTelemetry hud) =>
      hud.selectedStructureEntityId ??
      (_game.selectedEntityIds.isNotEmpty ? _game.selectedEntityIds.first : null);

  /// `v6.2.0+40`: Left-clicking ANY character, troop, builder, or building strictly selects it —
  /// the build/troop matrix NEVER auto-opens without holding `[B]` on the keyboard!
  bool _shouldShowContextArsenal(HudTelemetry hud) => false;

  void _enterManualIcbmTargetMode(int reactorEntityId) {
    _game.enterIcbmTargetMode(reactorEntityId);
    setState(() {
      _showBuildMenu = false;
      _touchMode = TacticalTouchMode.icbmTarget;
    });
    _syncContextualCursor();
  }

  bool _trySelectBuildStructureByIndex(int bIdx) {
    final structs = _factionBuildStructures;
    if (bIdx < 0 || bIdx >= structs.length) return false;
    final sId = structs[bIdx];
    final sSpec = widget.catalog.byId(sId);
    final unlocked = _game.simWorld.isSpecUnlockedForTeam(
      _game.localTeam,
      sSpec,
    );
    final withinLimit = _game.simWorld.canTeamBuildSpec(_game.localTeam, sSpec);
    final canAfford =
        _game.simWorld.teamMinerals[_game.localTeam] >= sSpec.manaCost;
    if (!unlocked || !withinLimit || !canAfford) return false;
    setState(() {
      _game.cancelIcbmTargetMode();
      _game.startBuildingPlacement(sId);
      _touchMode = TacticalTouchMode.buildPlace;
      _showBuildMenu = false;
      if (_isHoldingKeyB) {
        _suppressBuildMenuUntilKeyBRelease = true;
      }
    });
    _syncContextualCursor();
    return true;
  }

  KeyEventResult _handleKeyEvent(FocusNode node, KeyEvent event) {
    final pressed = HardwareKeyboard.instance.logicalKeysPressed;
    final ctrlHeld = pressed.contains(LogicalKeyboardKey.controlLeft) ||
        pressed.contains(LogicalKeyboardKey.controlRight);
    final shiftHeld = pressed.contains(LogicalKeyboardKey.shiftLeft) ||
        pressed.contains(LogicalKeyboardKey.shiftRight);
    final altHeld = pressed.contains(LogicalKeyboardKey.altLeft) ||
        pressed.contains(LogicalKeyboardKey.altRight);

    // Camera keyboard pan dedicated to Arrow Keys (and optional Alt + WASD) so plain A/S/W never pan accidentally!
    var dx = 0.0;
    var dy = 0.0;
    if (pressed.contains(LogicalKeyboardKey.arrowLeft) ||
        (altHeld && pressed.contains(LogicalKeyboardKey.keyA))) {
      dx -= 1;
    }
    if (pressed.contains(LogicalKeyboardKey.arrowRight) ||
        (altHeld && pressed.contains(LogicalKeyboardKey.keyD))) {
      dx += 1;
    }
    if (pressed.contains(LogicalKeyboardKey.arrowUp) ||
        (altHeld && pressed.contains(LogicalKeyboardKey.keyW))) {
      dy -= 1;
    }
    if (pressed.contains(LogicalKeyboardKey.arrowDown) ||
        (altHeld && pressed.contains(LogicalKeyboardKey.keyS))) {
      dy += 1;
    }
    _game.keyboardPanDir = Offset(dx, dy);

    if (event is KeyDownEvent) {
      if (event.logicalKey == LogicalKeyboardKey.f11 ||
          (altHeld &&
              (event.logicalKey == LogicalKeyboardKey.enter ||
                  event.logicalKey == LogicalKeyboardKey.numpadEnter))) {
        ScreenOrientationService.instance.toggleFullscreen();
        return KeyEventResult.handled;
      }
      if (event.logicalKey == LogicalKeyboardKey.keyM) {
        setState(() => _game.audio.muted = !_game.audio.muted);
        return KeyEventResult.handled;
      }
      if (event.logicalKey == LogicalKeyboardKey.keyP &&
          _activeConfig.lockstepService == null &&
          !_showCampaignBriefing &&
          _game.simWorld.matchStatus == MatchStatus.ongoing) {
        setState(() => _userPaused = !_userPaused);
        return KeyEventResult.handled;
      }
      if (event.logicalKey == LogicalKeyboardKey.escape) {
        setState(() {
          _cancelAllPendingPlacementAndTargetModes();
          _showBuildMenu = false;
          if (_isHoldingKeyB) {
            _suppressBuildMenuUntilKeyBRelease = true;
          }
        });
        _syncContextualCursor();
        return KeyEventResult.handled;
      }

      // Block gameplay command/HUD-mode hotkeys during Replay, Campaign Briefing, or after Match End
      if (_game.isReplayMode ||
          _showCampaignBriefing ||
          _game.simWorld.matchStatus != MatchStatus.ongoing) {
        if (event.logicalKey == LogicalKeyboardKey.keyH) {
          _game.pulseHotkeyFlash('H');
          _game.toggleSmartCameraLock();
        } else if (event.logicalKey == LogicalKeyboardKey.space) {
          _game.pulseHotkeyFlash('H');
          _game.selectSovereignHero(centerCamera: true);
        }
        return KeyEventResult.handled;
      }

      final fGroup = switch (event.logicalKey) {
        LogicalKeyboardKey.f1 => 1,
        LogicalKeyboardKey.f2 => 2,
        LogicalKeyboardKey.f3 => 3,
        LogicalKeyboardKey.f4 => 4,
        _ => 0,
      };
      if (fGroup > 0) {
        if (ctrlHeld) {
          _game.assignControlGroup(fGroup);
        } else {
          _game.selectControlGroup(fGroup);
        }
        return KeyEventResult.handled;
      }

      if (event.logicalKey == LogicalKeyboardKey.keyH) {
        _game.pulseHotkeyFlash('H');
        _game.toggleSmartCameraLock();
      } else if (event.logicalKey == LogicalKeyboardKey.space) {
        _game.pulseHotkeyFlash('H');
        _game.selectSovereignHero(centerCamera: true);
      } else if (_showBuildMenu &&
          (event.logicalKey == LogicalKeyboardKey.keyZ ||
              event.logicalKey == LogicalKeyboardKey.keyX ||
              event.logicalKey == LogicalKeyboardKey.keyC ||
              event.logicalKey == LogicalKeyboardKey.keyV ||
              event.logicalKey == LogicalKeyboardKey.keyG ||
              event.logicalKey == LogicalKeyboardKey.keyN ||
              event.logicalKey == LogicalKeyboardKey.keyJ ||
              event.logicalKey == LogicalKeyboardKey.keyK ||
              event.logicalKey == LogicalKeyboardKey.keyL ||
              event.logicalKey == LogicalKeyboardKey.keyU)) {
        final bIdx = switch (event.logicalKey) {
          LogicalKeyboardKey.keyZ => 0,
          LogicalKeyboardKey.keyX => 1,
          LogicalKeyboardKey.keyC => 2,
          LogicalKeyboardKey.keyV => 3,
          LogicalKeyboardKey.keyG => 4,
          LogicalKeyboardKey.keyN => 5,
          LogicalKeyboardKey.keyJ => 6,
          LogicalKeyboardKey.keyK => 7,
          LogicalKeyboardKey.keyL => 8,
          LogicalKeyboardKey.keyU => 9,
          _ => -1,
        };
        _trySelectBuildStructureByIndex(bIdx);
      } else if ((!altHeld && event.logicalKey == LogicalKeyboardKey.keyA) ||
          event.logicalKey == LogicalKeyboardKey.keyF) {
        _game.pulseHotkeyFlash('A');
        setState(() {
          _game.cancelIcbmTargetMode();
          _touchMode = _touchMode == TacticalTouchMode.attackMove
              ? TacticalTouchMode.select
              : TacticalTouchMode.attackMove;
        });
        _syncContextualCursor();
      } else if ((!altHeld && event.logicalKey == LogicalKeyboardKey.keyS) ||
          event.logicalKey == LogicalKeyboardKey.keyX) {
        _game.pulseHotkeyFlash('S');
        _game.issueStopSelected();
      } else if (event.logicalKey == LogicalKeyboardKey.keyB) {
        _isHoldingKeyB = true;
        if (!_suppressBuildMenuUntilKeyBRelease &&
            !_showBuildMenu &&
            _game.canOpenHoldBuildMenuForSelection()) {
          _game.pulseHotkeyFlash('B');
          setState(() => _showBuildMenu = true);
        }
      } else if (event.logicalKey == LogicalKeyboardKey.keyQ) {
        _game.pulseHotkeyFlash('Q');
        final hudNow = _game.hudNotifier.value;
        final selSpec = hudNow.selectedPrimarySpecId != null
            ? widget.catalog.tryById(hudNow.selectedPrimarySpecId!)
            : null;
        final selEid = _currentSelectedArsenalEntityId(hudNow);
        final selSlot =
            selEid != null ? _game.simWorld.findSlotByEntityId(selEid) : -1;
        if (selSpec != null &&
            selSpec.isUltimateReactor &&
            selEid != null &&
            selSlot >= 0 &&
            _game.simWorld.underConstruction[selSlot] == 0) {
          _enterManualIcbmTargetMode(selEid);
        } else {
          _game.triggerCommanderAbility();
        }
      } else if (!altHeld && event.logicalKey == LogicalKeyboardKey.keyW) {
        _game.pulseHotkeyFlash('W');
        _game.triggerSelectedTroopAbility(0);
      } else if (event.logicalKey == LogicalKeyboardKey.keyE) {
        _game.pulseHotkeyFlash('E');
        _game.triggerSelectedTroopAbility(1);
      } else if (event.logicalKey == LogicalKeyboardKey.keyR ||
          event.logicalKey == LogicalKeyboardKey.keyT) {
        _game.pulseHotkeyFlash('R');
        _game.triggerSelectedTroopAbility(2);
      } else if (event.logicalKey == LogicalKeyboardKey.tab) {
        _game.pulseHotkeyFlash('TAB');
        if (shiftHeld) {
          _game.selectIdleOrAnyWorker();
        } else {
          _game.cycleSelectedSubgroup();
        }
      } else {
        final slotNum = switch (event.logicalKey) {
          LogicalKeyboardKey.digit1 || LogicalKeyboardKey.numpad1 => 1,
          LogicalKeyboardKey.digit2 || LogicalKeyboardKey.numpad2 => 2,
          LogicalKeyboardKey.digit3 || LogicalKeyboardKey.numpad3 => 3,
          LogicalKeyboardKey.digit4 || LogicalKeyboardKey.numpad4 => 4,
          LogicalKeyboardKey.digit5 || LogicalKeyboardKey.numpad5 => 5,
          LogicalKeyboardKey.digit6 || LogicalKeyboardKey.numpad6 => 6,
          _ => 0,
        };
        if (slotNum > 0) {
          if (_showBuildMenu && shiftHeld && slotNum <= _factionBuildStructures.length) {
            _trySelectBuildStructureByIndex(slotNum - 1);
          } else if (ctrlHeld && slotNum <= 4) {
            _game.assignControlGroup(slotNum);
          } else if (altHeld && slotNum <= 4) {
            _game.selectControlGroup(slotNum);
          } else {
            _game.pulseHotkeyFlash('$slotNum');
            // Contextual Producer Structure Hotkeys: when a producer structure (Cidadela, Quartel,
            // Fundição, Hangar) is selected, [1..6] queues THAT building's exact trainable troop!
            final hud = _game.hudNotifier.value;
            final selStructId = hud.selectedStructureEntityId;
            if (selStructId != null &&
                hud.producibleUnitIds.isNotEmpty &&
                !hud.rightPanelUnderConstruction) {
              if (slotNum - 1 < hud.producibleUnitIds.length) {
                _game.queueUnitProductionOnStructure(
                  selStructId,
                  hud.producibleUnitIds[slotNum - 1],
                );
              }
            } else {
              final units = _factionCraftAndTrainIds;
              if (slotNum - 1 < units.length) {
                _game.queueUnitProduction(units[slotNum - 1]);
              }
            }
          }
        }
      }
    } else if (event is KeyRepeatEvent &&
        event.logicalKey == LogicalKeyboardKey.keyB) {
      if (!_game.isReplayMode &&
          !_showCampaignBriefing &&
          _game.simWorld.matchStatus == MatchStatus.ongoing) {
        _isHoldingKeyB = true;
        if (!_suppressBuildMenuUntilKeyBRelease &&
            !_showBuildMenu &&
            _game.canOpenHoldBuildMenuForSelection()) {
          setState(() => _showBuildMenu = true);
        }
      }
    } else if (event is KeyUpEvent &&
        event.logicalKey == LogicalKeyboardKey.keyB) {
      _isHoldingKeyB = false;
      _suppressBuildMenuUntilKeyBRelease = false;
      if (_showBuildMenu) {
        setState(() => _showBuildMenu = false);
      }
    }
    return KeyEventResult.handled;
  }

  /// Evaluates in strict `O(1)` (`<= 8` float comparisons, zero allocations) whether [localPos]
  /// sits over the bottom-center `TacticalCommandDeckHud` (+ `10px` safety margin), the open
  /// `_BuildStructuresPopover`, or the top tactical resource bar.
  bool _isOverHudSafeZone(Offset localPos, Size screenSize) {
    final topBarW = math.min(920.0, math.max(240.0, screenSize.width - 20.0));
    final topBarH = screenSize.height < 460 ? 48.0 : 56.0;
    final topBarLeft = (screenSize.width - topBarW) * 0.5;
    if (localPos.dx >= topBarLeft &&
        localPos.dx <= topBarLeft + topBarW &&
        localPos.dy >= 0.0 &&
        localPos.dy <= topBarH) {
      return true;
    }

    if (_game.isReplayMode) {
      final mapW = (screenSize.height < 460 ? 120.0 : 164.0) + 20.0;
      final mapH = (screenSize.height < 460 ? 86.0 : 118.0) + 12.0;
      final mapLeft = (screenSize.width - mapW) * 0.5;
      if (localPos.dx >= mapLeft &&
          localPos.dx <= mapLeft + mapW &&
          localPos.dy >= screenSize.height - mapH &&
          localPos.dy <= screenSize.height) {
        return true;
      }
      return false;
    }

    final hudSafeRect = TacticalCommandDeckHud.computeHudSafeZoneRect(
      screenSize,
      showBuildMenu: _showBuildMenu,
      showContextArsenal: _shouldShowContextArsenal(_game.hudNotifier.value),
      inflatePx: 10.0,
    );
    return hudSafeRect.contains(localPos);
  }

  void _syncContextualCursor([Offset? screenPos, Size? screenSize]) {
    if (_game.simWorld.matchStatus != MatchStatus.ongoing) {
      TacticalCursorService.instance.resetToDefault();
      return;
    }
    final pos = screenPos ?? _lastHoverPos;
    if (pos == null) {
      if (_middleDown) {
        TacticalCursorService.instance.setCursor(TacticalCursorKind.move);
      } else if (_game.pendingIcbmReactorEntityId != null ||
          _touchMode == TacticalTouchMode.icbmTarget ||
          _touchMode == TacticalTouchMode.attackMove) {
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
    if (screenSize != null &&
        !_middleDown &&
        _isOverHudSafeZone(pos, screenSize)) {
      TacticalCursorService.instance.resetToDefault();
      return;
    }
    TacticalCursorService.instance.setCursor(
      _game.resolveContextualCursorAt(
        pos,
        isMiddleDragging: _middleDown || _primaryPanningCamera,
        touchMode: _touchMode,
      ),
    );
  }

  void _updateMouseEdgePan(Offset localPos, Size screenSize) {
    if (_game.isCameraLocked ||
        _primaryPanningCamera ||
        screenSize.width < 200 ||
        screenSize.height < 160) {
      _game.mouseEdgePanVelocityPx = Offset.zero;
      return;
    }
    // O(1) HUD Safe-Zone Shield: never scroll map downward/upward when hovering HUD buttons!
    if (_isOverHudSafeZone(localPos, screenSize)) {
      _game.mouseEdgePanVelocityPx = Offset.zero;
      return;
    }
    double axisSpeed(double distFromEdge) {
      if (distFromEdge >= _edgePanMarginPx) return 0.0;
      final t = ((_edgePanMarginPx - distFromEdge) / _edgePanMarginPx)
          .clamp(0.0, 1.0);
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
      _game.audio.stopAllActiveSfxAndLoops();
      _game.hudNotifier.removeListener(_onHudTick);
      _submittedResult = false;
      _lastSavedReplay = null;
      _lastPostReport = null;
      _activeConfig = nextConfig;
      _showCampaignBriefing = nextConfig.campaignAct != null;
      _userPaused = false;
      _showBuildMenu = false;
      _isHoldingKeyB = false;
      _suppressBuildMenuUntilKeyBRelease = false;
      _cancelAllPendingPlacementAndTargetModes();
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

  String _tierLabelForCrystals(int count, {bool hasTemple = false}) {
    if (count <= 0) return 'Tier 0 • Plugue 1º Cristal!';
    if (!hasTemple) return 'Tier I • Erg. Templo (1/1)!';
    if (count >= 3) return 'Tier III • Arma Suprema!';
    if (count == 2) return 'Tier II • Tanks & Naves';
    return 'Tier I • Montaria & Base';
  }

  Widget _buildStrategicPhasePill(HudTelemetry hud) {
    final String label;
    final Color col;
    if (hud.aiDifficulty.isPacifist) {
      label = hud.aiDifficulty.label;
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

  void _handlePrimaryClickAt(
    Offset localPos, {
    required bool additiveSelection,
    required bool keepBuildOnShift,
  }) {
    if (_game.pendingIcbmReactorEntityId != null ||
        _touchMode == TacticalTouchMode.icbmTarget) {
      _game.tryConfirmIcbmTargetAtScreen(localPos);
      setState(() {
        _touchMode = TacticalTouchMode.select;
      });
      _syncContextualCursor();
      return;
    }

    if (_game.pendingBuildSpecId != null) {
      if (!keepBuildOnShift &&
          _game.shouldClickThroughPlacementToSelect(localPos)) {
        setState(_cancelAllPendingPlacementAndTargetModes);
      } else {
        _game.buildHoverWorldCell = _game.screenToWorldCell(localPos);
        final placed = _game.tryConfirmBuildingAtScreen(
          localPos,
          keepPlacementMode: keepBuildOnShift,
        );
        if (placed && !keepBuildOnShift) {
          setState(() {
            _showBuildMenu = false;
            _cancelAllPendingPlacementAndTargetModes();
          });
        }
        return;
      }
    } else if (_touchMode == TacticalTouchMode.buildPlace) {
      // Defensive recovery: never stay stuck in buildPlace once pendingBuildSpecId is cleared!
      _touchMode = TacticalTouchMode.select;
    }

    // Alt+Click -> Instant Camera Jump!
    if (HardwareKeyboard.instance.isAltPressed) {
      final cell = _game.screenToWorldCell(localPos);
      _game.centerCameraOnWorldCell(cell.dx, cell.dy);
      return;
    }

    // Double-Click on an allied troop -> Select all visible troops of the same type (RTS standard!)
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    final isDoubleClick =
        nowMs - _lastTapMs <= 300 && (localPos - _lastTapPos).distance <= 24.0;
    _lastTapMs = nowMs;
    _lastTapPos = localPos;
    if (isDoubleClick && _touchMode == TacticalTouchMode.select) {
      if (_game.tryDoubleClickSelectSameTypeAtScreen(localPos)) {
        return;
      }
    }

    _game.handleTapSelectionOrCommand(
      localPos,
      mode: _touchMode,
      additiveSelection: additiveSelection,
    );
    if (_touchMode == TacticalTouchMode.attackMove ||
        _touchMode == TacticalTouchMode.buildPlace) {
      setState(() => _touchMode = TacticalTouchMode.select);
    } else if (_showBuildMenu && !_game.canOpenHoldBuildMenuForSelection()) {
      setState(() => _showBuildMenu = false);
    }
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
        child: MouseRegion(
          onHover: (hover) {
            _lastHoverPos = hover.localPosition;
            if (!showPortraitGuard &&
                _game.simWorld.matchStatus == MatchStatus.ongoing) {
              _updateMouseEdgePan(hover.localPosition, screenSize);
              final hudSafeZone = TacticalCommandDeckHud.computeHudSafeZoneRect(
                screenSize,
                showBuildMenu: _showBuildMenu,
                inflatePx: 2.0,
              );
              if (hudSafeZone.contains(hover.localPosition)) {
                _game.updateHoverAtScreen(null);
              } else {
                _game.updateHoverAtScreen(hover.localPosition);
              }
              _syncContextualCursor(hover.localPosition, screenSize);
            } else {
              _game.mouseEdgePanVelocityPx = Offset.zero;
              _game.updateHoverAtScreen(null);
              TacticalCursorService.instance.resetToDefault();
            }
          },
          onExit: (_) {
            _lastHoverPos = null;
            _game.mouseEdgePanVelocityPx = Offset.zero;
            _game.updateHoverAtScreen(null);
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
                      final isMouse = event.kind == PointerDeviceKind.mouse ||
                          event.kind == PointerDeviceKind.trackpad ||
                          event.kind == PointerDeviceKind.stylus;
                      _secondaryDown =
                          (event.buttons & kSecondaryMouseButton) != 0;
                      _middleDown = (event.buttons & kMiddleMouseButton) != 0;
                      if (_middleDown) {
                        _primaryDown = false;
                        _primaryDraggingBox = false;
                        _secondaryDown = false;
                        _rmbGestureMode = RmbGestureMode.none;
                        _rmbDownPos = null;
                        _lastRmbFollowCell = null;
                        _game.endRmbSweepSelection(cancelled: true);
                        _lastMiddlePos = event.localPosition;
                        _lastHoverPos = event.localPosition;
                        _game.dragSelectStartScreen = null;
                        _game.dragSelectCurrentScreen = null;
                        _game.updateHoverAtScreen(null);
                        TacticalCursorService.instance
                            .setCursor(TacticalCursorKind.move);
                        return;
                      }
                      if (_secondaryDown) {
                        _primaryDown = false;
                        _primaryDraggingBox = false;
                        _game.dragSelectStartScreen = null;
                        _game.dragSelectCurrentScreen = null;
                        if (_game.pendingIcbmReactorEntityId != null ||
                            _touchMode == TacticalTouchMode.icbmTarget ||
                            _game.pendingBuildSpecId != null ||
                            _touchMode == TacticalTouchMode.buildPlace) {
                          setState(_cancelAllPendingPlacementAndTargetModes);
                          _syncContextualCursor(event.localPosition);
                        } else if (_game.hasSelectedAlliedMobileOrHero) {
                          _rmbGestureMode = RmbGestureMode.commandFollow;
                          _rmbDownPos = event.localPosition;
                          _lastRmbFollowMs =
                              DateTime.now().millisecondsSinceEpoch;
                          _lastRmbFollowCell =
                              _game.screenToWorldCell(event.localPosition);
                          _game.issueSmartContextOrderAtScreen(
                            event.localPosition,
                            forceAttackMove: false,
                          );
                        } else if (_touchMode == TacticalTouchMode.select &&
                            _game.isEmptyMapAreaForGrabPan(
                              event.localPosition,
                            )) {
                          _rmbDownPos = event.localPosition;
                          _lastHoverPos = event.localPosition;
                          if (_game.selectedEntityIds.isEmpty) {
                            _rmbGestureMode = RmbGestureMode.sweepSelect;
                            _game.beginRmbSweepSelection(
                              event.localPosition,
                              replaceStructureOnFirstHit: false,
                            );
                          } else {
                            // Producer structure selected: short click sets rally, drag >= 6px sweeps troops!
                            _rmbGestureMode =
                                RmbGestureMode.structureRallyCandidate;
                          }
                        } else {
                          _rmbGestureMode = RmbGestureMode.commandFollow;
                          _rmbDownPos = event.localPosition;
                          _lastRmbFollowMs =
                              DateTime.now().millisecondsSinceEpoch;
                          _lastRmbFollowCell =
                              _game.screenToWorldCell(event.localPosition);
                          _game.issueSmartContextOrderAtScreen(
                            event.localPosition,
                            forceAttackMove: false,
                          );
                        }
                        return;
                      }
                      // Deterministic Desktop Primary-Button State Machine (zero Gesture Arena conflict!)
                      if (isMouse &&
                          (event.buttons & kPrimaryMouseButton) != 0) {
                        _primaryDown = true;
                        _primaryIsMouse = true;
                        _primaryDraggingBox = false;
                        _primaryPanningCamera = false;
                        _primaryDownPos = event.localPosition;
                        _lastPrimaryPanPos = event.localPosition;
                        if (_game.isPlacingDefensiveWall) {
                          _primaryStartedOnEmptyGround = false;
                          final c = _game.screenToWorldCell(event.localPosition);
                          _game.wallDragStartCellX = c.dx.round();
                          _game.wallDragStartCellY = c.dy.round();
                          _game.wallDragEndCellX = c.dx.round();
                          _game.wallDragEndCellY = c.dy.round();
                        } else if (_game.pendingBuildSpecId == null &&
                            _touchMode == TacticalTouchMode.select &&
                            !HardwareKeyboard.instance.isShiftPressed &&
                            !HardwareKeyboard.instance.isControlPressed) {
                          _primaryStartedOnEmptyGround =
                              _game.isEmptyMapAreaForGrabPan(event.localPosition);
                        } else {
                          _primaryStartedOnEmptyGround = false;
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
                        if (!_game.isCameraLocked) {
                          _game.panCameraByScreenDelta(delta);
                        }
                        return;
                      }
                      // RMB Gesture State Machine:
                      // - Empty-Start -> Continuous Sweep Selection over allied Troops & Main Sovereign!
                      // - Mobile selection active -> Dynamic Hold & Drag-Follow Movement!
                      if (_secondaryDown &&
                          (event.buttons & kSecondaryMouseButton) != 0 &&
                          _game.pendingBuildSpecId == null) {
                        _lastHoverPos = event.localPosition;
                        switch (_rmbGestureMode) {
                          case RmbGestureMode.sweepSelect:
                            _game.extendRmbSweepSelection(event.localPosition);
                            _syncContextualCursor(event.localPosition, screenSize);
                          case RmbGestureMode.structureRallyCandidate:
                            final down = _rmbDownPos ?? event.localPosition;
                            if ((event.localPosition - down).distance >= 6.0) {
                              _rmbGestureMode = RmbGestureMode.sweepSelect;
                              _game.beginRmbSweepSelection(
                                down,
                                replaceStructureOnFirstHit: true,
                              );
                              _game.extendRmbSweepSelection(event.localPosition);
                            }
                          case RmbGestureMode.commandFollow:
                            final nowMs = DateTime.now().millisecondsSinceEpoch;
                            final cell =
                                _game.screenToWorldCell(event.localPosition);
                            final prevCell = _lastRmbFollowCell;
                            final distCells = prevCell == null
                                ? 99.0
                                : (cell - prevCell).distance;
                            if (nowMs - _lastRmbFollowMs >= 95 &&
                                distCells >= 0.68) {
                              _lastRmbFollowMs = nowMs;
                              _lastRmbFollowCell = cell;
                              _game.issueContinuousFollowMoveAtScreen(
                                event.localPosition,
                              );
                            }
                          case RmbGestureMode.none:
                            break;
                        }
                        return;
                      }
                      // Primary Mouse Drag:
                      // - Started on Empty Map Area -> Unlocks [H] camera lock + 360° 1:1 Map Grab-and-Pan!
                      // - Started on/near Entity or with Shift/Ctrl -> Marquee Troop Selection Box!
                      if (_primaryDown &&
                          _primaryIsMouse &&
                          (event.buttons & kPrimaryMouseButton) != 0 &&
                          _game.pendingBuildSpecId == null &&
                          _touchMode == TacticalTouchMode.select) {
                        final start = _primaryDownPos ?? event.localPosition;
                        if (_primaryStartedOnEmptyGround) {
                          if (!_primaryPanningCamera &&
                              (event.localPosition - start).distance >= 4.0) {
                            if (_game.isCameraLocked) {
                              _game.releaseCameraLock(publishHud: true);
                            }
                            _primaryPanningCamera = true;
                            _lastPrimaryPanPos = start;
                            _game.updateHoverAtScreen(null);
                            TacticalCursorService.instance
                                .setCursor(TacticalCursorKind.move);
                          }
                          if (_primaryPanningCamera) {
                            final prev = _lastPrimaryPanPos ?? event.localPosition;
                            final delta = event.localPosition - prev;
                            _lastPrimaryPanPos = event.localPosition;
                            _lastHoverPos = event.localPosition;
                            if (!_game.isCameraLocked) {
                              _game.panCameraByScreenDelta(delta);
                            }
                          }
                        } else {
                          if (!_primaryDraggingBox &&
                              (event.localPosition - start).distance >= 6.0) {
                            _primaryDraggingBox = true;
                            _game.dragSelectStartScreen = start;
                            _game.updateHoverAtScreen(null);
                          }
                          if (_primaryDraggingBox) {
                            _game.dragSelectCurrentScreen = event.localPosition;
                          }
                        }
                      } else if (_primaryDown &&
                          _game.pendingBuildSpecId != null) {
                        final cell = _game.screenToWorldCell(event.localPosition);
                        _game.buildHoverWorldCell = cell;
                        if (_game.isPlacingDefensiveWall &&
                            _game.wallDragStartCellX != null) {
                          _game.wallDragEndCellX = cell.dx.round();
                          _game.wallDragEndCellY = cell.dy.round();
                        }
                      }
                    },
                    onPointerUp: (event) {
                      _activePointers = (_activePointers - 1).clamp(0, 10);
                      final wasMiddle = _middleDown &&
                          (event.buttons & kMiddleMouseButton) == 0;
                      final rmbReleased = _secondaryDown &&
                          (event.buttons & kSecondaryMouseButton) == 0;
                      final prevRmbMode = _rmbGestureMode;
                      final rmbDownPos = _rmbDownPos;
                      final wasPrimaryMouse = _primaryDown &&
                          _primaryIsMouse &&
                          (event.buttons & kPrimaryMouseButton) == 0;
                      final wasDraggingBox = _primaryDraggingBox;
                      final wasPanningCamera = _primaryPanningCamera;
                      final downPos = _primaryDownPos;
                      if (wasPrimaryMouse || event.buttons == 0) {
                        _primaryDown = false;
                        _primaryIsMouse = false;
                        _primaryDraggingBox = false;
                        _primaryStartedOnEmptyGround = false;
                        _primaryPanningCamera = false;
                        _lastPrimaryPanPos = null;
                        _primaryDownPos = null;
                      }
                      if (rmbReleased || event.buttons == 0) {
                        _secondaryDown = false;
                        _rmbGestureMode = RmbGestureMode.none;
                        _rmbDownPos = null;
                        _lastRmbFollowCell = null;
                      }
                      if (wasMiddle || event.buttons == 0) {
                        _middleDown = false;
                        _lastMiddlePos = null;
                      }

                      if (wasMiddle) {
                        _syncContextualCursor(event.localPosition);
                        return;
                      }
                      if (rmbReleased) {
                        if (prevRmbMode == RmbGestureMode.sweepSelect) {
                          _game.extendRmbSweepSelection(event.localPosition);
                          _game.endRmbSweepSelection();
                        } else if (prevRmbMode ==
                            RmbGestureMode.structureRallyCandidate) {
                          _game.issueSmartContextOrderAtScreen(
                            rmbDownPos ?? event.localPosition,
                            forceAttackMove: false,
                          );
                        }
                        _syncContextualCursor(event.localPosition);
                        return;
                      }
                      if (wasPrimaryMouse) {
                        if (wasPanningCamera) {
                          _syncContextualCursor(event.localPosition);
                          return;
                        }
                        final shiftHeld = HardwareKeyboard.instance.isShiftPressed;
                        if (_game.isPlacingDefensiveWall &&
                            _game.wallDragStartCellX != null &&
                            _game.wallDragStartCellY != null &&
                            _game.wallDragEndCellX != null &&
                            _game.wallDragEndCellY != null) {
                          final sx = _game.wallDragStartCellX!;
                          final sy = _game.wallDragStartCellY!;
                          final ex = _game.wallDragEndCellX!;
                          final ey = _game.wallDragEndCellY!;
                          if (sx != ex || sy != ey) {
                            final placed = _game.tryConfirmWallLine(
                              x0: sx,
                              y0: sy,
                              x1: ex,
                              y1: ey,
                              keepPlacementMode: shiftHeld,
                            );
                            if (placed > 0 && !shiftHeld) {
                              setState(() {
                                _showBuildMenu = false;
                                _touchMode = TacticalTouchMode.select;
                              });
                            }
                            _syncContextualCursor(event.localPosition);
                            return;
                          }
                          _game.wallDragStartCellX = null;
                          _game.wallDragStartCellY = null;
                          _game.wallDragEndCellX = null;
                          _game.wallDragEndCellY = null;
                        }
                        if (wasDraggingBox &&
                            _game.dragSelectStartScreen != null) {
                          _game.completeBoxSelection(
                            _game.dragSelectStartScreen!,
                            event.localPosition,
                            additive: shiftHeld,
                          );
                          _game.dragSelectStartScreen = null;
                          _game.dragSelectCurrentScreen = null;
                          _syncContextualCursor(event.localPosition);
                          return;
                        }
                        _game.dragSelectStartScreen = null;
                        _game.dragSelectCurrentScreen = null;
                        _handlePrimaryClickAt(
                          downPos != null &&
                                  (event.localPosition - downPos).distance < 4.0
                              ? event.localPosition
                              : event.localPosition,
                          additiveSelection: shiftHeld,
                          keepBuildOnShift: shiftHeld,
                        );
                        _syncContextualCursor(event.localPosition);
                      }
                    },
                    onPointerCancel: (_) {
                      _activePointers = 0;
                      final wasMiddle = _middleDown || _primaryPanningCamera;
                      _primaryDown = false;
                      _primaryIsMouse = false;
                      _primaryDraggingBox = false;
                      _primaryStartedOnEmptyGround = false;
                      _primaryPanningCamera = false;
                      _lastPrimaryPanPos = null;
                      _touchSingleFingerPanning = false;
                      _primaryDownPos = null;
                      _secondaryDown = false;
                      _rmbGestureMode = RmbGestureMode.none;
                      _rmbDownPos = null;
                      _middleDown = false;
                      _lastMiddlePos = null;
                      _lastRmbFollowCell = null;
                      _game.endRmbSweepSelection(cancelled: true);
                      _game.dragSelectStartScreen = null;
                      _game.dragSelectCurrentScreen = null;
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
                        // Mouse primary clicks are handled deterministically by Listener above (zero arena conflict);
                        // GestureDetector handles Touch tap & multi-touch pinch/pan cleanly!
                        if (details.kind == PointerDeviceKind.mouse ||
                            details.kind == PointerDeviceKind.trackpad ||
                            details.kind == PointerDeviceKind.stylus) {
                          return;
                        }
                        if (_secondaryDown || _middleDown) return;
                        _handlePrimaryClickAt(
                          details.localPosition,
                          additiveSelection:
                              HardwareKeyboard.instance.isShiftPressed,
                          keepBuildOnShift:
                              HardwareKeyboard.instance.isShiftPressed,
                        );
                      },
                      onScaleStart: (details) {
                        _lastScale = 1.0;
                        _touchSingleFingerPanning = false;
                        if (_primaryIsMouse) return;
                        if (details.pointerCount == 1 &&
                            !_secondaryDown &&
                            !_middleDown &&
                            _game.pendingBuildSpecId == null &&
                            _touchMode == TacticalTouchMode.select) {
                          if (_game.isEmptyMapAreaForGrabPan(details.localFocalPoint)) {
                            if (_game.isCameraLocked) {
                              _game.releaseCameraLock(publishHud: true);
                            }
                            _touchSingleFingerPanning = true;
                            _game.dragSelectStartScreen = null;
                            _game.dragSelectCurrentScreen = null;
                          } else {
                            _game.dragSelectStartScreen = details.localFocalPoint;
                            _game.dragSelectCurrentScreen =
                                details.localFocalPoint;
                          }
                        }
                      },
                      onScaleUpdate: (details) {
                        if (_middleDown || _primaryIsMouse) return;
                        if (details.pointerCount >= 2 || _activePointers >= 2) {
                          _touchSingleFingerPanning = false;
                          _game.dragSelectStartScreen = null;
                          _game.dragSelectCurrentScreen = null;
                          if (!_game.isCameraLocked) {
                            _game.panCameraByScreenDelta(details.focalPointDelta);
                          }
                          if ((details.scale - _lastScale).abs() > 0.01) {
                            final ratio = details.scale / _lastScale;
                            _lastScale = details.scale;
                            _game.zoomAtScreenPoint(
                              ratio,
                              details.localFocalPoint,
                            );
                          }
                        } else if (_touchSingleFingerPanning) {
                          if (!_game.isCameraLocked) {
                            _game.panCameraByScreenDelta(details.focalPointDelta);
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
                        _touchSingleFingerPanning = false;
                        if (_primaryIsMouse) return;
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
                  padding: EdgeInsets.only(
                    left: isCompactLandscape ? 42 : 52,
                    right: isCompactLandscape ? 42 : 52,
                    top: isCompactLandscape ? 4 : 6,
                    bottom: isCompactLandscape ? 4 : 6,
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
                                          '${hud.pluggedCrystals} (${_tierLabelForCrystals(hud.pluggedCrystals, hasTemple: hud.hasCompletedTemple)})',
                                    ),
                                    const SizedBox(width: 12),
                                    Tooltip(
                                      message:
                                          'Contingente Real (Máx ${SimulationWorld.maxTroopsPerTeam} tropas) • Em fila: ${hud.queuedTroopCount}\n'
                                          'Logística atual: ${hud.upkeepPercent}% eficiência de Mana (${hud.baseManaPerSec}/s base → ${hud.manaPerSec}/s)\n'
                                          '• 01–${SimulationWorld.upkeepNominalMaxTroops}: Vanguarda Ágil (100%)\n'
                                          '• ${SimulationWorld.upkeepNominalMaxTroops + 1}–${SimulationWorld.upkeepHeavyMaxTroops}: Mobilização Continental (85%)\n'
                                          '• ${SimulationWorld.upkeepHeavyMaxTroops + 1}–${SimulationWorld.maxTroopsPerTeam}: Armada Suprema (70%)\n'
                                          'Expansão: Cidadela +${SimulationWorld.baseCitadelTroopCap} • Usina +${SimulationWorld.reactorTroopCapBonus} • Quartel/Fábrica/Hangar +${SimulationWorld.producerTroopCapBonus} • Cristal +${SimulationWorld.crystalTroopCapBonus}',
                                      child: _ResourceBadge(
                                        icon: TerraVeinIconKind.troopSupply,
                                        color: hud.upkeepPercent >= 100
                                            ? AppConfig.emeraldOk
                                            : (hud.upkeepPercent >= 85
                                                ? AppConfig.amberCore
                                                : AppConfig.synapseCrimson),
                                        label: 'Tropas',
                                        value: hud.queuedTroopCount > 0
                                            ? '${hud.supplyUsed}+${hud.queuedTroopCount}/${hud.supplyCap}'
                                            : '${hud.supplyUsed}/${hud.supplyCap}',
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    if (_activeConfig.lockstepService == null) ...[
                                      _buildStrategicPhasePill(hud),
                                      const SizedBox(width: 10),
                                    ],
                                    if (hud.isCameraLocked) ...[
                                      Tooltip(
                                        message:
                                            'Câmera travada em ${hud.cameraLockLabel ?? 'Alvo'} — Pressione [H] ou clique para soltar',
                                        child: InkWell(
                                          key: const Key('camera_lock_status_pill'),
                                          borderRadius: BorderRadius.circular(8),
                                          onTap: _game.toggleSmartCameraLock,
                                          child: Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 7,
                                              vertical: 3,
                                            ),
                                            decoration: BoxDecoration(
                                              color: AppConfig.amberCore
                                                  .withValues(alpha: 0.16),
                                              borderRadius: BorderRadius.circular(8),
                                              border: Border.all(
                                                color: AppConfig.amberCore
                                                    .withValues(alpha: 0.72),
                                                width: 0.95,
                                              ),
                                            ),
                                            child: Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                const Icon(
                                                  Icons.videocam_rounded,
                                                  size: 12.5,
                                                  color: AppConfig.amberCore,
                                                ),
                                                const SizedBox(width: 4),
                                                Text(
                                                  '${hud.cameraLockLabel ?? 'Alvo'} [H]',
                                                  style: AppConfig.uiStyle(
                                                    fontSize: 10.5,
                                                    fontWeight: FontWeight.w700,
                                                    color: AppConfig.amberCore,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                      ),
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
                                    onTap: () {
                                      setState(
                                        _cancelAllPendingPlacementAndTargetModes,
                                      );
                                      _syncContextualCursor();
                                    },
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

            // 3. Compact Chamfered Bottom-Center Tactical Command Deck + Centered Minimap Core
            SafeArea(
              top: false,
              left: false,
              right: false,
              child: Align(
                alignment: Alignment.bottomCenter,
                child: Padding(
                  padding: EdgeInsets.only(
                    bottom: isCompactLandscape ? 3.0 : 6.0,
                  ),
                  child: _game.isReplayMode
                      ? TacticalMinimap(
                          game: _game,
                          width: isCompactLandscape ? 120 : 164,
                          height: isCompactLandscape ? 80 : 108,
                        )
                      : ValueListenableBuilder<HudTelemetry>(
                          valueListenable: _game.hudNotifier,
                          builder: (context, hud, _) {
                            final showContextArsenal =
                                _shouldShowContextArsenal(hud);
                            return TacticalCommandDeckHud(
                              game: _game,
                              catalog: widget.catalog,
                              hud: hud,
                              touchMode: _touchMode,
                              showBuildMenu: _showBuildMenu,
                              showContextArsenal: showContextArsenal,
                              factionBuildStructures: _factionBuildStructures,
                              factionCraftAndTrainIds: _factionCraftAndTrainIds,
                              onToggleAttackMove: () {
                                setState(() {
                                  _game.cancelIcbmTargetMode();
                                  _touchMode =
                                      _touchMode == TacticalTouchMode.attackMove
                                          ? TacticalTouchMode.select
                                          : TacticalTouchMode.attackMove;
                                });
                                _syncContextualCursor();
                              },
                              onToggleBuildMenu: () {
                                if (!_showBuildMenu &&
                                    !_game.canOpenHoldBuildMenuForSelection()) {
                                  return;
                                }
                                setState(() {
                                  _showBuildMenu = !_showBuildMenu;
                                });
                              },
                              onSelectBuildStructure: (sId) {
                                setState(() {
                                  _game.cancelIcbmTargetMode();
                                  _game.startBuildingPlacement(sId);
                                  _touchMode = TacticalTouchMode.buildPlace;
                                  _showBuildMenu = false;
                                  if (_isHoldingKeyB) {
                                    _suppressBuildMenuUntilKeyBRelease = true;
                                  }
                                });
                                _syncContextualCursor();
                              },
                              onTriggerManualIcbm: _enterManualIcbmTargetMode,
                              onCloseArsenal: () {
                                setState(() {
                                  _showBuildMenu = false;
                                  if (_isHoldingKeyB) {
                                    _suppressBuildMenuUntilKeyBRelease = true;
                                  }
                                });
                              },
                            );
                          },
                        ),
                ),
              ),
            ),

            // 3.4. Active Manual Nuclear ICBM Targeting Banner (`v6.0.0+38`)
            if (_game.pendingIcbmReactorEntityId != null && !showPortraitGuard)
              SafeArea(
                bottom: false,
                child: Align(
                  alignment: Alignment.topCenter,
                  child: Padding(
                    padding: EdgeInsets.only(
                      top: isCompactLandscape ? 38.0 : 54.0,
                    ),
                    child: IgnorePointer(
                      child: Container(
                        key: const Key('icbm_targeting_banner'),
                        padding: EdgeInsets.symmetric(
                          horizontal: isCompactLandscape ? 12.0 : 18.0,
                          vertical: isCompactLandscape ? 5.0 : 7.0,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xE63B0712),
                          borderRadius: BorderRadius.circular(20.0),
                          border: Border.all(
                            color: const Color(0xFFFF1744),
                            width: 1.5,
                          ),
                          boxShadow: const <BoxShadow>[
                            BoxShadow(
                              color: Color(0x88FF1744),
                              blurRadius: 14.0,
                              spreadRadius: 1.0,
                            ),
                          ],
                        ),
                        child: Text(
                          '🎯 MIRA NUCLEAR TELEGUIADA — CLIQUE EM UMA TROPA/ÁREA INIMIGA PARA LANÇAR [ESC / RMB CANCELAR]',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppConfig.displayStyle(
                            fontSize: isCompactLandscape ? 9.0 : 10.6,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.7,
                            color: const Color(0xFFFFD6DF),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),

            // 3.5. Non-Blocking Floating Hover Tactical Inspector Card (Zero-GC ValueNotifier!)
            if (!showPortraitGuard)
              Positioned.fill(
                child: BattlefieldHoverInspectorOverlay(
                  game: _game,
                  catalog: widget.catalog,
                ),
              ),

            // 3.6. Read-Only Inspected Enemy Defense Tower Chip (Zero-GC ValueListenableBuilder!)
            if (!showPortraitGuard)
              SafeArea(
                bottom: false,
                child: Align(
                  alignment: Alignment.topRight,
                  child: Padding(
                    padding: EdgeInsets.only(
                      top: isCompactLandscape ? 42.0 : 54.0,
                      right: isCompactLandscape ? 58.0 : 74.0,
                    ),
                    child: IgnorePointer(
                      child: ValueListenableBuilder<HudTelemetry>(
                        valueListenable: _game.hudNotifier,
                        builder: (context, hud, _) {
                          if (hud.inspectedEnemyEntityId == null) {
                            return const SizedBox.shrink();
                          }
                          final eName = hud.inspectedEnemyName ?? 'Defesa Rival';
                          final hasShield = hud.inspectedEnemyMaxShield > 0;
                          return Container(
                            key: const Key('enemy_tower_inspect_chip'),
                            constraints: const BoxConstraints(maxWidth: 280),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 11.0,
                              vertical: 7.0,
                            ),
                            decoration: BoxDecoration(
                              color: AppConfig.bgVoid.withValues(alpha: 0.90),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: AppConfig.synapseCrimson
                                    .withValues(alpha: 0.80),
                                width: 1.4,
                              ),
                              boxShadow: const <BoxShadow>[
                                BoxShadow(
                                  color: Color(0x55FF3D71),
                                  blurRadius: 12.0,
                                ),
                              ],
                            ),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'INSPEÇÃO TÁTICA · RIVAL',
                                  style: AppConfig.monoStyle(
                                    fontSize: 8.8,
                                    fontWeight: FontWeight.w800,
                                    color: AppConfig.synapseCrimson,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  eName,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppConfig.displayStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: 0.6,
                                    color: AppConfig.textPrimary,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  'HP ${hud.inspectedEnemyHp}/${hud.inspectedEnemyMaxHp}'
                                  '${hasShield ? " · ESC ${hud.inspectedEnemyShield}/${hud.inspectedEnemyMaxShield}" : ""}'
                                  ' · ATK ${hud.inspectedEnemyAttackDamage}'
                                  ' · ALCANCE ${hud.inspectedEnemyRangeCells.toStringAsFixed(1)}',
                                  style: AppConfig.monoStyle(
                                    fontSize: 9.2,
                                    fontWeight: FontWeight.w700,
                                    color: AppConfig.amberCore,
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

            // 2.5. Discreet Real-Time Circular Analog Clock in Top-Right Corner (`RepaintBoundary`, 1 Hz Zero-Rebuild!)
            if (!showPortraitGuard)
              SafeArea(
                bottom: false,
                left: false,
                child: Align(
                  alignment: Alignment.topRight,
                  child: Padding(
                    padding: EdgeInsets.only(
                      top: isCompactLandscape ? 5.0 : 8.0,
                      right: isCompactLandscape ? 7.0 : 12.0,
                    ),
                    child: TacticalAnalogClockWidget(
                      size: isCompactLandscape ? 28.0 : 34.0,
                      matchTickProvider: () => _game.simWorld.currentTick,
                    ),
                  ),
                ),
              ),

            // 6. AAA Match Victory / Defeat After-Action Sovereign Dossier Overlay (`v6.2.0+40`)
            ValueListenableBuilder<HudTelemetry>(
              valueListenable: _game.hudNotifier,
              builder: (context, hud, _) {
                if (hud.matchStatus == MatchStatus.ongoing) {
                  return const SizedBox.shrink();
                }
                final report = _lastPostReport ??
                    MatchPostReport.capture(
                      world: _game.simWorld,
                      localTeam: _game.localTeam,
                      mapId: _game.mapId,
                      mapName: mapSpec.name,
                      mode: _activeConfig.mode,
                    );
                final nextAct = report.won ? _nextCampaignAct : null;
                final replayForActions = _lastSavedReplay ?? _activeConfig.replay;
                return PostMatchDossierOverlay(
                  report: report,
                  catalog: widget.catalog,
                  replay: replayForActions,
                  nextCampaignAct: nextAct,
                  onAdvanceCampaign: nextAct == null
                      ? null
                      : () => _relaunchWithConfig(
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
                  onNewBattle: () => _relaunchWithConfig(
                    BattleLaunchConfig(
                      mode: _activeConfig.mode,
                      mapId: _activeConfig.mapId,
                      playerFaction: _activeConfig.playerFaction,
                      enemyFaction: _activeConfig.enemyFaction,
                      difficulty: _activeConfig.difficulty,
                      rngSeed: DateTime.now().millisecondsSinceEpoch & 0x7FFFFFFF,
                      campaignAct: _activeConfig.campaignAct,
                    ),
                  ),
                  onWatchReplay: replayForActions == null
                      ? null
                      : () => _relaunchWithConfig(
                            BattleLaunchConfig(
                              mode: 'replay',
                              mapId: replayForActions.mapId,
                              replay: replayForActions,
                            ),
                          ),
                  onMainMenu: () => Navigator.of(context).pop(),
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
