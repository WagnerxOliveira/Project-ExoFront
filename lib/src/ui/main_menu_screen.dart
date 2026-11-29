import 'package:exofront_core/exofront_core.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../config/app_config.dart';
import '../services/commander_service.dart';
import '../services/lockstep_room_service.dart';
import '../services/progression_and_replay_service.dart';
import '../services/update_service.dart';
import 'battle_screen.dart';
import 'codex_dialog.dart';
import 'widgets/discrete_update_badge.dart';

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

  CommanderProfile? _profile;
  List<CommanderProfile> _leaderboard = const <CommanderProfile>[];
  Set<String> _completedActs = <String>{};
  List<MatchReplay> _savedReplays = const <MatchReplay>[];

  @override
  void initState() {
    super.initState();
    widget.updateController.checkForUpdates();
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

  Future<void> _launchBattle(BattleLaunchConfig config) async {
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
        return Dialog(
          backgroundColor: AppConfig.bgPanel,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(
              color: AppConfig.cyanTactical.withValues(alpha: 0.35),
            ),
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640, maxHeight: 560),
            child: Padding(
              padding: const EdgeInsets.all(20),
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
                          'Campanha Oficial: A Guerra de Kepler-442c',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.of(ctx).pop(),
                        icon: const Icon(Icons.close),
                      ),
                    ],
                  ),
                  const Divider(color: Colors.white12),
                  Expanded(
                    child: ListView.separated(
                      itemCount: CampaignActs.all.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (_, index) {
                        final act = CampaignActs.all[index];
                        final done = _completedActs.contains(act.id);
                        final isSynapse =
                            act.playerFaction == FactionId.synapse;
                        final accent = isSynapse
                            ? AppConfig.synapseCrimson
                            : AppConfig.cyanTactical;
                        return Container(
                          padding: const EdgeInsets.all(14),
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
                                      label: Text('Concluido'),
                                      visualDensity: VisualDensity.compact,
                                      backgroundColor: Color(0x3310B981),
                                    ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '${act.yearLabel} • Faccao: ${isSynapse ? "Coletivo Synapse" : "Vanguarda Helion"} • IA: ${act.difficulty.label}',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: accent,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                act.tacticalObjective,
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  color: AppConfig.textMuted,
                                ),
                              ),
                              const SizedBox(height: 10),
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
                                    done ? 'Jogar Novamente' : 'Iniciar Ato',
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
    var faction = FactionId.vanguard;
    var mapId = TheaterMaps.sectorCinza.id;
    var difficulty = AiDifficulty.veteran;

    await showDialog<void>(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            final selectedMap = TheaterMaps.byId(mapId);
            return AlertDialog(
              backgroundColor: AppConfig.bgPanel,
              title: const Text('Operacao Customizada (Escaramuca)'),
              content: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 460),
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text(
                        '1. Escolha sua Faccao:',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 8,
                        children: [
                          ChoiceChip(
                            label: const Text('Vanguarda Helion'),
                            selected: faction == FactionId.vanguard,
                            onSelected: (_) => setModalState(
                              () => faction = FactionId.vanguard,
                            ),
                          ),
                          ChoiceChip(
                            label: const Text('Coletivo Synapse'),
                            selected: faction == FactionId.synapse,
                            onSelected: (_) => setModalState(
                              () => faction = FactionId.synapse,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      const Text(
                        '2. Teatro Planetario (Mapa):',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        children: [
                          for (final m in TheaterMaps.all)
                            ChoiceChip(
                              label: Text(m.name),
                              selected: mapId == m.id,
                              onSelected: (_) =>
                                  setModalState(() => mapId = m.id),
                            ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '${selectedMap.subtitle} — ${selectedMap.summary}',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppConfig.textMuted,
                        ),
                      ),
                      const SizedBox(height: 14),
                      const Text(
                        '3. Nivel Tatico da IA:',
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
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(ctx).pop(),
                  child: const Text('Cancelar'),
                ),
                FilledButton.icon(
                  onPressed: () {
                    Navigator.of(ctx).pop();
                    _launchBattle(
                      BattleLaunchConfig(
                        mode: 'skirmish_ai',
                        mapId: mapId,
                        playerFaction: faction,
                        difficulty: difficulty,
                        rngSeed: DateTime.now().millisecondsSinceEpoch &
                            0x7FFFFFFF,
                      ),
                    );
                  },
                  icon: const Icon(Icons.rocket_launch_rounded),
                  label: const Text('Lancar Operacao'),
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
    var faction = FactionId.vanguard;
    var mapId = TheaterMaps.sectorCinza.id;
    String? statusMsg;
    bool busy = false;

    await showDialog<void>(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            return AlertDialog(
              backgroundColor: AppConfig.bgPanel,
              title: const Text('Multiplayer Online 1v1 (Lockstep Privado)'),
              content: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Salas sincronizadas via Supabase Realtime privado (RLS Zero-Trust) com verificacao de hash FNV-1a a cada 20 ticks.',
                      style: TextStyle(
                        fontSize: 12.5,
                        color: AppConfig.textMuted,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      children: [
                        ChoiceChip(
                          label: const Text('Vanguarda Helion'),
                          selected: faction == FactionId.vanguard,
                          onSelected: (_) => setModalState(
                            () => faction = FactionId.vanguard,
                          ),
                        ),
                        ChoiceChip(
                          label: const Text('Coletivo Synapse'),
                          selected: faction == FactionId.synapse,
                          onSelected: (_) => setModalState(
                            () => faction = FactionId.synapse,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      children: [
                        for (final m in TheaterMaps.all)
                          ChoiceChip(
                            label: Text(m.name),
                            selected: mapId == m.id,
                            onSelected: (_) =>
                                setModalState(() => mapId = m.id),
                          ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: roomCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Codigo ou ID da Sala (para entrar)',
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
                          setModalState(() {
                            busy = true;
                            statusMsg = 'Conectando a sala privada...';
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
                                    'Sala criada! Codigo de convite: ${ticket.shortRoomCode}',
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
        return AlertDialog(
          backgroundColor: AppConfig.bgPanel,
          title: const Text('Teatro de Replays Deterministicos'),
          content: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 500, maxHeight: 420),
            child: _savedReplays.isEmpty
                ? const Text(
                    'Nenhuma operacao gravada ainda. Conclua qualquer batalha para registrar automaticamente o replay deterministico.',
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
              title: const Text('Conta de Comandante (Supabase Auth)'),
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: RadialGradient(
            center: Alignment(0, -0.3),
            radius: 1.15,
            colors: [
              Color(0xFF13223D),
              AppConfig.bgVoid,
            ],
          ),
        ),
        child: SafeArea(
          child: Stack(
            children: [
              // Top-right Discrete Update Button (Non-intrusive OTA & Version Center)
              Positioned(
                top: 12,
                right: 16,
                child: DiscreteUpdateBadge(
                  controller: widget.updateController,
                ),
              ),

              Center(
                child: SingleChildScrollView(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 20, vertical: 48),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 760),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // Official Exo-Vanguard Crest Logo
                        Container(
                          width: 112,
                          height: 112,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(26),
                            boxShadow: [
                              BoxShadow(
                                color: AppConfig.cyanTactical
                                    .withValues(alpha: 0.28),
                                blurRadius: 28,
                              ),
                            ],
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: Image.asset(
                            'assets/branding/icon_master_1024.png',
                            fit: BoxFit.cover,
                          ),
                        ),
                        const SizedBox(height: 16),
                        const Text(
                          'PROJECT EXOFRONT',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 30,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 2.2,
                            color: AppConfig.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          'RTS Sci-Fi Deterministico • Fog of War • Construcao Livre • Aviacao & Cerco • Lockstep 1v1',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 13,
                            color: AppConfig.textMuted,
                          ),
                        ),
                        const SizedBox(height: 24),

                        // Primary Quick-Launch CTA
                        SizedBox(
                          width: 350,
                          height: 52,
                          child: FilledButton.icon(
                            style: FilledButton.styleFrom(
                              backgroundColor: AppConfig.cyanTactical,
                              foregroundColor: const Color(0xFF03101C),
                              textStyle: const TextStyle(
                                fontSize: 15.5,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.8,
                              ),
                            ),
                            onPressed: () => _launchBattle(
                              const BattleLaunchConfig(),
                            ),
                            icon: const Icon(Icons.rocket_launch_rounded),
                            label: const Text('INICIAR OPERACAO: SETOR CINZA'),
                          ),
                        ),
                        const SizedBox(height: 12),

                        // Secondary Game Modes Row (Campaign, Custom Skirmish, Online 1v1, Replays)
                        Wrap(
                          spacing: 10,
                          runSpacing: 10,
                          alignment: WrapAlignment.center,
                          children: [
                            FilledButton.tonalIcon(
                              onPressed: _openCampaignModal,
                              icon: const Icon(
                                Icons.auto_stories_rounded,
                                size: 18,
                              ),
                              label: Text(
                                'Campanha (${_completedActs.length}/${CampaignActs.all.length} Atos)',
                              ),
                            ),
                            FilledButton.tonalIcon(
                              onPressed: _openSkirmishConfiguratorModal,
                              icon: const Icon(Icons.tune_rounded, size: 18),
                              label: const Text('Escaramuca Customizada'),
                            ),
                            FilledButton.tonalIcon(
                              onPressed: _openMultiplayerLobbyModal,
                              icon: const Icon(Icons.wifi_tethering_rounded, size: 18),
                              label: const Text('Multiplayer 1v1'),
                            ),
                            OutlinedButton.icon(
                              onPressed: _openReplaysModal,
                              icon: const Icon(Icons.movie_outlined, size: 18),
                              label: Text('Replays (${_savedReplays.length})'),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),

                        // Utility Row (Codex, Commander Auth, Mobile Releases)
                        Wrap(
                          spacing: 10,
                          runSpacing: 10,
                          alignment: WrapAlignment.center,
                          children: [
                            OutlinedButton.icon(
                              onPressed: () => showDialog<void>(
                                context: context,
                                builder: (_) =>
                                    CodexDialog(catalog: widget.catalog),
                              ),
                              icon: const Icon(Icons.hub_rounded, size: 18),
                              label: Text(
                                'Codice de Objetos (${widget.catalog.objects.length})',
                              ),
                            ),
                            OutlinedButton.icon(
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
                                size: 18,
                              ),
                              label: Text(
                                _profile == null
                                    ? 'Conectar Comandante'
                                    : '${_profile!.callsign} (${_profile!.eloRating} ELO) • Sair',
                              ),
                            ),
                            OutlinedButton.icon(
                              onPressed: () => launchUrl(
                                Uri.parse(AppConfig.githubReleasesUrl),
                                mode: LaunchMode.externalApplication,
                              ),
                              icon: const Icon(
                                Icons.install_mobile_rounded,
                                size: 18,
                              ),
                              label: const Text('Baixar no Celular (Releases)'),
                            ),
                          ],
                        ),
                        const SizedBox(height: 24),

                        // Tactical Controls & Global Leaderboard Card
                        Card(
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Row(
                                  children: [
                                    Icon(
                                      Icons.gamepad_outlined,
                                      size: 18,
                                      color: AppConfig.amberCore,
                                    ),
                                    SizedBox(width: 8),
                                    Text(
                                      'Comandos Taticos (Navegador & Celular)',
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        color: AppConfig.textPrimary,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                const Text(
                                  '• Navegador (Mouse/Teclado): Arraste com botao esquerdo para caixa de selecao; clique direito para mover, minerar, assistir construcao ou definir Ponto de Encontro; B abre Construcao Livre; Q ativa Habilidade do Comandante; Ctrl+1..4 grava esquadroes; A Atacar-Movendo; P pausa; M som.\n'
                                  '• Celular (Android/iOS): Arraste com 1 dedo para selecionar; toque em Construir (B) para erguer bases, Hangares/Pinaculos e Torretas no mapa; use o Minimapa no canto esquerdo para navegar instantaneamente e 2 dedos/pinca para zoom.',
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    height: 1.45,
                                    color: AppConfig.textMuted,
                                  ),
                                ),
                                if (_leaderboard.isNotEmpty) ...[
                                  const Divider(
                                    height: 22,
                                    color: Colors.white12,
                                  ),
                                  Text(
                                    'Ranking Global Supabase (${_leaderboard.length} Comandantes ativos)',
                                    style: const TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w700,
                                      color: AppConfig.cyanTactical,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Wrap(
                                    spacing: 10,
                                    runSpacing: 4,
                                    children: [
                                      for (var i = 0;
                                          i < _leaderboard.length && i < 5;
                                          i++)
                                        Text(
                                          '#${i + 1} ${_leaderboard[i].callsign} (${_leaderboard[i].eloRating} ELO)',
                                          style: const TextStyle(
                                            fontSize: 12,
                                            color: AppConfig.textPrimary,
                                          ),
                                        ),
                                    ],
                                  ),
                                ],
                              ],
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
