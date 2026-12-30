import 'dart:convert';

enum Sex { male, female }

enum GoalType { maintain, lose, gain }

enum SaltingLevel { none, light, medium, heavy }

enum MealSlot { breakfast, lunch, dinner, snacks }

enum PortionMode { auto, anchor, lockedManual }

enum SyncStatus { pending, synced }

class LocalizedTextHelper {
  static String resolve(
    Map<String, String>? i18n,
    String fallback,
    String localeCode,
  ) {
    if (i18n == null || i18n.isEmpty) return fallback;
    final clean = localeCode.split('_').first.toLowerCase();
    return i18n[clean] ??
        i18n['en'] ??
        i18n['ru'] ??
        (fallback.isNotEmpty ? fallback : i18n.values.first);
  }

  static Map<String, String> parseMap(String? raw) {
    if (raw == null || raw.isEmpty) return const {};
    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      return decoded.map((k, v) => MapEntry(k, v.toString()));
    } catch (_) {
      return const {};
    }
  }
}

class UserProfile {
  final String id;
  final String locale; // 'ru', 'en', ...
  final Sex sex;
  final int age;
  final double heightCm;
  final double weightKg;
  final double activityLevel;
  final String? activityQuizAnswersJson;
  final GoalType goalType;
  final int targetKcal;
  final int targetProtein;
  final int targetFat;
  final int targetCarbs;
  final double sugarLimitG;
  final double saltLimitG;
  final Map<MealSlot, double> mealRatios;
  final SaltingLevel defaultSaltingLevel;
  final bool onboardingCompleted;
  final int updatedAt;
  final bool isDeleted;
  final String deviceId;
  final SyncStatus syncStatus;

  const UserProfile({
    required this.id,
    required this.locale,
    required this.sex,
    required this.age,
    required this.heightCm,
    required this.weightKg,
    required this.activityLevel,
    this.activityQuizAnswersJson,
    required this.goalType,
    required this.targetKcal,
    required this.targetProtein,
    required this.targetFat,
    required this.targetCarbs,
    required this.sugarLimitG,
    required this.saltLimitG,
    required this.mealRatios,
    required this.defaultSaltingLevel,
    required this.onboardingCompleted,
    required this.updatedAt,
    this.isDeleted = false,
    required this.deviceId,
    this.syncStatus = SyncStatus.pending,
  });

  static const Map<MealSlot, double> defaultMealRatios = {
    MealSlot.breakfast: 0.25,
    MealSlot.lunch: 0.40,
    MealSlot.dinner: 0.30,
    MealSlot.snacks: 0.05,
  };

  UserProfile copyWith({
    String? locale,
    Sex? sex,
    int? age,
    double? heightCm,
    double? weightKg,
    double? activityLevel,
    String? activityQuizAnswersJson,
    GoalType? goalType,
    int? targetKcal,
    int? targetProtein,
    int? targetFat,
    int? targetCarbs,
    double? sugarLimitG,
    double? saltLimitG,
    Map<MealSlot, double>? mealRatios,
    SaltingLevel? defaultSaltingLevel,
    bool? onboardingCompleted,
    int? updatedAt,
    bool? isDeleted,
    String? deviceId,
    SyncStatus? syncStatus,
  }) {
    return UserProfile(
      id: id,
      locale: locale ?? this.locale,
      sex: sex ?? this.sex,
      age: age ?? this.age,
      heightCm: heightCm ?? this.heightCm,
      weightKg: weightKg ?? this.weightKg,
      activityLevel: activityLevel ?? this.activityLevel,
      activityQuizAnswersJson:
          activityQuizAnswersJson ?? this.activityQuizAnswersJson,
      goalType: goalType ?? this.goalType,
      targetKcal: targetKcal ?? this.targetKcal,
      targetProtein: targetProtein ?? this.targetProtein,
      targetFat: targetFat ?? this.targetFat,
      targetCarbs: targetCarbs ?? this.targetCarbs,
      sugarLimitG: sugarLimitG ?? this.sugarLimitG,
      saltLimitG: saltLimitG ?? this.saltLimitG,
      mealRatios: mealRatios ?? this.mealRatios,
      defaultSaltingLevel: defaultSaltingLevel ?? this.defaultSaltingLevel,
      onboardingCompleted: onboardingCompleted ?? this.onboardingCompleted,
      updatedAt: updatedAt ?? this.updatedAt,
      isDeleted: isDeleted ?? this.isDeleted,
      deviceId: deviceId ?? this.deviceId,
      syncStatus: syncStatus ?? this.syncStatus,
    );
  }

