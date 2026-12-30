import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/engines/portion_solver.dart';
import '../../domain/models/models.dart';
import '../../l10n/app_localizations.dart';
import '../state/app_controller.dart';
import 'quick_add_sheets.dart';

class TodayScreen extends ConsumerWidget {
  const TodayScreen({super.key});

  String _slotTitle(AppLocalizations l10n, MealSlot slot) {
    switch (slot) {
      case MealSlot.breakfast:
        return l10n.slotBreakfast;
      case MealSlot.lunch:
        return l10n.slotLunch;
      case MealSlot.dinner:
        return l10n.slotDinner;
      case MealSlot.snacks:
        return l10n.slotSnacks;
    }
  }

  IconData _slotIcon(MealSlot slot) {
    switch (slot) {
      case MealSlot.breakfast:
        return Icons.wb_twilight_outlined;
      case MealSlot.lunch:
        return Icons.lunch_dining_outlined;
      case MealSlot.dinner:
        return Icons.dinner_dining_outlined;
      case MealSlot.snacks:
        return Icons.local_cafe_outlined;
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final state = ref.watch(appControllerProvider);
    final controller = ref.read(appControllerProvider.notifier);
    final locale = state.profile.locale;

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.appTitle),
        actions: [
          IconButton(
            onPressed: () => controller.changeDateByDays(-1),
            icon: const Icon(Icons.chevron_left),
          ),
          Center(
            child: Text(
              state.selectedDate,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
          IconButton(
            onPressed: () => controller.changeDateByDays(1),
            icon: const Icon(Icons.chevron_right),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(14, 8, 14, 28),
        children: [
          _DayProgressHeader(state: state),
          const SizedBox(height: 12),
          _SaltControlBar(state: state),
          if (state.entries.isEmpty) ...[
            const SizedBox(height: 12),
            Center(
              child: OutlinedButton.icon(
                onPressed: () => controller.loadSampleDay(),
                icon: const Icon(Icons.auto_fix_high_outlined, size: 18),
                label: Text(l10n.loadDemoDayBtn),
              ),
            ),
          ],
          const SizedBox(height: 12),
          for (final slot in [
            MealSlot.breakfast,
            MealSlot.lunch,
            MealSlot.dinner,
            MealSlot.snacks,
          ]) ...[
            _MealSlotCard(
              slot: slot,
              title: _slotTitle(l10n, slot),
              icon: _slotIcon(slot),
              entries:
                  state.entries.where((e) => e.mealSlot == slot).toList(),
              foodsById: state.foodsById,
              locale: locale,
              onAddTap: () => _openFoodPicker(context, ref, slot),
              onEntryTap: (entry) =>
                  _openPortionEditor(context, ref, entry, state.foodsById[entry.foodItemId]),
              onToggleEaten: (entry, val) =>
                  controller.updateEntry(entry, isEaten: val),
            ),
            const SizedBox(height: 10),
          ],
        ],
      ),
    );
  }

  Future<void> _openFoodPicker(
    BuildContext context,
    WidgetRef ref,
    MealSlot slot,
  ) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _FoodPickerSheet(slot: slot),
    );
  }

  Future<void> _openPortionEditor(
    BuildContext context,
    WidgetRef ref,
    MealEntry entry,
    FoodItem? food,
  ) async {
    if (food == null) return;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _PortionEditorSheet(entry: entry, food: food),
    );
  }
}

class _DayProgressHeader extends StatelessWidget {
  final AppState state;

  const _DayProgressHeader({required this.state});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final plan = state.dayPlan;
    final planned = state.daySummary.planned;
    final eaten = state.daySummary.eaten;

    final targetKcal = plan.targetKcal <= 0 ? 2000 : plan.targetKcal;
    final plannedRatio = (planned.kcal / targetKcal).clamp(0.0, 1.0);
    final eatenRatio = (eaten.kcal / targetKcal).clamp(0.0, 1.0);
    final diff = targetKcal - planned.kcal.round();

    Color sugarColor;
    if (planned.sugarG <= 25.0) {
      sugarColor = const Color(0xFF2E7D32);
    } else if (planned.sugarG <= 50.0) {
      sugarColor = const Color(0xFFEF6C00);
    } else {
      sugarColor = const Color(0xFFC62828);
    }

    final saltColor = planned.saltG <= plan.targetSaltG
        ? const Color(0xFF2E7D32)
        : const Color(0xFFC62828);

