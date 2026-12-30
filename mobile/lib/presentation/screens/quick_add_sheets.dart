import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/engines/nutrition_calculator.dart';
import '../../domain/models/models.dart';
import '../../l10n/app_localizations.dart';
import '../state/app_controller.dart';

/// 5-second Quick Add OR Edit Dish bottom sheet.
Future<FoodItem?> showQuickAddFoodSheet(
  BuildContext context,
  WidgetRef ref, {
  FoodItem? existingFood,
}) {
  return showModalBottomSheet<FoodItem>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => _QuickAddFoodSheet(existingFood: existingFood),
  );
}

class _QuickAddFoodSheet extends ConsumerStatefulWidget {
  final FoodItem? existingFood;

  const _QuickAddFoodSheet({this.existingFood});

  @override
  ConsumerState<_QuickAddFoodSheet> createState() => _QuickAddFoodSheetState();
}

class _QuickAddFoodSheetState extends ConsumerState<_QuickAddFoodSheet> {
  final _nameCtrl = TextEditingController();
  final _aiPromptCtrl = TextEditingController();
  final _kcalCtrl = TextEditingController();
  final _proteinCtrl = TextEditingController();
  final _fatCtrl = TextEditingController();
  final _carbsCtrl = TextEditingController();
  final _sugarCtrl = TextEditingController();
  final _saltCtrl = TextEditingController();
  final _portionCtrl = TextEditingController();