  Map<String, dynamic> toSqlMap() {
    final ratiosStr = jsonEncode(
      mealRatios.map((k, v) => MapEntry(k.name, v)),
    );
    return {
      'id': id,
      'locale': locale,
      'sex': sex.name,
      'age': age,
      'height_cm': heightCm,
      'weight_kg': weightKg,
      'activity_level': activityLevel,
      'activity_quiz_answers_json': activityQuizAnswersJson,
      'goal_type': goalType.name,
      'target_kcal': targetKcal,
      'target_protein': targetProtein,
      'target_fat': targetFat,
      'target_carbs': targetCarbs,
      'sugar_limit_g': sugarLimitG,
      'salt_limit_g': saltLimitG,
      'meal_ratios_json': ratiosStr,
      'default_salting_level': defaultSaltingLevel.name,
      'onboarding_completed': onboardingCompleted ? 1 : 0,
      'updated_at': updatedAt,
      'is_deleted': isDeleted ? 1 : 0,
      'device_id': deviceId,
      'sync_status': syncStatus.name,
    };
  }

  factory UserProfile.fromSqlMap(Map<String, dynamic> map) {
    final rawRatios = map['meal_ratios_json'] as String?;
    Map<MealSlot, double> parsedRatios = Map.of(defaultMealRatios);
    if (rawRatios != null && rawRatios.isNotEmpty) {
      try {
        final decoded = jsonDecode(rawRatios) as Map<String, dynamic>;
        parsedRatios = {
          for (final slot in MealSlot.values)
            slot: (decoded[slot.name] as num?)?.toDouble() ??
                defaultMealRatios[slot]!,
        };
      } catch (_) {}
    }
    return UserProfile(
      id: map['id'] as String,
      locale: (map['locale'] as String?) ?? 'ru',
      sex: Sex.values.firstWhere(
        (e) => e.name == map['sex'],
        orElse: () => Sex.male,
      ),
      age: (map['age'] as num).toInt(),
      heightCm: (map['height_cm'] as num).toDouble(),
      weightKg: (map['weight_kg'] as num).toDouble(),
      activityLevel: (map['activity_level'] as num).toDouble(),
      activityQuizAnswersJson: map['activity_quiz_answers_json'] as String?,
      goalType: GoalType.values.firstWhere(
        (e) => e.name == map['goal_type'],
        orElse: () => GoalType.maintain,
      ),
      targetKcal: (map['target_kcal'] as num).toInt(),
      targetProtein: (map['target_protein'] as num).toInt(),
      targetFat: (map['target_fat'] as num).toInt(),
      targetCarbs: (map['target_carbs'] as num).toInt(),
      sugarLimitG: (map['sugar_limit_g'] as num).toDouble(),
      saltLimitG: (map['salt_limit_g'] as num).toDouble(),
      mealRatios: parsedRatios,
      defaultSaltingLevel: SaltingLevel.values.firstWhere(
        (e) => e.name == map['default_salting_level'],
        orElse: () => SaltingLevel.light,
      ),
      onboardingCompleted: (map['onboarding_completed'] as num? ?? 0) == 1,
      updatedAt: (map['updated_at'] as num).toInt(),
      isDeleted: (map['is_deleted'] as num? ?? 0) == 1,
      deviceId: (map['device_id'] as String?) ?? 'local',
      syncStatus: SyncStatus.values.firstWhere(
        (e) => e.name == map['sync_status'],
        orElse: () => SyncStatus.pending,
      ),
    );
  }
}

