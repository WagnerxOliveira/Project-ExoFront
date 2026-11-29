import 'package:exofront_core/exofront_core.dart';
import 'package:flutter/material.dart';

import '../config/app_config.dart';

class CodexDialog extends StatelessWidget {
  final GameCatalog catalog;

  const CodexDialog({super.key, required this.catalog});

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: AppConfig.bgPanel,
      insetPadding: const EdgeInsets.all(16),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: AppConfig.cyanTactical.withValues(alpha: 0.35)),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 780, maxHeight: 620),
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.hub_rounded, color: AppConfig.cyanTactical),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Codice Tecnico de Objetos (${catalog.objects.length} Entidades • Hash ${catalog.checksumHex})',
                      style: const TextStyle(
                        fontSize: 16,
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
              const Divider(color: Colors.white12),
              Expanded(
                child: ListView.separated(
                  itemCount: catalog.objects.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (context, index) {
                    final obj = catalog.objects[index];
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
                                    horizontal: 7, vertical: 2),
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
                              if (obj.mineralCost > 0)
                                _StatChip('Exocristal', '${obj.mineralCost}'),
                              if (obj.plasmaCost > 0)
                                _StatChip('Plasma', '${obj.plasmaCost}'),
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