    return Card(
      elevation: 0,
      color: Theme.of(context).colorScheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(
          color: Theme.of(context).colorScheme.outlineVariant,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${l10n.plannedLabel}: ${planned.kcal.round()} / $targetKcal ${l10n.kcalUnit}',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${l10n.eatenLabel}: ${eaten.kcal.round()} ${l10n.kcalUnit}',
                        style: TextStyle(
                          fontSize: 13,
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: diff >= -40
                        ? Theme.of(context)
                            .colorScheme
                            .primaryContainer
                            .withValues(alpha: 0.5)
                        : const Color(0xFFFFEBEE),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    diff >= 0
                        ? '${l10n.remainingLabel}: $diff'
                        : '${l10n.overLimitLabel}: ${diff.abs()}',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: diff >= -40
                          ? Theme.of(context).colorScheme.primary
                          : const Color(0xFFC62828),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            // Dual progress bar: translucent = planned, solid = eaten
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: SizedBox(
                height: 10,
                child: Stack(
                  children: [
                    Container(
                      color: Theme.of(context)
                          .colorScheme
                          .surfaceContainerHighest,
                    ),
                    FractionallySizedBox(
                      widthFactor: plannedRatio,
                      child: Container(
                        color: Theme.of(context)
                            .colorScheme
                            .primary
                            .withValues(alpha: 0.30),
                      ),
                    ),
                    FractionallySizedBox(
                      widthFactor: eatenRatio,
                      child: Container(
                        color: Theme.of(context).colorScheme.primary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: _MiniMacroBar(
                    label: l10n.proteinShort,
                    current: planned.proteinG.round(),
                    target: plan.targetProtein,
                    unit: l10n.gramsShort,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _MiniMacroBar(
                    label: l10n.fatShort,
                    current: planned.fatG.round(),
                    target: plan.targetFat,
                    unit: l10n.gramsShort,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _MiniMacroBar(
                    label: l10n.carbsShort,
                    current: planned.carbsG.round(),
                    target: plan.targetCarbs,
                    unit: l10n.gramsShort,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _LimitPill(
                    label: l10n.sugarLabel,
                    value:
                        '${planned.sugarG.toStringAsFixed(1)} / ${plan.targetSugarG.round()} ${l10n.gramsShort}',
                    accent: sugarColor,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _LimitPill(
                    label: l10n.saltLabel,
                    value:
                        '${planned.saltG.toStringAsFixed(1)} / ${plan.targetSaltG.toStringAsFixed(1)} ${l10n.gramsShort}',
                    accent: saltColor,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _SaltControlBar extends ConsumerWidget {
  final AppState state;

  const _SaltControlBar({required this.state});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final controller = ref.read(appControllerProvider.notifier);
    final current = state.dayPlan.saltingLevel;

    String levelText(SaltingLevel l) {
      switch (l) {
        case SaltingLevel.none:
          return l10n.saltingNone;
        case SaltingLevel.light:
          return l10n.saltingLight;
        case SaltingLevel.medium:
          return l10n.saltingMedium;
        case SaltingLevel.heavy:
          return l10n.saltingHeavy;
      }
    }

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          PopupMenuButton<SaltingLevel>(
            onSelected: controller.setDaySaltingLevel,
            itemBuilder: (_) => [
              for (final lv in SaltingLevel.values)
                PopupMenuItem(
                  value: lv,
                  child: Text(levelText(lv)),
                ),
            ],
            child: Chip(
              avatar: const Icon(Icons.soup_kitchen_outlined, size: 16),
              label: Text(
                '${l10n.saltingLevelLabel}: ${levelText(current)}',
                style: const TextStyle(fontSize: 12),
              ),
            ),
          ),
          const SizedBox(width: 8),
          ActionChip(
            avatar: const Icon(Icons.grain, size: 16),
            label: Text(
              state.dayPlan.extraSaltPinches > 0
                  ? '${l10n.addSaltPinchBtn} (${state.dayPlan.extraSaltPinches})'
                  : l10n.addSaltPinchBtn,
              style: const TextStyle(fontSize: 12),
            ),
            onPressed: () => controller.addSaltPinch(1),
          ),
          if (state.dayPlan.extraSaltPinches > 0) ...[
            const SizedBox(width: 4),
            IconButton(
              visualDensity: VisualDensity.compact,
              tooltip: '-1',
              onPressed: () => controller.addSaltPinch(-1),
              icon: const Icon(Icons.undo, size: 16),
            ),
          ],
        ],
      ),
    );
  }
}

class _MealSlotCard extends StatelessWidget {
  final MealSlot slot;
  final String title;
  final IconData icon;
  final List<MealEntry> entries;
  final Map<String, FoodItem> foodsById;
  final String locale;
  final VoidCallback onAddTap;
  final ValueChanged<MealEntry> onEntryTap;
  final void Function(MealEntry entry, bool eaten) onToggleEaten;

  const _MealSlotCard({
    required this.slot,
    required this.title,
    required this.icon,
    required this.entries,
    required this.foodsById,
    required this.locale,
    required this.onAddTap,
    required this.onEntryTap,
    required this.onToggleEaten,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    double slotKcal = 0;
    for (final e in entries) {
      slotKcal += PortionSolver.entryNutrition(e, foodsById[e.foodItemId]).kcal;
    }

    return Card(
      elevation: 0,
      color: Theme.of(context).colorScheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: Theme.of(context).colorScheme.outlineVariant,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon,
                    size: 20, color: Theme.of(context).colorScheme.primary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                if (entries.isNotEmpty)
                  Text(
                    '${slotKcal.round()} ${l10n.kcalUnit}',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                const SizedBox(width: 8),
                TextButton.icon(
                  style: TextButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                  ),
                  onPressed: onAddTap,
                  icon: const Icon(Icons.add, size: 18),
                  label: Text(l10n.addDishBtn),
                ),
              ],
            ),
            if (entries.isEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 4, 8, 8),
                child: Text(
                  l10n.emptySlotHint,
                  style: TextStyle(
                    fontSize: 12,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            for (final entry in entries)
              _MealEntryTile(
                entry: entry,
                food: foodsById[entry.foodItemId],
                locale: locale,
                onTap: () => onEntryTap(entry),
                onToggleEaten: (v) => onToggleEaten(entry, v),
              ),
          ],
        ),
      ),
    );
  }
}

class _MealEntryTile extends StatelessWidget {
  final MealEntry entry;
  final FoodItem? food;
  final String locale;
  final VoidCallback onTap;
  final ValueChanged<bool> onToggleEaten;

  const _MealEntryTile({
    required this.entry,
    required this.food,
    required this.locale,
    required this.onTap,
    required this.onToggleEaten,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final totals = PortionSolver.entryNutrition(entry, food);
    final dishName = food?.localizedName(locale) ?? entry.foodItemId;

    String modeIcon = '';
    if (entry.mode == PortionMode.anchor) {
      modeIcon = '📌 ';
    } else if (entry.mode == PortionMode.lockedManual) {
      modeIcon = '🔒 ';
    }

    final sugarNote = entry.addedSugarTsp > 0
        ? ' • +${entry.addedSugarTsp.toStringAsFixed(entry.addedSugarTsp % 1 == 0 ? 0 : 1)} ч.л.'
        : '';

    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          children: [
            Checkbox(
              visualDensity: VisualDensity.compact,
              value: entry.isEaten,
              onChanged: (v) => onToggleEaten(v ?? false),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    dishName,
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      decoration:
                          entry.isEaten ? TextDecoration.lineThrough : null,
                    ),
                  ),
                  Text(
                    '${totals.kcal.round()} ${l10n.kcalUnit} • '
                    'Б ${totals.proteinG.round()} • Ж ${totals.fatG.round()} • У ${totals.carbsG.round()}$sugarNote',
                    style: TextStyle(
                      fontSize: 12,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
              decoration: BoxDecoration(
                color: entry.mode == PortionMode.auto
                    ? Theme.of(context)
                        .colorScheme
                        .primaryContainer
                        .withValues(alpha: 0.6)
                    : Theme.of(context).colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                '$modeIcon${entry.effectiveGrams.round()} ${l10n.gramsShort}',
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 14,
                  color: entry.mode == PortionMode.auto
                      ? Theme.of(context).colorScheme.primary
                      : Theme.of(context).colorScheme.onSurface,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PortionEditorSheet extends ConsumerStatefulWidget {
  final MealEntry entry;
  final FoodItem food;

  const _PortionEditorSheet({required this.entry, required this.food});

  @override
  ConsumerState<_PortionEditorSheet> createState() =>
      _PortionEditorSheetState();
}

class _PortionEditorSheetState extends ConsumerState<_PortionEditorSheet> {
  late double _grams;
  late PortionMode _mode;
  late double _sugarTsp;
  late bool _heaped;
  late bool _eaten;

  @override
  void initState() {
    super.initState();
    _grams = widget.entry.effectiveGrams;
    _mode = widget.entry.mode;
    _sugarTsp = widget.entry.addedSugarTsp;
    _heaped = widget.entry.sugarTspHeaped;
    _eaten = widget.entry.isEaten;
  }

  Future<void> _commit() async {
    await ref.read(appControllerProvider.notifier).updateEntry(
          widget.entry,
          manualGrams: _grams,
          mode: _mode,
          addedSugarTsp: _sugarTsp,
          sugarTspHeaped: _heaped,
          isEaten: _eaten,
        );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = ref.watch(appControllerProvider).profile.locale;
    final previewEntry = widget.entry.copyWith(
      mode: _mode == PortionMode.auto ? PortionMode.lockedManual : _mode,
      manualGrams: _grams,
      addedSugarTsp: _sugarTsp,
      sugarTspHeaped: _heaped,
    );
    final totals = PortionSolver.entryNutrition(previewEntry, widget.food);

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.food.localizedName(locale),
              style: Theme.of(context)
                  .textTheme
                  .titleLarge
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 4),
            Text(
              '${totals.kcal.round()} ${l10n.kcalUnit} • '
              '${l10n.proteinShort} ${totals.proteinG.toStringAsFixed(1)} • '
              '${l10n.fatShort} ${totals.fatG.toStringAsFixed(1)} • '
              '${l10n.carbsShort} ${totals.carbsG.toStringAsFixed(1)} • '
              '${l10n.saltLabel} ${totals.saltG.toStringAsFixed(2)} ${l10n.gramsShort}',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                IconButton.filledTonal(
                  onPressed: () {
                    setState(() {
                      _grams = (_grams - 25).clamp(10.0, 800.0);
                      if (_mode == PortionMode.auto) {
                        _mode = PortionMode.lockedManual;
                      }
                    });
                    _commit();
                  },
                  icon: const Icon(Icons.remove),
                ),
                const SizedBox(width: 20),
                Text(
                  '${_grams.round()} ${l10n.gramsShort}',
                  style: const TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(width: 20),
                IconButton.filledTonal(
                  onPressed: () {
                    setState(() {
                      _grams = (_grams + 25).clamp(10.0, 800.0);
                      if (_mode == PortionMode.auto) {
                        _mode = PortionMode.lockedManual;
                      }
                    });
                    _commit();
                  },
                  icon: const Icon(Icons.add),
                ),
              ],
            ),
            Slider(
              value: _grams.clamp(10.0, 700.0),
              min: 10,
              max: 700,
              divisions: 138,
              onChanged: (v) {
                setState(() {
                  _grams = (v / 5).round() * 5.0;
                  if (_mode == PortionMode.auto) {
                    _mode = PortionMode.lockedManual;
                  }
                });
              },
              onChangeEnd: (_) => _commit(),
            ),
            if (_mode != PortionMode.auto && widget.food.kcal100g > 1)
              Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  onPressed: () async {
                    setState(() => _mode = PortionMode.auto);
                    await _commit();
                    if (context.mounted) Navigator.of(context).pop();
                  },
                  icon: const Icon(Icons.autorenew, size: 18),
                  label: Text(l10n.resetToAutoBtn),
                ),
              ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(l10n.pinAsAnchorToggle),
              value: _mode == PortionMode.anchor,
              onChanged: (val) {
                setState(() {
                  _mode = val ? PortionMode.anchor : PortionMode.auto;
                });
                _commit();
              },
            ),
            const Divider(),
            Text(l10n.sugarTspLabel,
                style: const TextStyle(fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: [
                for (final tsp in [0.0, 1.0, 2.0, 3.0, 4.0])
                  ChoiceChip(
                    label: Text('${tsp.round()}'),
                    selected: (_sugarTsp - tsp).abs() < 0.1,
                    onSelected: (_) {
                      setState(() => _sugarTsp = tsp);
                      _commit();
                    },
                  ),
              ],
            ),
            if (_sugarTsp > 0)
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                dense: true,
                title: Text(l10n.sugarHeapedToggle),
                value: _heaped,
                onChanged: (v) {
                  setState(() => _heaped = v);
                  _commit();
                },
              ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(l10n.markEatenToggle),
              value: _eaten,
              onChanged: (v) {
                setState(() => _eaten = v);
                _commit();
              },
            ),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: TextButton.icon(
                style: TextButton.styleFrom(
                  foregroundColor: Theme.of(context).colorScheme.error,
                ),
                onPressed: () async {
                  await ref
                      .read(appControllerProvider.notifier)
                      .deleteEntry(widget.entry);
                  if (context.mounted) Navigator.of(context).pop();
                },
                icon: const Icon(Icons.delete_outline),
                label: Text(l10n.deleteEntryBtn),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FoodPickerSheet extends ConsumerStatefulWidget {
  final MealSlot slot;

  const _FoodPickerSheet({required this.slot});

  @override
  ConsumerState<_FoodPickerSheet> createState() => _FoodPickerSheetState();
}

class _FoodPickerSheetState extends ConsumerState<_FoodPickerSheet> {
  String _query = '';
  String? _categoryFilter;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final state = ref.watch(appControllerProvider);
    final controller = ref.read(appControllerProvider.notifier);
    final locale = state.profile.locale;

    final filtered = state.activeFoods.where((f) {
      if (_categoryFilter != null && f.categoryCode != _categoryFilter) {
        return false;
      }
      if (_query.isNotEmpty) {
        final q = _query.toLowerCase();
        return f.localizedName(locale).toLowerCase().contains(q) ||
            f.name.toLowerCase().contains(q);
      }
      return true;
    }).toList();

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.78,
      maxChildSize: 0.94,
      minChildSize: 0.5,
      builder: (ctx, scrollCtrl) {
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l10n.pickerTitle,
                style: Theme.of(context)
                    .textTheme
                    .titleLarge
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 10),
              TextField(
                decoration: InputDecoration(
                  hintText: l10n.searchHint,
                  prefixIcon: const Icon(Icons.search),
                  isDense: true,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onChanged: (v) => setState(() => _query = v),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: FilledButton.tonalIcon(
                      onPressed: () async {
                        final created =
                            await showQuickAddFoodSheet(context, ref);
                        if (created != null && context.mounted) {
                          await controller.addDishToSlot(widget.slot, created);
                          if (context.mounted) Navigator.of(context).pop();
                        }
                      },
                      icon: const Icon(Icons.bolt, size: 18),
                      label: Text(l10n.quickAddBtn,
                          style: const TextStyle(fontSize: 12)),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () async {
                        final created =
                            await showCompositeDishSheet(context, ref);
                        if (created != null && context.mounted) {
                          await controller.addDishToSlot(widget.slot, created);
                          if (context.mounted) Navigator.of(context).pop();
                        }
                      },
                      icon: const Icon(Icons.soup_kitchen_outlined, size: 18),
                      label: Text(l10n.compositeAddBtn,
                          style: const TextStyle(fontSize: 12)),
                    ),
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
                        label: Text(l10n.allCategories),
                        selected: _categoryFilter == null,
                        onSelected: (_) =>
                            setState(() => _categoryFilter = null),
                      ),
                    ),
                    for (final cat in state.categories)
                      Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: ChoiceChip(
                          label: Text(cat.localizedName(locale)),
                          selected: _categoryFilter == cat.code,
                          onSelected: (_) =>
                              setState(() => _categoryFilter = cat.code),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 6),
              Expanded(
                child: ListView.separated(
                  controller: scrollCtrl,
                  itemCount: filtered.length,
                  separatorBuilder: (_, _) => const Divider(height: 1),
                  itemBuilder: (_, idx) {
                    final f = filtered[idx];
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(
                        f.localizedName(locale),
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      subtitle: Text(
                        '${f.kcal100g.round()} ${l10n.kcalUnit}/100${l10n.gramsShort} • '
                        'Б ${f.protein100g} • Ж ${f.fat100g} • У ${f.carbs100g} • '
                        '${l10n.saltLabel} ${f.salt100g}${l10n.gramsShort}',
                        style: const TextStyle(fontSize: 12),
                      ),
                      trailing: f.isAnchorDefault
                          ? const Text('📌', style: TextStyle(fontSize: 16))
                          : const Icon(Icons.add_circle_outline),
                      onTap: () async {
                        await controller.addDishToSlot(widget.slot, f);
                        if (context.mounted) Navigator.of(context).pop();
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _MiniMacroBar extends StatelessWidget {
  final String label;
  final int current;
  final int target;
  final String unit;

  const _MiniMacroBar({
    required this.label,
    required this.current,
    required this.target,
    required this.unit,
  });

  @override
  Widget build(BuildContext context) {
    final ratio = target > 0 ? (current / target).clamp(0.0, 1.0) : 0.0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 11,
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          '$current / $target $unit',
          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 4),
        LinearProgressIndicator(
          value: ratio,
          minHeight: 5,
          borderRadius: BorderRadius.circular(4),
        ),
      ],
    );
  }
}

class _LimitPill extends StatelessWidget {
  final String label;
  final String value;
  final Color accent;

  const _LimitPill({
    required this.label,
    required this.value,
    required this.accent,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: accent.withValues(alpha: 0.30)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: accent,
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w800,
              color: accent,
            ),
          ),
        ],
      ),
    );
  }
}