class CategoryTemplate {
  final String code;
  final Map<String, String> namesI18n;
  final String role; // 'protein', 'carb', 'soup', 'drink', 'addon', 'mixed', 'salad'
  final double avgKcal;
  final double avgProtein;
  final double avgFat;
  final double avgCarbs;
  final double avgSugarG;
  final double avgSaltG;
  final double defaultPortionG;
  final double minPortionG;
  final double maxPortionG;

  const CategoryTemplate({
    required this.code,
    required this.namesI18n,
    required this.role,
    required this.avgKcal,
    required this.avgProtein,
    required this.avgFat,
    required this.avgCarbs,
    required this.avgSugarG,
    required this.avgSaltG,
    required this.defaultPortionG,
    required this.minPortionG,
    required this.maxPortionG,
  });

  String localizedName(String locale) =>
      LocalizedTextHelper.resolve(namesI18n, code, locale);

  Map<String, dynamic> toSqlMap() => {
        'code': code,
        'names_i18n_json': jsonEncode(namesI18n),
        'role': role,
        'avg_kcal': avgKcal,
        'avg_protein': avgProtein,
        'avg_fat': avgFat,
        'avg_carbs': avgCarbs,
        'avg_sugar_g': avgSugarG,
        'avg_salt_g': avgSaltG,
        'default_portion_g': defaultPortionG,
        'min_portion_g': minPortionG,
        'max_portion_g': maxPortionG,
      };

  factory CategoryTemplate.fromSqlMap(Map<String, dynamic> map) {
    return CategoryTemplate(
      code: map['code'] as String,
      namesI18n:
          LocalizedTextHelper.parseMap(map['names_i18n_json'] as String?),
      role: (map['role'] as String?) ?? 'carb',
      avgKcal: (map['avg_kcal'] as num).toDouble(),
      avgProtein: (map['avg_protein'] as num).toDouble(),
      avgFat: (map['avg_fat'] as num).toDouble(),
      avgCarbs: (map['avg_carbs'] as num).toDouble(),
      avgSugarG: (map['avg_sugar_g'] as num).toDouble(),
      avgSaltG: (map['avg_salt_g'] as num).toDouble(),
      defaultPortionG: (map['default_portion_g'] as num).toDouble(),
      minPortionG: (map['min_portion_g'] as num).toDouble(),
      maxPortionG: (map['max_portion_g'] as num).toDouble(),
    );
  }
}

class FoodItem {
  final String id;
  final String name;
  final Map<String, String> namesI18n;
  final String categoryCode;
  final String role;
  final double kcal100g;
  final double protein100g;
  final double fat100g;
  final double carbs100g;
  final double sugar100g;
  final double salt100g;
  final String unitLabel;
  final Map<String, String> unitLabelsI18n;
  final double unitGrams;
  final double minPortionG;
  final double maxPortionG;
  final bool isComposite;
  final bool isAnchorDefault;
  final bool supportsSugarTsp;
  final String source; // 'seed' | 'user' | 'template' | 'ai'
  final String? aiDescription;
  final int usageCount;
  final int updatedAt;
  final bool isDeleted;
  final String deviceId;
  final SyncStatus syncStatus;

  const FoodItem({
    required this.id,
    required this.name,
    this.namesI18n = const {},
    required this.categoryCode,
    required this.role,
    required this.kcal100g,
    required this.protein100g,
    required this.fat100g,
    required this.carbs100g,
    required this.sugar100g,
    required this.salt100g,
    required this.unitLabel,
    this.unitLabelsI18n = const {},
    required this.unitGrams,
    required this.minPortionG,
    required this.maxPortionG,
    this.isComposite = false,
    this.isAnchorDefault = false,
    this.supportsSugarTsp = false,
    this.source = 'user',
    this.aiDescription,
    this.usageCount = 0,
    required this.updatedAt,
    this.isDeleted = false,
    required this.deviceId,
    this.syncStatus = SyncStatus.pending,
  });

  String localizedName(String locale) =>
      LocalizedTextHelper.resolve(namesI18n, name, locale);

