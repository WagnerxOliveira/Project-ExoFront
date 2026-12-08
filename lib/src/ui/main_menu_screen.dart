import 'package:exofront_core/exofront_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../config/app_config.dart';
import '../services/commander_service.dart';
import '../services/lockstep_room_service.dart';
import '../services/progression_and_replay_service.dart';
import '../services/screen_orientation_service.dart';
import '../services/tactical_audio_service.dart';
import '../services/tactical_cursor_service.dart';
import '../services/update_service.dart';
import 'battle_screen.dart';
import 'codex_dialog.dart';
import 'opening_intro_screen.dart';
import 'widgets/discrete_update_badge.dart';
import 'widgets/model_3d_preview_widget.dart';
import 'widgets/sovereign_live_backdrop.dart';
import 'widgets/tactical_fullscreen_button.dart';
import 'widgets/terravein_icons.dart';
import 'widgets/terravein_title_wordmark.dart';

enum _ArsenalPreviewSlot {
  hero('Soberano'),
  base('Cidadela'),
  reactor('Usina'),
  wall('Muro'),
  crystal('Cristal'),
  builder('Construtor'),
  mount('Montaria'),
  monster('Monstro'),
  machine('Tank'),
  aircraft('Nave'),
  turret('Defesa'),
  ultimate('Suprema');

  final String shortLabel;
  const _ArsenalPreviewSlot(this.shortLabel);
}

enum _HeroMorphPreviewMode {
  solo('Solo', isMounted: false, hasUlt: false),
  mounted('Montado', isMounted: true, hasUlt: false),
  supreme('Supremo', isMounted: true, hasUlt: true);

  final String label;
  final bool isMounted;
  final bool hasUlt;
  const _HeroMorphPreviewMode(
    this.label, {
    required this.isMounted,
    required this.hasUlt,
  });
}

class _TacticalAttributeSpec {
  final TerraVeinIconKind icon;
  final String label;
  final String value;

  const _TacticalAttributeSpec({
    required this.icon,
    required this.label,
    required this.value,
  });
}

class MainMenuScreen extends StatefulWidget {
  final GameCatalog catalog;
  final UpdateController updateController;
  final CommanderService commanderService;

  const MainMenuScreen({
    super.key,
    required this.catalog,
    required this.updateController,
    required this.commanderService,
  });

  @override
  State<MainMenuScreen> createState() => _MainMenuScreenState();
}

