import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/engines/nutrition_calculator.dart';
import '../../domain/models/models.dart';
import '../../l10n/app_localizations.dart';
import '../state/app_controller.dart';

class ProfileScreen extends ConsumerStatefulWidget {
  final VoidCallback? onSaved;

  const ProfileScreen({super.key, this.onSaved});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  late Sex _sex;
  late double _age;
  late double _heightCm;
  late double _weightKg;
  late double _activityLevel;
  late GoalType _goalType;
  late Map<MealSlot, double> _mealShares;
  String? _quizAnswersJson;
  bool _initializedFromState = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initializedFromState) {
      final p = ref.read(appControllerProvider).profile;
      _sex = p.sex;
      _age = p.age.toDouble();
      _heightCm = p.heightCm;
      _weightKg = p.weightKg;
      _activityLevel = p.activityLevel;
      _goalType = p.goalType;
      _mealShares = {
        for (final slot in MealSlot.values)
          slot: ((p.mealRatios[slot] ?? 0.25) * 100).roundToDouble(),
      };
      _quizAnswersJson = p.activityQuizAnswersJson;
      _initializedFromState = true;
    }
  }

  String _activityLabel(AppLocalizations l10n, double val) {
    if (val <= 1.25) return l10n.activitySedentary;
    if (val <= 1.45) return l10n.activityLight;
    if (val <= 1.62) return l10n.activityModerate;
    return l10n.activityHigh;
  }

  Future<void> _openActivityQuiz(AppLocalizations l10n) async {
    int q1 = 0;
    int q2 = 1;
    int q3 = 1;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            final factor = NutritionCalculator.evaluateActivityQuiz(
              workStyle: q1,
              dailyWalk: q2,
              weeklyWorkouts: q3,
            );
            return SafeArea(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      l10n.quizTitle,
                      style: Theme.of(ctx).textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                    const SizedBox(height: 16),
                    Text(l10n.quizQ1,
                        style: const TextStyle(fontWeight: FontWeight.w600)),
                    const SizedBox(height: 6),
                    _QuizOptions(
                      options: [l10n.quizQ1A0, l10n.quizQ1A1, l10n.quizQ1A2],
                      selected: q1,
                      onChanged: (v) => setModalState(() => q1 = v),
                    ),
                    const SizedBox(height: 14),
                    Text(l10n.quizQ2,
                        style: const TextStyle(fontWeight: FontWeight.w600)),
                    const SizedBox(height: 6),
                    _QuizOptions(
                      options: [l10n.quizQ2A0, l10n.quizQ2A1, l10n.quizQ2A2],
                      selected: q2,
                      onChanged: (v) => setModalState(() => q2 = v),
                    ),
                    const SizedBox(height: 14),
                    Text(l10n.quizQ3,
                        style: const TextStyle(fontWeight: FontWeight.w600)),
                    const SizedBox(height: 6),
                    _QuizOptions(
                      options: [
                        l10n.quizQ3A0,
                        l10n.quizQ3A1,
                        l10n.quizQ3A2,
                        l10n.quizQ3A3,
                      ],
                      selected: q3,
                      onChanged: (v) => setModalState(() => q3 = v),
                    ),
                    const SizedBox(height: 16),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Theme.of(ctx)
                            .colorScheme
                            .primaryContainer
                            .withValues(alpha: 0.45),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        l10n.quizResultExplanation(
                          factor.toString(),
                          _activityLabel(l10n, factor),
                        ),
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          color: Theme.of(ctx).colorScheme.onSurface,
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        onPressed: () {
                          setState(() {
                            _activityLevel = factor;
                            _quizAnswersJson = jsonEncode({
                              'workStyle': q1,
                              'dailyWalk': q2,
                              'weeklyWorkouts': q3,
                            });
                          });
                          Navigator.of(ctx).pop();
                        },
                        child: Text(l10n.quizApply),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final appState = ref.watch(appControllerProvider);
    final controller = ref.read(appControllerProvider.notifier);

    final preview = NutritionCalculator.calculate(
      sex: _sex,
      age: _age.round(),
      heightCm: _heightCm,
      weightKg: _weightKg,
      activityLevel: _activityLevel,
      goalType: _goalType,
    );

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.onboardingTitle),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: SegmentedButton<String>(
              segments: const [
                ButtonSegment(value: 'ru', label: Text('RU')),
                ButtonSegment(value: 'en', label: Text('EN')),
              ],
              selected: {appState.profile.locale},
              onSelectionChanged: (s) => controller.setLocale(s.first),
              style: const ButtonStyle(
                visualDensity: VisualDensity.compact,
              ),
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          Text(
            l10n.onboardingSubtitle,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
          ),
          const SizedBox(height: 16),

          // Live Calculated Targets Preview Card
          Card(
            elevation: 0,
            color: Theme.of(context)
                .colorScheme
                .primaryContainer
                .withValues(alpha: 0.35),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.dailyTargetsTitle,
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Text(
                        '${preview.targetKcal}',
                        style: const TextStyle(
                          fontSize: 32,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        l10n.kcalUnit,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    l10n.bmrTdeeInfo(preview.bmr, preview.tdee),
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _MacroBadge(
                        label: l10n.proteinShort,
                        value: '${preview.proteinG} ${l10n.gramsShort}',
                      ),
                      _MacroBadge(
                        label: l10n.fatShort,
                        value: '${preview.fatG} ${l10n.gramsShort}',
                      ),
                      _MacroBadge(
                        label: l10n.carbsShort,
                        value: '${preview.carbsG} ${l10n.gramsShort}',
                      ),
                      _MacroBadge(
                        label: l10n.sugarLabel,
                        value:
                            '< ${preview.sugarLimitG.round()}–${preview.sugarSoftMaxG.round()} ${l10n.gramsShort}',
                      ),
                      _MacroBadge(
                        label: l10n.saltLabel,
                        value: '< ${preview.saltLimitG.toStringAsFixed(1)} ${l10n.gramsShort}',
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),

          // Sex
          Text(l10n.sexLabel,
              style: const TextStyle(fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          SegmentedButton<Sex>(
            segments: [
              ButtonSegment(value: Sex.male, label: Text(l10n.sexMale)),
              ButtonSegment(value: Sex.female, label: Text(l10n.sexFemale)),
            ],
            selected: {_sex},
            onSelectionChanged: (s) => setState(() => _sex = s.first),
          ),
          const SizedBox(height: 16),

          // Age, Height, Weight sliders
          _SliderRow(
            label: l10n.ageLabel,
            valueText: '${_age.round()}',
            value: _age,
            min: 14,
            max: 90,
            divisions: 76,
            onChanged: (v) => setState(() => _age = v),
          ),
          _SliderRow(
            label: l10n.heightLabel,
            valueText: '${_heightCm.round()}',
            value: _heightCm,
            min: 140,
            max: 215,
            divisions: 75,
            onChanged: (v) => setState(() => _heightCm = v),
          ),
          _SliderRow(
            label: l10n.weightLabel,
            valueText: _weightKg.toStringAsFixed(1),
            value: _weightKg,
            min: 40,
            max: 160,
            divisions: 240,
            onChanged: (v) => setState(() => _weightKg = v),
          ),
          const SizedBox(height: 12),

          // Activity Level + "Not sure" quiz trigger
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            children: [
              Text(l10n.activityLabel,
                  style: const TextStyle(fontWeight: FontWeight.w600)),
              TextButton.icon(
                onPressed: () => _openActivityQuiz(l10n),
                icon: const Icon(Icons.quiz_outlined, size: 18),
                label: Text(l10n.activityDontKnow),
              ),
            ],
          ),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final act in [
                (1.2, l10n.activitySedentary),
                (1.375, l10n.activityLight),
                (1.55, l10n.activityModerate),
                (1.725, l10n.activityHigh),
              ])
                ChoiceChip(
                  label: Text(act.$2),
                  selected: (_activityLevel - act.$1).abs() < 0.02,
                  onSelected: (_) => setState(() => _activityLevel = act.$1),
                ),
            ],
          ),
          const SizedBox(height: 20),

          // Goal Mode
          Text(l10n.goalLabel,
              style: const TextStyle(fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              ChoiceChip(
                label: Text(l10n.goalMaintain),
                selected: _goalType == GoalType.maintain,
                onSelected: (_) => setState(() => _goalType = GoalType.maintain),
              ),
              ChoiceChip(
                label: Text(l10n.goalLose),
                selected: _goalType == GoalType.lose,
                onSelected: (_) => setState(() => _goalType = GoalType.lose),
              ),
              ChoiceChip(
                label: Text(l10n.goalGain),
                selected: _goalType == GoalType.gain,
                onSelected: (_) => setState(() => _goalType = GoalType.gain),
              ),
            ],
          ),
          const SizedBox(height: 22),

          // Meal Calorie Distribution (%)
          Text(
            l10n.mealRatiosTitle,
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 8),
          Builder(
            builder: (ctx) {
              double total = 0;
              for (final v in _mealShares.values) {
                total += v;
              }
              if (total <= 0) total = 100;

              String pct(MealSlot s) =>
                  '${((_mealShares[s]! / total) * 100).round()}%';

              return Card(
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                  side: BorderSide(
                    color: Theme.of(context).colorScheme.outlineVariant,
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(14, 12, 14, 6),
                  child: Column(
                    children: [
                      _SliderRow(
                        label: l10n.slotBreakfast,
                        valueText: pct(MealSlot.breakfast),
                        value: _mealShares[MealSlot.breakfast]!,
                        min: 5,
                        max: 60,
                        divisions: 11,
                        onChanged: (v) => setState(
                            () => _mealShares[MealSlot.breakfast] = v),
                      ),
                      _SliderRow(
                        label: l10n.slotLunch,
                        valueText: pct(MealSlot.lunch),
                        value: _mealShares[MealSlot.lunch]!,
                        min: 10,
                        max: 70,
                        divisions: 12,
                        onChanged: (v) =>
                            setState(() => _mealShares[MealSlot.lunch] = v),
                      ),
                      _SliderRow(
                        label: l10n.slotDinner,
                        valueText: pct(MealSlot.dinner),
                        value: _mealShares[MealSlot.dinner]!,
                        min: 5,
                        max: 60,
                        divisions: 11,
                        onChanged: (v) =>
                            setState(() => _mealShares[MealSlot.dinner] = v),
                      ),
                      _SliderRow(
                        label: l10n.slotSnacks,
                        valueText: pct(MealSlot.snacks),
                        value: _mealShares[MealSlot.snacks]!,
                        min: 0,
                        max: 40,
                        divisions: 8,
                        onChanged: (v) =>
                            setState(() => _mealShares[MealSlot.snacks] = v),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 24),

          FilledButton.icon(
            onPressed: () async {
              await controller.saveProfile(
                sex: _sex,
                age: _age.round(),
                heightCm: _heightCm,
                weightKg: _weightKg,
                activityLevel: _activityLevel,
                goalType: _goalType,
                mealRatios: _mealShares,
                quizAnswersJson: _quizAnswersJson,
              );
              if (widget.onSaved != null) {
                widget.onSaved!();
              } else if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(l10n.dailyTargetsTitle)),
                );
              }
            },
            icon: const Icon(Icons.check_circle_outline),
            label: Padding(
              padding: const EdgeInsets.symmetric(vertical: 14),
              child: Text(l10n.saveProfileBtn),
            ),
          ),
        ],
      ),
    );
  }
}

class _MacroBadge extends StatelessWidget {
  final String label;
  final String value;

  const _MacroBadge({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        '$label: $value',
        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
      ),
    );
  }
}

