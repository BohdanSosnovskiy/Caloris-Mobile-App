import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../l10n/app_localizations.dart';
import '../state/app_controller.dart';
import 'quick_add_sheets.dart';

class FoodsScreen extends ConsumerStatefulWidget {
  const FoodsScreen({super.key});

  @override
  ConsumerState<FoodsScreen> createState() => _FoodsScreenState();
}

class _FoodsScreenState extends ConsumerState<FoodsScreen> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final state = ref.watch(appControllerProvider);
    final controller = ref.read(appControllerProvider.notifier);
    final locale = state.profile.locale;

    final foods = state.activeFoods.where((f) {
      if (_query.isEmpty) return true;
      final q = _query.toLowerCase();
      return f.localizedName(locale).toLowerCase().contains(q) ||
          f.name.toLowerCase().contains(q);
    }).toList();

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.navFoods),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: Column(
              children: [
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
                        onPressed: () => showQuickAddFoodSheet(context, ref),
                        icon: const Icon(Icons.bolt, size: 18),
                        label: Text(l10n.quickAddBtn),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => showCompositeDishSheet(context, ref),
                        icon: const Icon(Icons.soup_kitchen_outlined, size: 18),
                        label: Text(l10n.compositeAddBtn),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
              itemCount: foods.length,
              separatorBuilder: (_, _) => const Divider(height: 1),
              itemBuilder: (_, idx) {
                final f = foods[idx];
                String badge = '';
                if (f.source == 'ai') {
                  badge = ' ✨ AI';
                } else if (f.isComposite) {
                  badge = ' 🍲';
                }

                return ListTile(
                  contentPadding: EdgeInsets.zero,
                  onTap: () =>
                      showQuickAddFoodSheet(context, ref, existingFood: f),
                  title: Text(
                    '${f.localizedName(locale)}$badge',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(
                    '100 ${l10n.gramsShort}: ${f.kcal100g.round()} ${l10n.kcalUnit} • '
                    'Б ${f.protein100g} • Ж ${f.fat100g} • У ${f.carbs100g} • '
                    '${l10n.sugarLabel} ${f.sugar100g} • ${l10n.saltLabel} ${f.salt100g}',
                    style: const TextStyle(fontSize: 12),
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        visualDensity: VisualDensity.compact,
                        icon: const Icon(Icons.edit_outlined, size: 19),
                        onPressed: () => showQuickAddFoodSheet(
                          context,
                          ref,
                          existingFood: f,
                        ),
                      ),
                      if (f.source != 'seed')
                        IconButton(
                          visualDensity: VisualDensity.compact,
                          icon: const Icon(Icons.delete_outline, size: 20),
                          onPressed: () => controller.deleteFoodItem(f),
                        ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
