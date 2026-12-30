import 'dart:convert';
import 'package:flutter/services.dart' show rootBundle;
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';

import '../../domain/models/models.dart';

class AppDatabase {
  final Database db;
  final String deviceId;

  AppDatabase._(this.db, this.deviceId);

  static Future<AppDatabase> open({
    String? customPath,
    DatabaseFactory? factoryOverride,
    String? seedProductsJsonOverride,
    String? seedCategoriesJsonOverride,
  }) async {
    final dbFactory = factoryOverride ?? databaseFactory;
    final dbPath = customPath ??
        p.join(await dbFactory.getDatabasesPath(), 'smart_plate.sqlite');

    final db = await dbFactory.openDatabase(
      dbPath,
      options: OpenDatabaseOptions(
        version: 1,
        onCreate: (db, version) async {
          await _createSchema(db);
        },
      ),
    );

    final deviceId = await _ensureDeviceId(db);
    final instance = AppDatabase._(db, deviceId);
    await instance.seedIfEmpty(
      productsJsonOverride: seedProductsJsonOverride,
      categoriesJsonOverride: seedCategoriesJsonOverride,
    );
    return instance;
  }

  static Future<void> _createSchema(Database db) async {
    await db.execute('''
      CREATE TABLE sync_meta (
        key TEXT PRIMARY KEY,
        value TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE user_profile (
        id TEXT PRIMARY KEY,
        locale TEXT NOT NULL,
        sex TEXT NOT NULL,
        age INTEGER NOT NULL,
        height_cm REAL NOT NULL,
        weight_kg REAL NOT NULL,
        activity_level REAL NOT NULL,
        activity_quiz_answers_json TEXT,
        goal_type TEXT NOT NULL,
        target_kcal INTEGER NOT NULL,
        target_protein INTEGER NOT NULL,
        target_fat INTEGER NOT NULL,
        target_carbs INTEGER NOT NULL,
        sugar_limit_g REAL NOT NULL,
        salt_limit_g REAL NOT NULL,
        meal_ratios_json TEXT NOT NULL,
        default_salting_level TEXT NOT NULL,
        onboarding_completed INTEGER NOT NULL DEFAULT 0,
        updated_at INTEGER NOT NULL,
        is_deleted INTEGER NOT NULL DEFAULT 0,
        device_id TEXT NOT NULL,
        sync_status TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE category_templates (
        code TEXT PRIMARY KEY,
        names_i18n_json TEXT NOT NULL,
        role TEXT NOT NULL,
        avg_kcal REAL NOT NULL,
        avg_protein REAL NOT NULL,
        avg_fat REAL NOT NULL,
        avg_carbs REAL NOT NULL,
        avg_sugar_g REAL NOT NULL,
        avg_salt_g REAL NOT NULL,
        default_portion_g REAL NOT NULL,
        min_portion_g REAL NOT NULL,
        max_portion_g REAL NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE food_items (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        names_i18n_json TEXT NOT NULL,
        category_code TEXT NOT NULL,
        role TEXT NOT NULL,
        kcal_100g REAL NOT NULL,
        protein_100g REAL NOT NULL,
        fat_100g REAL NOT NULL,
        carbs_100g REAL NOT NULL,
        sugar_100g REAL NOT NULL,
        salt_100g REAL NOT NULL,
        unit_label TEXT NOT NULL,
        unit_labels_i18n_json TEXT NOT NULL,
        unit_grams REAL NOT NULL,
        min_portion_g REAL NOT NULL,
        max_portion_g REAL NOT NULL,
        is_composite INTEGER NOT NULL DEFAULT 0,
        is_anchor_default INTEGER NOT NULL DEFAULT 0,
        supports_sugar_tsp INTEGER NOT NULL DEFAULT 0,
        source TEXT NOT NULL,
        ai_description TEXT,
        usage_count INTEGER NOT NULL DEFAULT 0,
        updated_at INTEGER NOT NULL,
        is_deleted INTEGER NOT NULL DEFAULT 0,
        device_id TEXT NOT NULL,
        sync_status TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE composite_ingredients (
        id TEXT PRIMARY KEY,
        parent_food_id TEXT NOT NULL,
        child_food_id TEXT NOT NULL,
        grams REAL NOT NULL,
        updated_at INTEGER NOT NULL,
        is_deleted INTEGER NOT NULL DEFAULT 0,
        device_id TEXT NOT NULL,
        sync_status TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE day_plans (
        id TEXT PRIMARY KEY,
        date TEXT NOT NULL UNIQUE,
        target_kcal INTEGER NOT NULL,
        target_protein INTEGER NOT NULL,
        target_fat INTEGER NOT NULL,
        target_carbs INTEGER NOT NULL,
        target_sugar_g REAL NOT NULL,
        target_salt_g REAL NOT NULL,
        salting_level TEXT NOT NULL,
        extra_salt_pinches INTEGER NOT NULL DEFAULT 0,
        updated_at INTEGER NOT NULL,
        is_deleted INTEGER NOT NULL DEFAULT 0,
        device_id TEXT NOT NULL,
        sync_status TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE meal_entries (
        id TEXT PRIMARY KEY,
        day_plan_id TEXT NOT NULL,
        meal_slot TEXT NOT NULL,
        food_item_id TEXT NOT NULL,
        mode TEXT NOT NULL,
        calculated_grams REAL NOT NULL,
        manual_grams REAL NOT NULL,
        added_sugar_tsp REAL NOT NULL DEFAULT 0,
        sugar_tsp_heaped INTEGER NOT NULL DEFAULT 0,
        added_salt_pinches INTEGER NOT NULL DEFAULT 0,
        is_eaten INTEGER NOT NULL DEFAULT 0,
        sort_order INTEGER NOT NULL DEFAULT 0,
        updated_at INTEGER NOT NULL,
        is_deleted INTEGER NOT NULL DEFAULT 0,
        device_id TEXT NOT NULL,
        sync_status TEXT NOT NULL
      )
    ''');

    await db.execute(
      'CREATE INDEX idx_meal_entries_day ON meal_entries(day_plan_id, is_deleted)',
    );
    await db.execute(
      'CREATE INDEX idx_food_items_sync ON food_items(sync_status)',
    );
  }

