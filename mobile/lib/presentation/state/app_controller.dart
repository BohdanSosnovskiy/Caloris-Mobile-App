import 'dart:async';
import 'dart:io';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';

import '../../data/local/app_database.dart';
import '../../data/sync/sync_service.dart';
import '../../domain/engines/nutrition_calculator.dart';
import '../../domain/engines/portion_solver.dart';
import '../../domain/models/models.dart';

class DayHistoryItem {
  final DayPlan plan;
  final DayNutritionSummary summary;

  const DayHistoryItem({required this.plan, required this.summary});
}

class AppState {
  final bool isLoading;
  final UserProfile profile;
  final List<CategoryTemplate> categories;
  final List<FoodItem> activeFoods;
  final Map<String, FoodItem> foodsById;
  final String selectedDate;
  final DayPlan dayPlan;
  final List<MealEntry> entries;
  final DayNutritionSummary daySummary;
  final int historyDaysLimit; // 7 or 30
  final List<DayHistoryItem> recentHistory;
  final NutritionTotals historyAverage;
  final int activeHistoryDaysCount;
  final int pendingSyncCount;
  final String serverUrl;
  final String apiToken;
  final bool autoSyncEnabled;
  final bool isSyncing;

  const AppState({
    required this.isLoading,
    required this.profile,
    required this.categories,
    required this.activeFoods,
    required this.foodsById,
    required this.selectedDate,
    required this.dayPlan,
    required this.entries,
    required this.daySummary,
    this.historyDaysLimit = 7,
    required this.recentHistory,
    this.historyAverage = const NutritionTotals(),
    this.activeHistoryDaysCount = 0,
    required this.pendingSyncCount,
    required this.serverUrl,
    required this.apiToken,
    this.autoSyncEnabled = true,
    this.isSyncing = false,
  });

  AppState copyWith({
    bool? isLoading,
    UserProfile? profile,
    List<CategoryTemplate>? categories,
    List<FoodItem>? activeFoods,
    Map<String, FoodItem>? foodsById,
    String? selectedDate,
    DayPlan? dayPlan,
    List<MealEntry>? entries,
    DayNutritionSummary? daySummary,
    int? historyDaysLimit,
    List<DayHistoryItem>? recentHistory,
    NutritionTotals? historyAverage,
    int? activeHistoryDaysCount,
    int? pendingSyncCount,
    String? serverUrl,
    String? apiToken,
    bool? autoSyncEnabled,
    bool? isSyncing,
  }) {
    return AppState(
      isLoading: isLoading ?? this.isLoading,
      profile: profile ?? this.profile,
      categories: categories ?? this.categories,
      activeFoods: activeFoods ?? this.activeFoods,
      foodsById: foodsById ?? this.foodsById,
      selectedDate: selectedDate ?? this.selectedDate,
      dayPlan: dayPlan ?? this.dayPlan,
      entries: entries ?? this.entries,
      daySummary: daySummary ?? this.daySummary,
      historyDaysLimit: historyDaysLimit ?? this.historyDaysLimit,
      recentHistory: recentHistory ?? this.recentHistory,
      historyAverage: historyAverage ?? this.historyAverage,
      activeHistoryDaysCount:
          activeHistoryDaysCount ?? this.activeHistoryDaysCount,
      pendingSyncCount: pendingSyncCount ?? this.pendingSyncCount,
      serverUrl: serverUrl ?? this.serverUrl,
      apiToken: apiToken ?? this.apiToken,
      autoSyncEnabled: autoSyncEnabled ?? this.autoSyncEnabled,
      isSyncing: isSyncing ?? this.isSyncing,
    );
  }
}

final appDatabaseProvider = Provider<AppDatabase>((ref) {
  throw UnimplementedError('AppDatabase must be overridden in main()');
});

final appControllerProvider =
    StateNotifierProvider<AppController, AppState>((ref) {
  final db = ref.watch(appDatabaseProvider);
  return AppController(db: db, syncService: SyncService(database: db));
});

class AppController extends StateNotifier<AppState> {
  final AppDatabase db;
  final SyncService syncService;
  final _uuid = const Uuid();
  Timer? _autoSyncTimer;

  AppController({
    required this.db,
    required this.syncService,
  }) : super(_initialPlaceholder(db.deviceId)) {
    initialize();
  }

