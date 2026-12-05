import 'package:exofront_core/exofront_core.dart';
import 'package:flutter/material.dart';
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

  FactionId _selectedFaction = FactionId.solarHuman;
  FactionId _selectedEnemyFaction = FactionId.phageVirus;

  CommanderProfile? _profile;
  List<CommanderProfile> _leaderboard = const <CommanderProfile>[];
  Set<String> _completedActs = <String>{};
  List<MatchReplay> _savedReplays = const <MatchReplay>[];

  @override
  void initState() {
    super.initState();
    ScreenOrientationService.instance.enforceLandscapeGameMode();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && widget.updateController.value.phase == UpdatePhase.idle) {
        widget.updateController.checkForUpdates();
      }
    });
    _refreshAllState();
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

  FactionId _defaultRivalFor(FactionId player) {
    return switch (player) {
      FactionId.solarHuman => FactionId.phageVirus,
      FactionId.axiomMachine => FactionId.chromeCyborg,
      FactionId.chromeCyborg => FactionId.axiomMachine,
      FactionId.astralAlien => FactionId.gaiaMonster,
      FactionId.gaiaMonster => FactionId.astralAlien,
      FactionId.phageVirus => FactionId.solarHuman,
      FactionId.neutral => FactionId.phageVirus,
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

  Widget _buildBrandHeader({required bool compact}) {
    final logoSize = compact ? 62.0 : 96.0;
    final fSpec = widget.catalog.factionById(_selectedFaction);
    final heroSpec = widget.catalog.byId(fSpec.heroSpecId);
    final primary = AppConfig.factionPrimaryColor(_selectedFaction);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: logoSize,
          height: logoSize,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(compact ? 15 : 24),
            border: Border.all(color: primary.withValues(alpha: 0.6), width: 1.5),
            boxShadow: [
              BoxShadow(
                color: primary.withValues(alpha: 0.30),
                blurRadius: compact ? 14 : 26,
              ),
            ],
          ),
          clipBehavior: Clip.antiAlias,
          child: Image.asset(
            'assets/branding/terravein_crest_1024.png',
            fit: BoxFit.cover,
          ),
        ),
        SizedBox(height: compact ? 6 : 12),
        Text(
          'TERRAVEIN: SOVEREIGNS OF 3021',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: compact ? 17 : 26,
            fontWeight: FontWeight.w900,
            letterSpacing: 1.5,
            color: AppConfig.textPrimary,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          'Terra • Ano 3021 • 6 Soberanos Construtores • Cristais de Mana • Armas Supremas',
          textAlign: TextAlign.center,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: compact ? 10.5 : 12.5,
            color: AppConfig.textMuted,
          ),
        ),
        SizedBox(height: compact ? 10 : 16),
        SizedBox(
          width: compact ? 300 : 370,
          height: compact ? 44 : 52,
          child: FilledButton.icon(
            key: const Key('launch_terra_3021_button'),
            style: FilledButton.styleFrom(
              backgroundColor: primary,
              foregroundColor: const Color(0xFF03101C),
              textStyle: TextStyle(
                fontSize: compact ? 12.5 : 14.5,
                fontWeight: FontWeight.w900,
                letterSpacing: 0.5,
              ),
            ),
            onPressed: () => _launchBattle(
              BattleLaunchConfig(
                playerFaction: _selectedFaction,
                enemyFaction: _selectedEnemyFaction,
              ),
            ),
            icon: const Icon(Icons.rocket_launch_rounded, size: 18),
            label: Text('JOGAR COM ${heroSpec.name.toUpperCase()}'),
          ),
        ),
      ],
    );
  }

  Widget _buildSixClassesRoster({required bool compact}) {
    final activeSpec = widget.catalog.factionById(_selectedFaction);
    final activeHero = widget.catalog.byId(activeSpec.heroSpecId);
    final activeMount = widget.catalog.byId(activeSpec.mountSpecId);
    final activeBase = widget.catalog.byId(activeSpec.baseSpecId);
    final activeReactor = widget.catalog.byId(activeSpec.reactorSpecId);
    final activeMonster = widget.catalog.byId(activeSpec.monsterSpecId);
    final activeMachine = widget.catalog.byId(activeSpec.machineSpecId);
    final activeAircraft = widget.catalog.byId(activeSpec.aircraftSpecId);
    final activeUlt = widget.catalog.byId(activeSpec.ultimateWeaponSpecId);
    final primary = AppConfig.factionPrimaryColor(_selectedFaction);

    return Container(
      padding: EdgeInsets.all(compact ? 10 : 14),
      decoration: BoxDecoration(
        color: AppConfig.bgCard.withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: primary.withValues(alpha: 0.45)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.workspace_premium_rounded, size: 17, color: primary),
              const SizedBox(width: 6),
              const Expanded(
                child: Text(
                  'Escolha sua Classe de Personagem Principal (6 Soberanos):',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                    color: AppConfig.textPrimary,
                  ),
                ),
              ),
              TextButton.icon(
                style: TextButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                  foregroundColor: AppConfig.amberCore,
                ),
                onPressed: () => _menuAudio.speakHeroBattleCry(
                  activeSpec,
                  heroName: activeHero.name,
                  bypassCooldown: true,
                ),
                icon: const Icon(Icons.record_voice_over_rounded, size: 15),
                label: const Text(
                  'Ouvir Voz (PT-BR)',
                  style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final f in widget.catalog.playableFactions)
                  Builder(
                    builder: (_) {
                      final h = widget.catalog.byId(f.heroSpecId);
                      final sel = _selectedFaction == f.id;
                      final col = AppConfig.factionPrimaryColor(f.id);
                      return Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(10),
                          onTap: () {
                            setState(() {
                              _selectedFaction = f.id;
                              _selectedEnemyFaction = _defaultRivalFor(f.id);
                            });
                            _menuAudio.speakHeroBattleCry(
                              f,
                              heroName: h.name,
                              bypassCooldown: true,
                            );
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 7,
                            ),
                            decoration: BoxDecoration(
                              color: sel
                                  ? col.withValues(alpha: 0.22)
                                  : AppConfig.bgVoid.withValues(alpha: 0.7),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: sel ? col : Colors.white12,
                                width: sel ? 1.6 : 1.0,
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  AppConfig.factionIcon(f.id),
                                  size: 15,
                                  color: col,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  h.name,
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: sel
                                        ? FontWeight.w800
                                        : FontWeight.w600,
                                    color: AppConfig.textPrimary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Model3DPreviewWidget(
                spec: activeHero,
                size: compact ? 54 : 68,
                heroMounted: true,
                heroHasUltimate: true,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${activeHero.name} — ${activeSpec.classTitle}',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: primary,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '⚡ Poder: ${activeHero.abilityName}  •  🐎 Montaria: ${activeMount.name}\n'
                      '🏰 Construções 3D: ${activeBase.name} & ${activeReactor.name}\n'
                      '🐉 Monstro: ${activeMonster.name}  •  🛡️ Tank: ${activeMachine.name}  •  ✈️ Nave: ${activeAircraft.name}\n'
                      '🗡️ Arma Suprema: ${activeUlt.name}  •  🎙️ "${activeSpec.battleCryPtBr}"',
                      style: TextStyle(
                        fontSize: compact ? 10.6 : 11.5,
                        height: 1.34,
                        color: AppConfig.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildModesAndGuidePanel({required bool compact}) {
    final density = compact ? VisualDensity.compact : VisualDensity.standard;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _buildSixClassesRoster(compact: compact),
        SizedBox(height: compact ? 8 : 12),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          alignment: WrapAlignment.center,
          children: [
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
          ],
        ),
        const SizedBox(height: 6),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          alignment: WrapAlignment.center,
          children: [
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
          ],
        ),
        if (_leaderboard.isNotEmpty) ...[
          const SizedBox(height: 10),
          Wrap(
            spacing: 10,
            runSpacing: 4,
            children: [
              for (var i = 0; i < _leaderboard.length && i < 4; i++)
                Text(
                  '🏆 #${i + 1} ${_leaderboard[i].callsign} (${_leaderboard[i].eloRating} ELO)',
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: AppConfig.textMuted,
                  ),
                ),
            ],
          ),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final screenSize = MediaQuery.sizeOf(context);
    final isMobileLandscapeDeck = screenSize.width > screenSize.height &&
        screenSize.height < 560 &&
        screenSize.width >= 600;

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: RadialGradient(
            center: Alignment(0, -0.3),
            radius: 1.2,
            colors: [
              Color(0xFF0E2B26),
              AppConfig.bgVoid,
            ],
          ),
        ),
        child: SafeArea(
          child: Stack(
            children: [
              Center(
                child: SingleChildScrollView(
                  padding: EdgeInsets.fromLTRB(
                    16,
                    isMobileLandscapeDeck ? 32 : 42,
                    16,
                    isMobileLandscapeDeck ? 10 : 28,
                  ),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      maxWidth: isMobileLandscapeDeck ? 1020 : 820,
                    ),
                    child: isMobileLandscapeDeck
                        ? Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                flex: 4,
                                child: _buildBrandHeader(compact: true),
                              ),
                              const SizedBox(width: 18),
                              Expanded(
                                flex: 7,
                                child: _buildModesAndGuidePanel(compact: true),
                              ),
                            ],
                          )
                        : Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              _buildBrandHeader(compact: false),
                              const SizedBox(height: 14),
                              _buildModesAndGuidePanel(compact: false),
                            ],
                          ),
                  ),
                ),
              ),
              Positioned(
                top: 8,
                right: 12,
                child: DiscreteUpdateBadge(
                  controller: widget.updateController,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