  String localizedUnit(String locale) =>
      LocalizedTextHelper.resolve(unitLabelsI18n, unitLabel, locale);

  FoodItem copyWith({
    String? name,
    Map<String, String>? namesI18n,
    String? categoryCode,
    String? role,
    double? kcal100g,
    double? protein100g,
    double? fat100g,
    double? carbs100g,
    double? sugar100g,
    double? salt100g,
    String? unitLabel,
    Map<String, String>? unitLabelsI18n,
    double? unitGrams,
    double? minPortionG,
    double? maxPortionG,
    bool? isComposite,
    bool? isAnchorDefault,
    bool? supportsSugarTsp,
    String? source,
    String? aiDescription,
    int? usageCount,
    int? updatedAt,
    bool? isDeleted,
    String? deviceId,
    SyncStatus? syncStatus,
  }) {
    return FoodItem(
      id: id,
      name: name ?? this.name,
      namesI18n: namesI18n ?? this.namesI18n,
      categoryCode: categoryCode ?? this.categoryCode,
      role: role ?? this.role,
      kcal100g: kcal100g ?? this.kcal100g,
      protein100g: protein100g ?? this.protein100g,
      fat100g: fat100g ?? this.fat100g,
      carbs100g: carbs100g ?? this.carbs100g,
      sugar100g: sugar100g ?? this.sugar100g,
      salt100g: salt100g ?? this.salt100g,
      unitLabel: unitLabel ?? this.unitLabel,
      unitLabelsI18n: unitLabelsI18n ?? this.unitLabelsI18n,
      unitGrams: unitGrams ?? this.unitGrams,
      minPortionG: minPortionG ?? this.minPortionG,
      maxPortionG: maxPortionG ?? this.maxPortionG,
      isComposite: isComposite ?? this.isComposite,
      isAnchorDefault: isAnchorDefault ?? this.isAnchorDefault,
      supportsSugarTsp: supportsSugarTsp ?? this.supportsSugarTsp,
      source: source ?? this.source,
      aiDescription: aiDescription ?? this.aiDescription,
      usageCount: usageCount ?? this.usageCount,
      updatedAt: updatedAt ?? this.updatedAt,
      isDeleted: isDeleted ?? this.isDeleted,
      deviceId: deviceId ?? this.deviceId,
      syncStatus: syncStatus ?? this.syncStatus,
    );
  }

  Map<String, dynamic> toSqlMap() => {
        'id': id,
        'name': name,
        'names_i18n_json': jsonEncode(namesI18n),
        'category_code': categoryCode,
        'role': role,
        'kcal_100g': kcal100g,
        'protein_100g': protein100g,
        'fat_100g': fat100g,
        'carbs_100g': carbs100g,
        'sugar_100g': sugar100g,
        'salt_100g': salt100g,
        'unit_label': unitLabel,
        'unit_labels_i18n_json': jsonEncode(unitLabelsI18n),
        'unit_grams': unitGrams,
        'min_portion_g': minPortionG,
        'max_portion_g': maxPortionG,
        'is_composite': isComposite ? 1 : 0,
        'is_anchor_default': isAnchorDefault ? 1 : 0,
        'supports_sugar_tsp': supportsSugarTsp ? 1 : 0,
        'source': source,
        'ai_description': aiDescription,
        'usage_count': usageCount,
        'updated_at': updatedAt,
        'is_deleted': isDeleted ? 1 : 0,
        'device_id': deviceId,
        'sync_status': syncStatus.name,
      };

