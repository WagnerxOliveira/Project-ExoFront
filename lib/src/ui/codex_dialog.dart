import 'package:exofront_core/exofront_core.dart';
import 'package:flutter/material.dart';

import '../config/app_config.dart';

class CodexDialog extends StatefulWidget {
  final GameCatalog catalog;

  const CodexDialog({super.key, required this.catalog});

  @override
  State<CodexDialog> createState() => _CodexDialogState();
}

class _CodexDialogState extends State<CodexDialog> {
  FactionId? _filterFaction;

  @override
  Widget build(BuildContext context) {
    final filtered = _filterFaction == null
        ? widget.catalog.objects
        : widget.catalog.objects
            .where((o) => o.faction == _filterFaction)
            .toList(growable: false);

    final viewportH = MediaQuery.sizeOf(context).height;
    final compactH = viewportH < 460;

    return Dialog(
      backgroundColor: AppConfig.bgPanel,
      insetPadding: EdgeInsets.symmetric(
        horizontal: 16,
        vertical: compactH ? 8 : 16,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: AppConfig.cyanTactical.withValues(alpha: 0.35)),
      ),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: 820,
          maxHeight: (viewportH - 20).clamp(240.0, 650.0),
        ),
        child: Padding(
          padding: EdgeInsets.all(compactH ? 12 : 18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.hub_rounded, color: AppConfig.cyanTactical),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Codice Tecnico de Objetos (${widget.catalog.objects.length} Entidades • v${widget.catalog.schemaVersion} • Hash ${widget.catalog.checksumHex})',
                      style: const TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.bold,
                        color: AppConfig.textPrimary,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  ChoiceChip(
                    label: Text('Todos (${widget.catalog.objects.length})'),
                    selected: _filterFaction == null,
                    onSelected: (_) => setState(() => _filterFaction = null),
                  ),
                  ChoiceChip(
                    label: const Text('Vanguarda Helion'),
                    selected: _filterFaction == FactionId.vanguard,
                    onSelected: (_) =>
                        setState(() => _filterFaction = FactionId.vanguard),
                  ),
                  ChoiceChip(
                    label: const Text('Coletivo Synapse'),
                    selected: _filterFaction == FactionId.synapse,
                    onSelected: (_) =>
                        setState(() => _filterFaction = FactionId.synapse),
                  ),
                  ChoiceChip(
                    label: const Text('Ecossistema Kepler-442c'),
                    selected: _filterFaction == FactionId.neutral,
                    onSelected: (_) =>
                        setState(() => _filterFaction = FactionId.neutral),
                  ),
                ],
              ),
              const Divider(height: 20, color: Colors.white12),
              Expanded(
                child: ListView.separated(
                  itemCount: filtered.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (context, index) {
                    final obj = filtered[index];
                    final badgeColor = switch (obj.faction) {
                      FactionId.vanguard => AppConfig.cyanTactical,
                      FactionId.synapse => AppConfig.synapseCrimson,
                      FactionId.neutral => AppConfig.emeraldOk,
                    };
                    return Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppConfig.bgCard,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: badgeColor.withValues(alpha: 0.3),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Wrap(
                            spacing: 8,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Text(
                                obj.name,
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 14.5,
                                  color: AppConfig.textPrimary,
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 7,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: badgeColor.withValues(alpha: 0.16),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  '${obj.faction.name.toUpperCase()} • ${obj.category.name}',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    color: badgeColor,
                                  ),
                                ),
                              ),
                              Text(
                                'ID: ${obj.id}',
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontFamily: 'monospace',
                                  color: AppConfig.textMuted,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            obj.roleSummary,
                            style: const TextStyle(
                              fontSize: 12.5,
                              color: AppConfig.textMuted,
                            ),
                          ),
                          if (obj.hasActiveAbility) ...[
                            const SizedBox(height: 5),
                            Text(
                              '⚡ Habilidade Ativa [${obj.abilityName}]: ${obj.abilitySummary}',
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: AppConfig.cyanTactical,
                              ),
                            ),
                          ],
                          const SizedBox(height: 6),
                          Wrap(
                            spacing: 12,
                            runSpacing: 4,
                            children: [
                              _StatChip('HP', '${obj.maxHp}'),
                              if (obj.maxShield > 0)
                                _StatChip('Escudo', '${obj.maxShield}'),
                              _StatChip('Blindagem', '${obj.armor}'),
                              if (obj.attackDamage > 0)
                                _StatChip('Dano', '${obj.attackDamage}'),
                              if (obj.splashRadiusMilliCells > 0)
                                _StatChip(
                                  'Splash',
                                  '${(obj.splashRadiusMilliCells / 1000).toStringAsFixed(1)} cel',
                                ),
                              if (obj.mineralCost > 0)
                                _StatChip('Exocristal', '${obj.mineralCost}'),
                              if (obj.plasmaCost > 0)
                                _StatChip('Plasma', '${obj.plasmaCost}'),
                              if (obj.supplyProvided > 0)
                                _StatChip(
                                  'Suprimento+',
                                  '${obj.supplyProvided}',
                                ),
                              if (obj.requiresTechId != null)
                                _StatChip(
                                  'Requer',
                                  widget.catalog.byId(obj.requiresTechId!).name,
                                ),
                              if (obj.resourceYield > 0)
                                _StatChip('Reserva', '${obj.resourceYield}'),
                            ],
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
  }
}

class _StatChip extends StatelessWidget {
  final String label;
  final String value;

  const _StatChip(this.label, this.value);

  @override
  Widget build(BuildContext context) {
    return Text(
      '$label: $value',
      style: const TextStyle(
        fontSize: 11.5,
        fontWeight: FontWeight.w600,
        color: AppConfig.amberCore,
      ),
    );
  }
}