  @override
  void dispose() {
    _autoSyncTimer?.cancel();
    super.dispose();
  }

  static String formatDate(DateTime dt) => DateFormat('yyyy-MM-dd').format(dt);

  static AppState _initialPlaceholder(String deviceId) {
    final today = formatDate(DateTime.now());
    final calc = NutritionCalculator.calculate(
      sex: Sex.male,
      age: 30,
      heightCm: 178,
      weightKg: 78,
      activityLevel: 1.375,
      goalType: GoalType.maintain,
    );
    final profile = UserProfile(
      id: 'default_profile',
      locale: 'ru',
      sex: Sex.male,
      age: 30,
      heightCm: 178,
      weightKg: 78,
      activityLevel: 1.375,
      goalType: GoalType.maintain,
      targetKcal: calc.targetKcal,
      targetProtein: calc.proteinG,
      targetFat: calc.fatG,
      targetCarbs: calc.carbsG,
      sugarLimitG: calc.sugarLimitG,
      saltLimitG: calc.saltLimitG,
      mealRatios: UserProfile.defaultMealRatios,
      defaultSaltingLevel: SaltingLevel.light,
      onboardingCompleted: false,
      updatedAt: DateTime.now().millisecondsSinceEpoch,
      deviceId: deviceId,
    );
    final plan = DayPlan(
      id: 'placeholder_day',
      date: today,
      targetKcal: profile.targetKcal,
      targetProtein: profile.targetProtein,
      targetFat: profile.targetFat,
      targetCarbs: profile.targetCarbs,
      targetSugarG: profile.sugarLimitG,
      targetSaltG: profile.saltLimitG,
      saltingLevel: profile.defaultSaltingLevel,
      updatedAt: DateTime.now().millisecondsSinceEpoch,
      deviceId: deviceId,
    );
    return AppState(
      isLoading: true,
      profile: profile,
      categories: const [],
      activeFoods: const [],
      foodsById: const {},
      selectedDate: today,
      dayPlan: plan,
      entries: const [],
      daySummary: const DayNutritionSummary(
        planned: NutritionTotals(),
        eaten: NutritionTotals(),
        cookingSaltG: 0,
        pinchesSaltG: 0,
      ),
      recentHistory: const [],
      pendingSyncCount: 0,
      serverUrl: '',
      apiToken: '',
    );
  }

  Future<void> initialize() async {
    var profile = await db.getUserProfile();
    if (profile == null) {
      profile = state.profile;
      await db.upsertUserProfile(profile);
    }
    final autoSyncMeta = await db.getMeta('auto_sync_enabled');
    final autoSyncEnabled = autoSyncMeta != '0';
    state = state.copyWith(autoSyncEnabled: autoSyncEnabled);

    await _reloadAll(selectedDate: state.selectedDate, profileOverride: profile);

    // Background sync on app launch if server URL is configured
    if (state.autoSyncEnabled && state.serverUrl.isNotEmpty) {
      unawaited(_silentAutoSync());
    }
  }

  void _scheduleAutoSync() {
    if (!state.autoSyncEnabled || state.serverUrl.trim().isEmpty) return;
    _autoSyncTimer?.cancel();
    _autoSyncTimer = Timer(const Duration(milliseconds: 2500), () {
      unawaited(_silentAutoSync());
    });
  }

  Future<void> _silentAutoSync() async {
    if (!mounted || state.isSyncing || state.serverUrl.trim().isEmpty) return;
    try {
      await performSync();
    } catch (_) {
      // Offline-first: silently retain pending status until network returns
    }
  }

  Future<void> setAutoSyncEnabled(bool enabled) async {
    await db.setMeta('auto_sync_enabled', enabled ? '1' : '0');
    state = state.copyWith(autoSyncEnabled: enabled);
    if (enabled && state.pendingSyncCount > 0) {
      _scheduleAutoSync();
    }
  }

  Future<void> setHistoryDaysLimit(int days) async {
    await _reloadAll(historyLimitOverride: days, recalculatePortions: false);
  }