  factory FoodItem.fromSqlMap(Map<String, dynamic> map) {
    return FoodItem(
      id: map['id'] as String,
      name: (map['name'] as String?) ?? '',
      namesI18n:
          LocalizedTextHelper.parseMap(map['names_i18n_json'] as String?),
      categoryCode: (map['category_code'] as String?) ?? 'garnish',
      role: (map['role'] as String?) ?? 'carb',
      kcal100g: (map['kcal_100g'] as num).toDouble(),
      protein100g: (map['protein_100g'] as num).toDouble(),
      fat100g: (map['fat_100g'] as num).toDouble(),
      carbs100g: (map['carbs_100g'] as num).toDouble(),
      sugar100g: (map['sugar_100g'] as num).toDouble(),
      salt100g: (map['salt_100g'] as num).toDouble(),
      unitLabel: (map['unit_label'] as String?) ?? 'порция',
      unitLabelsI18n:
          LocalizedTextHelper.parseMap(map['unit_labels_i18n_json'] as String?),
      unitGrams: (map['unit_grams'] as num).toDouble(),
      minPortionG: (map['min_portion_g'] as num? ?? 50).toDouble(),
      maxPortionG: (map['max_portion_g'] as num? ?? 400).toDouble(),
      isComposite: (map['is_composite'] as num? ?? 0) == 1,
      isAnchorDefault: (map['is_anchor_default'] as num? ?? 0) == 1,
      supportsSugarTsp: (map['supports_sugar_tsp'] as num? ?? 0) == 1,
      source: (map['source'] as String?) ?? 'user',
      aiDescription: map['ai_description'] as String?,
      usageCount: (map['usage_count'] as num? ?? 0).toInt(),
      updatedAt: (map['updated_at'] as num).toInt(),
      isDeleted: (map['is_deleted'] as num? ?? 0) == 1,
      deviceId: (map['device_id'] as String?) ?? 'local',
      syncStatus: SyncStatus.values.firstWhere(
        (e) => e.name == map['sync_status'],
        orElse: () => SyncStatus.pending,
      ),
    );
  }
}

class CompositeIngredient {
  final String id;
  final String parentFoodId;
  final String childFoodId;
  final double grams;
  final int updatedAt;
  final bool isDeleted;
  final String deviceId;
  final SyncStatus syncStatus;

  const CompositeIngredient({
    required this.id,
    required this.parentFoodId,
    required this.childFoodId,
    required this.grams,
    required this.updatedAt,
    this.isDeleted = false,
    required this.deviceId,
    this.syncStatus = SyncStatus.pending,
  });

  Map<String, dynamic> toSqlMap() => {
        'id': id,
        'parent_food_id': parentFoodId,
        'child_food_id': childFoodId,
        'grams': grams,
        'updated_at': updatedAt,
        'is_deleted': isDeleted ? 1 : 0,
        'device_id': deviceId,
        'sync_status': syncStatus.name,
      };

  factory CompositeIngredient.fromSqlMap(Map<String, dynamic> map) {
    return CompositeIngredient(
      id: map['id'] as String,
      parentFoodId: map['parent_food_id'] as String,
      childFoodId: map['child_food_id'] as String,
      grams: (map['grams'] as num).toDouble(),
      updatedAt: (map['updated_at'] as num).toInt(),
      isDeleted: (map['is_deleted'] as num? ?? 0) == 1,
      deviceId: (map['device_id'] as String?) ?? 'local',
      syncStatus: SyncStatus.values.firstWhere(
        (e) => e.name == map['sync_status'],
        orElse: () => SyncStatus.pending,
      ),
    );
  }
}

class DayPlan {
  final String id;
  final String date; // YYYY-MM-DD
  final int targetKcal;
  final int targetProtein;
  final int targetFat;
  final int targetCarbs;
  final double targetSugarG;
  final double targetSaltG;
  final SaltingLevel saltingLevel;
  final int extraSaltPinches;
  final int updatedAt;
  final bool isDeleted;
  final String deviceId;
  final SyncStatus syncStatus;

  const DayPlan({
    required this.id,
    required this.date,
    required this.targetKcal,
    required this.targetProtein,
    required this.targetFat,
    required this.targetCarbs,
    required this.targetSugarG,
    required this.targetSaltG,
    required this.saltingLevel,
    this.extraSaltPinches = 0,
    required this.updatedAt,
    this.isDeleted = false,
    required this.deviceId,
    this.syncStatus = SyncStatus.pending,
  });

