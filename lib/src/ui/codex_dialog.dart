import 'package:exofront_core/exofront_core.dart';
import 'package:flutter/material.dart';

import '../config/app_config.dart';
import 'widgets/model_3d_preview_widget.dart';
import 'widgets/terravein_icons.dart';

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
                  const TacticalIconBox(
                    kind: TerraVeinIconKind.codexEntities,
                    color: AppConfig.cyanTactical,
                    boxSize: 28,
                    iconSize: 15,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Códice Soberano da Terra 3021 (${widget.catalog.objects.length} Entidades • v${widget.catalog.schemaVersion} • #${widget.catalog.checksumHex})',
                      style: AppConfig.displayStyle(
                        fontSize: compactH ? 13.0 : 14.8,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.85,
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
                        onSelected: (_) =>
                            setState(() => _filterFaction = null),
                      ),
                    ),
                    for (final f in widget.catalog.factions)
                      Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: ChoiceChip(
                          avatar: SovereignCrestWidget(
                            faction: f.id,
                            size: 18,
                            highlighted: _filterFaction == f.id,
                          ),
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
                    final badgeColor =
                        AppConfig.factionPrimaryColor(obj.faction);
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
                                  runSpacing: 4,
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  children: [
                                    SovereignCrestWidget(
                                      faction: obj.faction,
                                      size: 20,
                                      highlighted: true,
                                    ),
                                    Text(
                                      obj.name,
                                      style: AppConfig.uiStyle(
                                        fontWeight: FontWeight.w700,
                                        fontSize: 15.2,
                                        letterSpacing: 0.45,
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
                                        style: AppConfig.monoStyle(
                                          fontSize: 10.5,
                                          fontWeight: FontWeight.w700,
                                          color: badgeColor,
                                        ),
                                      ),
                                    ),
                                    Text(
                                      'ID: ${obj.id}',
                                      style: AppConfig.monoStyle(
                                        fontSize: 10.8,
                                        color: AppConfig.textMuted,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  obj.roleSummary,
                                  style: AppConfig.uiStyle(
                                    fontSize: 13.4,
                                    fontWeight: FontWeight.w500,
                                    color: AppConfig.textMuted,
                                  ),
                                ),
                                if (obj.hasActiveAbility) ...[
                                  const SizedBox(height: 4),
                                  Text(
                                    'Poder Único [${obj.abilityName}]: ${obj.abilitySummary}',
                                    style: AppConfig.uiStyle(
                                      fontSize: 12.8,
                                      fontWeight: FontWeight.w600,
                                      color: AppConfig.cyanTactical,
                                    ),
                                  ),
                                ],
                                if (obj.passiveName != null) ...[
                                  const SizedBox(height: 3),
                                  Text(
                                    'Passiva [${obj.passiveName}]: ${obj.passiveSummary}',
                                    style: AppConfig.uiStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w600,
                                      color: AppConfig.emeraldOk,
                                    ),
                                  ),
                                ],
                                if (obj.battleCryPtBr != null &&
                                    obj.battleCryPtBr!.isNotEmpty) ...[
                                  const SizedBox(height: 3),
                                  Text(
                                    'Voz (PT-BR): "${obj.battleCryPtBr}"',
                                    style: AppConfig.uiStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w600,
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
                                        '${obj.requiredCrystals}',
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
      style: AppConfig.monoStyle(
        fontSize: 11.2,
        fontWeight: FontWeight.w700,
        color: AppConfig.amberCore,
      ),
    );
  }
}