  static Future<String> _ensureDeviceId(Database db) async {
    final rows = await db.query(
      'sync_meta',
      where: 'key = ?',
      whereArgs: ['device_id'],
    );
    if (rows.isNotEmpty) {
      return rows.first['value'] as String;
    }
    final generated = 'dev_${const Uuid().v4().substring(0, 8)}';
    await db.insert('sync_meta', {'key': 'device_id', 'value': generated});
    return generated;
  }

  Future<void> seedIfEmpty({
    String? productsJsonOverride,
    String? categoriesJsonOverride,
  }) async {
    final catCount = Sqflite.firstIntValue(
          await db.rawQuery('SELECT COUNT(*) FROM category_templates'),
        ) ??
        0;
    if (catCount == 0) {
      final rawCats = categoriesJsonOverride ??
          await rootBundle.loadString('assets/seed/categories.json');
      final decoded = jsonDecode(rawCats) as Map<String, dynamic>;
      final list = decoded['categories'] as List<dynamic>;
      final batch = db.batch();
      for (final item in list) {
        final m = item as Map<String, dynamic>;
        final avg = m['avgPer100g'] as Map<String, dynamic>;
        final bounds = (m['boundsGrams'] as List<dynamic>);
        final names = (m['names'] as Map<String, dynamic>).map(
          (k, v) => MapEntry(k, v.toString()),
        );
        final tpl = CategoryTemplate(
          code: m['code'] as String,
          namesI18n: names,
          role: m['role'] as String,
          avgKcal: (avg['kcal'] as num).toDouble(),
          avgProtein: (avg['protein'] as num).toDouble(),
          avgFat: (avg['fat'] as num).toDouble(),
          avgCarbs: (avg['carbs'] as num).toDouble(),
          avgSugarG: (avg['sugar'] as num).toDouble(),
          avgSaltG: (avg['salt'] as num).toDouble(),
          defaultPortionG: (m['defaultPortionG'] as num).toDouble(),
          minPortionG: (bounds[0] as num).toDouble(),
          maxPortionG: (bounds[1] as num).toDouble(),
        );
        batch.insert(
          'category_templates',
          tpl.toSqlMap(),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
      await batch.commit(noResult: true);
    }

    final foodCount = Sqflite.firstIntValue(
          await db.rawQuery('SELECT COUNT(*) FROM food_items'),
        ) ??
        0;
    if (foodCount == 0) {
      final rawProducts = productsJsonOverride ??
          await rootBundle.loadString('assets/seed/products.json');
      final decoded = jsonDecode(rawProducts) as Map<String, dynamic>;
      final list = decoded['products'] as List<dynamic>;
      final batch = db.batch();
      for (final item in list) {
        final m = item as Map<String, dynamic>;
        final per = m['per100g'] as Map<String, dynamic>;
        final unit = m['unit'] as Map<String, dynamic>;
        final bounds = (m['boundsGrams'] as List<dynamic>?) ?? [50, 400];
        final names = (m['names'] as Map<String, dynamic>).map(
          (k, v) => MapEntry(k, v.toString()),
        );
        final unitLabels = (unit['labels'] as Map<String, dynamic>).map(
          (k, v) => MapEntry(k, v.toString()),
        );
        final food = FoodItem(
          id: m['id'] as String,
          name: names['ru'] ?? names.values.first,
          namesI18n: names,
          categoryCode: m['category'] as String,
          role: m['role'] as String,
          kcal100g: (per['kcal'] as num).toDouble(),
          protein100g: (per['protein'] as num).toDouble(),
          fat100g: (per['fat'] as num).toDouble(),
          carbs100g: (per['carbs'] as num).toDouble(),
          sugar100g: (per['sugar'] as num).toDouble(),
          salt100g: (per['salt'] as num).toDouble(),
          unitLabel: unitLabels['ru'] ?? unitLabels.values.first,
          unitLabelsI18n: unitLabels,
          unitGrams: (unit['grams'] as num).toDouble(),
          minPortionG: (bounds[0] as num).toDouble(),
          maxPortionG: (bounds[1] as num).toDouble(),
          isAnchorDefault: (m['isAnchorDefault'] as bool?) ?? false,
          supportsSugarTsp: (m['supportsSugarTsp'] as bool?) ?? false,
          source: 'seed',
          // Seed timestamp fixed to 1700000000000 so user/AI edits always win LWW
          updatedAt: 1700000000000,
          deviceId: 'seed',
          syncStatus: SyncStatus.synced,
        );
        batch.insert(
          'food_items',
          food.toSqlMap(),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
      await batch.commit(noResult: true);
    }
  }

  // --- Sync Meta Helpers ---
  Future<String?> getMeta(String key) async {
    final rows = await db.query(
      'sync_meta',
      where: 'key = ?',
      whereArgs: [key],
    );
    if (rows.isEmpty) return null;
    return rows.first['value'] as String;
  }

  Future<void> setMeta(String key, String value) async {
    await db.insert(
      'sync_meta',
      {'key': key, 'value': value},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  // --- User Profile ---
  Future<UserProfile?> getUserProfile() async {
    final rows = await db.query(
      'user_profile',
      where: 'is_deleted = 0',
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return UserProfile.fromSqlMap(rows.first);
  }

  Future<void> upsertUserProfile(UserProfile profile) async {
    await db.insert(
      'user_profile',
      profile.toSqlMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  // --- Categories & Foods ---
  Future<List<CategoryTemplate>> getCategories() async {
    final rows = await db.query('category_templates');
    return rows.map(CategoryTemplate.fromSqlMap).toList();
  }

  Future<List<FoodItem>> getActiveFoods() async {
    final rows = await db.query(
      'food_items',
      where: 'is_deleted = 0',
      orderBy: 'usage_count DESC, name ASC',
    );
    return rows.map(FoodItem.fromSqlMap).toList();
  }

  Future<Map<String, FoodItem>> getAllFoodsMap() async {
    final rows = await db.query('food_items');
    return {
      for (final r in rows) (r['id'] as String): FoodItem.fromSqlMap(r),
    };
  }

  Future<void> upsertFoodItem(FoodItem item) async {
    await db.insert(
      'food_items',
      item.toSqlMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> incrementFoodUsage(String foodId) async {
    await db.rawUpdate(
      'UPDATE food_items SET usage_count = usage_count + 1 WHERE id = ?',
      [foodId],
    );
  }

  Future<void> replaceCompositeIngredients(
    String parentFoodId,
    List<CompositeIngredient> ingredients,
  ) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    final batch = db.batch();
    batch.update(
      'composite_ingredients',
      {
        'is_deleted': 1,
        'updated_at': now,
        'sync_status': SyncStatus.pending.name,
      },
      where: 'parent_food_id = ?',
      whereArgs: [parentFoodId],
    );
    for (final ing in ingredients) {
      batch.insert(
        'composite_ingredients',
        ing.toSqlMap(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }
    await batch.commit(noResult: true);
  }

  // --- Day Plans & Entries ---
  Future<DayPlan?> getDayPlanByDate(String date) async {
    final rows = await db.query(
      'day_plans',
      where: 'date = ? AND is_deleted = 0',
      whereArgs: [date],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return DayPlan.fromSqlMap(rows.first);
  }

  Future<List<DayPlan>> getRecentDayPlans({int limit = 7}) async {
    final rows = await db.query(
      'day_plans',
      where: 'is_deleted = 0',
      orderBy: 'date DESC',
      limit: limit,
    );
    return rows.map(DayPlan.fromSqlMap).toList();
  }

  Future<void> upsertDayPlan(DayPlan plan) async {
    await db.insert(
      'day_plans',
      plan.toSqlMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<MealEntry>> getEntriesForDay(String dayPlanId) async {
    final rows = await db.query(
      'meal_entries',
      where: 'day_plan_id = ? AND is_deleted = 0',
      whereArgs: [dayPlanId],
      orderBy: 'sort_order ASC, updated_at ASC',
    );
    return rows.map(MealEntry.fromSqlMap).toList();
  }

  Future<void> upsertMealEntriesBatch(List<MealEntry> entries) async {
    final batch = db.batch();
    for (final e in entries) {
      batch.insert(
        'meal_entries',
        e.toSqlMap(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }
    await batch.commit(noResult: true);
  }

  Future<void> upsertMealEntry(MealEntry entry) async {
    await db.insert(
      'meal_entries',
      entry.toSqlMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  // --- Sync Outbox / LWW Merge ---
  Future<int> countPendingSyncItems() async {
    int total = 0;
    for (final table in [
      'user_profile',
      'food_items',
      'composite_ingredients',
      'day_plans',
      'meal_entries',
    ]) {
      final c = Sqflite.firstIntValue(
            await db.rawQuery(
              "SELECT COUNT(*) FROM $table WHERE sync_status = 'pending'",
            ),
          ) ??
          0;
      total += c;
    }
    return total;
  }

  Future<Map<String, List<Map<String, dynamic>>>> collectPendingPayload() async {
    final result = <String, List<Map<String, dynamic>>>{};
    for (final table in [
      'user_profile',
      'food_items',
      'composite_ingredients',
      'day_plans',
      'meal_entries',
    ]) {
      result[table] = await db.query(
        table,
        where: "sync_status = 'pending'",
      );
    }
    return result;
  }

  Future<void> markAllSynced(Map<String, List<String>> acceptedIds) async {
    final batch = db.batch();
    acceptedIds.forEach((table, ids) {
      for (final id in ids) {
        batch.update(
          table,
          {'sync_status': SyncStatus.synced.name},
          where: 'id = ?',
          whereArgs: [id],
        );
      }
    });
    await batch.commit(noResult: true);
  }

  Future<void> applyRemoteChanges(
    Map<String, List<Map<String, dynamic>>> changes,
  ) async {
    for (final entry in changes.entries) {
      final table = entry.key;
      for (final remoteRow in entry.value) {
        final id = remoteRow['id'] as String?;
        if (id == null) continue;
        final remoteUpdated = (remoteRow['updated_at'] as num?)?.toInt() ?? 0;

        // Special handling for day_plans unique `date` constraint if another device created same date
        List<Map<String, dynamic>> existing = await db.query(
          table,
          where: 'id = ?',
          whereArgs: [id],
          limit: 1,
        );
        if (existing.isEmpty && table == 'day_plans' && remoteRow['date'] != null) {
          existing = await db.query(
            table,
            where: 'date = ?',
            whereArgs: [remoteRow['date']],
            limit: 1,
          );
        }

        if (existing.isNotEmpty) {
          final localUpdated =
              (existing.first['updated_at'] as num?)?.toInt() ?? 0;
          if (localUpdated > remoteUpdated) {
            continue; // Local version is newer (LWW)
          }
        }

        final cleanRow = Map<String, dynamic>.from(remoteRow)
          ..remove('_id')
          ..remove('__v')
          ..remove('user_id')
          ..remove('server_updated_at')
          ..['sync_status'] = SyncStatus.synced.name;

        await db.insert(
          table,
          cleanRow,
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
    }
  }

  // --- Local JSON Backup Export / Import ---
  static const List<String> _backupTables = [
    'user_profile',
    'food_items',
    'composite_ingredients',
    'day_plans',
    'meal_entries',
  ];

  Future<String> exportBackupJson() async {
    final tables = <String, List<Map<String, dynamic>>>{};
    for (final table in _backupTables) {
      tables[table] = await db.query(table);
    }
    final payload = {
      'app': 'smart_plate',
      'version': 1,
      'exportedAt': DateTime.now().toUtc().toIso8601String(),
      'deviceId': deviceId,
      'tables': tables,
    };
    return const JsonEncoder.withIndent('  ').convert(payload);
  }

  Future<int> importBackupJson(String rawJson) async {
    final decoded = jsonDecode(rawJson) as Map<String, dynamic>;
    final rawTables = decoded['tables'] as Map<String, dynamic>?;
    if (rawTables == null) {
      throw const FormatException('Invalid backup format: missing "tables"');
    }

    int importedRows = 0;
    for (final table in _backupTables) {
      final list = rawTables[table];
      if (list is! List) continue;
      for (final item in list) {
        if (item is! Map) continue;
        final row = Map<String, dynamic>.from(item);
        final id = row['id']?.toString();
        if (id == null || id.isEmpty) continue;

        final incomingUpdated = (row['updated_at'] as num?)?.toInt() ?? 0;
        List<Map<String, dynamic>> existing = await db.query(
          table,
          where: 'id = ?',
          whereArgs: [id],
          limit: 1,
        );
        if (existing.isEmpty && table == 'day_plans' && row['date'] != null) {
          existing = await db.query(
            table,
            where: 'date = ?',
            whereArgs: [row['date']],
            limit: 1,
          );
        }
        if (existing.isNotEmpty) {
          final localUpdated =
              (existing.first['updated_at'] as num?)?.toInt() ?? 0;
          if (localUpdated > incomingUpdated) continue;
        }

        row
          ..remove('_id')
          ..remove('__v')
          ..remove('user_id')
          ..remove('server_updated_at')
          ..['sync_status'] = SyncStatus.pending.name;

        await db.insert(
          table,
          row,
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
        importedRows++;
      }
    }
    return importedRows;
  }
}