  Future<DayPlan> _ensureDayPlan(String date, UserProfile profile) async {
    final existing = await db.getDayPlanByDate(date);
    if (existing != null) return existing;
    final created = DayPlan(
      id: _uuid.v4(),
      date: date,
      targetKcal: profile.targetKcal,
      targetProtein: profile.targetProtein,
      targetFat: profile.targetFat,
      targetCarbs: profile.targetCarbs,
      targetSugarG: profile.sugarLimitG,
      targetSaltG: profile.saltLimitG,
      saltingLevel: profile.defaultSaltingLevel,
      updatedAt: DateTime.now().millisecondsSinceEpoch,
      deviceId: db.deviceId,
      syncStatus: SyncStatus.pending,
    );
    await db.upsertDayPlan(created);
    return created;
  }

  Future<void> _reloadAll({
    String? selectedDate,
    UserProfile? profileOverride,
    int? historyLimitOverride,
    bool recalculatePortions = true,
  }) async {
    final date = selectedDate ?? state.selectedDate;
    final historyLimit = historyLimitOverride ?? state.historyDaysLimit;
    final profile =
        profileOverride ?? (await db.getUserProfile()) ?? state.profile;
    final categories = await db.getCategories();
    final activeFoods = await db.getActiveFoods();
    final foodsById = await db.getAllFoodsMap();
    final dayPlan = await _ensureDayPlan(date, profile);
    var entries = await db.getEntriesForDay(dayPlan.id);

    if (recalculatePortions && entries.isNotEmpty) {
      final solved = PortionSolver.solveDayPortions(
        dayPlan: dayPlan,
        entries: entries,
        foodsById: foodsById,
        mealRatios: profile.mealRatios,
      );
      await db.upsertMealEntriesBatch(solved);
      entries = solved;
    }

    final summary = PortionSolver.summarizeDay(
      dayPlan: dayPlan,
      entries: entries,
      foodsById: foodsById,
    );

    final recentPlans = await db.getRecentDayPlans(limit: historyLimit);
    final history = <DayHistoryItem>[];
    var sumTotals = const NutritionTotals();
    int nonEmptyDays = 0;

    for (final p in recentPlans) {
      final pEntries =
          p.id == dayPlan.id ? entries : await db.getEntriesForDay(p.id);
      final pSummary = PortionSolver.summarizeDay(
        dayPlan: p,
        entries: pEntries,
        foodsById: foodsById,
      );
      history.add(DayHistoryItem(plan: p, summary: pSummary));
      if (pEntries.isNotEmpty) {
        nonEmptyDays++;
        sumTotals = sumTotals + pSummary.planned;
      }
    }

    final avgTotals = nonEmptyDays > 0
        ? NutritionTotals(
            kcal: sumTotals.kcal / nonEmptyDays,
            proteinG: sumTotals.proteinG / nonEmptyDays,
            fatG: sumTotals.fatG / nonEmptyDays,
            carbsG: sumTotals.carbsG / nonEmptyDays,
            sugarG: sumTotals.sugarG / nonEmptyDays,
            saltG: sumTotals.saltG / nonEmptyDays,
          )
        : const NutritionTotals();

    final pendingCount = await db.countPendingSyncItems();
    final serverUrl = await syncService.getServerUrl();
    final apiToken = await syncService.getApiToken();

    if (!mounted) return;
    state = state.copyWith(
      isLoading: false,
      profile: profile,
      categories: categories,
      activeFoods: activeFoods,
      foodsById: foodsById,
      selectedDate: date,
      dayPlan: dayPlan,
      entries: entries,
      daySummary: summary,
      historyDaysLimit: historyLimit,
      recentHistory: history,
      historyAverage: avgTotals,
      activeHistoryDaysCount: nonEmptyDays,
      pendingSyncCount: pendingCount,
      serverUrl: serverUrl,
      apiToken: apiToken,
    );
  }

  Future<void> setLocale(String localeCode) async {
    final updated = state.profile.copyWith(
      locale: localeCode,
      updatedAt: DateTime.now().millisecondsSinceEpoch,
      deviceId: db.deviceId,
      syncStatus: SyncStatus.pending,
    );
    await db.upsertUserProfile(updated);
    await _reloadAll(profileOverride: updated, recalculatePortions: false);
    _scheduleAutoSync();
  }

