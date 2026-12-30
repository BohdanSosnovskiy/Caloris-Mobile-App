// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Russian (`ru`).
class AppLocalizationsRu extends AppLocalizations {
  AppLocalizationsRu([String locale = 'ru']) : super(locale);

  @override
  String get appTitle => 'Умная тарелка';

  @override
  String get navToday => 'Сегодня';

  @override
  String get navFoods => 'Блюда';

  @override
  String get navProfile => 'Нормы';

  @override
  String get navHistorySync => 'История и Sync';

  @override
  String get onboardingTitle => 'Ваши ориентиры питания';

  @override
  String get onboardingSubtitle =>
      'Без диет и взвешивания каждой крошки — укажите параметры, а порции мы посчитаем сами.';

  @override
  String get languageLabel => 'Язык интерфейса';

  @override
  String get sexLabel => 'Пол';

  @override
  String get sexMale => 'Мужской';

  @override
  String get sexFemale => 'Женский';

  @override
  String get ageLabel => 'Возраст (лет)';

  @override
  String get heightLabel => 'Рост (см)';

  @override
  String get weightLabel => 'Вес (кг)';

  @override
  String get activityLabel => 'Уровень активности';

  @override
  String get activitySedentary => 'Сидячий (1.2)';

  @override
  String get activityLight => 'Легкий (1.375)';

  @override
  String get activityModerate => 'Умеренный (1.55)';

  @override
  String get activityHigh => 'Высокий (1.725)';

  @override
  String get activityDontKnow => 'Не знаю — пройти мини-тест';

  @override
  String get quizTitle => 'Определение активности';

  @override
  String get quizQ1 => '1. Как проходит ваш обычный рабочий день?';

  @override
  String get quizQ1A0 => 'Почти весь день за компьютером / сидя';

  @override
  String get quizQ1A1 => 'Периодически встаю, хожу по делам';

  @override
  String get quizQ1A2 => 'Весь день на ногах / физический труд';

  @override
  String get quizQ2 => '2. Сколько вы ходите пешком в день?';

  @override
  String get quizQ2A0 => 'Мало (до 4 000 шагов)';

  @override
  String get quizQ2A1 => 'Средне (4 000 – 8 000 шагов)';

  @override
  String get quizQ2A2 => 'Много (8 000 – 12 000+ шагов)';

  @override
  String get quizQ3 => '3. Сколько тренировок или активного спорта в неделю?';

  @override
  String get quizQ3A0 => 'Не тренируюсь';

  @override
  String get quizQ3A1 => '1–2 раза в неделю';

  @override
  String get quizQ3A2 => '3–4 раза в неделю';

  @override
  String get quizQ3A3 => '5 и более раз в неделю';

  @override
  String get quizApply => 'Применить результат';

  @override
  String quizResultExplanation(String factor, String label) {
    return 'Подобран коэффициент $factor: $label';
  }

  @override
  String get goalLabel => 'Режим';

  @override
  String get goalMaintain => 'Поддержание веса';

  @override
  String get goalLose => 'Плавное снижение (-12%)';

  @override
  String get goalGain => 'Плавный набор (+10%)';

  @override
  String get dailyTargetsTitle => 'Расчетные дневные нормы';

  @override
  String bmrTdeeInfo(int bmr, int tdee) {
    return 'Базовый обмен (BMR): $bmr ккал • Поддержание (TDEE): $tdee ккал';
  }

  @override
  String get saveProfileBtn => 'Сохранить и перейти к рациону';

  @override
  String get kcalUnit => 'ккал';

  @override
  String get gramsShort => 'г';

  @override
  String get proteinShort => 'Белки';

  @override
  String get fatShort => 'Жиры';

  @override
  String get carbsShort => 'Углеводы';

  @override
  String get sugarLabel => 'Сахар';

  @override
  String get saltLabel => 'Соль';

  @override
  String get eatenLabel => 'Съедено';

  @override
  String get plannedLabel => 'План дня';

  @override
  String get remainingLabel => 'Осталось';

  @override
  String get overLimitLabel => 'Сверх нормы';

  @override
  String get saltingLevelLabel => 'Досаливание готовки';

  @override
  String get saltingNone => 'Не солю';

  @override
  String get saltingLight => 'Слабо';

  @override
  String get saltingMedium => 'Средне';

  @override
  String get saltingHeavy => 'Щедро';

  @override
  String get addSaltPinchBtn => '+ щепотка соли';

  @override
  String pinchesCount(int count) {
    return 'Щепоток: $count';
  }

  @override
  String get slotBreakfast => 'Завтрак';

  @override
  String get slotLunch => 'Обед';

  @override
  String get slotDinner => 'Ужин';

  @override
  String get slotSnacks => 'Напитки и перекусы';

  @override
  String get addDishBtn => 'Добавить';

