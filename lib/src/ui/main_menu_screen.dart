import 'package:exofront_core/exofront_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../config/app_config.dart';
import '../services/commander_service.dart';
import '../services/lockstep_room_service.dart';
import '../services/progression_and_replay_service.dart';
import '../services/screen_orientation_service.dart';
import '../services/tactical_audio_service.dart';
import '../services/update_service.dart';
import 'battle_screen.dart';
import 'codex_dialog.dart';
import 'opening_intro_screen.dart';
import 'widgets/discrete_update_badge.dart';
import 'widgets/model_3d_preview_widget.dart';
import 'widgets/sovereign_live_backdrop.dart';

enum _ArsenalPreviewSlot {
  hero('Soberano'),
  heroSolo('Solo'),
  base('Cidadela'),
  reactor('Usina'),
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

class _MainMenuScreenState extends State<MainMenuScreen> {
  final ProgressionAndReplayService _progressionService =
      ProgressionAndReplayService();
  final TacticalAudioService _menuAudio = TacticalAudioService();
  final FocusNode _deckFocusNode = FocusNode();

  late final SovereignShowcaseController _showcaseController;

  FactionId _selectedFaction = FactionId.solarHuman;
  FactionId _selectedEnemyFaction = FactionId.phageVirus;
  _ArsenalPreviewSlot _previewSlot = _ArsenalPreviewSlot.hero;

  CommanderProfile? _profile;
  List<CommanderProfile> _leaderboard = const <CommanderProfile>[];
  Set<String> _completedActs = <String>{};
  List<MatchReplay> _savedReplays = const <MatchReplay>[];