  Future<void> saveProfile({
    required Sex sex,
    required int age,
    required double heightCm,
    required double weightKg,
    required double activityLevel,
    required GoalType goalType,
    Map<MealSlot, double>? mealRatios,
    String? quizAnswersJson,
  }) async {
    final calc = NutritionCalculator.calculate(
      sex: sex,
      age: age,
      heightCm: heightCm,
      weightKg: weightKg,
      activityLevel: activityLevel,
      goalType: goalType,
    );

    Map<MealSlot, double>? normalizedRatios;
    if (mealRatios != null) {
      double sum = 0;
      for (final v in mealRatios.values) {
        sum += v;
      }
      if (sum > 0) {
        normalizedRatios = mealRatios.map(
          (k, v) => MapEntry(k, (v / sum * 1000).round() / 1000.0),
        );
      }
    }

    final now = DateTime.now().millisecondsSinceEpoch;
    final updatedProfile = state.profile.copyWith(
      sex: sex,
      age: age,
      heightCm: heightCm,
      weightKg: weightKg,
      activityLevel: activityLevel,
      activityQuizAnswersJson: quizAnswersJson,
      goalType: goalType,
      targetKcal: calc.targetKcal,
      targetProtein: calc.proteinG,
      targetFat: calc.fatG,
      targetCarbs: calc.carbsG,
      sugarLimitG: calc.sugarLimitG,
      saltLimitG: calc.saltLimitG,
      mealRatios: normalizedRatios,
      onboardingCompleted: true,
      updatedAt: now,
      deviceId: db.deviceId,
      syncStatus: SyncStatus.pending,
    );
    await db.upsertUserProfile(updatedProfile);

    final updatedDay = state.dayPlan.copyWith(
      targetKcal: calc.targetKcal,
      targetProtein: calc.proteinG,
      targetFat: calc.fatG,
      targetCarbs: calc.carbsG,
      targetSugarG: calc.sugarLimitG,
      targetSaltG: calc.saltLimitG,
      updatedAt: now,
      deviceId: db.deviceId,
      syncStatus: SyncStatus.pending,
    );
    await db.upsertDayPlan(updatedDay);

    await _reloadAll(profileOverride: updatedProfile, recalculatePortions: true);
    _scheduleAutoSync();
  }

  Future<void> changeDateByDays(int deltaDays) async {
    final current = DateTime.tryParse(state.selectedDate) ?? DateTime.now();
    final next = current.add(Duration(days: deltaDays));
    await _reloadAll(selectedDate: formatDate(next));
  }