class _SliderRow extends StatelessWidget {
  final String label;
  final String valueText;
  final double value;
  final double min;
  final double max;
  final int divisions;
  final ValueChanged<double> onChanged;

  const _SliderRow({
    required this.label,
    required this.valueText,
    required this.value,
    required this.min,
    required this.max,
    required this.divisions,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
            Text(
              valueText,
              style: TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 16,
                color: Theme.of(context).colorScheme.primary,
              ),
            ),
          ],
        ),
        Slider(
          value: value.clamp(min, max),
          min: min,
          max: max,
          divisions: divisions,
          onChanged: onChanged,
        ),
      ],
    );
  }
}

class _QuizOptions extends StatelessWidget {
  final List<String> options;
  final int selected;
  final ValueChanged<int> onChanged;

  const _QuizOptions({
    required this.options,
    required this.selected,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (int i = 0; i < options.length; i++)
          ListTile(
            dense: true,
            contentPadding: EdgeInsets.zero,
            leading: Icon(
              selected == i
                  ? Icons.radio_button_checked
                  : Icons.radio_button_unchecked,
              color: selected == i
                  ? Theme.of(context).colorScheme.primary
                  : null,
            ),
            title: Text(options[i]),
            onTap: () => onChanged(i),
          ),
      ],
    );
  }
}
