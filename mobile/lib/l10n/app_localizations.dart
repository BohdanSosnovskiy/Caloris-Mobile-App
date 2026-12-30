import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_ru.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('ru'),
  ];

  /// No description provided for @appTitle.
  ///
  /// In ru, this message translates to:
  /// **'Умная тарелка'**
  String get appTitle;

  /// No description provided for @navToday.
  ///
  /// In ru, this message translates to:
  /// **'Сегодня'**
  String get navToday;

  /// No description provided for @navFoods.
  ///
  /// In ru, this message translates to:
  /// **'Блюда'**
  String get navFoods;

  /// No description provided for @navProfile.
  ///
  /// In ru, this message translates to:
  /// **'Нормы'**
  String get navProfile;

  /// No description provided for @navHistorySync.
  ///
  /// In ru, this message translates to:
  /// **'История и Sync'**
  String get navHistorySync;

  /// No description provided for @onboardingTitle.
  ///
  /// In ru, this message translates to:
  /// **'Ваши ориентиры питания'**
  String get onboardingTitle;

  /// No description provided for @onboardingSubtitle.
  ///
  /// In ru, this message translates to:
  /// **'Без диет и взвешивания каждой крошки — укажите параметры, а порции мы посчитаем сами.'**
  String get onboardingSubtitle;

  /// No description provided for @languageLabel.
  ///
  /// In ru, this message translates to:
  /// **'Язык интерфейса'**
  String get languageLabel;

  /// No description provided for @sexLabel.
  ///
  /// In ru, this message translates to:
  /// **'Пол'**
  String get sexLabel;

  /// No description provided for @sexMale.
  ///
  /// In ru, this message translates to:
  /// **'Мужской'**
  String get sexMale;

  /// No description provided for @sexFemale.
  ///
  /// In ru, this message translates to:
  /// **'Женский'**
  String get sexFemale;

  /// No description provided for @ageLabel.
  ///
  /// In ru, this message translates to:
  /// **'Возраст (лет)'**
  String get ageLabel;

  /// No description provided for @heightLabel.
  ///
  /// In ru, this message translates to:
  /// **'Рост (см)'**
  String get heightLabel;

  /// No description provided for @weightLabel.
  ///
  /// In ru, this message translates to:
  /// **'Вес (кг)'**
  String get weightLabel;

  /// No description provided for @activityLabel.
  ///
  /// In ru, this message translates to:
  /// **'Уровень активности'**
  String get activityLabel;

  /// No description provided for @activitySedentary.
  ///
  /// In ru, this message translates to:
  /// **'Сидячий (1.2)'**
  String get activitySedentary;

  /// No description provided for @activityLight.
  ///
  /// In ru, this message translates to:
  /// **'Легкий (1.375)'**
  String get activityLight;

  /// No description provided for @activityModerate.
  ///
  /// In ru, this message translates to:
  /// **'Умеренный (1.55)'**
  String get activityModerate;

  /// No description provided for @activityHigh.
  ///
  /// In ru, this message translates to:
  /// **'Высокий (1.725)'**
  String get activityHigh;

  /// No description provided for @activityDontKnow.
  ///
  /// In ru, this message translates to:
  /// **'Не знаю — пройти мини-тест'**
  String get activityDontKnow;

  /// No description provided for @quizTitle.
  ///
  /// In ru, this message translates to:
  /// **'Определение активности'**
  String get quizTitle;

  /// No description provided for @quizQ1.
  ///
  /// In ru, this message translates to:
  /// **'1. Как проходит ваш обычный рабочий день?'**
  String get quizQ1;

  /// No description provided for @quizQ1A0.
  ///
  /// In ru, this message translates to:
  /// **'Почти весь день за компьютером / сидя'**
  String get quizQ1A0;

  /// No description provided for @quizQ1A1.
  ///
  /// In ru, this message translates to:
  /// **'Периодически встаю, хожу по делам'**
  String get quizQ1A1;

  /// No description provided for @quizQ1A2.
  ///
  /// In ru, this message translates to:
  /// **'Весь день на ногах / физический труд'**
  String get quizQ1A2;

  /// No description provided for @quizQ2.
  ///
  /// In ru, this message translates to:
  /// **'2. Сколько вы ходите пешком в день?'**
  String get quizQ2;

  /// No description provided for @quizQ2A0.
  ///
  /// In ru, this message translates to:
  /// **'Мало (до 4 000 шагов)'**
  String get quizQ2A0;

  /// No description provided for @quizQ2A1.
  ///
  /// In ru, this message translates to:
  /// **'Средне (4 000 – 8 000 шагов)'**
  String get quizQ2A1;

  /// No description provided for @quizQ2A2.
  ///
  /// In ru, this message translates to:
  /// **'Много (8 000 – 12 000+ шагов)'**
  String get quizQ2A2;

  /// No description provided for @quizQ3.
  ///
  /// In ru, this message translates to:
  /// **'3. Сколько тренировок или активного спорта в неделю?'**
  String get quizQ3;

  /// No description provided for @quizQ3A0.
  ///
  /// In ru, this message translates to:
  /// **'Не тренируюсь'**
  String get quizQ3A0;

  /// No description provided for @quizQ3A1.
  ///
  /// In ru, this message translates to:
  /// **'1–2 раза в неделю'**
  String get quizQ3A1;

  /// No description provided for @quizQ3A2.
  ///
  /// In ru, this message translates to:
  /// **'3–4 раза в неделю'**
  String get quizQ3A2;

  /// No description provided for @quizQ3A3.
  ///
  /// In ru, this message translates to:
  /// **'5 и более раз в неделю'**
  String get quizQ3A3;

  /// No description provided for @quizApply.
  ///
  /// In ru, this message translates to:
  /// **'Применить результат'**
  String get quizApply;

  /// No description provided for @quizResultExplanation.
  ///
  /// In ru, this message translates to:
  /// **'Подобран коэффициент {factor}: {label}'**
  String quizResultExplanation(String factor, String label);

  /// No description provided for @goalLabel.
  ///
  /// In ru, this message translates to:
  /// **'Режим'**
  String get goalLabel;

  /// No description provided for @goalMaintain.
  ///
  /// In ru, this message translates to:
  /// **'Поддержание веса'**
  String get goalMaintain;

  /// No description provided for @goalLose.
  ///
  /// In ru, this message translates to:
  /// **'Плавное снижение (-12%)'**
  String get goalLose;

  /// No description provided for @goalGain.
  ///
  /// In ru, this message translates to:
  /// **'Плавный набор (+10%)'**
  String get goalGain;

  /// No description provided for @dailyTargetsTitle.
  ///
  /// In ru, this message translates to:
  /// **'Расчетные дневные нормы'**
  String get dailyTargetsTitle;

  /// No description provided for @bmrTdeeInfo.
  ///
  /// In ru, this message translates to:
  /// **'Базовый обмен (BMR): {bmr} ккал • Поддержание (TDEE): {tdee} ккал'**
  String bmrTdeeInfo(int bmr, int tdee);

  /// No description provided for @saveProfileBtn.
  ///
  /// In ru, this message translates to:
  /// **'Сохранить и перейти к рациону'**
  String get saveProfileBtn;

  /// No description provided for @kcalUnit.
  ///
  /// In ru, this message translates to:
  /// **'ккал'**
  String get kcalUnit;

  /// No description provided for @gramsShort.
  ///
  /// In ru, this message translates to:
  /// **'г'**
  String get gramsShort;

  /// No description provided for @proteinShort.
  ///
  /// In ru, this message translates to:
  /// **'Белки'**
  String get proteinShort;

  /// No description provided for @fatShort.
  ///
  /// In ru, this message translates to:
  /// **'Жиры'**
  String get fatShort;

  /// No description provided for @carbsShort.
  ///
  /// In ru, this message translates to:
  /// **'Углеводы'**
  String get carbsShort;

  /// No description provided for @sugarLabel.
  ///
  /// In ru, this message translates to:
  /// **'Сахар'**
  String get sugarLabel;

  /// No description provided for @saltLabel.
  ///
  /// In ru, this message translates to:
  /// **'Соль'**
  String get saltLabel;

  /// No description provided for @eatenLabel.
  ///
  /// In ru, this message translates to:
  /// **'Съедено'**
  String get eatenLabel;

  /// No description provided for @plannedLabel.
  ///
  /// In ru, this message translates to:
  /// **'План дня'**
  String get plannedLabel;

  /// No description provided for @remainingLabel.
  ///
  /// In ru, this message translates to:
  /// **'Осталось'**
  String get remainingLabel;

  /// No description provided for @overLimitLabel.
  ///
  /// In ru, this message translates to:
  /// **'Сверх нормы'**
  String get overLimitLabel;

  /// No description provided for @saltingLevelLabel.
  ///
  /// In ru, this message translates to:
  /// **'Досаливание готовки'**
  String get saltingLevelLabel;

  /// No description provided for @saltingNone.
  ///
  /// In ru, this message translates to:
  /// **'Не солю'**
  String get saltingNone;

  /// No description provided for @saltingLight.
  ///
  /// In ru, this message translates to:
  /// **'Слабо'**
  String get saltingLight;

  /// No description provided for @saltingMedium.
  ///
  /// In ru, this message translates to:
  /// **'Средне'**
  String get saltingMedium;

  /// No description provided for @saltingHeavy.
  ///
  /// In ru, this message translates to:
  /// **'Щедро'**
  String get saltingHeavy;

  /// No description provided for @addSaltPinchBtn.
  ///
  /// In ru, this message translates to:
  /// **'+ щепотка соли'**
  String get addSaltPinchBtn;

  /// No description provided for @pinchesCount.
  ///
  /// In ru, this message translates to:
  /// **'Щепоток: {count}'**
  String pinchesCount(int count);

  /// No description provided for @slotBreakfast.
  ///
  /// In ru, this message translates to:
  /// **'Завтрак'**
  String get slotBreakfast;

  /// No description provided for @slotLunch.
  ///
  /// In ru, this message translates to:
  /// **'Обед'**
  String get slotLunch;

  /// No description provided for @slotDinner.
  ///
  /// In ru, this message translates to:
  /// **'Ужин'**
  String get slotDinner;

  /// No description provided for @slotSnacks.
  ///
  /// In ru, this message translates to:
  /// **'Напитки и перекусы'**
  String get slotSnacks;

  /// No description provided for @addDishBtn.
  ///
  /// In ru, this message translates to:
  /// **'Добавить'**
  String get addDishBtn;

  /// No description provided for @emptySlotHint.
  ///
  /// In ru, this message translates to:
  /// **'Выберите, что планируете съесть — мы рассчитаем порцию'**
  String get emptySlotHint;

  /// No description provided for @modeAuto.
  ///
  /// In ru, this message translates to:
  /// **'Авторасчет'**
  String get modeAuto;

  /// No description provided for @modeAnchor.
  ///
  /// In ru, this message translates to:
  /// **'Якорь'**
  String get modeAnchor;

  /// No description provided for @modeManual.
  ///
  /// In ru, this message translates to:
  /// **'Вручную'**
  String get modeManual;

  /// No description provided for @portionSheetTitle.
  ///
  /// In ru, this message translates to:
  /// **'Настройка порции'**
  String get portionSheetTitle;

  /// No description provided for @resetToAutoBtn.
  ///
  /// In ru, this message translates to:
  /// **'Вернуть авторасчет'**
  String get resetToAutoBtn;

  /// No description provided for @pinAsAnchorToggle.
  ///
  /// In ru, this message translates to:
  /// **'Зафиксировать как якорь (вычесть из бюджета дня)'**
  String get pinAsAnchorToggle;

  /// No description provided for @sugarTspLabel.
  ///
  /// In ru, this message translates to:
  /// **'Сахар в напиток / блюдо (ч.л.)'**
  String get sugarTspLabel;

  /// No description provided for @sugarHeapedToggle.
  ///
  /// In ru, this message translates to:
  /// **'Ложки с горкой (7 г вместо 5 г)'**
  String get sugarHeapedToggle;

  /// No description provided for @markEatenToggle.
  ///
  /// In ru, this message translates to:
  /// **'Уже съедено'**
  String get markEatenToggle;

  /// No description provided for @deleteEntryBtn.
  ///
  /// In ru, this message translates to:
  /// **'Убрать из приема пищи'**
  String get deleteEntryBtn;

  /// No description provided for @pickerTitle.
  ///
  /// In ru, this message translates to:
  /// **'Добавить в прием пищи'**
  String get pickerTitle;

  /// No description provided for @searchHint.
  ///
  /// In ru, this message translates to:
  /// **'Поиск блюда...'**
  String get searchHint;

  /// No description provided for @allCategories.
  ///
  /// In ru, this message translates to:
  /// **'Все'**
  String get allCategories;

  /// No description provided for @quickAddBtn.
  ///
  /// In ru, this message translates to:
  /// **'+ Свое за 5 сек'**
  String get quickAddBtn;

  /// No description provided for @compositeAddBtn.
  ///
  /// In ru, this message translates to:
  /// **'+ Кастрюля (рецепт)'**
  String get compositeAddBtn;

  /// No description provided for @quickAddTitle.
  ///
  /// In ru, this message translates to:
  /// **'Быстрое добавление блюда'**
  String get quickAddTitle;

  /// No description provided for @quickAddSubtitle.
  ///
  /// In ru, this message translates to:
  /// **'Укажите только название и категорию — средние КБЖУ, соль и сахар подставятся автоматически.'**
  String get quickAddSubtitle;

  /// No description provided for @dishNameLabel.
  ///
  /// In ru, this message translates to:
  /// **'Название блюда'**
  String get dishNameLabel;

  /// No description provided for @categoryLabel.
  ///
  /// In ru, this message translates to:
  /// **'Категория'**
  String get categoryLabel;

  /// No description provided for @customizeMacrosToggle.
  ///
  /// In ru, this message translates to:
  /// **'Уточнить КБЖУ на 100 г (необязательно)'**
  String get customizeMacrosToggle;

  /// No description provided for @aiEstimateBtn.
  ///
  /// In ru, this message translates to:
  /// **'Оценить через локальную ИИ'**
  String get aiEstimateBtn;

  /// No description provided for @aiPromptHint.
  ///
  /// In ru, this message translates to:
  /// **'Опишите состав (напр. домашняя шаурма с курицей без майонеза)'**
  String get aiPromptHint;

  /// No description provided for @saveDishBtn.
  ///
  /// In ru, this message translates to:
  /// **'Сохранить в базу'**
  String get saveDishBtn;

  /// No description provided for @compositeTitle.
  ///
  /// In ru, this message translates to:
  /// **'Конструктор составного блюда'**
  String get compositeTitle;

  /// No description provided for @compositeSubtitle.
  ///
  /// In ru, this message translates to:
  /// **'Соберите кастрюлю супа или второе блюдо из ингредиентов — КБЖУ на 100 г посчитаются автоматически.'**
  String get compositeSubtitle;

  /// No description provided for @addIngredientBtn.
  ///
  /// In ru, this message translates to:
  /// **'+ Добавить ингредиент'**
  String get addIngredientBtn;

  /// No description provided for @waterOrBrothGrams.
  ///
  /// In ru, this message translates to:
  /// **'Вода / бульон (г)'**
  String get waterOrBrothGrams;

  /// No description provided for @cookingYieldFactor.
  ///
  /// In ru, this message translates to:
  /// **'Уварка / ужарка (итоговый вес г)'**
  String get cookingYieldFactor;

  /// No description provided for @historyTitle.
  ///
  /// In ru, this message translates to:
  /// **'Сводка за 7 дней'**
  String get historyTitle;

  /// No description provided for @syncSectionTitle.
  ///
  /// In ru, this message translates to:
  /// **'Синхронизация и локальная ИИ'**
  String get syncSectionTitle;

  /// No description provided for @syncOfflineDesc.
  ///
  /// In ru, this message translates to:
  /// **'Приложение работает полностью оффлайн. При желании подключите свой Node.js сервер для синхронизации и управления через локальную ИИ (MCP).'**
  String get syncOfflineDesc;

  /// No description provided for @serverUrlLabel.
  ///
  /// In ru, this message translates to:
  /// **'URL сервера (напр. http://192.168.1.10:3000)'**
  String get serverUrlLabel;

  /// No description provided for @apiTokenLabel.
  ///
  /// In ru, this message translates to:
  /// **'API-токен / ключ'**
  String get apiTokenLabel;

  /// No description provided for @syncNowBtn.
  ///
  /// In ru, this message translates to:
  /// **'Синхронизировать сейчас'**
  String get syncNowBtn;

  /// No description provided for @syncStatusPending.
  ///
  /// In ru, this message translates to:
  /// **'Ожидает отправки: {count}'**
  String syncStatusPending(int count);

  /// No description provided for @syncStatusSynced.
  ///
  /// In ru, this message translates to:
  /// **'Все данные синхронизированы'**
  String get syncStatusSynced;

  /// No description provided for @syncSuccessMsg.
  ///
  /// In ru, this message translates to:
  /// **'Синхронизация успешно завершена'**
  String get syncSuccessMsg;

  /// No description provided for @syncErrorMsg.
  ///
  /// In ru, this message translates to:
  /// **'Ошибка синхронизации: {error}'**
  String syncErrorMsg(String error);

  /// No description provided for @loadDemoDayBtn.
  ///
  /// In ru, this message translates to:
  /// **'Заполнить пример рациона на день'**
  String get loadDemoDayBtn;

  /// No description provided for @mealRatiosTitle.
  ///
  /// In ru, this message translates to:
  /// **'Распределение калорий по приемам пищи'**
  String get mealRatiosTitle;

  /// No description provided for @editDishTitle.
  ///
  /// In ru, this message translates to:
  /// **'Редактировать блюдо'**
  String get editDishTitle;

  /// No description provided for @defaultPortionLabel.
  ///
  /// In ru, this message translates to:
  /// **'Стандартная порция (г)'**
  String get defaultPortionLabel;

  /// No description provided for @autoSyncToggle.
  ///
  /// In ru, this message translates to:
  /// **'Автосинхронизация в фоне'**
  String get autoSyncToggle;

  /// No description provided for @backupSectionTitle.
  ///
  /// In ru, this message translates to:
  /// **'Локальный бэкап (JSON)'**
  String get backupSectionTitle;

  /// No description provided for @backupSectionDesc.
  ///
  /// In ru, this message translates to:
  /// **'Сохраните копию всей базы в файл или буфер обмена без подключения сервера.'**
  String get backupSectionDesc;

  /// No description provided for @exportJsonBtn.
  ///
  /// In ru, this message translates to:
  /// **'Экспорт JSON'**
  String get exportJsonBtn;

  /// No description provided for @importJsonBtn.
  ///
  /// In ru, this message translates to:
  /// **'Импорт JSON'**
  String get importJsonBtn;

  /// No description provided for @backupExportedMsg.
  ///
  /// In ru, this message translates to:
  /// **'Бэкап скопирован в буфер и сохранен: {fileName}'**
  String backupExportedMsg(String fileName);

  /// No description provided for @backupImportedMsg.
  ///
  /// In ru, this message translates to:
  /// **'Бэкап успешно импортирован'**
  String get backupImportedMsg;

  /// No description provided for @importPasteHint.
  ///
  /// In ru, this message translates to:
  /// **'Вставьте JSON бэкапа или выберите сохраненный файл ниже'**
  String get importPasteHint;

  /// No description provided for @pasteFromClipboardBtn.
  ///
  /// In ru, this message translates to:
  /// **'Вставить из буфера'**
  String get pasteFromClipboardBtn;

  /// No description provided for @applyImportBtn.
  ///
  /// In ru, this message translates to:
  /// **'Восстановить данные'**
  String get applyImportBtn;

  /// No description provided for @days7.
  ///
  /// In ru, this message translates to:
  /// **'7 дней'**
  String get days7;

  /// No description provided for @days30.
  ///
  /// In ru, this message translates to:
  /// **'30 дней'**
  String get days30;

  /// No description provided for @periodAveragesTitle.
  ///
  /// In ru, this message translates to:
  /// **'Среднее за период ({count} дн.)'**
  String periodAveragesTitle(int count);
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'ru'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'ru':
      return AppLocalizationsRu();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
