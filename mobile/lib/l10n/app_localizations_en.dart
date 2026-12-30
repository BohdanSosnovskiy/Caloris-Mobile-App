// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Smart Plate';

  @override
  String get navToday => 'Today';

  @override
  String get navFoods => 'Foods';

  @override
  String get navProfile => 'Targets';

  @override
  String get navHistorySync => 'History & Sync';

  @override
  String get onboardingTitle => 'Your Nutrition Targets';

  @override
  String get onboardingSubtitle =>
      'No strict diets or tedious weighing — set your basics and we will calculate your portions.';

  @override
  String get languageLabel => 'Interface Language';

  @override
  String get sexLabel => 'Sex';

  @override
  String get sexMale => 'Male';

  @override
  String get sexFemale => 'Female';

  @override
  String get ageLabel => 'Age (years)';

  @override
  String get heightLabel => 'Height (cm)';

  @override
  String get weightLabel => 'Weight (kg)';

  @override
  String get activityLabel => 'Activity Level';

  @override
  String get activitySedentary => 'Sedentary (1.2)';

  @override
  String get activityLight => 'Light (1.375)';

  @override
  String get activityModerate => 'Moderate (1.55)';

  @override
  String get activityHigh => 'High (1.725)';

  @override
  String get activityDontKnow => 'Not sure — take quick quiz';

  @override
  String get quizTitle => 'Activity Level Quiz';

  @override
  String get quizQ1 => '1. What does your typical workday look like?';

  @override
  String get quizQ1A0 => 'Mostly sitting / desk work';

  @override
  String get quizQ1A1 => 'Mix of sitting and walking around';

  @override
  String get quizQ1A2 => 'On my feet all day / physical labor';

  @override
  String get quizQ2 => '2. How much do you walk daily?';

  @override
  String get quizQ2A0 => 'Little (under 4,000 steps)';

  @override
  String get quizQ2A1 => 'Moderate (4,000 – 8,000 steps)';

  @override
  String get quizQ2A2 => 'A lot (8,000 – 12,000+ steps)';

  @override
  String get quizQ3 => '3. How many workouts or sports sessions per week?';

  @override
  String get quizQ3A0 => 'None';

  @override
  String get quizQ3A1 => '1–2 times a week';

  @override
  String get quizQ3A2 => '3–4 times a week';

  @override
  String get quizQ3A3 => '5+ times a week';

  @override
  String get quizApply => 'Apply Result';

  @override
  String quizResultExplanation(String factor, String label) {
    return 'Selected factor $factor: $label';
  }

  @override
  String get goalLabel => 'Goal Mode';

  @override
  String get goalMaintain => 'Maintain weight';

  @override
  String get goalLose => 'Gentle loss (-12%)';

  @override
  String get goalGain => 'Gentle gain (+10%)';

  @override
  String get dailyTargetsTitle => 'Calculated Daily Targets';

  @override
  String bmrTdeeInfo(int bmr, int tdee) {
    return 'BMR: $bmr kcal • Maintenance (TDEE): $tdee kcal';
  }

  @override
  String get saveProfileBtn => 'Save & Open Meal Planner';

  @override
  String get kcalUnit => 'kcal';

  @override
  String get gramsShort => 'g';

  @override
  String get proteinShort => 'Protein';

  @override
  String get fatShort => 'Fat';

  @override
  String get carbsShort => 'Carbs';

  @override
  String get sugarLabel => 'Sugar';

  @override
  String get saltLabel => 'Salt';

  @override
  String get eatenLabel => 'Eaten';

  @override
  String get plannedLabel => 'Planned';

  @override
  String get remainingLabel => 'Remaining';

  @override
  String get overLimitLabel => 'Over target';

  @override
  String get saltingLevelLabel => 'Cooking salt level';

  @override
  String get saltingNone => 'Unsalted';

  @override
  String get saltingLight => 'Light';

  @override
  String get saltingMedium => 'Medium';

  @override
  String get saltingHeavy => 'Generous';

  @override
  String get addSaltPinchBtn => '+ pinch of salt';

  @override
  String pinchesCount(int count) {
    return 'Pinches: $count';
  }

  @override
  String get slotBreakfast => 'Breakfast';

  @override
  String get slotLunch => 'Lunch';

  @override
  String get slotDinner => 'Dinner';

  @override
  String get slotSnacks => 'Drinks & Snacks';

  @override
  String get addDishBtn => 'Add';

  @override
  String get emptySlotHint =>
      'Pick what you plan to eat — we will calculate the portion';

  @override
  String get modeAuto => 'Auto';

  @override
  String get modeAnchor => 'Anchor';

  @override
  String get modeManual => 'Manual';

  @override
  String get portionSheetTitle => 'Portion Settings';

  @override
  String get resetToAutoBtn => 'Reset to Auto Portion';

  @override
  String get pinAsAnchorToggle =>
      'Pin as Anchor (deduct from daily budget first)';

  @override
  String get sugarTspLabel => 'Added sugar (tsp)';

  @override
  String get sugarHeapedToggle => 'Heaped teaspoons (7g instead of 5g)';

  @override
  String get markEatenToggle => 'Mark as eaten';

  @override
  String get deleteEntryBtn => 'Remove from meal';

  @override
  String get pickerTitle => 'Add to Meal';

  @override
  String get searchHint => 'Search foods...';

  @override
  String get allCategories => 'All';

  @override
  String get quickAddBtn => '+ Quick 5-sec Dish';

  @override
  String get compositeAddBtn => '+ Pot / Recipe';

  @override
  String get quickAddTitle => 'Quick Add Dish';

  @override
  String get quickAddSubtitle =>
      'Enter just a name and category — average macros, salt, and sugar are pre-filled automatically.';

  @override
  String get dishNameLabel => 'Dish name';

  @override
  String get categoryLabel => 'Category';

  @override
  String get customizeMacrosToggle => 'Customize per 100g macros (optional)';

  @override
  String get aiEstimateBtn => 'Estimate via Local AI';

  @override
  String get aiPromptHint =>
      'Describe ingredients (e.g. homemade chicken wrap without mayo)';

  @override
  String get saveDishBtn => 'Save to Catalog';

  @override
  String get compositeTitle => 'Composite Dish Builder';

  @override
  String get compositeSubtitle =>
      'Combine ingredients for a pot of soup or stew — per 100g nutrition is calculated automatically.';

  @override
  String get addIngredientBtn => '+ Add ingredient';

  @override
  String get waterOrBrothGrams => 'Water / broth (g)';

  @override
  String get cookingYieldFactor => 'Final cooked weight (g)';

  @override
  String get historyTitle => '7-Day Overview';

  @override
  String get syncSectionTitle => 'Sync & Local AI';

  @override
  String get syncOfflineDesc =>
      'Works 100% offline. Optionally connect your Node.js server for cross-device sync and Local AI control (MCP).';

  @override
  String get serverUrlLabel => 'Server URL (e.g. http://192.168.1.10:3000)';

  @override
  String get apiTokenLabel => 'API Token / Key';

  @override
  String get syncNowBtn => 'Sync Now';

  @override
  String syncStatusPending(int count) {
    return 'Pending upload: $count';
  }

  @override
  String get syncStatusSynced => 'All changes synced';

  @override
  String get syncSuccessMsg => 'Sync completed successfully';

  @override
  String syncErrorMsg(String error) {
    return 'Sync error: $error';
  }

  @override
  String get loadDemoDayBtn => 'Fill sample day plan';

  @override
  String get mealRatiosTitle => 'Meal Calorie Distribution';

  @override
  String get editDishTitle => 'Edit Dish';

  @override
  String get defaultPortionLabel => 'Standard serving (g)';

  @override
  String get autoSyncToggle => 'Background Auto-Sync';

  @override
  String get backupSectionTitle => 'Local Backup (JSON)';

  @override
  String get backupSectionDesc =>
      'Save or restore your entire local database without a server.';

  @override
  String get exportJsonBtn => 'Export JSON';

  @override
  String get importJsonBtn => 'Import JSON';

  @override
  String backupExportedMsg(String fileName) {
    return 'Backup copied to clipboard & saved: $fileName';
  }

  @override
  String get backupImportedMsg => 'Backup restored successfully';

  @override
  String get importPasteHint => 'Paste backup JSON or pick a saved file below';

  @override
  String get pasteFromClipboardBtn => 'Paste from clipboard';

  @override
  String get applyImportBtn => 'Restore Data';

  @override
  String get days7 => '7 days';

  @override
  String get days30 => '30 days';

  @override
  String periodAveragesTitle(int count) {
    return 'Period average ($count d.)';
  }
}
