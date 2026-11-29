import 'package:exofront_core/exofront_core.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../config/app_config.dart';
import '../services/commander_service.dart';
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
  CommanderProfile? _profile;
  List<CommanderProfile> _leaderboard = const <CommanderProfile>[];

  @override
  void initState() {
    super.initState();
    widget.updateController.checkForUpdates();
    _refreshCloudState();
  }

  Future<void> _refreshCloudState() async {
    final profile = await widget.commanderService.fetchCurrentProfile();
    final leaders = await widget.commanderService.fetchLeaderboard();
    if (!mounted) return;
    setState(() {
      _profile = profile;
      _leaderboard = leaders;
    });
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
                      setModalState(() =>
                          feedback = 'Cadastro criado! Verifique seu login.');
                      await _refreshCloudState();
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
                      await _refreshCloudState();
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
                    constraints: const BoxConstraints(maxWidth: 720),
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
                          'RTS Sci-Fi Deterministico • ECS Ponto Fixo (Fix32) • Flow Fields • Android, iOS & Web',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 13,
                            color: AppConfig.textMuted,
                          ),
                        ),
                        const SizedBox(height: 24),

                        // Primary CTA — Launch RTS Tactical Operation
                        SizedBox(
                          width: 340,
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
                            onPressed: () async {
                              await Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) => BattleScreen(
                                    catalog: widget.catalog,
                                    commanderService: widget.commanderService,
                                  ),
                                ),
                              );
                              await _refreshCloudState();
                            },
                            icon: const Icon(Icons.rocket_launch_rounded),
                            label: const Text('INICIAR OPERACAO: SETOR CINZA'),
                          ),
                        ),
                        const SizedBox(height: 14),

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
                                      await _refreshCloudState();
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
                        const SizedBox(height: 26),

                        // Tactical Controls Quick Guide Card
                        Card(
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Row(
                                  children: [
                                    Icon(Icons.gamepad_outlined,
                                        size: 18, color: AppConfig.amberCore),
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
                                  '• Navegador (Mouse/Teclado): Arraste com botao esquerdo para caixa de selecao; clique direito para mover, minerar ou atacar; tecla A para Atacar-Movendo; teclas 1, 2, 3 para produzir tropas; scroll para zoom e setas para mover a camera.\n'
                                  '• Celular (Android/iOS): Arraste com 1 dedo para selecionar esquadrao; alterne Mover/Atacar na barra inferior e toque no mapa; use 2 dedos para mover a camera e pinca para zoom.',
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    height: 1.45,
                                    color: AppConfig.textMuted,
                                  ),
                                ),
                                if (_leaderboard.isNotEmpty) ...[
                                  const Divider(height: 22, color: Colors.white12),
                                  Text(
                                    'Ranking Global Supabase (${_leaderboard.length} Comandantes ativos)',
                                    style: const TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w700,
                                      color: AppConfig.cyanTactical,
                                    ),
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