  @override
  String get emptySlotHint =>
      'Выберите, что планируете съесть — мы рассчитаем порцию';

  @override
  String get modeAuto => 'Авторасчет';

  @override
  String get modeAnchor => 'Якорь';

  @override
  String get modeManual => 'Вручную';

  @override
  String get portionSheetTitle => 'Настройка порции';

  @override
  String get resetToAutoBtn => 'Вернуть авторасчет';

  @override
  String get pinAsAnchorToggle =>
      'Зафиксировать как якорь (вычесть из бюджета дня)';

  @override
  String get sugarTspLabel => 'Сахар в напиток / блюдо (ч.л.)';

  @override
  String get sugarHeapedToggle => 'Ложки с горкой (7 г вместо 5 г)';

  @override
  String get markEatenToggle => 'Уже съедено';

  @override
  String get deleteEntryBtn => 'Убрать из приема пищи';

  @override
  String get pickerTitle => 'Добавить в прием пищи';

  @override
  String get searchHint => 'Поиск блюда...';

  @override
  String get allCategories => 'Все';

  @override
  String get quickAddBtn => '+ Свое за 5 сек';

  @override
  String get compositeAddBtn => '+ Кастрюля (рецепт)';

  @override
  String get quickAddTitle => 'Быстрое добавление блюда';

  @override
  String get quickAddSubtitle =>
      'Укажите только название и категорию — средние КБЖУ, соль и сахар подставятся автоматически.';

  @override
  String get dishNameLabel => 'Название блюда';

  @override
  String get categoryLabel => 'Категория';

  @override
  String get customizeMacrosToggle => 'Уточнить КБЖУ на 100 г (необязательно)';

  @override
  String get aiEstimateBtn => 'Оценить через локальную ИИ';

  @override
  String get aiPromptHint =>
      'Опишите состав (напр. домашняя шаурма с курицей без майонеза)';

  @override
  String get saveDishBtn => 'Сохранить в базу';

  @override
  String get compositeTitle => 'Конструктор составного блюда';

  @override
  String get compositeSubtitle =>
      'Соберите кастрюлю супа или второе блюдо из ингредиентов — КБЖУ на 100 г посчитаются автоматически.';

  @override
  String get addIngredientBtn => '+ Добавить ингредиент';

  @override
  String get waterOrBrothGrams => 'Вода / бульон (г)';

  @override
  String get cookingYieldFactor => 'Уварка / ужарка (итоговый вес г)';

  @override
  String get historyTitle => 'Сводка за 7 дней';

  @override
  String get syncSectionTitle => 'Синхронизация и локальная ИИ';

  @override
  String get syncOfflineDesc =>
      'Приложение работает полностью оффлайн. При желании подключите свой Node.js сервер для синхронизации и управления через локальную ИИ (MCP).';

  @override
  String get serverUrlLabel => 'URL сервера (напр. http://192.168.1.10:3000)';

  @override
  String get apiTokenLabel => 'API-токен / ключ';

  @override
  String get syncNowBtn => 'Синхронизировать сейчас';

  @override
  String syncStatusPending(int count) {
    return 'Ожидает отправки: $count';
  }

  @override
  String get syncStatusSynced => 'Все данные синхронизированы';

  @override
  String get syncSuccessMsg => 'Синхронизация успешно завершена';

  @override
  String syncErrorMsg(String error) {
    return 'Ошибка синхронизации: $error';
  }

  @override
  String get loadDemoDayBtn => 'Заполнить пример рациона на день';

  @override
  String get mealRatiosTitle => 'Распределение калорий по приемам пищи';

  @override
  String get editDishTitle => 'Редактировать блюдо';

  @override
  String get defaultPortionLabel => 'Стандартная порция (г)';

  @override
  String get autoSyncToggle => 'Автосинхронизация в фоне';

  @override
  String get backupSectionTitle => 'Локальный бэкап (JSON)';

  @override
  String get backupSectionDesc =>
      'Сохраните копию всей базы в файл или буфер обмена без подключения сервера.';

  @override
  String get exportJsonBtn => 'Экспорт JSON';

  @override
  String get importJsonBtn => 'Импорт JSON';

  @override
  String backupExportedMsg(String fileName) {
    return 'Бэкап скопирован в буфер и сохранен: $fileName';
  }

  @override
  String get backupImportedMsg => 'Бэкап успешно импортирован';

  @override
  String get importPasteHint =>
      'Вставьте JSON бэкапа или выберите сохраненный файл ниже';

  @override
  String get pasteFromClipboardBtn => 'Вставить из буфера';

  @override
  String get applyImportBtn => 'Восстановить данные';

  @override
  String get days7 => '7 дней';

  @override
  String get days30 => '30 дней';

  @override
  String periodAveragesTitle(int count) {
    return 'Среднее за период ($count дн.)';
  }
}