  Future<void> addDishToSlot(
    MealSlot slot,
    FoodItem food, {
    double? initialSugarTsp,
  }) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    final isAnchor = food.isAnchorDefault;
    final entry = MealEntry(
      id: _uuid.v4(),
      dayPlanId: state.dayPlan.id,
      mealSlot: slot,
      foodItemId: food.id,
      mode: isAnchor ? PortionMode.anchor : PortionMode.auto,
      calculatedGrams: food.unitGrams,
      manualGrams: food.unitGrams,
      addedSugarTsp: initialSugarTsp ?? 0,
      sortOrder: state.entries.length,
      updatedAt: now,
      deviceId: db.deviceId,
      syncStatus: SyncStatus.pending,
    );
    await db.upsertMealEntry(entry);
    await db.incrementFoodUsage(food.id);
    await _reloadAll(recalculatePortions: true);
    _scheduleAutoSync();
  }

  Future<void> loadSampleDay() async {
    final now = DateTime.now().millisecondsSinceEpoch;
    final cleared = state.entries
        .map(
          (e) => e.copyWith(
            isDeleted: true,
            updatedAt: now,
            deviceId: db.deviceId,
            syncStatus: SyncStatus.pending,
          ),
        )
        .toList();
    if (cleared.isNotEmpty) {
      await db.upsertMealEntriesBatch(cleared);
    }

    MealEntry make({
      required MealSlot slot,
      required String foodId,
      required PortionMode mode,
      required double grams,
      double sugarTsp = 0,
      required int order,
    }) {
      return MealEntry(
        id: _uuid.v4(),
        dayPlanId: state.dayPlan.id,
        mealSlot: slot,
        foodItemId: foodId,
        mode: mode,
        calculatedGrams: grams,
        manualGrams: grams,
        addedSugarTsp: sugarTsp,
        sortOrder: order,
        updatedAt: now,
        deviceId: db.deviceId,
        syncStatus: SyncStatus.pending,
      );
    }

    final sample = <MealEntry>[
      make(
        slot: MealSlot.snacks,
        foodId: 'seed_drink_tea',
        mode: PortionMode.anchor,
        grams: 400,
        sugarTsp: 3,
        order: 0,
      ),
      make(
        slot: MealSlot.snacks,
        foodId: 'seed_drink_coffee_milk_50_50',
        mode: PortionMode.anchor,
        grams: 250,
        order: 1,
      ),
      make(
        slot: MealSlot.breakfast,
        foodId: 'seed_egg_fried',
        mode: PortionMode.auto,
        grams: 110,
        order: 2,
      ),
      make(
        slot: MealSlot.breakfast,
        foodId: 'seed_garnish_potato_fried',
        mode: PortionMode.auto,
        grams: 150,
        order: 3,
      ),
      make(
        slot: MealSlot.lunch,
        foodId: 'seed_soup_borscht',
        mode: PortionMode.auto,
        grams: 350,
        order: 4,
      ),
      make(
        slot: MealSlot.lunch,
        foodId: 'seed_meat_chicken_oven',
        mode: PortionMode.auto,
        grams: 160,
        order: 5,
      ),
      make(
        slot: MealSlot.lunch,
        foodId: 'seed_garnish_rice',
        mode: PortionMode.auto,
        grams: 200,
        order: 6,
      ),
      make(
        slot: MealSlot.dinner,
        foodId: 'seed_garnish_pasta',
        mode: PortionMode.auto,
        grams: 200,
        order: 7,
      ),
      make(
        slot: MealSlot.dinner,
        foodId: 'seed_meat_chicken_airfryer',
        mode: PortionMode.auto,
        grams: 160,
        order: 8,
      ),
      make(
        slot: MealSlot.dinner,
        foodId: 'seed_addon_salami',
        mode: PortionMode.anchor,
        grams: 30,
        order: 9,
      ),
    ];

    await db.upsertMealEntriesBatch(sample);
    await _reloadAll(recalculatePortions: true);
    _scheduleAutoSync();
  }

  Future<void> updateEntry(
    MealEntry entry, {
    double? manualGrams,
    PortionMode? mode,
    double? addedSugarTsp,
    bool? sugarTspHeaped,
    int? addedSaltPinches,
    bool? isEaten,
  }) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    final nextMode = mode ??
        (manualGrams != null && entry.mode == PortionMode.auto
            ? PortionMode.lockedManual
            : entry.mode);
    final nextManual = manualGrams ??
        (nextMode != PortionMode.auto && entry.mode == PortionMode.auto
            ? entry.calculatedGrams
            : entry.manualGrams);

    final updated = entry.copyWith(
      mode: nextMode,
      manualGrams: nextManual,
      addedSugarTsp: addedSugarTsp,
      sugarTspHeaped: sugarTspHeaped,
      addedSaltPinches: addedSaltPinches,
      isEaten: isEaten,
      updatedAt: now,
      deviceId: db.deviceId,
      syncStatus: SyncStatus.pending,
    );
    await db.upsertMealEntry(updated);
    await _reloadAll(recalculatePortions: true);
    _scheduleAutoSync();
  }

  Future<void> deleteEntry(MealEntry entry) async {
    final updated = entry.copyWith(
      isDeleted: true,
      updatedAt: DateTime.now().millisecondsSinceEpoch,
      deviceId: db.deviceId,
      syncStatus: SyncStatus.pending,
    );
    await db.upsertMealEntry(updated);
    await _reloadAll(recalculatePortions: true);
    _scheduleAutoSync();
  }

  Future<void> setDaySaltingLevel(SaltingLevel level) async {
    final updated = state.dayPlan.copyWith(
      saltingLevel: level,
      updatedAt: DateTime.now().millisecondsSinceEpoch,
      deviceId: db.deviceId,
      syncStatus: SyncStatus.pending,
    );
    await db.upsertDayPlan(updated);
    await _reloadAll(recalculatePortions: false);
    _scheduleAutoSync();
  }

  Future<void> addSaltPinch([int delta = 1]) async {
    final next = (state.dayPlan.extraSaltPinches + delta).clamp(0, 30);
    final updated = state.dayPlan.copyWith(
      extraSaltPinches: next,
      updatedAt: DateTime.now().millisecondsSinceEpoch,
      deviceId: db.deviceId,
      syncStatus: SyncStatus.pending,
    );
    await db.upsertDayPlan(updated);
    await _reloadAll(recalculatePortions: false);
    _scheduleAutoSync();
  }

  CategoryTemplate _resolveCategory(String categoryCode) {
    return state.categories.firstWhere(
      (c) => c.code == categoryCode,
      orElse: () => const CategoryTemplate(
        code: 'garnish',
        namesI18n: {'ru': 'Гарнир', 'en': 'Side dish'},
        role: 'carb',
        avgKcal: 135,
        avgProtein: 3.5,
        avgFat: 2.5,
        avgCarbs: 24.5,
        avgSugarG: 0.7,
        avgSaltG: 0.06,
        defaultPortionG: 200,
        minPortionG: 80,
        maxPortionG: 350,
      ),
    );
  }

  Future<FoodItem> quickAddFood({
    required String name,
    required String categoryCode,
    double? kcal100g,
    double? protein100g,
    double? fat100g,
    double? carbs100g,
    double? sugar100g,
    double? salt100g,
    double? defaultPortionG,
    String source = 'template',
    String? aiDescription,
  }) async {
    final tpl = _resolveCategory(categoryCode);
    final now = DateTime.now().millisecondsSinceEpoch;
    final item = FoodItem(
      id: _uuid.v4(),
      name: name.trim(),
      namesI18n: {state.profile.locale: name.trim()},
      categoryCode: tpl.code,
      role: tpl.role,
      kcal100g: kcal100g ?? tpl.avgKcal,
      protein100g: protein100g ?? tpl.avgProtein,
      fat100g: fat100g ?? tpl.avgFat,
      carbs100g: carbs100g ?? tpl.avgCarbs,
      sugar100g: sugar100g ?? tpl.avgSugarG,
      salt100g: salt100g ?? tpl.avgSaltG,
      unitLabel: state.profile.locale == 'en' ? 'serving' : 'порция',
      unitLabelsI18n: const {'ru': 'порция', 'en': 'serving'},
      unitGrams: defaultPortionG ?? tpl.defaultPortionG,
      minPortionG: tpl.minPortionG,
      maxPortionG: tpl.maxPortionG,
      isAnchorDefault: tpl.role == 'drink' || tpl.role == 'addon',
      supportsSugarTsp: tpl.role == 'drink' || tpl.code == 'porridge',
      source: source,
      aiDescription: aiDescription,
      updatedAt: now,
      deviceId: db.deviceId,
      syncStatus: SyncStatus.pending,
    );

    await db.upsertFoodItem(item);
    await _reloadAll(recalculatePortions: false);
    _scheduleAutoSync();
    return item;
  }

  Future<FoodItem> updateFoodItem({
    required FoodItem existing,
    required String name,
    required String categoryCode,
    required double kcal100g,
    required double protein100g,
    required double fat100g,
    required double carbs100g,
    required double sugar100g,
    required double salt100g,
    double? defaultPortionG,
  }) async {
    final tpl = _resolveCategory(categoryCode);
    final now = DateTime.now().millisecondsSinceEpoch;
    final updatedNames = Map<String, String>.from(existing.namesI18n)
      ..[state.profile.locale] = name.trim();

    final updated = existing.copyWith(
      name: name.trim(),
      namesI18n: updatedNames,
      categoryCode: tpl.code,
      role: tpl.role,
      kcal100g: kcal100g,
      protein100g: protein100g,
      fat100g: fat100g,
      carbs100g: carbs100g,
      sugar100g: sugar100g,
      salt100g: salt100g,
      unitGrams: defaultPortionG ?? existing.unitGrams,
      updatedAt: now,
      deviceId: db.deviceId,
      syncStatus: SyncStatus.pending,
    );

    await db.upsertFoodItem(updated);
    await _reloadAll(recalculatePortions: true);
    _scheduleAutoSync();
    return updated;
  }

  Future<FoodItem> createCompositeFood({
    required String name,
    required String categoryCode,
    required List<({FoodItem food, double grams})> ingredients,
    double waterGrams = 0,
    double? finalCookedWeightGrams,
  }) async {
    final comp = NutritionCalculator.computeCompositePer100g(
      ingredients: ingredients,
      waterGrams: waterGrams,
      finalCookedWeightGrams: finalCookedWeightGrams,
    );
    final tpl = _resolveCategory(categoryCode);
    final now = DateTime.now().millisecondsSinceEpoch;
    final parentId = _uuid.v4();
    final food = FoodItem(
      id: parentId,
      name: name.trim(),
      namesI18n: {state.profile.locale: name.trim()},
      categoryCode: tpl.code,
      role: tpl.role,
      kcal100g: comp.kcal100g,
      protein100g: comp.protein100g,
      fat100g: comp.fat100g,
      carbs100g: comp.carbs100g,
      sugar100g: comp.sugar100g,
      salt100g: comp.salt100g,
      unitLabel: state.profile.locale == 'en' ? 'serving' : 'порция',
      unitLabelsI18n: const {'ru': 'порция', 'en': 'serving'},
      unitGrams: tpl.defaultPortionG,
      minPortionG: tpl.minPortionG,
      maxPortionG: tpl.maxPortionG,
      isComposite: true,
      source: 'user',
      updatedAt: now,
      deviceId: db.deviceId,
      syncStatus: SyncStatus.pending,
    );
    await db.upsertFoodItem(food);

    final compRows = ingredients
        .map(
          (ing) => CompositeIngredient(
            id: _uuid.v4(),
            parentFoodId: parentId,
            childFoodId: ing.food.id,
            grams: ing.grams,
            updatedAt: now,
            deviceId: db.deviceId,
            syncStatus: SyncStatus.pending,
          ),
        )
        .toList();
    await db.replaceCompositeIngredients(parentId, compRows);
    await _reloadAll(recalculatePortions: false);
    _scheduleAutoSync();
    return food;
  }

  Future<void> deleteFoodItem(FoodItem food) async {
    final updated = food.copyWith(
      isDeleted: true,
      updatedAt: DateTime.now().millisecondsSinceEpoch,
      deviceId: db.deviceId,
      syncStatus: SyncStatus.pending,
    );
    await db.upsertFoodItem(updated);
    await _reloadAll(recalculatePortions: false);
    _scheduleAutoSync();
  }

  // --- Local JSON Backup ---
  Future<({String json, File file})> exportLocalBackupFile() async {
    final json = await db.exportBackupJson();
    final dir = await getApplicationDocumentsDirectory();
    final stamp = DateFormat('yyyyMMdd_HHmmss').format(DateTime.now());
    final file = File(p.join(dir.path, 'smart_plate_backup_$stamp.json'));
    await file.writeAsString(json);
    return (json: json, file: file);
  }

  Future<List<File>> listSavedBackupFiles() async {
    try {
      final dir = await getApplicationDocumentsDirectory();
      final files = dir
          .listSync()
          .whereType<File>()
          .where((f) => p.basename(f.path).startsWith('smart_plate_backup_') && f.path.endsWith('.json'))
          .toList();
      files.sort((a, b) => b.path.compareTo(a.path));
      return files;
    } catch (_) {
      return const [];
    }
  }

  Future<int> importLocalBackupJson(String rawJson) async {
    final count = await db.importBackupJson(rawJson);
    final refreshedProfile = await db.getUserProfile();
    await _reloadAll(profileOverride: refreshedProfile, recalculatePortions: true);
    _scheduleAutoSync();
    return count;
  }

  // --- Remote Sync ---
  Future<void> saveSyncSettings({
    required String serverUrl,
    required String apiToken,
  }) async {
    await syncService.saveConnectionSettings(
      serverUrl: serverUrl,
      apiToken: apiToken,
    );
    state = state.copyWith(
      serverUrl: serverUrl.trim(),
      apiToken: apiToken.trim(),
    );
  }

  Future<SyncResult> performSync() async {
    state = state.copyWith(isSyncing: true);
    try {
      final res = await syncService.syncNow();
      final refreshedProfile = await db.getUserProfile();
      await _reloadAll(
        profileOverride: refreshedProfile,
        recalculatePortions: true,
      );
      if (mounted) state = state.copyWith(isSyncing: false);
      return res;
    } catch (e) {
      if (mounted) state = state.copyWith(isSyncing: false);
      rethrow;
    }
  }
}