  String _selectedCategory = 'garnish';
  bool _customizeMacros = false;
  bool _showAiBox = false;
  bool _aiLoading = false;
  String _source = 'template';
  bool _prefilledExisting = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_prefilledExisting && widget.existingFood != null) {
      final f = widget.existingFood!;
      final locale = ref.read(appControllerProvider).profile.locale;
      _nameCtrl.text = f.localizedName(locale);
      _selectedCategory = f.categoryCode;
      _customizeMacros = true;
      _source = f.source;
      _kcalCtrl.text = f.kcal100g.toStringAsFixed(0);
      _proteinCtrl.text = f.protein100g.toStringAsFixed(1);
      _fatCtrl.text = f.fat100g.toStringAsFixed(1);
      _carbsCtrl.text = f.carbs100g.toStringAsFixed(1);
      _sugarCtrl.text = f.sugar100g.toStringAsFixed(1);
      _saltCtrl.text = f.salt100g.toStringAsFixed(2);
      _portionCtrl.text = f.unitGrams.toStringAsFixed(0);
      _prefilledExisting = true;
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _aiPromptCtrl.dispose();
    _kcalCtrl.dispose();
    _proteinCtrl.dispose();
    _fatCtrl.dispose();
    _carbsCtrl.dispose();
    _sugarCtrl.dispose();
    _saltCtrl.dispose();
    _portionCtrl.dispose();
    super.dispose();
  }

  void _prefillFromCategory(CategoryTemplate tpl) {
    _kcalCtrl.text = tpl.avgKcal.toStringAsFixed(0);
    _proteinCtrl.text = tpl.avgProtein.toStringAsFixed(1);
    _fatCtrl.text = tpl.avgFat.toStringAsFixed(1);
    _carbsCtrl.text = tpl.avgCarbs.toStringAsFixed(1);
    _sugarCtrl.text = tpl.avgSugarG.toStringAsFixed(1);
    _saltCtrl.text = tpl.avgSaltG.toStringAsFixed(2);
    _portionCtrl.text = tpl.defaultPortionG.toStringAsFixed(0);
  }

  Future<void> _estimateViaAi(AppLocalizations l10n) async {
    final desc = _aiPromptCtrl.text.trim().isNotEmpty
        ? _aiPromptCtrl.text.trim()
        : _nameCtrl.text.trim();
    if (desc.isEmpty) return;
    setState(() => _aiLoading = true);
    try {
      final state = ref.read(appControllerProvider);
      final controller = ref.read(appControllerProvider.notifier);
      final data = await controller.syncService.estimateDishViaLocalAi(
        description: desc,
        locale: state.profile.locale,
      );
      if (!mounted) return;
      final per100 = (data['per100g'] as Map<String, dynamic>?) ?? data;
      setState(() {
        if ((data['name'] as String?)?.isNotEmpty == true &&
            _nameCtrl.text.trim().isEmpty) {
          _nameCtrl.text = data['name'] as String;
        }
        if (data['category'] != null) {
          _selectedCategory = data['category'].toString();
        }
        _customizeMacros = true;
        _source = 'ai';
        _kcalCtrl.text = ((per100['kcal'] as num?) ?? 150).toStringAsFixed(0);
        _proteinCtrl.text =
            ((per100['protein'] as num?) ?? 8).toStringAsFixed(1);
        _fatCtrl.text = ((per100['fat'] as num?) ?? 6).toStringAsFixed(1);
        _carbsCtrl.text = ((per100['carbs'] as num?) ?? 15).toStringAsFixed(1);
        _sugarCtrl.text = ((per100['sugar'] as num?) ?? 1).toStringAsFixed(1);
        _saltCtrl.text = ((per100['salt'] as num?) ?? 0.45).toStringAsFixed(2);
        if (data['defaultPortionG'] != null) {
          _portionCtrl.text =
              (data['defaultPortionG'] as num).toStringAsFixed(0);
        }
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString())),
      );
    } finally {
      if (mounted) setState(() => _aiLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final state = ref.watch(appControllerProvider);
    final locale = state.profile.locale;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final isEditing = widget.existingFood != null;

    return Padding(
      padding: EdgeInsets.fromLTRB(20, 4, 20, 20 + bottomInset),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              isEditing ? l10n.editDishTitle : l10n.quickAddTitle,
              style: Theme.of(context)
                  .textTheme
                  .titleLarge
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
            if (!isEditing) ...[
              const SizedBox(height: 4),
              Text(
                l10n.quickAddSubtitle,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
            const SizedBox(height: 14),
            TextField(
              controller: _nameCtrl,
              autofocus: !isEditing,
              decoration: InputDecoration(
                labelText: l10n.dishNameLabel,
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 14),
            Text(l10n.categoryLabel,
                style: const TextStyle(fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final cat in state.categories)
                  ChoiceChip(
                    label: Text(
                      '${cat.localizedName(locale)} (~${cat.avgKcal.round()} ${l10n.kcalUnit})',
                    ),
                    selected: _selectedCategory == cat.code,
                    onSelected: (_) {
                      setState(() {
                        _selectedCategory = cat.code;
                        if (_customizeMacros && !isEditing) {
                          _prefillFromCategory(cat);
                        }
                      });
                    },
                  ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                TextButton.icon(
                  onPressed: () => setState(() => _showAiBox = !_showAiBox),
                  icon: const Icon(Icons.auto_awesome, size: 18),
                  label: Text(l10n.aiEstimateBtn),
                ),
              ],
            ),
            if (_showAiBox) ...[
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _aiPromptCtrl,
                      decoration: InputDecoration(
                        hintText: l10n.aiPromptHint,
                        isDense: true,
                        border: const OutlineInputBorder(),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  FilledButton.tonal(
                    onPressed: _aiLoading ? null : () => _estimateViaAi(l10n),
                    child: _aiLoading
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.send),
                  ),
                ],
              ),
              const SizedBox(height: 8),
            ],
            if (!isEditing)
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(l10n.customizeMacrosToggle),
                value: _customizeMacros,
                onChanged: (val) {
                  setState(() {
                    _customizeMacros = val;
                    if (val && _kcalCtrl.text.isEmpty) {
                      final cat = state.categories.firstWhere(
                        (c) => c.code == _selectedCategory,
                        orElse: () => state.categories.first,
                      );
                      _prefillFromCategory(cat);
                    }
                  });
                },
              ),
            if (_customizeMacros) ...[
              const SizedBox(height: 6),
              Row(
                children: [
                  Expanded(
                      child: _NumField(ctrl: _kcalCtrl, label: l10n.kcalUnit)),
                  const SizedBox(width: 8),
                  Expanded(
                      child: _NumField(
                          ctrl: _proteinCtrl, label: l10n.proteinShort)),
                  const SizedBox(width: 8),
                  Expanded(
                      child: _NumField(ctrl: _fatCtrl, label: l10n.fatShort)),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                      child:
                          _NumField(ctrl: _carbsCtrl, label: l10n.carbsShort)),
                  const SizedBox(width: 8),
                  Expanded(
                      child:
                          _NumField(ctrl: _sugarCtrl, label: l10n.sugarLabel)),
                  const SizedBox(width: 8),
                  Expanded(
                      child: _NumField(ctrl: _saltCtrl, label: l10n.saltLabel)),
                ],
              ),
              const SizedBox(height: 8),
              _NumField(ctrl: _portionCtrl, label: l10n.defaultPortionLabel),
              const SizedBox(height: 12),
            ],
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: () async {
                  final name = _nameCtrl.text.trim();
                  if (name.isEmpty) return;
                  double? parseOpt(TextEditingController c) =>
                      double.tryParse(c.text.replaceAll(',', '.'));

                  final notifier = ref.read(appControllerProvider.notifier);
                  FoodItem saved;
                  if (isEditing) {
                    final old = widget.existingFood!;
                    saved = await notifier.updateFoodItem(
                      existing: old,
                      name: name,
                      categoryCode: _selectedCategory,
                      kcal100g: parseOpt(_kcalCtrl) ?? old.kcal100g,
                      protein100g: parseOpt(_proteinCtrl) ?? old.protein100g,
                      fat100g: parseOpt(_fatCtrl) ?? old.fat100g,
                      carbs100g: parseOpt(_carbsCtrl) ?? old.carbs100g,
                      sugar100g: parseOpt(_sugarCtrl) ?? old.sugar100g,
                      salt100g: parseOpt(_saltCtrl) ?? old.salt100g,
                      defaultPortionG:
                          parseOpt(_portionCtrl) ?? old.unitGrams,
                    );
                  } else {
                    saved = await notifier.quickAddFood(
                      name: name,
                      categoryCode: _selectedCategory,
                      kcal100g:
                          _customizeMacros ? parseOpt(_kcalCtrl) : null,
                      protein100g:
                          _customizeMacros ? parseOpt(_proteinCtrl) : null,
                      fat100g: _customizeMacros ? parseOpt(_fatCtrl) : null,
                      carbs100g:
                          _customizeMacros ? parseOpt(_carbsCtrl) : null,
                      sugar100g:
                          _customizeMacros ? parseOpt(_sugarCtrl) : null,
                      salt100g:
                          _customizeMacros ? parseOpt(_saltCtrl) : null,
                      defaultPortionG:
                          _customizeMacros ? parseOpt(_portionCtrl) : null,
                      source: _customizeMacros
                          ? (_source == 'ai' ? 'ai' : 'user')
                          : 'template',
                      aiDescription: _aiPromptCtrl.text.trim().isNotEmpty
                          ? _aiPromptCtrl.text.trim()
                          : null,
                    );
                  }
                  if (context.mounted) {
                    Navigator.of(context).pop(saved);
                  }
                },
                child: Text(l10n.saveDishBtn),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Composite Dish ("Pot of soup / casserole") Builder sheet.
Future<FoodItem?> showCompositeDishSheet(
  BuildContext context,
  WidgetRef ref,
) {
  return showModalBottomSheet<FoodItem>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => const _CompositeDishSheet(),
  );
}

class _CompositeDishSheet extends ConsumerStatefulWidget {
  const _CompositeDishSheet();

  @override
  ConsumerState<_CompositeDishSheet> createState() =>
      _CompositeDishSheetState();
}

class _CompositeDishSheetState extends ConsumerState<_CompositeDishSheet> {
  final _nameCtrl = TextEditingController();
  final _waterCtrl = TextEditingController(text: '0');
  String _categoryCode = 'soup';
  final List<({FoodItem food, double grams})> _items = [];

  @override
  void dispose() {
    _nameCtrl.dispose();
    _waterCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final state = ref.watch(appControllerProvider);
    final locale = state.profile.locale;
    final waterG = double.tryParse(_waterCtrl.text) ?? 0;
    final preview = NutritionCalculator.computeCompositePer100g(
      ingredients: _items,
      waterGrams: waterG,
    );
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(20, 4, 20, 20 + bottomInset),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              l10n.compositeTitle,
              style: Theme.of(context)
                  .textTheme
                  .titleLarge
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 4),
            Text(l10n.compositeSubtitle,
                style: Theme.of(context).textTheme.bodySmall),
            const SizedBox(height: 12),
            TextField(
              controller: _nameCtrl,
              decoration: InputDecoration(
                labelText: l10n.dishNameLabel,
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 10),
            DropdownButtonFormField<String>(
              initialValue: _categoryCode,
              decoration: InputDecoration(
                labelText: l10n.categoryLabel,
                border: const OutlineInputBorder(),
              ),
              items: [
                for (final c in state.categories)
                  DropdownMenuItem(
                    value: c.code,
                    child: Text(c.localizedName(locale)),
                  ),
              ],
              onChanged: (v) {
                if (v != null) setState(() => _categoryCode = v);
              },
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _waterCtrl,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: l10n.waterOrBrothGrams,
                border: const OutlineInputBorder(),
                isDense: true,
              ),
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 12),
            for (int i = 0; i < _items.length; i++)
              ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                title: Text(_items[i].food.localizedName(locale)),
                subtitle:
                    Text('${_items[i].grams.round()} ${l10n.gramsShort}'),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.remove_circle_outline, size: 20),
                      onPressed: () {
                        setState(() {
                          final nextG =
                              (_items[i].grams - 50).clamp(10.0, 3000.0);
                          _items[i] = (food: _items[i].food, grams: nextG);
                        });
                      },
                    ),
                    IconButton(
                      icon: const Icon(Icons.add_circle_outline, size: 20),
                      onPressed: () {
                        setState(() {
                          final nextG =
                              (_items[i].grams + 50).clamp(10.0, 3000.0);
                          _items[i] = (food: _items[i].food, grams: nextG);
                        });
                      },
                    ),
                    IconButton(
                      icon: const Icon(Icons.close, size: 20),
                      onPressed: () => setState(() => _items.removeAt(i)),
                    ),
                  ],
                ),
              ),
            OutlinedButton.icon(
              onPressed: () async {
                final picked = await showDialog<FoodItem>(
                  context: context,
                  builder: (ctx) => SimpleDialog(
                    title: Text(l10n.addIngredientBtn),
                    children: [
                      for (final f in state.activeFoods)
                        SimpleDialogOption(
                          onPressed: () => Navigator.of(ctx).pop(f),
                          child: Text(
                            '${f.localizedName(locale)} (${f.kcal100g.round()} ${l10n.kcalUnit}/100${l10n.gramsShort})',
                          ),
                        ),
                    ],
                  ),
                );
                if (picked != null) {
                  setState(() {
                    _items.add((food: picked, grams: picked.unitGrams));
                  });
                }
              },
              icon: const Icon(Icons.add),
              label: Text(l10n.addIngredientBtn),
            ),
            const SizedBox(height: 12),
            if (_items.isNotEmpty)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Theme.of(context)
                      .colorScheme
                      .surfaceContainerHighest
                      .withValues(alpha: 0.5),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '100 ${l10n.gramsShort}: ${preview.kcal100g} ${l10n.kcalUnit} • '
                  '${l10n.proteinShort} ${preview.protein100g} • '
                  '${l10n.fatShort} ${preview.fat100g} • '
                  '${l10n.carbsShort} ${preview.carbs100g} • '
                  '${l10n.saltLabel} ${preview.salt100g}',
                  style: const TextStyle(
                      fontSize: 12, fontWeight: FontWeight.w600),
                ),
              ),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: _items.isEmpty
                    ? null
                    : () async {
                        final name = _nameCtrl.text.trim();
                        if (name.isEmpty) return;
                        final created = await ref
                            .read(appControllerProvider.notifier)
                            .createCompositeFood(
                              name: name,
                              categoryCode: _categoryCode,
                              ingredients: _items,
                              waterGrams: waterG,
                            );
                        if (context.mounted) {
                          Navigator.of(context).pop(created);
                        }
                      },
                child: Text(l10n.saveDishBtn),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NumField extends StatelessWidget {
  final TextEditingController ctrl;
  final String label;

  const _NumField({required this.ctrl, required this.label});

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: ctrl,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      decoration: InputDecoration(
        labelText: label,
        isDense: true,
        border: const OutlineInputBorder(),
      ),
    );
  }
}