class _MainMenuScreenState extends State<MainMenuScreen>
    with WidgetsBindingObserver {
  final ProgressionAndReplayService _progressionService =
      ProgressionAndReplayService();
  final TacticalAudioService _menuAudio = TacticalAudioService();
  final FocusNode _deckFocusNode = FocusNode();

  late final SovereignShowcaseController _showcaseController;
  int _autoPromptedUpdateBuild = 0;

  FactionId _selectedFaction = FactionId.solarHuman;
  FactionId _selectedEnemyFaction = FactionId.phageVirus;
  AiDifficulty _selectedDifficulty = AiDifficulty.recruit;
  _ArsenalPreviewSlot _previewSlot = _ArsenalPreviewSlot.hero;
  _HeroMorphPreviewMode _heroMorphMode = _HeroMorphPreviewMode.supreme;

  CommanderProfile? _profile;
  List<CommanderProfile> _leaderboard = const <CommanderProfile>[];
  Set<String> _completedActs = <String>{};
  List<MatchReplay> _savedReplays = const <MatchReplay>[];

  bool get _isMobileNativePlatform =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  void _onUpdateStatusChanged() {
    if (!mounted || !_isMobileNativePlatform) return;
    final snap = widget.updateController.value;
    final rel = snap.latestRelease;
    if (!snap.hasUpdate || rel == null) return;
    if (_autoPromptedUpdateBuild >= rel.buildNumber) return;
    _autoPromptedUpdateBuild = rel.buildNumber;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      DiscreteUpdateBadge.showUpdateDrawer(context, widget.updateController);
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && _isMobileNativePlatform) {
      widget.updateController.checkForUpdates();
    }
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    widget.updateController.addListener(_onUpdateStatusChanged);
    TacticalCursorService.instance.resetToDefault();
    ScreenOrientationService.instance.enforceLandscapeGameMode();
    _showcaseController = SovereignShowcaseController(
      catalog: widget.catalog,
      initialFaction: _selectedFaction,
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (widget.updateController.value.phase == UpdatePhase.idle) {
        widget.updateController.checkForUpdates();
      } else {
        _onUpdateStatusChanged();
      }
      final fSpec = widget.catalog.factionById(_selectedFaction);
      final hero = widget.catalog.byId(fSpec.heroSpecId);
      _menuAudio.speakHeroBattleCry(
        fSpec,
        heroName: hero.name,
        bypassCooldown: true,
      );
    });
    _refreshAllState();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    widget.updateController.removeListener(_onUpdateStatusChanged);
    _menuAudio.stopVoiceClip();
    _showcaseController.dispose();
    _deckFocusNode.dispose();
    super.dispose();
  }

  Future<void> _refreshAllState() async {
    final profile = await widget.commanderService.fetchCurrentProfile();
    final leaders = await widget.commanderService.fetchLeaderboard();
    final acts = await _progressionService.loadCompletedCampaignActs();
    final replays = await _progressionService.loadSavedReplays();
    if (!mounted) return;
    setState(() {
      _profile = profile;
      _leaderboard = leaders;
      _completedActs = acts;
      _savedReplays = replays;
    });
  }

  FactionId _defaultRivalFor(FactionId player) =>
      SimulationWorld.defaultRivalFor(player);

  /// Switches the active Sovereign and its live background gameplay in `O(1)`.
  void _selectSovereign(FactionId faction, {bool speakVoice = true}) {
    if (!faction.isPlayable) return;
    final rival = _defaultRivalFor(faction);
    _showcaseController.selectFaction(faction, rivalOverride: rival);
    if (_selectedFaction != faction || _selectedEnemyFaction != rival) {
      setState(() {
        _selectedFaction = faction;
        _selectedEnemyFaction = rival;
      });
    }
    if (speakVoice) {
      final fSpec = widget.catalog.factionById(faction);
      final hero = widget.catalog.byId(fSpec.heroSpecId);
      _menuAudio.speakHeroBattleCry(
        fSpec,
        heroName: hero.name,
        bypassCooldown: true,
      );
    }
  }

  KeyEventResult _handleDeckKeyEvent(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;
    if (!(ModalRoute.of(context)?.isCurrent ?? true)) {
      return KeyEventResult.ignored;
    }

    final playable = widget.catalog.playableFactions;
    if (playable.isEmpty) return KeyEventResult.ignored;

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
    int? directIndex;
    if (key == LogicalKeyboardKey.digit1 || key == LogicalKeyboardKey.numpad1) {
      directIndex = 0;
    } else if (key == LogicalKeyboardKey.digit2 ||
        key == LogicalKeyboardKey.numpad2) {
      directIndex = 1;
    } else if (key == LogicalKeyboardKey.digit3 ||
        key == LogicalKeyboardKey.numpad3) {
      directIndex = 2;
    } else if (key == LogicalKeyboardKey.digit4 ||
        key == LogicalKeyboardKey.numpad4) {
      directIndex = 3;
    } else if (key == LogicalKeyboardKey.digit5 ||
        key == LogicalKeyboardKey.numpad5) {
      directIndex = 4;
    } else if (key == LogicalKeyboardKey.digit6 ||
        key == LogicalKeyboardKey.numpad6) {
      directIndex = 5;
    }

    if (directIndex != null && directIndex < playable.length) {
      _selectSovereign(playable[directIndex].id);
      return KeyEventResult.handled;
    }

    if (key == LogicalKeyboardKey.arrowRight ||
        key == LogicalKeyboardKey.arrowLeft) {
      final curIdx = playable.indexWhere((f) => f.id == _selectedFaction);
      final base = curIdx < 0 ? 0 : curIdx;
      final delta = key == LogicalKeyboardKey.arrowRight ? 1 : -1;
      final nextIdx = (base + delta + playable.length) % playable.length;
      _selectSovereign(playable[nextIdx].id);
      return KeyEventResult.handled;
    }

    if (key == LogicalKeyboardKey.enter ||
        key == LogicalKeyboardKey.numpadEnter) {
      _launchBattle(
        BattleLaunchConfig(
          playerFaction: _selectedFaction,
          enemyFaction: _selectedEnemyFaction,
          difficulty: _selectedDifficulty,
        ),
      );
      return KeyEventResult.handled;
    }

    return KeyEventResult.ignored;
  }

  GameObjectSpec _resolvePreviewSpec(FactionSpec fSpec) {
    return switch (_previewSlot) {
      _ArsenalPreviewSlot.hero => widget.catalog.byId(fSpec.heroSpecId),
      _ArsenalPreviewSlot.base => widget.catalog.byId(fSpec.baseSpecId),
      _ArsenalPreviewSlot.reactor => widget.catalog.byId(fSpec.reactorSpecId),
      _ArsenalPreviewSlot.wall =>
        widget.catalog.tryById(fSpec.wallSpecId) ??
            widget.catalog.byId(fSpec.baseSpecId),
      _ArsenalPreviewSlot.crystal => widget.catalog.byId(fSpec.crystalSpecId),
      _ArsenalPreviewSlot.builder => widget.catalog.byId(fSpec.builderSpecId),
      _ArsenalPreviewSlot.mount => widget.catalog.byId(fSpec.mountSpecId),
      _ArsenalPreviewSlot.monster => widget.catalog.byId(fSpec.monsterSpecId),
      _ArsenalPreviewSlot.machine => widget.catalog.byId(fSpec.machineSpecId),
      _ArsenalPreviewSlot.aircraft => widget.catalog.byId(fSpec.aircraftSpecId),
      _ArsenalPreviewSlot.turret =>
        widget.catalog.byId(fSpec.tacticalWeaponSpecId),
      _ArsenalPreviewSlot.ultimate =>
        widget.catalog.byId(fSpec.ultimateWeaponSpecId),
    };
  }

  Future<void> _launchBattle(BattleLaunchConfig config) async {
    _menuAudio.stopVoiceClip();
    ScreenOrientationService.instance.enterBattleLandscapeFromGesture();
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => BattleScreen(
          catalog: widget.catalog,
          commanderService: widget.commanderService,
          config: config,
        ),
      ),
    );
    await _refreshAllState();
  }

  Future<void> _openCampaignModal() async {
    await showDialog<void>(
      context: context,
      builder: (ctx) {
        final vh = MediaQuery.sizeOf(ctx).height;
        final compact = vh < 460;
        return Dialog(
          backgroundColor: AppConfig.bgPanel,
          insetPadding: EdgeInsets.symmetric(
            horizontal: 16,
            vertical: compact ? 8 : 16,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(
              color: AppConfig.cyanTactical.withValues(alpha: 0.35),
            ),
          ),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: 680,
              maxHeight: (vh - 20).clamp(240.0, 580.0),
            ),
            child: Padding(
              padding: EdgeInsets.all(compact ? 12 : 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const TacticalIconBox(
                        kind: TerraVeinIconKind.chronicles3021,
                        color: AppConfig.cyanTactical,
                        boxSize: 28,
                        iconSize: 15,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Crônicas Oficiais: A Guerra da Terra em 3021',
                          style: AppConfig.displayStyle(
                            fontSize: 15.0,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 1.0,
                          ),
                        ),
                      ),
                      IconButton(
                        visualDensity: VisualDensity.compact,
                        onPressed: () => Navigator.of(ctx).pop(),
                        icon: const Icon(Icons.close),
                      ),
                    ],
                  ),
                  const Divider(height: 14, color: Colors.white12),
                  Expanded(
                    child: ListView.separated(
                      itemCount: CampaignActs.all.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (_, index) {
                        final act = CampaignActs.all[index];
                        final done = _completedActs.contains(act.id);
                        final accent =
                            AppConfig.factionPrimaryColor(act.playerFaction);
                        final fSpec =
                            widget.catalog.factionById(act.playerFaction);
                        return Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: AppConfig.bgCard,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: accent.withValues(alpha: 0.45),
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  SovereignCrestWidget(
                                    faction: act.playerFaction,
                                    size: 26,
                                    highlighted: true,
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      act.title,
                                      style: AppConfig.displayStyle(
                                        fontSize: 13.8,
                                        fontWeight: FontWeight.w700,
                                        letterSpacing: 0.8,
                                      ),
                                    ),
                                  ),
                                  if (done)
                                    const Chip(
                                      label: Text('Concluído'),
                                      visualDensity: VisualDensity.compact,
                                      backgroundColor: Color(0x3310B981),
                                    ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '${act.yearLabel} • Soberano: ${fSpec.classTitle} • IA: ${act.difficulty.label}',
                                style: AppConfig.uiStyle(
                                  fontSize: 13.0,
                                  fontWeight: FontWeight.w700,
                                  color: accent,
                                ),
                              ),
                              const SizedBox(height: 5),
                              Text(
                                act.tacticalObjective,
                                style: AppConfig.uiStyle(
                                  fontSize: 13.2,
                                  fontWeight: FontWeight.w500,
                                  color: AppConfig.textMuted,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Align(
                                alignment: Alignment.centerRight,
                                child: FilledButton.icon(
                                  onPressed: () {
                                    Navigator.of(ctx).pop();
                                    _launchBattle(
                                      BattleLaunchConfig(
                                        mode: 'campaign',
                                        mapId: act.mapId,
                                        playerFaction: act.playerFaction,
                                        enemyFaction: act.enemyFaction,
                                        difficulty: act.difficulty,
                                        rngSeed: act.defaultSeed,
                                        campaignAct: act,
                                      ),
                                    );
                                  },
                                  icon: const TerraVeinIcon(
                                    kind: TerraVeinIconKind.launchEngage,
                                    size: 15,
                                    color: Color(0xFF03101C),
                                  ),
                                  label: Text(
                                    done ? 'Jogar Novamente' : 'Iniciar Crônica',
                                  ),
                                ),
                              ),
                            ],
                          ),
                        );
                      },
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

  Future<void> _openSkirmishConfiguratorModal() async {
    var playerFac = _selectedFaction;
    var enemyFac = _selectedEnemyFaction;
    var difficulty = _selectedDifficulty;

    await showDialog<void>(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            final pSpec = widget.catalog.factionById(playerFac);
            final hero = widget.catalog.byId(pSpec.heroSpecId);
            final ult = widget.catalog.byId(pSpec.ultimateWeaponSpecId);
            return AlertDialog(
              backgroundColor: AppConfig.bgPanel,
              scrollable: true,
              title: const Text('Batalha Customizada — Terra 3021'),
              content: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 560),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '1. Escolha seu Personagem Principal (6 Classes Jogáveis):',
                      style: AppConfig.uiStyle(
                        fontSize: 14.0,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        for (final f in widget.catalog.playableFactions)
                          ChoiceChip(
                            avatar: SovereignCrestWidget(
                              faction: f.id,
                              size: 18,
                              highlighted: playerFac == f.id,
                            ),
                            label: Text(
                              '${widget.catalog.byId(f.heroSpecId).name} (${f.classTitle.split('(').first.trim()})',
                            ),
                            selected: playerFac == f.id,
                            onSelected: (_) {
                              setModalState(() {
                                playerFac = f.id;
                                if (enemyFac == playerFac) {
                                  enemyFac = _defaultRivalFor(playerFac);
                                }
                              });
                              final mHero = widget.catalog.byId(f.heroSpecId);
                              _menuAudio.speakHeroBattleCry(
                                f,
                                heroName: mHero.name,
                                bypassCooldown: true,
                              );
                            },
                          ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: AppConfig.bgCard,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: AppConfig.factionPrimaryColor(playerFac)
                              .withValues(alpha: 0.45),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              SovereignCrestWidget(
                                faction: playerFac,
                                size: 22,
                                highlighted: true,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  '${hero.name} — ${pSpec.name}',
                                  style: AppConfig.displayStyle(
                                    fontSize: 13.0,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 0.7,
                                    color: AppConfig.factionPrimaryColor(
                                      playerFac,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '• Propósito: ${pSpec.purposeSummary}\n'
                            '• Poder Único: ${hero.abilityName}  |  Arma Suprema: ${ult.name}\n'
                            '• Voz (PT-BR): "${pSpec.battleCryPtBr}"',
                            style: AppConfig.uiStyle(
                              fontSize: 12.8,
                              fontWeight: FontWeight.w500,
                              height: 1.40,
                              color: AppConfig.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      '2. Soberano Oponente na Terra 3021:',
                      style: AppConfig.uiStyle(
                        fontSize: 14.0,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        for (final f in widget.catalog.playableFactions)
                          ChoiceChip(
                            avatar: SovereignCrestWidget(
                              faction: f.id,
                              size: 18,
                              highlighted: enemyFac == f.id,
                            ),
                            label: Text(widget.catalog.byId(f.heroSpecId).name),
                            selected: enemyFac == f.id,
                            onSelected: (_) =>
                                setModalState(() => enemyFac = f.id),
                          ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      '3. Nível Estratégico da IA:',
                      style: AppConfig.uiStyle(
                        fontSize: 14.0,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 8,
                      children: [
                        for (final d in AiDifficulty.values)
                          ChoiceChip(
                            label: Text(d.label),
                            selected: difficulty == d,
                            onSelected: (_) =>
                                setModalState(() => difficulty = d),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(ctx).pop(),
                  child: const Text('Cancelar'),
                ),
                FilledButton.icon(
                  onPressed: () {
                    setState(() {
                      _selectedFaction = playerFac;
                      _selectedEnemyFaction = enemyFac;
                      _selectedDifficulty = difficulty;
                    });
                    _showcaseController.selectFaction(
                      playerFac,
                      rivalOverride: enemyFac,
                    );
                    Navigator.of(ctx).pop();
                    _launchBattle(
                      BattleLaunchConfig(
                        mode: 'skirmish_ai',
                        mapId: TheaterMaps.terra3021Nexus.id,
                        playerFaction: playerFac,
                        enemyFaction: enemyFac,
                        difficulty: difficulty,
                        rngSeed: DateTime.now().millisecondsSinceEpoch &
                            0x7FFFFFFF,
                      ),
                    );
                  },
                  icon: const TerraVeinIcon(
                    kind: TerraVeinIconKind.launchEngage,
                    size: 16,
                    color: Color(0xFF03101C),
                  ),
                  label: const Text('Lançar Batalha em Terra 3021'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Future<void> _openMultiplayerLobbyModal() async {
    if (_profile == null) {
      await _openAuthModal();
      if (_profile == null) return;
    }
    if (!mounted) return;

    final roomCtrl = TextEditingController();
    var faction = _selectedFaction;
    final mapId = TheaterMaps.terra3021Nexus.id;
    String? statusMsg;
    bool busy = false;

    await showDialog<void>(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            return AlertDialog(
              backgroundColor: AppConfig.bgPanel,
              scrollable: true,
              title: const Text('Multiplayer Online 1v1 (Lockstep Privado)'),
              content: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 460),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Salas sincronizadas via Supabase Realtime privado (RLS Zero-Trust) com hash determinístico FNV-1a.',
                      style: AppConfig.uiStyle(
                        fontSize: 13.2,
                        fontWeight: FontWeight.w500,
                        color: AppConfig.textMuted,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        for (final f in widget.catalog.playableFactions)
                          ChoiceChip(
                            avatar: SovereignCrestWidget(
                              faction: f.id,
                              size: 18,
                              highlighted: faction == f.id,
                            ),
                            label: Text(widget.catalog.byId(f.heroSpecId).name),
                            selected: faction == f.id,
                            onSelected: (_) =>
                                setModalState(() => faction = f.id),
                          ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: roomCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Código ou ID da Sala (para entrar)',
                        hintText: 'Ex: A1B2C3D4',
                      ),
                    ),
                    if (statusMsg != null) ...[
                      const SizedBox(height: 10),
                      SelectableText(
                        statusMsg!,
                        style: AppConfig.uiStyle(
                          fontSize: 12.8,
                          color: AppConfig.amberCore,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(ctx).pop(),
                  child: const Text('Fechar'),
                ),
                OutlinedButton(
                  onPressed: busy
                      ? null
                      : () async {
                          ScreenOrientationService.instance
                              .enterBattleLandscapeFromGesture();
                          setModalState(() {
                            busy = true;
                            statusMsg = 'Conectando à sala privada...';
                          });
                          final service = LockstepRoomService();
                          try {
                            final ticket = await service.joinLobby(
                              matchIdOrPrefix: roomCtrl.text,
                              faction: faction.name,
                              catalogChecksum: widget.catalog.checksumHex,
                            );
                            if (ctx.mounted) Navigator.of(ctx).pop();
                            await _launchBattle(
                              BattleLaunchConfig(
                                mode: 'custom_lobby',
                                mapId: ticket.mapId,
                                playerFaction: faction,
                                lockstepService: service,
                                lockstepTicket: ticket,
                              ),
                            );
                          } catch (e) {
                            setModalState(() {
                              busy = false;
                              statusMsg = e.toString();
                            });
                          }
                        },
                  child: const Text('Entrar na Sala'),
                ),
                FilledButton(
                  onPressed: busy
                      ? null
                      : () async {
                          ScreenOrientationService.instance
                              .enterBattleLandscapeFromGesture();
                          setModalState(() {
                            busy = true;
                            statusMsg = 'Provisionando sala autoritativa...';
                          });
                          final service = LockstepRoomService();
                          try {
                            final ticket = await service.createLobby(
                              mapId: mapId,
                              faction: faction.name,
                              catalogChecksum: widget.catalog.checksumHex,
                            );
                            if (ctx.mounted) Navigator.of(ctx).pop();
                            if (mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    'Sala criada! Código: ${ticket.shortRoomCode}',
                                  ),
                                  duration: const Duration(seconds: 8),
                                ),
                              );
                            }
                            await _launchBattle(
                              BattleLaunchConfig(
                                mode: 'custom_lobby',
                                mapId: ticket.mapId,
                                playerFaction: faction,
                                lockstepService: service,
                                lockstepTicket: ticket,
                              ),
                            );
                          } catch (e) {
                            setModalState(() {
                              busy = false;
                              statusMsg = e.toString();
                            });
                          }
                        },
                  child: const Text('Criar Sala 1v1'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Future<void> _openReplaysModal() async {
    await showDialog<void>(
      context: context,
      builder: (ctx) {
        final vh = MediaQuery.sizeOf(ctx).height;
        return AlertDialog(
          backgroundColor: AppConfig.bgPanel,
          title: const Text('Teatro de Replays Determinísticos'),
          content: SizedBox(
            width: 500,
            height: _savedReplays.isEmpty
                ? null
                : (vh * 0.55).clamp(150.0, 380.0),
            child: _savedReplays.isEmpty
                ? Text(
                    'Nenhuma operação gravada ainda. Conclua qualquer batalha em Terra 3021 para registrar o replay determinístico.',
                    style: AppConfig.uiStyle(color: AppConfig.textMuted),
                  )
                : ListView.separated(
                    shrinkWrap: true,
                    itemCount: _savedReplays.length,
                    separatorBuilder: (_, _) =>
                        const Divider(color: Colors.white12),
                    itemBuilder: (_, index) {
                      final r = _savedReplays[index];
                      return ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(
                          r.title,
                          style: AppConfig.uiStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        subtitle: Text(
                          'Ticks: ${r.finalTick} • Comandos: ${r.commands.length} • Hash #${r.finalStateHash}',
                          style: AppConfig.monoStyle(
                            fontSize: 11.2,
                            color: AppConfig.textMuted,
                          ),
                        ),
                        trailing: FilledButton.tonal(
                          onPressed: () {
                            Navigator.of(ctx).pop();
                            _launchBattle(
                              BattleLaunchConfig(
                                mode: 'replay',
                                mapId: r.mapId,
                                replay: r,
                              ),
                            );
                          },
                          child: const Text('Assistir'),
                        ),
                      );
                    },
                  ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Fechar'),
            ),
          ],
        );
      },
    );
  }

  Future<void> _openAuthModal() async {
    final emailCtrl = TextEditingController();
    final passCtrl = TextEditingController();
    String? feedback;

    await showDialog<void>(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            return AlertDialog(
              backgroundColor: AppConfig.bgPanel,
              scrollable: true,
              title: const Text('Conta de Soberano (Supabase Auth)'),
              content: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 380),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: emailCtrl,
                      keyboardType: TextInputType.emailAddress,
                      decoration: const InputDecoration(labelText: 'E-mail'),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: passCtrl,
                      obscureText: true,
                      decoration: const InputDecoration(labelText: 'Senha'),
                    ),
                    if (feedback != null) ...[
                      const SizedBox(height: 10),
                      Text(
                        feedback!,
                        style: AppConfig.uiStyle(
                          fontSize: 12.8,
                          color: AppConfig.amberCore,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(ctx).pop(),
                  child: const Text('Cancelar'),
                ),
                OutlinedButton(
                  onPressed: () async {
                    try {
                      await widget.commanderService.signUpWithEmail(
                        email: emailCtrl.text,
                        password: passCtrl.text,
                      );
                      setModalState(
                        () => feedback = 'Cadastro criado! Verifique seu login.',
                      );
                      await _refreshAllState();
                    } catch (e) {
                      setModalState(() => feedback = e.toString());
                    }
                  },
                  child: const Text('Cadastrar'),
                ),
                FilledButton(
                  onPressed: () async {
                    try {
                      await widget.commanderService.signInWithEmail(
                        email: emailCtrl.text,
                        password: passCtrl.text,
                      );
                      if (ctx.mounted) Navigator.of(ctx).pop();
                      await _refreshAllState();
                    } catch (e) {
                      setModalState(() => feedback = e.toString());
                    }
                  },
                  child: const Text('Entrar'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Widget _buildTopCommandBar({
    required bool compact,
    required bool ultraCompact,
    bool narrowW = false,
  }) {
    final primary = AppConfig.factionPrimaryColor(_selectedFaction);
    final activeSpec = widget.catalog.factionById(_selectedFaction);
    final activeHero = widget.catalog.byId(activeSpec.heroSpecId);
    final rivalSpec = widget.catalog.factionById(_selectedEnemyFaction);
    final rivalHero = widget.catalog.byId(rivalSpec.heroSpecId);
    final biome = SovereignBiomeTheme.of(_selectedFaction);
    final denseTop = ultraCompact || narrowW;
    final crestSize = denseTop ? 28.0 : (compact ? 38.0 : 48.0);

    return ChamferedHoloContainer(
      faction: _selectedFaction,
      chamfer: denseTop ? 8.0 : 11.0,
      fillAlpha: 0.80,
      elevatedGlow: false,
      padding: EdgeInsets.symmetric(
        horizontal: denseTop ? 8 : (compact ? 11 : 16),
        vertical: denseTop ? 4 : (compact ? 6 : 8),
      ),
      child: Row(
        children: [
          Container(
            width: crestSize,
            height: crestSize,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(denseTop ? 7 : 11),
              border: Border.all(
                color: primary.withValues(alpha: 0.72),
                width: 1.3,
              ),
              boxShadow: [
                BoxShadow(
                  color: primary.withValues(alpha: 0.30),
                  blurRadius: 10,
                ),
              ],
            ),
            clipBehavior: Clip.antiAlias,
            child: Image.asset(
              'assets/branding/terravein_crest_1024.png',
              fit: BoxFit.cover,
            ),
          ),
          SizedBox(width: denseTop ? 7 : 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                TerraVeinTitleWordmark(
                  faction: _selectedFaction,
                  fontSize: denseTop ? 11.8 : (compact ? 14.5 : 18.5),
                  letterSpacing: denseTop ? 1.0 : (compact ? 1.6 : 2.1),
                  showOrnament: !denseTop,
                ),
                Row(
                  children: [
                    TerraVeinIcon(
                      kind: TerraVeinIconKind.liveBroadcast,
                      size: denseTop ? 10.0 : 12.0,
                      color: AppConfig.emeraldOk,
                    ),
                    const SizedBox(width: 5),
                    Expanded(
                      child: Text(
                        'AO VIVO • ${biome.atmosphereTitle.toUpperCase()} // ${activeHero.name.toUpperCase()} VS ${rivalHero.name.toUpperCase()}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppConfig.monoStyle(
                          fontSize: denseTop ? 8.6 : (compact ? 9.6 : 10.6),
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.55,
                          color: primary,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          if (!denseTop) ...[
            const SizedBox(width: 6),
            IconButton(
              key: const Key('toggle_showcase_camera_button'),
              tooltip: 'Alternar Câmera do Gameplay Ao Vivo',
              visualDensity: VisualDensity.compact,
              constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
              padding: const EdgeInsets.all(5),
              onPressed: () {
                _showcaseController.toggleCameraMode();
                setState(() {});
              },
              icon: TerraVeinIcon(
                kind: TerraVeinIconKind.cameraFocus,
                size: 16,
                color: primary,
              ),
            ),
            IconButton(
              key: const Key('reset_showcase_battle_button'),
              tooltip: 'Reiniciar Clímax de Batalha ao Vivo',
              visualDensity: VisualDensity.compact,
              constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
              padding: const EdgeInsets.all(5),
              onPressed: _showcaseController.resetActiveTheater,
              icon: const TerraVeinIcon(
                kind: TerraVeinIconKind.resetClimax,
                size: 15,
                color: AppConfig.textMuted,
              ),
            ),
          ],
          if (TacticalFullscreenButton.shouldShow) ...[
            const SizedBox(width: 4),
            TacticalFullscreenButton(
              compact: denseTop || compact,
              iconOnly: denseTop || compact,
              accentColor: primary,
            ),
          ],
          const SizedBox(width: 6),
          DiscreteUpdateBadge(
            controller: widget.updateController,
            compact: denseTop || compact,
          ),
        ],
      ),
    );
  }

  Widget _buildSovereignSelectorRail({
    required bool compact,
    required bool ultraCompact,
    required bool sixColumnLandscape,
  }) {
    final factions = widget.catalog.playableFactions;

    Widget buildCard(int idx) {
      final f = factions[idx];
      final h = widget.catalog.byId(f.heroSpecId);
      final sel = _selectedFaction == f.id;
      final col = AppConfig.factionPrimaryColor(f.id);
      return InkWell(
        key: Key('sovereign_card_${f.id.name}'),
        borderRadius: BorderRadius.circular(10),
        onTap: () => _selectSovereign(f.id),
        child: Container(
          padding: EdgeInsets.symmetric(
            horizontal: ultraCompact ? 5 : (compact ? 7 : 10),
            vertical: ultraCompact ? 3.5 : (compact ? 5 : 7),
          ),
          decoration: BoxDecoration(
            gradient: sel
                ? LinearGradient(
                    colors: [
                      col.withValues(alpha: 0.30),
                      AppConfig.bgCard.withValues(alpha: 0.92),
                    ],
                  )
                : null,
            color: sel ? null : AppConfig.bgVoid.withValues(alpha: 0.82),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: sel ? col : Colors.white12,
              width: sel ? 1.6 : 1.0,
            ),
            boxShadow: sel
                ? [
                    BoxShadow(
                      color: col.withValues(alpha: 0.28),
                      blurRadius: 12,
                    ),
                  ]
                : null,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize:
                sixColumnLandscape ? MainAxisSize.max : MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 4,
                  vertical: 1,
                ),
                decoration: BoxDecoration(
                  color: col.withValues(alpha: sel ? 0.28 : 0.14),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  '${idx + 1}',
                  style: AppConfig.monoStyle(
                    fontSize: ultraCompact ? 8.5 : 9.4,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.2,
                    color: col,
                  ),
                ),
              ),
              SizedBox(width: ultraCompact ? 4 : 6),
              SovereignCrestWidget(
                faction: f.id,
                size: ultraCompact ? 15.0 : (compact ? 18.0 : 21.0),
                highlighted: sel,
              ),
              SizedBox(width: ultraCompact ? 4 : 6),
              Flexible(
                child: Text(
                  h.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: sel
                      ? AppConfig.displayStyle(
                          fontSize:
                              ultraCompact ? 10.0 : (compact ? 11.2 : 12.2),
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.65,
                          height: 1.2,
                        )
                      : AppConfig.uiStyle(
                          fontSize:
                              ultraCompact ? 11.2 : (compact ? 12.4 : 13.5),
                          fontWeight: FontWeight.w600,
                          letterSpacing: 0.40,
                          height: 1.2,
                          color: const Color(0xFFD8E4F2),
                        ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    if (sixColumnLandscape) {
      return Row(
        children: [
          for (var idx = 0; idx < factions.length; idx++) ...[
            if (idx > 0) const SizedBox(width: 6),
            Expanded(child: buildCard(idx)),
          ],
        ],
      );
    }

    return Wrap(
      spacing: 6,
      runSpacing: 6,
      alignment: WrapAlignment.center,
      children: [
        for (var idx = 0; idx < factions.length; idx++) buildCard(idx),
      ],
    );
  }

  Widget _buildSovereignCentralConsole({
    required bool compact,
    required bool ultraCompact,
    required bool twoColumnBody,
    bool narrowHeader = false,
    double? maxConsoleHeight,
  }) {
    final activeSpec = widget.catalog.factionById(_selectedFaction);
    final activeHero = widget.catalog.byId(activeSpec.heroSpecId);
    final activeMount = widget.catalog.byId(activeSpec.mountSpecId);
    final activeBase = widget.catalog.byId(activeSpec.baseSpecId);
    final activeReactor = widget.catalog.byId(activeSpec.reactorSpecId);
    final activeWall = widget.catalog.tryById(activeSpec.wallSpecId);
    final activeMonster = widget.catalog.byId(activeSpec.monsterSpecId);
    final activeMachine = widget.catalog.byId(activeSpec.machineSpecId);
    final activeAircraft = widget.catalog.byId(activeSpec.aircraftSpecId);
    final activeUlt = widget.catalog.byId(activeSpec.ultimateWeaponSpecId);
    final rivalSpec = widget.catalog.factionById(_selectedEnemyFaction);
    final rivalHero = widget.catalog.byId(rivalSpec.heroSpecId);
    final previewSpec = _resolvePreviewSpec(activeSpec);
    final primary = AppConfig.factionPrimaryColor(_selectedFaction);
    final accent = AppConfig.factionAccentColor(_selectedFaction);

    final attributes = <_TacticalAttributeSpec>[
      _TacticalAttributeSpec(
        icon: TerraVeinIconKind.uniquePower,
        label: 'PODER ÚNICO',
        value: activeHero.abilityName ?? 'Pulso Soberano',
      ),
      _TacticalAttributeSpec(
        icon: TerraVeinIconKind.mount3d,
        label: 'MONTARIA 3D',
        value: activeMount.name,
      ),
      _TacticalAttributeSpec(
        icon: TerraVeinIconKind.citadelReactor,
        label: 'CONSTRUÇÕES 3D',
        value: activeWall != null
            ? '${activeBase.name} • ${activeReactor.name} • ${activeWall.name}'
            : '${activeBase.name} • ${activeReactor.name}',
      ),
      _TacticalAttributeSpec(
        icon: TerraVeinIconKind.bioTitanMonster,
        label: 'BIOTITÃ / MONSTRO',
        value: activeMonster.name,
      ),
      _TacticalAttributeSpec(
        icon: TerraVeinIconKind.heavyTank,
        label: 'BLINDADO PESADO',
        value: activeMachine.name,
      ),
      _TacticalAttributeSpec(
        icon: TerraVeinIconKind.airSupremacyUltimate,
        label: 'SUPREMACIA AÉREA & SUPREMA',
        value: '${activeAircraft.name} • ${activeUlt.name}',
      ),
    ];

    final crestHeaderSize =
        (ultraCompact || narrowHeader) ? 26.0 : (compact ? 34.0 : 48.0);
    final modelTurntableSize = ultraCompact ? 46.0 : (compact ? 70.0 : 112.0);

    final voiceButton = ChamferedTacticalButton(
      icon: TerraVeinIconKind.voicePtBr,
      label: 'Ouvir Voz (PT-BR)',
      accentColor: AppConfig.amberCore,
      highlighted: true,
      compact: true,
      onPressed: () => _menuAudio.speakHeroBattleCry(
        activeSpec,
        heroName: activeHero.name,
        bypassCooldown: true,
      ),
    );

    final bodyContent = twoColumnBody
        ? Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              SizedBox(
                width: ultraCompact ? 224 : (compact ? 236 : 254),
                child: _build3DStationColumn(
                  previewSpec: previewSpec,
                  turntableSize: modelTurntableSize,
                  primary: primary,
                  compact: compact,
                  ultraCompact: ultraCompact,
                ),
              ),
              SizedBox(width: ultraCompact ? 8 : (compact ? 11 : 16)),
              Expanded(
                child: _buildTacticalGrid2x3(
                  attributes: attributes,
                  primary: primary,
                  accent: accent,
                  compact: compact,
                  ultraCompact: ultraCompact,
                  twoColumns: true,
                ),
              ),
            ],
          )
        : Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _build3DStationColumn(
                previewSpec: previewSpec,
                turntableSize: 88.0,
                primary: primary,
                compact: narrowHeader,
                ultraCompact: false,
              ),
              const SizedBox(height: 10),
              _buildTacticalGrid2x3(
                attributes: attributes,
                primary: primary,
                accent: accent,
                compact: narrowHeader,
                ultraCompact: false,
                twoColumns: false,
              ),
            ],
          );

    final console = ChamferedHoloContainer(
      key: const Key('sovereign_central_console'),
      faction: _selectedFaction,
      chamfer: ultraCompact ? 10.0 : (compact ? 13.0 : 16.0),
      fillAlpha: 0.78,
      padding: EdgeInsets.symmetric(
        horizontal: (ultraCompact || narrowHeader) ? 10 : (compact ? 14 : 20),
        vertical: ultraCompact ? 5 : (compact ? 8 : 15),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          // 1. Spacious Full Sovereign Header (Zero Truncation!)
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              SovereignCrestWidget(
                faction: _selectedFaction,
                size: crestHeaderSize,
                highlighted: true,
              ),
              SizedBox(width: (ultraCompact || narrowHeader) ? 8 : 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '${activeHero.name} — ${activeSpec.classTitle}',
                      softWrap: true,
                      style: AppConfig.displayStyle(
                        fontSize: (ultraCompact || narrowHeader)
                            ? 11.4
                            : (compact ? 13.2 : 16.5),
                        fontWeight: FontWeight.w700,
                        letterSpacing:
                            (ultraCompact || narrowHeader) ? 0.55 : 0.95,
                        height: compact || ultraCompact ? 1.22 : 1.35,
                        color: AppConfig.textPrimary,
                        shadows: [
                          Shadow(
                            color: primary.withValues(alpha: 0.45),
                            blurRadius: 10,
                          ),
                        ],
                      ),
                    ),
                    SizedBox(height: ultraCompact ? 1.0 : 2.5),
                    ValueListenableBuilder<HeroVoiceTransmission?>(
                      valueListenable: _menuAudio.voiceNotifier,
                      builder: (_, tx, _) {
                        final livePhrase =
                            (tx != null && tx.faction == _selectedFaction)
                                ? tx.phrasePtBr
                                : activeSpec.battleCryPtBr;
                        return Text(
                          '"$livePhrase"  •  Rival Ao Vivo: ${rivalHero.name}',
                          softWrap: true,
                          maxLines: (compact || ultraCompact) ? 1 : 2,
                          overflow: TextOverflow.ellipsis,
                          style: AppConfig.uiStyle(
                            fontSize: (ultraCompact || narrowHeader)
                                ? 10.6
                                : (compact ? 11.8 : 13.6),
                            fontWeight: FontWeight.w600,
                            letterSpacing: 0.38,
                            height: compact || ultraCompact ? 1.22 : 1.35,
                            color: Color.lerp(
                              primary,
                              AppConfig.amberCore,
                              0.32,
                            )!,
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),
              if (!narrowHeader) ...[
                const SizedBox(width: 8),
                voiceButton,
              ],
            ],
          ),
          if (narrowHeader) ...[
            const SizedBox(height: 6),
            Align(alignment: Alignment.centerLeft, child: voiceButton),
          ],

          SizedBox(height: ultraCompact ? 4 : (compact ? 6 : 11)),
          HoloGradientDivider(color: primary),
          SizedBox(height: ultraCompact ? 4 : (compact ? 6 : 12)),

          // 2. Dual Spacious Body (scroll-guarded inside console so footer CTA never clips off-screen)
          if (maxConsoleHeight != null)
            Flexible(
              fit: FlexFit.loose,
              child: SingleChildScrollView(
                child: bodyContent,
              ),
            )
          else
            bodyContent,

          SizedBox(height: ultraCompact ? 4 : (compact ? 6 : 10)),
          HoloGradientDivider(color: primary),
          SizedBox(height: ultraCompact ? 3.5 : (compact ? 5 : 8)),

          // 2.5. Compact 1-Tap AI Difficulty Selector (defaults to Iniciado / recruit)
          _buildDifficultySelectorBar(
            primary: primary,
            compact: compact,
            ultraCompact: ultraCompact,
          ),
          SizedBox(height: ultraCompact ? 3.5 : (compact ? 5 : 8)),

          // 3. Integrated Chamfered Command Footer (`Key('launch_terra_3021_button')`)
          SizedBox(
            width: double.infinity,
            height: ultraCompact ? 32 : (compact ? 38 : 48),
            child: _SovereignLaunchButton(
              key: const Key('launch_terra_3021_button'),
              heroName: activeHero.name,
              primary: primary,
              accent: accent,
              compact: compact,
              ultraCompact: ultraCompact,
              onPressed: () => _launchBattle(
                BattleLaunchConfig(
                  playerFaction: _selectedFaction,
                  enemyFaction: _selectedEnemyFaction,
                  difficulty: _selectedDifficulty,
                ),
              ),
            ),
          ),
        ],
      ),
    );

    if (maxConsoleHeight != null) {
      return ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: 860,
          maxHeight: maxConsoleHeight,
        ),
        child: console,
      );
    }
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 860),
      child: console,
    );
  }

  Widget _buildDifficultySelectorBar({
    required Color primary,
    required bool compact,
    required bool ultraCompact,
  }) {
    Color tierColor(AiDifficulty d) => switch (d) {
          AiDifficulty.pacifistSandbox => const Color(0xFF10B981),
          AiDifficulty.recruit => const Color(0xFF00E5FF),
          AiDifficulty.veteran => const Color(0xFFF59E0B),
          AiDifficulty.archon => const Color(0xFFFF3D71),
        };

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Container(
              padding: EdgeInsets.symmetric(
                horizontal: ultraCompact ? 5.0 : 7.0,
                vertical: ultraCompact ? 2.0 : 3.5,
              ),
              decoration: BoxDecoration(
                color: primary.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(5),
                border: Border.all(color: primary.withValues(alpha: 0.40)),
              ),
              child: Text(
                'DIFICULDADE',
                style: AppConfig.monoStyle(
                  fontSize: ultraCompact ? 7.8 : (compact ? 8.6 : 9.4),
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.6,
                  color: primary,
                ),
              ),
            ),
            const SizedBox(width: 7),
            Expanded(
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (final d in AiDifficulty.values) ...[
                      Builder(
                        builder: (_) {
                          final selected = _selectedDifficulty == d;
                          final col = tierColor(d);
                          return Padding(
                            padding: const EdgeInsets.only(right: 6),
                            child: Tooltip(
                              message: d.description,
                              child: InkWell(
                                key: Key('difficulty_chip_${d.id}'),
                                borderRadius: BorderRadius.circular(7),
                                onTap: () =>
                                    setState(() => _selectedDifficulty = d),
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 140),
                                  padding: EdgeInsets.symmetric(
                                    horizontal: ultraCompact
                                        ? 5.5
                                        : (compact ? 7.0 : 9.0),
                                    vertical: ultraCompact
                                        ? 2.2
                                        : (compact ? 3.5 : 4.8),
                                  ),
                                  decoration: BoxDecoration(
                                    gradient: selected
                                        ? LinearGradient(
                                            colors: <Color>[
                                              col.withValues(alpha: 0.30),
                                              const Color(0xCC0A1828),
                                            ],
                                          )
                                        : null,
                                    color: selected
                                        ? null
                                        : AppConfig.bgPanel
                                            .withValues(alpha: 0.72),
                                    borderRadius: BorderRadius.circular(7),
                                    border: Border.all(
                                      color: selected ? col : Colors.white12,
                                      width: selected ? 1.35 : 0.9,
                                    ),
                                    boxShadow: selected
                                        ? <BoxShadow>[
                                            BoxShadow(
                                              color: col.withValues(alpha: 0.25),
                                              blurRadius: 8,
                                            ),
                                          ]
                                        : null,
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Container(
                                        padding: EdgeInsets.symmetric(
                                          horizontal: ultraCompact ? 3.5 : 5.0,
                                          vertical: 1.0,
                                        ),
                                        decoration: BoxDecoration(
                                          color: col.withValues(
                                            alpha: selected ? 0.90 : 0.22,
                                          ),
                                          borderRadius:
                                              BorderRadius.circular(4),
                                        ),
                                        child: Text(
                                          d.tierTag,
                                          style: AppConfig.monoStyle(
                                            fontSize: ultraCompact
                                                ? 7.4
                                                : (compact ? 8.2 : 9.0),
                                            fontWeight: FontWeight.w900,
                                            color: selected
                                                ? const Color(0xFF020617)
                                                : col,
                                          ),
                                        ),
                                      ),
                                      SizedBox(width: ultraCompact ? 4.0 : 5.5),
                                      Text(
                                        d.creativeName,
                                        style: AppConfig.uiStyle(
                                          fontSize: ultraCompact
                                              ? 8.8
                                              : (compact ? 9.8 : 11.0),
                                          fontWeight: selected
                                              ? FontWeight.w700
                                              : FontWeight.w600,
                                          height: 1.1,
                                          color: selected
                                              ? Colors.white
                                              : AppConfig.textMuted,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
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
        ),
        if (!ultraCompact) ...[
          const SizedBox(height: 4),
          Text(
            '${_selectedDifficulty.label} — ${_selectedDifficulty.description}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppConfig.uiStyle(
              fontSize: compact ? 9.2 : 10.4,
              color: tierColor(_selectedDifficulty).withValues(alpha: 0.88),
            ),
          ),
        ],
      ],
    );
  }

  Widget _build3DStationColumn({
    required GameObjectSpec previewSpec,
    required double turntableSize,
    required Color primary,
    required bool compact,
    required bool ultraCompact,
  }) {
    final morphChips = Wrap(
      spacing: 3.5,
      runSpacing: 2.5,
      alignment: ultraCompact ? WrapAlignment.start : WrapAlignment.center,
      children: [
        for (final mode in _HeroMorphPreviewMode.values)
          InkWell(
            key: Key('hero_morph_${mode.name}'),
            borderRadius: BorderRadius.circular(5),
            onTap: () => setState(() => _heroMorphMode = mode),
            child: Container(
              padding: EdgeInsets.symmetric(
                horizontal: ultraCompact ? 4.5 : 6.5,
                vertical: ultraCompact ? 1.2 : 2.2,
              ),
              decoration: BoxDecoration(
                color: _heroMorphMode == mode
                    ? AppConfig.amberCore.withValues(alpha: 0.24)
                    : AppConfig.bgPanel.withValues(alpha: 0.72),
                borderRadius: BorderRadius.circular(5),
                border: Border.all(
                  color: _heroMorphMode == mode
                      ? AppConfig.amberCore
                      : Colors.white12,
                ),
              ),
              child: Text(
                mode.label,
                style: AppConfig.monoStyle(
                  fontSize: ultraCompact ? 7.8 : 8.9,
                  fontWeight: FontWeight.w700,
                  color: _heroMorphMode == mode
                      ? AppConfig.amberCore
                      : AppConfig.textMuted,
                ),
              ),
            ),
          ),
      ],
    );

    return Container(
      padding: EdgeInsets.all(ultraCompact ? 4.5 : (compact ? 8.0 : 10.5)),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: <Color>[
            Color.lerp(const Color(0xCC0A1C30), primary, 0.16)!,
            const Color(0xCC040B14),
          ],
        ),
        borderRadius: BorderRadius.circular(13),
        border: Border.all(
          color: primary.withValues(alpha: 0.48),
          width: 1.25,
        ),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: primary.withValues(alpha: 0.16),
            blurRadius: 18.0,
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Model3DPreviewWidget(
                spec: previewSpec,
                size: turntableSize,
                phaseListenable: _showcaseController.turntablePhase,
                heroMounted: _previewSlot == _ArsenalPreviewSlot.hero &&
                    ((_selectedFaction == FactionId.phageVirus ||
                            _selectedFaction == FactionId.gaiaMonster)
                        ? _heroMorphMode == _HeroMorphPreviewMode.mounted
                        : _heroMorphMode.isMounted),
                heroHasUltimate: _previewSlot == _ArsenalPreviewSlot.hero &&
                    _heroMorphMode.hasUlt,
                shieldRatio: previewSpec.maxShield > 0 ? 1.0 : 0.0,
              ),
              if (ultraCompact) ...[
                const SizedBox(width: 7),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'ESTAÇÃO 3D • ${previewSpec.name}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppConfig.uiStyle(
                          fontSize: 10.6,
                          fontWeight: FontWeight.w700,
                          height: 1.15,
                          color: primary,
                        ),
                      ),
                      if (_previewSlot == _ArsenalPreviewSlot.hero) ...[
                        const SizedBox(height: 3),
                        morphChips,
                      ],
                    ],
                  ),
                ),
              ],
            ],
          ),
          if (!ultraCompact) ...[
            const SizedBox(height: 5),
            Text(
              '3D • ${previewSpec.name}',
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppConfig.displayStyle(
                fontSize: compact ? 9.6 : 10.8,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.45,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              'HP ${previewSpec.maxHp}${previewSpec.maxShield > 0 ? " • ESC ${previewSpec.maxShield}" : ""}${previewSpec.attackDamage > 0 ? " • ATK ${previewSpec.attackDamage}" : ""}',
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppConfig.monoStyle(
                fontSize: compact ? 8.2 : 9.0,
                fontWeight: FontWeight.w700,
                color: primary,
              ),
            ),
            if (_previewSlot == _ArsenalPreviewSlot.hero) ...[
              const SizedBox(height: 4),
              morphChips,
            ],
          ],
          SizedBox(height: ultraCompact ? 3.5 : 6),
          Wrap(
            spacing: ultraCompact ? 2.8 : 3.5,
            runSpacing: ultraCompact ? 2.5 : 3.5,
            alignment: WrapAlignment.center,
            children: [
              for (final slot in _ArsenalPreviewSlot.values)
                InkWell(
                  borderRadius: BorderRadius.circular(6),
                  onTap: () => setState(() => _previewSlot = slot),
                  child: Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: ultraCompact ? 4.2 : 6.0,
                      vertical: ultraCompact ? 1.5 : 2.8,
                    ),
                    decoration: BoxDecoration(
                      color: _previewSlot == slot
                          ? primary.withValues(alpha: 0.26)
                          : AppConfig.bgPanel.withValues(alpha: 0.72),
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(
                        color: _previewSlot == slot ? primary : Colors.white12,
                      ),
                    ),
                    child: Text(
                      '3D ${slot.shortLabel}',
                      style: AppConfig.uiStyle(
                        fontSize: ultraCompact ? 8.8 : (compact ? 10.0 : 10.8),
                        fontWeight: _previewSlot == slot
                            ? FontWeight.w700
                            : FontWeight.w600,
                        letterSpacing: 0.25,
                        height: 1.12,
                        color: _previewSlot == slot
                            ? AppConfig.textPrimary
                            : AppConfig.textMuted,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildTacticalGrid2x3({
    required List<_TacticalAttributeSpec> attributes,
    required Color primary,
    required Color accent,
    required bool compact,
    required bool ultraCompact,
    required bool twoColumns,
  }) {
    Widget buildCard(_TacticalAttributeSpec attr, int index) {
      final iconTint = index.isEven ? primary : Color.lerp(primary, accent, 0.55)!;
      return Container(
        padding: EdgeInsets.symmetric(
          horizontal: ultraCompact ? 7 : (compact ? 9 : 11),
          vertical: ultraCompact ? 4.5 : (compact ? 6.5 : 8.5),
        ),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              AppConfig.bgCard.withValues(alpha: 0.58),
              AppConfig.bgVoid.withValues(alpha: 0.54),
            ],
          ),
          borderRadius: BorderRadius.circular(9),
          border: Border.all(color: primary.withValues(alpha: 0.30)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            TacticalIconBox(
              kind: attr.icon,
              color: iconTint,
              boxSize: ultraCompact ? 22.0 : (compact ? 25.0 : 28.0),
              iconSize: ultraCompact ? 12.5 : (compact ? 14.0 : 15.5),
            ),
            SizedBox(width: ultraCompact ? 6 : 9),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    attr.label,
                    style: AppConfig.monoStyle(
                      fontSize: ultraCompact ? 8.2 : (compact ? 8.8 : 9.5),
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.85,
                      height: 1.18,
                      color: iconTint,
                    ),
                  ),
                  const SizedBox(height: 1.5),
                  Text(
                    attr.value,
                    softWrap: true,
                    style: AppConfig.uiStyle(
                      fontSize: ultraCompact ? 10.8 : (compact ? 12.0 : 13.4),
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.35,
                      height: compact || ultraCompact ? 1.22 : 1.35,
                      color: AppConfig.textPrimary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    if (!twoColumns) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < attributes.length; i++) ...[
            if (i > 0) const SizedBox(height: 6),
            buildCard(attributes[i], i),
          ],
        ],
      );
    }

    final gap = ultraCompact ? 5.0 : (compact ? 7.0 : 9.0);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var row = 0; row < 3; row++) ...[
          if (row > 0) SizedBox(height: gap),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: buildCard(attributes[row * 2], row * 2)),
              SizedBox(width: gap),
              Expanded(
                child: buildCard(attributes[row * 2 + 1], row * 2 + 1),
              ),
            ],
          ),
        ],
      ],
    );
  }

  Widget _buildModeDockPanel({
    required bool compact,
    bool singleRowScroll = false,
  }) {
    final primary = AppConfig.factionPrimaryColor(_selectedFaction);
    final accent = AppConfig.factionAccentColor(_selectedFaction);
    final primaryHighlight = Color.lerp(primary, accent, 0.38)!;

    final buttons = <Widget>[
      ChamferedTacticalButton(
        icon: TerraVeinIconKind.chronicles3021,
        label:
            'Crônicas 3021 (${_completedActs.length}/${CampaignActs.all.length})',
        accentColor: primaryHighlight,
        highlighted: true,
        compact: compact,
        onPressed: _openCampaignModal,
      ),
      ChamferedTacticalButton(
        icon: TerraVeinIconKind.customSkirmish,
        label: 'Duelo Customizado',
        accentColor: primaryHighlight,
        highlighted: true,
        compact: compact,
        onPressed: _openSkirmishConfiguratorModal,
      ),
      ChamferedTacticalButton(
        icon: TerraVeinIconKind.multiplayer1v1,
        label: 'Multiplayer 1v1',
        accentColor: primaryHighlight,
        highlighted: true,
        compact: compact,
        onPressed: _openMultiplayerLobbyModal,
      ),
      ChamferedTacticalButton(
        icon: TerraVeinIconKind.deterministicReplays,
        label: 'Replays (${_savedReplays.length})',
        accentColor: AppConfig.cyanTactical,
        compact: compact,
        onPressed: _openReplaysModal,
      ),
      ChamferedTacticalButton(
        icon: TerraVeinIconKind.codexEntities,
        label: 'Códice (${widget.catalog.objects.length} Entidades)',
        accentColor: AppConfig.cyanTactical,
        compact: compact,
        onPressed: () => showDialog<void>(
          context: context,
          builder: (_) => CodexDialog(catalog: widget.catalog),
        ),
      ),
      ChamferedTacticalButton(
        icon: TerraVeinIconKind.connectSovereign,
        label: _profile == null
            ? 'Conectar Soberano'
            : '${_profile!.callsign} (${_profile!.eloRating} ELO) • Sair',
        accentColor:
            _profile == null ? AppConfig.cyanTactical : AppConfig.emeraldOk,
        compact: compact,
        onPressed: _profile == null
            ? _openAuthModal
            : () async {
                await widget.commanderService.signOut();
                await _refreshAllState();
              },
      ),
      ChamferedTacticalButton(
        icon: TerraVeinIconKind.mobileDownload,
        label: 'Baixar App Mobile',
        accentColor: AppConfig.emeraldOk,
        compact: compact,
        onPressed: () => launchUrl(
          Uri.parse(AppConfig.githubReleasesUrl),
          mode: LaunchMode.externalApplication,
        ),
      ),
      ChamferedTacticalButton(
        icon: TerraVeinIconKind.replayIntro,
        label: 'Rever Intro',
        accentColor: AppConfig.amberCore,
        compact: compact,
        onPressed: () {
          Navigator.of(context).pushReplacement(
            MaterialPageRoute<void>(
              builder: (_) => OpeningIntroScreen(
                catalog: widget.catalog,
                updateController: widget.updateController,
                commanderService: widget.commanderService,
              ),
            ),
          );
        },
      ),
    ];

    return ChamferedHoloContainer(
      faction: _selectedFaction,
      chamfer: compact ? 8.0 : 11.0,
      fillAlpha: 0.84,
      elevatedGlow: false,
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 9 : 14,
        vertical: compact ? 4.5 : 8,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (singleRowScroll)
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (var i = 0; i < buttons.length; i++) ...[
                    if (i > 0) const SizedBox(width: 6),
                    buttons[i],
                  ],
                ],
              ),
            )
          else
            Wrap(
              spacing: 7,
              runSpacing: 6,
              alignment: WrapAlignment.center,
              children: buttons,
            ),
          if (_leaderboard.isNotEmpty && !compact) ...[
            const SizedBox(height: 6),
            Wrap(
              spacing: 12,
              runSpacing: 4,
              alignment: WrapAlignment.center,
              children: [
                for (var i = 0; i < _leaderboard.length && i < 4; i++)
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const TerraVeinIcon(
                        kind: TerraVeinIconKind.eloTrophy,
                        size: 13,
                        color: AppConfig.amberCore,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        '#${i + 1} ${_leaderboard[i].callsign} (${_leaderboard[i].eloRating} ELO)',
                        style: AppConfig.monoStyle(
                          fontSize: 10.8,
                          color: AppConfig.textMuted,
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final screenSize = MediaQuery.sizeOf(context);
    final vw = screenSize.width;
    final vh = screenSize.height;
    final isPortrait = vh > vw;
    final narrowW = vw < 540;
    final ultraCompact = !isPortrait && vh < 450;
    final compact = !isPortrait && vh < 650;
    final maxTextScale =
        ultraCompact ? 1.16 : ((compact || narrowW) ? 1.26 : 1.42);

    return MediaQuery.withClampedTextScaling(
      minScaleFactor: 0.85,
      maxScaleFactor: maxTextScale,
      child: Scaffold(
        backgroundColor: AppConfig.bgVoid,
        body: Focus(
          focusNode: _deckFocusNode,
          autofocus: true,
          onKeyEvent: _handleDeckKeyEvent,
          child: Stack(
            children: [
              Positioned.fill(
                child: SovereignLiveBackdrop(
                  controller: _showcaseController,
                ),
              ),
              SafeArea(
                child: RepaintBoundary(
                  child: isPortrait
                      ? SingleChildScrollView(
                          padding: const EdgeInsets.fromLTRB(12, 8, 12, 16),
                          child: Center(
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 860),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  _buildTopCommandBar(
                                    compact: true,
                                    ultraCompact: false,
                                    narrowW: narrowW,
                                  ),
                                  const SizedBox(height: 8),
                                  _buildSovereignSelectorRail(
                                    compact: true,
                                    ultraCompact: narrowW,
                                    sixColumnLandscape: false,
                                  ),
                                  const SizedBox(height: 10),
                                  Align(
                                    alignment: Alignment.center,
                                    child: ConstrainedBox(
                                      constraints:
                                          const BoxConstraints(maxWidth: 860),
                                      child: _buildSovereignCentralConsole(
                                        compact: narrowW,
                                        ultraCompact: false,
                                        twoColumnBody: vw >= 640,
                                        narrowHeader: narrowW,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 10),
                                  _buildModeDockPanel(compact: true),
                                ],
                              ),
                            ),
                          ),
                        )
                      : Padding(
                          padding: EdgeInsets.fromLTRB(
                            ultraCompact ? 10 : 16,
                            ultraCompact ? 4 : (compact ? 6 : 10),
                            ultraCompact ? 10 : 16,
                            ultraCompact ? 4 : (compact ? 6 : 10),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              _buildTopCommandBar(
                                compact: compact,
                                ultraCompact: ultraCompact,
                                narrowW: narrowW,
                              ),
                              SizedBox(
                                height: ultraCompact ? 4 : (compact ? 5 : 8),
                              ),
                              _buildSovereignSelectorRail(
                                compact: compact,
                                ultraCompact: ultraCompact,
                                sixColumnLandscape: vw >= 680,
                              ),
                              SizedBox(
                                height: ultraCompact ? 4 : (compact ? 6 : 10),
                              ),
                              Expanded(
                                child: LayoutBuilder(
                                  builder: (context, middleConstraints) {
                                    return Center(
                                      child: _buildSovereignCentralConsole(
                                        compact: compact,
                                        ultraCompact: ultraCompact,
                                        twoColumnBody: vw >= 640,
                                        narrowHeader: narrowW,
                                        maxConsoleHeight:
                                            middleConstraints.maxHeight,
                                      ),
                                    );
                                  },
                                ),
                              ),
                              SizedBox(
                                height: ultraCompact ? 4 : (compact ? 6 : 10),
                              ),
                              _buildModeDockPanel(
                                compact: compact,
                                singleRowScroll: vh < 680 || vw < 1220,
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

class _SovereignLaunchButton extends StatelessWidget {
  final String heroName;
  final Color primary;
  final Color accent;
  final bool compact;
  final bool ultraCompact;
  final VoidCallback onPressed;

  const _SovereignLaunchButton({
    super.key,
    required this.heroName,
    required this.primary,
    required this.accent,
    required this.compact,
    required this.ultraCompact,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    final cut = ultraCompact ? 8.0 : 11.0;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(cut),
        onTap: onPressed,
        child: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: <Color>[
                primary,
                Color.lerp(primary, accent, 0.42)!,
                primary,
              ],
              stops: const <double>[0.0, 0.52, 1.0],
            ),
            borderRadius: BorderRadius.circular(cut),
            border: Border.all(
              color: Color.lerp(accent, Colors.white, 0.45)!,
              width: 1.5,
            ),
            boxShadow: [
              BoxShadow(
                color: primary.withValues(alpha: 0.42),
                blurRadius: 16,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              TerraVeinIcon(
                kind: TerraVeinIconKind.launchEngage,
                size: ultraCompact ? 15.0 : (compact ? 17.0 : 19.0),
                color: const Color(0xFF03101C),
              ),
              const SizedBox(width: 9),
              Flexible(
                child: Text(
                  'JOGAR COM ${heroName.toUpperCase()}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppConfig.displayStyle(
                    fontSize: ultraCompact ? 11.5 : (compact ? 13.2 : 14.8),
                    fontWeight: FontWeight.w900,
                    letterSpacing: ultraCompact ? 1.1 : 1.7,
                    height: 1.15,
                    color: const Color(0xFF03101C),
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