  DayPlan copyWith({
    int? targetKcal,
    int? targetProtein,
    int? targetFat,
    int? targetCarbs,
    double? targetSugarG,
    double? targetSaltG,
    SaltingLevel? saltingLevel,
    int? extraSaltPinches,
    int? updatedAt,
    bool? isDeleted,
    String? deviceId,
    SyncStatus? syncStatus,
  }) {
    return DayPlan(
      id: id,
      date: date,
      targetKcal: targetKcal ?? this.targetKcal,
      targetProtein: targetProtein ?? this.targetProtein,
      targetFat: targetFat ?? this.targetFat,
      targetCarbs: targetCarbs ?? this.targetCarbs,
      targetSugarG: targetSugarG ?? this.targetSugarG,
      targetSaltG: targetSaltG ?? this.targetSaltG,
      saltingLevel: saltingLevel ?? this.saltingLevel,
      extraSaltPinches: extraSaltPinches ?? this.extraSaltPinches,
      updatedAt: updatedAt ?? this.updatedAt,
      isDeleted: isDeleted ?? this.isDeleted,
      deviceId: deviceId ?? this.deviceId,
      syncStatus: syncStatus ?? this.syncStatus,
    );
  }

  Map<String, dynamic> toSqlMap() => {
        'id': id,
        'date': date,
        'target_kcal': targetKcal,
        'target_protein': targetProtein,
        'target_fat': targetFat,
        'target_carbs': targetCarbs,
        'target_sugar_g': targetSugarG,
        'target_salt_g': targetSaltG,
        'salting_level': saltingLevel.name,
        'extra_salt_pinches': extraSaltPinches,
        'updated_at': updatedAt,
        'is_deleted': isDeleted ? 1 : 0,
        'device_id': deviceId,
        'sync_status': syncStatus.name,
      };

  factory DayPlan.fromSqlMap(Map<String, dynamic> map) {
    return DayPlan(
      id: map['id'] as String,
      date: map['date'] as String,
      targetKcal: (map['target_kcal'] as num).toInt(),
      targetProtein: (map['target_protein'] as num).toInt(),
      targetFat: (map['target_fat'] as num).toInt(),
      targetCarbs: (map['target_carbs'] as num).toInt(),
      targetSugarG: (map['target_sugar_g'] as num).toDouble(),
      targetSaltG: (map['target_salt_g'] as num).toDouble(),
      saltingLevel: SaltingLevel.values.firstWhere(
        (e) => e.name == map['salting_level'],
        orElse: () => SaltingLevel.light,
      ),
      extraSaltPinches: (map['extra_salt_pinches'] as num? ?? 0).toInt(),
      updatedAt: (map['updated_at'] as num).toInt(),
      isDeleted: (map['is_deleted'] as num? ?? 0) == 1,
      deviceId: (map['device_id'] as String?) ?? 'local',
      syncStatus: SyncStatus.values.firstWhere(
        (e) => e.name == map['sync_status'],
        orElse: () => SyncStatus.pending,
      ),
    );
  }
}

class MealEntry {
  final String id;
  final String dayPlanId;
  final MealSlot mealSlot;
  final String foodItemId;
  final PortionMode mode;
  final double calculatedGrams;
  final double manualGrams;
  final double addedSugarTsp;
  final bool sugarTspHeaped;
  final int addedSaltPinches;
  final bool isEaten;
  final int sortOrder;
  final int updatedAt;
  final bool isDeleted;
  final String deviceId;
  final SyncStatus syncStatus;

  const MealEntry({
    required this.id,
    required this.dayPlanId,
    required this.mealSlot,
    required this.foodItemId,
    required this.mode,
    required this.calculatedGrams,
    required this.manualGrams,
    this.addedSugarTsp = 0,
    this.sugarTspHeaped = false,
    this.addedSaltPinches = 0,
    this.isEaten = false,
    this.sortOrder = 0,
    required this.updatedAt,
    this.isDeleted = false,
    required this.deviceId,
    this.syncStatus = SyncStatus.pending,
  });

  double get effectiveGrams =>
      mode == PortionMode.auto ? calculatedGrams : manualGrams;

  double get addedSugarGrams =>
      addedSugarTsp * (sugarTspHeaped ? 7.0 : 5.0);

