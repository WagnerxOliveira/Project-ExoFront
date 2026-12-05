import 'package:exofront_core/exofront_core.dart';
import 'package:flutter/material.dart';

import '../config/app_config.dart';
import 'widgets/model_3d_preview_widget.dart';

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
          maxWidth: 860,
          maxHeight: (viewportH - 20).clamp(240.0, 660.0),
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
                      'Códice Soberano da Terra 3021 (${widget.catalog.objects.length} Entidades • v${widget.catalog.schemaVersion} • #${widget.catalog.checksumHex})',
                      style: const TextStyle(
                        fontSize: 15.0,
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
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: ChoiceChip(
                        label: Text('Todos (${widget.catalog.objects.length})'),
                        selected: _filterFaction == null,
                        onSelected: (_) => setState(() => _filterFaction = null),
                      ),
                    ),
                    for (final f in widget.catalog.factions)
                      Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: ChoiceChip(
                          label: Text(f.name),
                          selected: _filterFaction == f.id,
                          onSelected: (_) =>
                              setState(() => _filterFaction = f.id),
                        ),
                      ),
                  ],
                ),
              ),
              const Divider(height: 18, color: Colors.white12),
              Expanded(
                child: ListView.separated(
                  itemCount: filtered.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (context, index) {
                    final obj = filtered[index];
                    final badgeColor = AppConfig.factionPrimaryColor(obj.faction);
                    return Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppConfig.bgCard,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: badgeColor.withValues(alpha: 0.35),
                        ),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Model3DPreviewWidget(
                            spec: obj,
                            size: compactH ? 52 : 66,
                            heroMounted: obj.isCommander,
                            heroHasUltimate: obj.isCommander,
                            shieldRatio: obj.maxShield > 0 ? 0.85 : 0.0,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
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
                                        color:
                                            badgeColor.withValues(alpha: 0.16),
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                      child: Text(
                                        '${obj.faction.name} • ${obj.category.name} • 3D',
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
                                  const SizedBox(height: 4),
                                  Text(
                                    '⚡ Poder Único [${obj.abilityName}]: ${obj.abilitySummary}',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: AppConfig.cyanTactical,
                                    ),
                                  ),
                                ],
                                if (obj.passiveName != null) ...[
                                  const SizedBox(height: 3),
                                  Text(
                                    '✨ Passiva [${obj.passiveName}]: ${obj.passiveSummary}',
                                    style: const TextStyle(
                                      fontSize: 11.5,
                                      color: AppConfig.emeraldOk,
                                    ),
                                  ),
                                ],
                                if (obj.battleCryPtBr != null &&
                                    obj.battleCryPtBr!.isNotEmpty) ...[
                                  const SizedBox(height: 3),
                                  Text(
                                    '🎙️ Voz (PT-BR): "${obj.battleCryPtBr}"',
                                    style: const TextStyle(
                                      fontSize: 11.5,
                                      fontStyle: FontStyle.italic,
                                      color: AppConfig.amberCore,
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
                                    _StatChip('Armadura', '${obj.armor}'),
                                    if (obj.attackDamage > 0)
                                      _StatChip('Dano', '${obj.attackDamage}'),
                                    if (obj.manaCost > 0)
                                      _StatChip('Mana', '${obj.manaCost}'),
                                    if (obj.requiredCrystals > 0)
                                      _StatChip(
                                        'Requer Cristais',
                                        '${obj.requiredCrystals}💎',
                                      ),
                                    if (obj.manaPerSec > 0)
                                      _StatChip(
                                        'Gera Mana',
                                        '+${obj.manaPerSec}/s',
                                      ),
                                    if (obj.supplyProvided > 0)
                                      _StatChip(
                                        'Suprimento+',
                                        '${obj.supplyProvided}',
                                      ),
                                  ],
                                ),
                              ],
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