  @override
  void initState() {
    super.initState();
    ScreenOrientationService.instance.enforceLandscapeGameMode();
    _showcaseController = SovereignShowcaseController(
      catalog: widget.catalog,
      initialFaction: _selectedFaction,
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && widget.updateController.value.phase == UpdatePhase.idle) {
        widget.updateController.checkForUpdates();
      }
    });
    _refreshAllState();
  }

  @override
  void dispose() {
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
        ),
      );
      return KeyEventResult.handled;
    }

    return KeyEventResult.ignored;
  }

  GameObjectSpec _resolvePreviewSpec(FactionSpec fSpec) {
    return switch (_previewSlot) {
      _ArsenalPreviewSlot.hero ||
      _ArsenalPreviewSlot.heroSolo =>
        widget.catalog.byId(fSpec.heroSpecId),
      _ArsenalPreviewSlot.base => widget.catalog.byId(fSpec.baseSpecId),
      _ArsenalPreviewSlot.reactor => widget.catalog.byId(fSpec.reactorSpecId),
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
                      const Icon(
                        Icons.auto_stories_rounded,
                        color: AppConfig.cyanTactical,
                      ),
                      const SizedBox(width: 10),
                      const Expanded(
                        child: Text(
                          'Crônicas Oficiais: A Guerra da Terra em 3021',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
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
                                  Expanded(
                                    child: Text(
                                      act.title,
                                      style: const TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.bold,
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
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: accent,
                                ),
                              ),
                              const SizedBox(height: 5),
                              Text(
                                act.tacticalObjective,
                                style: const TextStyle(
                                  fontSize: 12.5,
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
                                  icon: const Icon(
                                    Icons.play_arrow_rounded,
                                    size: 18,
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
    var difficulty = AiDifficulty.veteran;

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
                constraints: const BoxConstraints(maxWidth: 540),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      '1. Escolha seu Personagem Principal (6 Classes Jogáveis):',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        for (final f in widget.catalog.playableFactions)
                          ChoiceChip(
                            label: Text(
                              '${widget.catalog.byId(f.heroSpecId).name} (${f.classTitle.split('(').first.trim()})',
                            ),
                            selected: playerFac == f.id,
                            onSelected: (_) => setModalState(() {
                              playerFac = f.id;
                              if (enemyFac == playerFac) {
                                enemyFac = _defaultRivalFor(playerFac);
                              }
                            }),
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
                          Text(
                            '👑 ${hero.name} — ${pSpec.name}',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: AppConfig.factionPrimaryColor(playerFac),
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            '• Propósito: ${pSpec.purposeSummary}\n'
                            '• Poder Único: ${hero.abilityName}  |  Arma Suprema: ${ult.name}\n'
                            '• Voz (PT-BR): "${pSpec.battleCryPtBr}"',
                            style: const TextStyle(
                              fontSize: 11.5,
                              height: 1.35,
                              color: AppConfig.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      '2. Soberano Oponente na Terra 3021:',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        for (final f in widget.catalog.playableFactions)
                          ChoiceChip(
                            label: Text(widget.catalog.byId(f.heroSpecId).name),
                            selected: enemyFac == f.id,
                            onSelected: (_) =>
                                setModalState(() => enemyFac = f.id),
                          ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      '3. Nível Estratégico da IA:',
                      style: TextStyle(fontWeight: FontWeight.bold),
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
                  icon: const Icon(Icons.rocket_launch_rounded),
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
                    const Text(
                      'Salas sincronizadas via Supabase Realtime privado (RLS Zero-Trust) com hash determinístico FNV-1a.',
                      style: TextStyle(
                        fontSize: 12.5,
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
                        style: const TextStyle(
                          fontSize: 12,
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
                ? const Text(
                    'Nenhuma operação gravada ainda. Conclua qualquer batalha em Terra 3021 para registrar o replay determinístico.',
                    style: TextStyle(color: AppConfig.textMuted),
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
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        subtitle: Text(
                          'Ticks: ${r.finalTick} • Comandos: ${r.commands.length} • Hash #${r.finalStateHash}',
                          style: const TextStyle(
                            fontSize: 11.5,
                            fontFamily: 'monospace',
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
                        style: const TextStyle(
                          fontSize: 12,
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

  Widget _buildTopCommandBar({required bool compact}) {
    final primary = AppConfig.factionPrimaryColor(_selectedFaction);
    final activeSpec = widget.catalog.factionById(_selectedFaction);
    final activeHero = widget.catalog.byId(activeSpec.heroSpecId);
    final rivalSpec = widget.catalog.factionById(_selectedEnemyFaction);
    final rivalHero = widget.catalog.byId(rivalSpec.heroSpecId);
    final biome = SovereignBiomeTheme.of(_selectedFaction);
    final crestSize = compact ? 38.0 : 50.0;

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 10 : 14,
        vertical: compact ? 6 : 9,
      ),
      decoration: BoxDecoration(
        color: AppConfig.bgVoid.withValues(alpha: 0.76),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: primary.withValues(alpha: 0.42)),
        boxShadow: [
          BoxShadow(
            color: primary.withValues(alpha: 0.14),
            blurRadius: 18,
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: crestSize,
            height: crestSize,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(compact ? 10 : 13),
              border:
                  Border.all(color: primary.withValues(alpha: 0.72), width: 1.4),
              boxShadow: [
                BoxShadow(
                  color: primary.withValues(alpha: 0.35),
                  blurRadius: 12,
                ),
              ],
            ),
            clipBehavior: Clip.antiAlias,
            child: Image.asset(
              'assets/branding/terravein_crest_1024.png',
              fit: BoxFit.cover,
            ),
          ),
          SizedBox(width: compact ? 8 : 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'TERRAVEIN: SOVEREIGNS OF 3021',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: compact ? 13.5 : 18.0,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.3,
                    color: AppConfig.textPrimary,
                  ),
                ),
                Text(
                  'AO VIVO • ${biome.atmosphereTitle.toUpperCase()} // ${activeHero.name.toUpperCase()} VS ${rivalHero.name.toUpperCase()}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: compact ? 9.5 : 10.8,
                    fontFamily: 'monospace',
                    fontWeight: FontWeight.w700,
                    color: primary,
                  ),
                ),
              ],
            ),
          ),
          if (!compact) ...[
            const SizedBox(width: 8),
            IconButton(
              key: const Key('toggle_showcase_camera_button'),
              tooltip: 'Alternar Câmera do Gameplay Ao Vivo',
              visualDensity: VisualDensity.compact,
              onPressed: () {
                _showcaseController.toggleCameraMode();
                setState(() {});
              },
              icon: Icon(
                _showcaseController.cameraMode ==
                        ShowcaseCameraMode.heroVanguard
                    ? Icons.center_focus_strong_rounded
                    : Icons.panorama_wide_angle_select_rounded,
                size: 18,
                color: primary,
              ),
            ),
            IconButton(
              key: const Key('reset_showcase_battle_button'),
              tooltip: 'Reiniciar Clímax de Batalha ao Vivo',
              visualDensity: VisualDensity.compact,
              onPressed: _showcaseController.resetActiveTheater,
              icon: const Icon(
                Icons.refresh_rounded,
                size: 18,
                color: AppConfig.textMuted,
              ),
            ),
          ],
          const SizedBox(width: 8),
          DiscreteUpdateBadge(controller: widget.updateController),
        ],
      ),
    );
  }

  Widget _buildSovereignSelectorRail({
    required bool compact,
    required bool sixColumnLandscape,
  }) {
    final factions = widget.catalog.playableFactions;

    Widget buildCard(int idx) {
      final f = factions[idx];
      final h = widget.catalog.byId(f.heroSpecId);
      final sel = _selectedFaction == f.id;
      final col = AppConfig.factionPrimaryColor(f.id);
      return Material(
        color: Colors.transparent,
        child: InkWell(
          key: Key('sovereign_card_${f.id.name}'),
          borderRadius: BorderRadius.circular(10),
          onTap: () => _selectSovereign(f.id),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            curve: Curves.easeOutCubic,
            padding: EdgeInsets.symmetric(
              horizontal: compact ? 6 : 9,
              vertical: compact ? 5 : 7,
            ),
            decoration: BoxDecoration(
              gradient: sel
                  ? LinearGradient(
                      colors: [
                        col.withValues(alpha: 0.32),
                        AppConfig.bgCard.withValues(alpha: 0.92),
                      ],
                    )
                  : null,
              color: sel ? null : AppConfig.bgVoid.withValues(alpha: 0.80),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: sel ? col : Colors.white12,
                width: sel ? 1.7 : 1.0,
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
                    style: TextStyle(
                      fontSize: 9.2,
                      fontFamily: 'monospace',
                      fontWeight: FontWeight.w800,
                      color: col,
                    ),
                  ),
                ),
                const SizedBox(width: 4),
                Icon(
                  AppConfig.factionIcon(f.id),
                  size: compact ? 13 : 15,
                  color: col,
                ),
                const SizedBox(width: 4),
                Flexible(
                  child: Text(
                    h.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: compact ? 10.8 : 12.0,
                      fontWeight: sel ? FontWeight.w900 : FontWeight.w600,
                      color: AppConfig.textPrimary,
                    ),
                  ),
                ),
              ],
            ),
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

  Widget _buildSovereignCommandDossier({required bool compact}) {
    final activeSpec = widget.catalog.factionById(_selectedFaction);
    final activeHero = widget.catalog.byId(activeSpec.heroSpecId);
    final activeMount = widget.catalog.byId(activeSpec.mountSpecId);
    final activeBase = widget.catalog.byId(activeSpec.baseSpecId);
    final activeReactor = widget.catalog.byId(activeSpec.reactorSpecId);
    final activeMonster = widget.catalog.byId(activeSpec.monsterSpecId);
    final activeMachine = widget.catalog.byId(activeSpec.machineSpecId);
    final activeAircraft = widget.catalog.byId(activeSpec.aircraftSpecId);
    final activeUlt = widget.catalog.byId(activeSpec.ultimateWeaponSpecId);
    final previewSpec = _resolvePreviewSpec(activeSpec);
    final primary = AppConfig.factionPrimaryColor(_selectedFaction);
    final accent = AppConfig.factionAccentColor(_selectedFaction);

    return Container(
      padding: EdgeInsets.all(compact ? 9 : 13),
      decoration: BoxDecoration(
        color: AppConfig.bgPanel.withValues(alpha: 0.84),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: primary.withValues(alpha: 0.50), width: 1.3),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.45),
            blurRadius: 22,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Model3DPreviewWidget(
                    spec: previewSpec,
                    size: compact ? 58 : 80,
                    phaseListenable: _showcaseController.turntablePhase,
                    heroMounted: _previewSlot == _ArsenalPreviewSlot.hero,
                    heroHasUltimate: _previewSlot == _ArsenalPreviewSlot.hero,
                    shieldRatio: previewSpec.maxShield > 0 ? 1.0 : 0.0,
                  ),
                  const SizedBox(height: 3),
                  Text(
                    _previewSlot.shortLabel.toUpperCase(),
                    style: TextStyle(
                      fontSize: 9.0,
                      fontFamily: 'monospace',
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.8,
                      color: primary,
                    ),
                  ),
                ],
              ),
              SizedBox(width: compact ? 8 : 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            '${activeHero.name} — ${activeSpec.classTitle}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: compact ? 12.0 : 13.8,
                              fontWeight: FontWeight.w900,
                              color: primary,
                            ),
                          ),
                        ),
                        TextButton.icon(
                          style: TextButton.styleFrom(
                            visualDensity: VisualDensity.compact,
                            padding: const EdgeInsets.symmetric(horizontal: 6),
                            foregroundColor: AppConfig.amberCore,
                          ),
                          onPressed: () => _menuAudio.speakHeroBattleCry(
                            activeSpec,
                            heroName: activeHero.name,
                            bypassCooldown: true,
                          ),
                          icon: const Icon(
                            Icons.record_voice_over_rounded,
                            size: 14,
                          ),
                          label: const Text(
                            'Ouvir Voz (PT-BR)',
                            style: TextStyle(
                              fontSize: 10.8,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '⚡ Poder: ${activeHero.abilityName}  •  🐎 Montaria: ${activeMount.name}\n'
                      '🏰 Base & Usina: ${activeBase.name} & ${activeReactor.name}\n'
                      '🐉 Monstro: ${activeMonster.name}  •  🛡️ Tank: ${activeMachine.name}  •  ✈️ Nave: ${activeAircraft.name}\n'
                      '🗡️ Suprema: ${activeUlt.name}  •  🎙️ "${activeSpec.battleCryPtBr}"',
                      style: TextStyle(
                        fontSize: compact ? 10.0 : 11.0,
                        height: 1.28,
                        color: AppConfig.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (!compact) ...[
            const SizedBox(height: 8),
            Wrap(
              spacing: 5,
              runSpacing: 5,
              children: [
                for (final slot in _ArsenalPreviewSlot.values)
                  InkWell(
                    borderRadius: BorderRadius.circular(7),
                    onTap: () => setState(() => _previewSlot = slot),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 3.5,
                      ),
                      decoration: BoxDecoration(
                        color: _previewSlot == slot
                            ? primary.withValues(alpha: 0.24)
                            : AppConfig.bgVoid.withValues(alpha: 0.65),
                        borderRadius: BorderRadius.circular(7),
                        border: Border.all(
                          color:
                              _previewSlot == slot ? primary : Colors.white12,
                        ),
                      ),
                      child: Text(
                        '3D ${slot.shortLabel}',
                        style: TextStyle(
                          fontSize: 10.2,
                          fontWeight: _previewSlot == slot
                              ? FontWeight.w800
                              : FontWeight.w600,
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
          SizedBox(height: compact ? 7 : 10),
          SizedBox(
            width: double.infinity,
            height: compact ? 40 : 46,
            child: FilledButton.icon(
              key: const Key('launch_terra_3021_button'),
              style: FilledButton.styleFrom(
                backgroundColor: primary,
                foregroundColor: const Color(0xFF03101C),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                  side: BorderSide(color: accent.withValues(alpha: 0.75)),
                ),
                elevation: 6,
                textStyle: TextStyle(
                  fontSize: compact ? 12.0 : 13.8,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 0.7,
                ),
              ),
              onPressed: () => _launchBattle(
                BattleLaunchConfig(
                  playerFaction: _selectedFaction,
                  enemyFaction: _selectedEnemyFaction,
                ),
              ),
              icon: const Icon(Icons.rocket_launch_rounded, size: 18),
              label: Text('JOGAR COM ${activeHero.name.toUpperCase()}'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildModeDockPanel({
    required bool compact,
    bool singleRowScroll = false,
  }) {
    final density = compact ? VisualDensity.compact : VisualDensity.standard;
    final primary = AppConfig.factionPrimaryColor(_selectedFaction);
    final buttons = <Widget>[
      FilledButton.tonalIcon(
        style: FilledButton.styleFrom(visualDensity: density),
        onPressed: _openCampaignModal,
        icon: const Icon(Icons.auto_stories_rounded, size: 16),
        label: Text(
          'Crônicas 3021 (${_completedActs.length}/${CampaignActs.all.length})',
        ),
      ),
      FilledButton.tonalIcon(
        style: FilledButton.styleFrom(visualDensity: density),
        onPressed: _openSkirmishConfiguratorModal,
        icon: const Icon(Icons.tune_rounded, size: 16),
        label: const Text('Duelo Customizado'),
      ),
      FilledButton.tonalIcon(
        style: FilledButton.styleFrom(visualDensity: density),
        onPressed: _openMultiplayerLobbyModal,
        icon: const Icon(Icons.wifi_tethering_rounded, size: 16),
        label: const Text('Multiplayer 1v1'),
      ),
      OutlinedButton.icon(
        style: OutlinedButton.styleFrom(visualDensity: density),
        onPressed: _openReplaysModal,
        icon: const Icon(Icons.movie_outlined, size: 16),
        label: Text('Replays (${_savedReplays.length})'),
      ),
      OutlinedButton.icon(
        style: OutlinedButton.styleFrom(visualDensity: density),
        onPressed: () => showDialog<void>(
          context: context,
          builder: (_) => CodexDialog(catalog: widget.catalog),
        ),
        icon: const Icon(Icons.hub_rounded, size: 16),
        label: Text(
          'Códice (${widget.catalog.objects.length} Entidades)',
        ),
      ),
      OutlinedButton.icon(
        style: OutlinedButton.styleFrom(visualDensity: density),
        onPressed: _profile == null
            ? _openAuthModal
            : () async {
                await widget.commanderService.signOut();
                await _refreshAllState();
              },
        icon: Icon(
          _profile == null
              ? Icons.person_outline_rounded
              : Icons.logout_rounded,
          size: 16,
        ),
        label: Text(
          _profile == null
              ? 'Conectar Soberano'
              : '${_profile!.callsign} (${_profile!.eloRating} ELO) • Sair',
        ),
      ),
      OutlinedButton.icon(
        style: OutlinedButton.styleFrom(visualDensity: density),
        onPressed: () => launchUrl(
          Uri.parse(AppConfig.githubReleasesUrl),
          mode: LaunchMode.externalApplication,
        ),
        icon: const Icon(Icons.install_mobile_rounded, size: 16),
        label: const Text('Baixar App Mobile'),
      ),
      OutlinedButton.icon(
        style: OutlinedButton.styleFrom(visualDensity: density),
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
        icon: const Icon(Icons.theaters_rounded, size: 16),
        label: const Text('Rever Intro'),
      ),
    ];

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 10 : 14,
        vertical: compact ? 6 : 9,
      ),
      decoration: BoxDecoration(
        color: AppConfig.bgVoid.withValues(alpha: 0.80),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: primary.withValues(alpha: 0.34)),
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
              spacing: 6,
              runSpacing: 6,
              alignment: WrapAlignment.center,
              children: buttons,
            ),
          if (_leaderboard.isNotEmpty) ...[
            const SizedBox(height: 6),
            Wrap(
              spacing: 10,
              runSpacing: 4,
              alignment: WrapAlignment.center,
              children: [
                for (var i = 0; i < _leaderboard.length && i < 4; i++)
                  Text(
                    '🏆 #${i + 1} ${_leaderboard[i].callsign} (${_leaderboard[i].eloRating} ELO)',
                    style: const TextStyle(
                      fontSize: 11.2,
                      color: AppConfig.textMuted,
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildLiveTheaterHudOverlay() {
    final activeSpec = widget.catalog.factionById(_selectedFaction);
    final rivalSpec = widget.catalog.factionById(_selectedEnemyFaction);
    final rivalHero = widget.catalog.byId(rivalSpec.heroSpecId);
    final primary = AppConfig.factionPrimaryColor(_selectedFaction);
    final rivalCol = AppConfig.factionPrimaryColor(_selectedEnemyFaction);
    final biome = SovereignBiomeTheme.of(_selectedFaction);

    return Align(
      alignment: Alignment.bottomRight,
      child: Container(
        constraints: const BoxConstraints(maxWidth: 360),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
        decoration: BoxDecoration(
          color: AppConfig.bgVoid.withValues(alpha: 0.72),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: primary.withValues(alpha: 0.38)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 7,
                  height: 7,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppConfig.emeraldOk,
                  ),
                ),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    'GAMEPLAY AO VIVO • ${biome.atmosphereTitle}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 10.5,
                      fontFamily: 'monospace',
                      fontWeight: FontWeight.w800,
                      color: primary,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 3),
            Text(
              '💎 3+ Cristais Ativos • 🗡️ Suprema Forjada • ⚔️ Oponente: ${rivalHero.name}',
              textAlign: TextAlign.right,
              style: TextStyle(
                fontSize: 10.8,
                color: Color.lerp(AppConfig.textMuted, rivalCol, 0.25),
              ),
            ),
            const SizedBox(height: 2),
            Text(
              activeSpec.purposeSummary,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.right,
              style: const TextStyle(
                fontSize: 10.4,
                color: AppConfig.textMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final screenSize = MediaQuery.sizeOf(context);
    final isLandscape = screenSize.width > screenSize.height;
    final isWideCommandDeck =
        isLandscape && screenSize.width >= 900 && screenSize.height >= 470;
    final isCompactLandscape = isLandscape && !isWideCommandDeck;

    return Scaffold(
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
                asymmetricCommandDeck: isWideCommandDeck,
              ),
            ),
            SafeArea(
              child: RepaintBoundary(
                child: Stack(
                  children: [
                    if (isWideCommandDeck)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _buildTopCommandBar(compact: screenSize.height < 580),
                            const SizedBox(height: 6),
                            _buildSovereignSelectorRail(
                              compact: screenSize.height < 600,
                              sixColumnLandscape: true,
                            ),
                            const SizedBox(height: 8),
                            Expanded(
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  SizedBox(
                                    width: (screenSize.width * 0.45)
                                        .clamp(410.0, 520.0),
                                    child: Align(
                                      alignment: Alignment.centerLeft,
                                      child: SingleChildScrollView(
                                        child: _buildSovereignCommandDossier(
                                          compact: screenSize.height < 600,
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 14),
                                  Expanded(
                                    child: _buildLiveTheaterHudOverlay(),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 8),
                            _buildModeDockPanel(
                              compact: screenSize.height < 600,
                              singleRowScroll: screenSize.height < 620,
                            ),
                          ],
                        ),
                      )
                    else if (isCompactLandscape)
                      SingleChildScrollView(
                        padding: const EdgeInsets.fromLTRB(12, 6, 12, 8),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _buildTopCommandBar(compact: true),
                            const SizedBox(height: 6),
                            _buildSovereignSelectorRail(
                              compact: true,
                              sixColumnLandscape: screenSize.width >= 720,
                            ),
                            const SizedBox(height: 6),
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  flex: 6,
                                  child: _buildSovereignCommandDossier(
                                    compact: true,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  flex: 5,
                                  child: _buildModeDockPanel(compact: true),
                                ),
                              ],
                            ),
                          ],
                        ),
                      )
                    else
                      SingleChildScrollView(
                        padding: const EdgeInsets.fromLTRB(14, 10, 14, 18),
                        child: Center(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 680),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                _buildTopCommandBar(compact: true),
                                const SizedBox(height: 8),
                                _buildSovereignSelectorRail(
                                  compact: true,
                                  sixColumnLandscape: false,
                                ),
                                const SizedBox(height: 8),
                                _buildSovereignCommandDossier(compact: false),
                                const SizedBox(height: 10),
                                _buildModeDockPanel(compact: true),
                              ],
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