  double get addedSaltGrams => addedSaltPinches * 0.35;

  MealEntry copyWith({
    MealSlot? mealSlot,
    String? foodItemId,
    PortionMode? mode,
    double? calculatedGrams,
    double? manualGrams,
    double? addedSugarTsp,
    bool? sugarTspHeaped,
    int? addedSaltPinches,
    bool? isEaten,
    int? sortOrder,
    int? updatedAt,
    bool? isDeleted,
    String? deviceId,
    SyncStatus? syncStatus,
  }) {
    return MealEntry(
      id: id,
      dayPlanId: dayPlanId,
      mealSlot: mealSlot ?? this.mealSlot,
      foodItemId: foodItemId ?? this.foodItemId,
      mode: mode ?? this.mode,
      calculatedGrams: calculatedGrams ?? this.calculatedGrams,
      manualGrams: manualGrams ?? this.manualGrams,
      addedSugarTsp: addedSugarTsp ?? this.addedSugarTsp,
      sugarTspHeaped: sugarTspHeaped ?? this.sugarTspHeaped,
      addedSaltPinches: addedSaltPinches ?? this.addedSaltPinches,
      isEaten: isEaten ?? this.isEaten,
      sortOrder: sortOrder ?? this.sortOrder,
      updatedAt: updatedAt ?? this.updatedAt,
      isDeleted: isDeleted ?? this.isDeleted,
      deviceId: deviceId ?? this.deviceId,
      syncStatus: syncStatus ?? this.syncStatus,
    );
  }

  Map<String, dynamic> toSqlMap() => {
        'id': id,
        'day_plan_id': dayPlanId,
        'meal_slot': mealSlot.name,
        'food_item_id': foodItemId,
        'mode': mode.name,
        'calculated_grams': calculatedGrams,
        'manual_grams': manualGrams,
        'added_sugar_tsp': addedSugarTsp,
        'sugar_tsp_heaped': sugarTspHeaped ? 1 : 0,
        'added_salt_pinches': addedSaltPinches,
        'is_eaten': isEaten ? 1 : 0,
        'sort_order': sortOrder,
        'updated_at': updatedAt,
        'is_deleted': isDeleted ? 1 : 0,
        'device_id': deviceId,
        'sync_status': syncStatus.name,
      };

  factory MealEntry.fromSqlMap(Map<String, dynamic> map) {
    final modeStr = map['mode'] as String?;
    PortionMode parsedMode = PortionMode.auto;
    if (modeStr == 'anchor') {
      parsedMode = PortionMode.anchor;
    } else if (modeStr == 'lockedManual' || modeStr == 'locked_manual') {
      parsedMode = PortionMode.lockedManual;
    }
    return MealEntry(
      id: map['id'] as String,
      dayPlanId: map['day_plan_id'] as String,
      mealSlot: MealSlot.values.firstWhere(
        (e) => e.name == map['meal_slot'],
        orElse: () => MealSlot.lunch,
      ),
      foodItemId: map['food_item_id'] as String,
      mode: parsedMode,
      calculatedGrams: (map['calculated_grams'] as num).toDouble(),
      manualGrams: (map['manual_grams'] as num).toDouble(),
      addedSugarTsp: (map['added_sugar_tsp'] as num? ?? 0).toDouble(),
      sugarTspHeaped: (map['sugar_tsp_heaped'] as num? ?? 0) == 1,
      addedSaltPinches: (map['added_salt_pinches'] as num? ?? 0).toInt(),
      isEaten: (map['is_eaten'] as num? ?? 0) == 1,
      sortOrder: (map['sort_order'] as num? ?? 0).toInt(),
      updatedAt: (map['updated_at'] as num).toInt(),
      isDeleted: (map['is_deleted'] as num? ?? 0) == 1,
      deviceId: (map['device_id'] as String?) ?? 'local',
      syncStatus: SyncStatus.values.firstWhere(
        (e) => e.name == map['sync_status'],
        orElse: () => SyncStatus.pending,
      ),
    );
  }
}
