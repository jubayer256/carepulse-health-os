import 'dart:convert';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';
import '../constants/app_constants.dart';
import 'seed_data.dart';

class AppDatabase {
  AppDatabase._();
  static final AppDatabase instance = AppDatabase._();

  static Database? _db;

  Future<Database> get database async {
    if (_db != null) return _db!;
    _db = await _initDb();
    return _db!;
  }

  Future<Database> _initDb() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, 'carepulse_health.db');

    return openDatabase(
      path,
      version: 6,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: (db, version) async {
        await _createTables(db);
        await _seedInitialData(db);
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await _upgradeToV2(db);
        }
        if (oldVersion < 3) {
          await _upgradeToV3(db);
        }
        if (oldVersion < 4) {
          await _upgradeToV4(db);
        }
        if (oldVersion < 5) {
          await _upgradeToV5(db);
        }
        if (oldVersion < 6) {
          await _upgradeToV6(db);
        }
      },
    );
  }

  Future<void> _upgradeToV2(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS water_logs (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        profile_id INTEGER NOT NULL,
        amount_ml INTEGER NOT NULL,
        drink_type TEXT NOT NULL DEFAULT 'Water',
        recorded_at TEXT NOT NULL,
        FOREIGN KEY (profile_id) REFERENCES profiles(id) ON DELETE CASCADE
      )
    ''');
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_water_logs_profile ON water_logs(profile_id, recorded_at)',
    );

    final cols = await db.rawQuery('PRAGMA table_info(profiles)');
    final existing = cols.map((c) => c['name'].toString()).toSet();
    final additions = <String, String>{
      'nickname': "TEXT NOT NULL DEFAULT ''",
      'bio': "TEXT NOT NULL DEFAULT ''",
      'activity_level': "TEXT NOT NULL DEFAULT 'Moderate'",
      'known_conditions': "TEXT NOT NULL DEFAULT ''",
      'emergency_name': "TEXT NOT NULL DEFAULT ''",
      'emergency_relation': "TEXT NOT NULL DEFAULT 'Family'",
      'show_ice': 'INTEGER NOT NULL DEFAULT 1',
      'avatar_color': 'INTEGER NOT NULL DEFAULT 4279071880',
      'avatar_icon': "TEXT NOT NULL DEFAULT 'person'",
    };
    for (final entry in additions.entries) {
      if (!existing.contains(entry.key)) {
        await db.execute(
          'ALTER TABLE profiles ADD COLUMN ${entry.key} ${entry.value}',
        );
      }
    }
  }

  Future<void> _upgradeToV3(Database db) async {
    final cols = await db.rawQuery('PRAGMA table_info(profiles)');
    final existing = cols.map((c) => c['name'].toString()).toSet();
    if (!existing.contains('photo_path')) {
      await db.execute(
        "ALTER TABLE profiles ADD COLUMN photo_path TEXT NOT NULL DEFAULT ''",
      );
    }
  }

  Future<void> _upgradeToV4(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS custom_foods (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name_en TEXT NOT NULL,
        name_bn TEXT NOT NULL DEFAULT '',
        category TEXT NOT NULL DEFAULT 'Custom',
        serving_label TEXT NOT NULL DEFAULT '1 serving',
        serving_grams REAL NOT NULL DEFAULT 100.0,
        calories INTEGER NOT NULL,
        carbs_g REAL NOT NULL DEFAULT 0.0,
        protein_g REAL NOT NULL DEFAULT 0.0,
        fat_g REAL NOT NULL DEFAULT 0.0,
        fiber_g REAL NOT NULL DEFAULT 0.0,
        sodium_mg INTEGER NOT NULL DEFAULT 0,
        gi INTEGER NOT NULL DEFAULT 0,
        note TEXT NOT NULL DEFAULT '',
        is_favorite INTEGER NOT NULL DEFAULT 0,
        created_at TEXT NOT NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS food_logs (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        profile_id INTEGER NOT NULL,
        food_name TEXT NOT NULL,
        meal_type TEXT NOT NULL DEFAULT 'Lunch',
        calories INTEGER NOT NULL,
        carbs_g REAL NOT NULL DEFAULT 0.0,
        protein_g REAL NOT NULL DEFAULT 0.0,
        fat_g REAL NOT NULL DEFAULT 0.0,
        portion_label TEXT NOT NULL DEFAULT '1 serving',
        recorded_at TEXT NOT NULL,
        FOREIGN KEY (profile_id) REFERENCES profiles(id) ON DELETE CASCADE
      )
    ''');
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_food_logs_profile ON food_logs(profile_id, recorded_at)',
    );
  }

  Future<void> _upgradeToV5(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS daily_routines (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        profile_id INTEGER NOT NULL,
        title TEXT NOT NULL,
        time_of_day TEXT NOT NULL DEFAULT 'Morning',
        done_date TEXT NOT NULL DEFAULT '',
        streak INTEGER NOT NULL DEFAULT 0,
        FOREIGN KEY (profile_id) REFERENCES profiles(id) ON DELETE CASCADE
      )
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS mood_journal_logs (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        profile_id INTEGER NOT NULL,
        date TEXT NOT NULL,
        mood TEXT NOT NULL DEFAULT 'Good',
        triggers_json TEXT NOT NULL DEFAULT '',
        note TEXT NOT NULL DEFAULT '',
        gratitude TEXT NOT NULL DEFAULT '',
        UNIQUE(profile_id, date),
        FOREIGN KEY (profile_id) REFERENCES profiles(id) ON DELETE CASCADE
      )
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS quit_trackers (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        profile_id INTEGER NOT NULL,
        habit_name TEXT NOT NULL,
        quit_at TEXT NOT NULL,
        daily_cost REAL NOT NULL DEFAULT 0.0,
        currency TEXT NOT NULL DEFAULT '৳',
        FOREIGN KEY (profile_id) REFERENCES profiles(id) ON DELETE CASCADE
      )
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS caffeine_logs (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        profile_id INTEGER NOT NULL,
        drink_name TEXT NOT NULL,
        mg INTEGER NOT NULL,
        recorded_at TEXT NOT NULL,
        FOREIGN KEY (profile_id) REFERENCES profiles(id) ON DELETE CASCADE
      )
    ''');
  }

  Future<void> _upgradeToV6(Database db) async {
    for (final test in SeedData.labDictionary) {
      await db.insert(
        'offline_lab_dictionary',
        test,
        conflictAlgorithm: ConflictAlgorithm.ignore,
      );
    }
    await db.execute('''
      CREATE TABLE IF NOT EXISTS medicine_box (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        profile_id INTEGER NOT NULL,
        name TEXT NOT NULL,
        category TEXT NOT NULL DEFAULT 'First Aid',
        qty INTEGER NOT NULL DEFAULT 1,
        expiry_date TEXT NOT NULL,
        note TEXT NOT NULL DEFAULT '',
        FOREIGN KEY (profile_id) REFERENCES profiles(id) ON DELETE CASCADE
      )
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS appointments (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        profile_id INTEGER NOT NULL,
        doctor_name TEXT NOT NULL,
        specialty TEXT NOT NULL DEFAULT '',
        hospital TEXT NOT NULL DEFAULT '',
        visit_at TEXT NOT NULL,
        questions_json TEXT NOT NULL DEFAULT '[]',
        is_completed INTEGER NOT NULL DEFAULT 0,
        FOREIGN KEY (profile_id) REFERENCES profiles(id) ON DELETE CASCADE
      )
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS vaccinations (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        profile_id INTEGER NOT NULL,
        vaccine_name TEXT NOT NULL,
        dose_label TEXT NOT NULL DEFAULT 'Dose 1',
        status TEXT NOT NULL DEFAULT 'Due',
        due_date TEXT NOT NULL DEFAULT '',
        completed_date TEXT NOT NULL DEFAULT '',
        FOREIGN KEY (profile_id) REFERENCES profiles(id) ON DELETE CASCADE
      )
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS screener_logs (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        profile_id INTEGER NOT NULL,
        screener_type TEXT NOT NULL,
        score INTEGER NOT NULL,
        max_score INTEGER NOT NULL,
        severity TEXT NOT NULL,
        recorded_at TEXT NOT NULL,
        FOREIGN KEY (profile_id) REFERENCES profiles(id) ON DELETE CASCADE
      )
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS sensory_logs (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        profile_id INTEGER NOT NULL,
        test_type TEXT NOT NULL,
        result_value REAL NOT NULL,
        result_label TEXT NOT NULL DEFAULT '',
        recorded_at TEXT NOT NULL,
        FOREIGN KEY (profile_id) REFERENCES profiles(id) ON DELETE CASCADE
      )
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS blood_donations (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        profile_id INTEGER NOT NULL,
        donated_at TEXT NOT NULL,
        center TEXT NOT NULL DEFAULT '',
        note TEXT NOT NULL DEFAULT '',
        FOREIGN KEY (profile_id) REFERENCES profiles(id) ON DELETE CASCADE
      )
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS cycle_logs (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        profile_id INTEGER NOT NULL,
        date TEXT NOT NULL,
        flow TEXT NOT NULL DEFAULT 'Medium',
        symptoms_json TEXT NOT NULL DEFAULT '',
        note TEXT NOT NULL DEFAULT '',
        UNIQUE(profile_id, date),
        FOREIGN KEY (profile_id) REFERENCES profiles(id) ON DELETE CASCADE
      )
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS pregnancy_logs (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        profile_id INTEGER NOT NULL,
        log_type TEXT NOT NULL,
        value_int INTEGER NOT NULL DEFAULT 0,
        duration_sec INTEGER NOT NULL DEFAULT 0,
        recorded_at TEXT NOT NULL,
        note TEXT NOT NULL DEFAULT '',
        FOREIGN KEY (profile_id) REFERENCES profiles(id) ON DELETE CASCADE
      )
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS unlocked_badges (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        profile_id INTEGER NOT NULL,
        badge_id TEXT NOT NULL,
        unlocked_at TEXT NOT NULL,
        UNIQUE(profile_id, badge_id),
        FOREIGN KEY (profile_id) REFERENCES profiles(id) ON DELETE CASCADE
      )
    ''');
  }

  Future<void> _createTables(Database db) async {
    await db.execute('''
      CREATE TABLE profiles (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        relation TEXT NOT NULL,
        dob TEXT NOT NULL,
        gender TEXT NOT NULL,
        blood_group TEXT NOT NULL,
        height_cm REAL NOT NULL,
        weight_kg REAL NOT NULL,
        allergies TEXT NOT NULL DEFAULT '',
        emergency_contact TEXT NOT NULL DEFAULT '',
        active_mode TEXT NOT NULL DEFAULT 'standard',
        nickname TEXT NOT NULL DEFAULT '',
        bio TEXT NOT NULL DEFAULT '',
        activity_level TEXT NOT NULL DEFAULT 'Moderate',
        known_conditions TEXT NOT NULL DEFAULT '',
        emergency_name TEXT NOT NULL DEFAULT '',
        emergency_relation TEXT NOT NULL DEFAULT 'Family',
        show_ice INTEGER NOT NULL DEFAULT 1,
        avatar_color INTEGER NOT NULL DEFAULT 4279071880,
        avatar_icon TEXT NOT NULL DEFAULT 'person',
        photo_path TEXT NOT NULL DEFAULT ''
      )
    ''');

    await db.execute('''
      CREATE TABLE medicines (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        profile_id INTEGER NOT NULL,
        name TEXT NOT NULL,
        dosage TEXT NOT NULL,
        schedule_type TEXT NOT NULL DEFAULT 'daily',
        times_json TEXT NOT NULL DEFAULT '["08:00"]',
        stock_qty INTEGER NOT NULL DEFAULT 30,
        refill_threshold INTEGER NOT NULL DEFAULT 5,
        expiry_date TEXT NOT NULL DEFAULT '',
        photo_path TEXT NOT NULL DEFAULT '',
        instructions TEXT NOT NULL DEFAULT 'After meal',
        is_active INTEGER NOT NULL DEFAULT 1,
        FOREIGN KEY (profile_id) REFERENCES profiles(id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE medicine_logs (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        medicine_id INTEGER NOT NULL,
        scheduled_at TEXT NOT NULL,
        status TEXT NOT NULL,
        note TEXT NOT NULL DEFAULT '',
        FOREIGN KEY (medicine_id) REFERENCES medicines(id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE vitals_logs (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        profile_id INTEGER NOT NULL,
        type TEXT NOT NULL,
        value_primary REAL NOT NULL,
        value_secondary REAL DEFAULT 0,
        context_tag TEXT NOT NULL DEFAULT '',
        recorded_at TEXT NOT NULL,
        note TEXT NOT NULL DEFAULT '',
        FOREIGN KEY (profile_id) REFERENCES profiles(id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE daily_wellness (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        profile_id INTEGER NOT NULL,
        date TEXT NOT NULL,
        water_ml INTEGER NOT NULL DEFAULT 0,
        water_target_ml INTEGER NOT NULL DEFAULT ${AppConstants.defaultWaterTargetMl},
        steps INTEGER NOT NULL DEFAULT 0,
        sleep_hours REAL NOT NULL DEFAULT 0,
        mood_score INTEGER NOT NULL DEFAULT 3,
        UNIQUE(profile_id, date),
        FOREIGN KEY (profile_id) REFERENCES profiles(id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE water_logs (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        profile_id INTEGER NOT NULL,
        amount_ml INTEGER NOT NULL,
        drink_type TEXT NOT NULL DEFAULT 'Water',
        recorded_at TEXT NOT NULL,
        FOREIGN KEY (profile_id) REFERENCES profiles(id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE symptom_logs (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        profile_id INTEGER NOT NULL,
        symptom_name TEXT NOT NULL,
        body_part TEXT NOT NULL DEFAULT 'General',
        severity INTEGER NOT NULL DEFAULT 3,
        pain_type TEXT NOT NULL DEFAULT 'Dull',
        recorded_at TEXT NOT NULL,
        note TEXT NOT NULL DEFAULT '',
        FOREIGN KEY (profile_id) REFERENCES profiles(id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE health_expenses (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        profile_id INTEGER NOT NULL,
        category TEXT NOT NULL,
        amount REAL NOT NULL,
        description TEXT NOT NULL DEFAULT '',
        date TEXT NOT NULL,
        FOREIGN KEY (profile_id) REFERENCES profiles(id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE offline_lab_dictionary (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        code TEXT NOT NULL UNIQUE,
        name_en TEXT NOT NULL,
        name_bn TEXT NOT NULL,
        normal_min REAL NOT NULL,
        normal_max REAL NOT NULL,
        unit TEXT NOT NULL,
        purpose_bn TEXT NOT NULL,
        high_cause_bn TEXT NOT NULL,
        low_cause_bn TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE custom_foods (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name_en TEXT NOT NULL,
        name_bn TEXT NOT NULL DEFAULT '',
        category TEXT NOT NULL DEFAULT 'Custom',
        serving_label TEXT NOT NULL DEFAULT '1 serving',
        serving_grams REAL NOT NULL DEFAULT 100.0,
        calories INTEGER NOT NULL,
        carbs_g REAL NOT NULL DEFAULT 0.0,
        protein_g REAL NOT NULL DEFAULT 0.0,
        fat_g REAL NOT NULL DEFAULT 0.0,
        fiber_g REAL NOT NULL DEFAULT 0.0,
        sodium_mg INTEGER NOT NULL DEFAULT 0,
        gi INTEGER NOT NULL DEFAULT 0,
        note TEXT NOT NULL DEFAULT '',
        is_favorite INTEGER NOT NULL DEFAULT 0,
        created_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE food_logs (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        profile_id INTEGER NOT NULL,
        food_name TEXT NOT NULL,
        meal_type TEXT NOT NULL DEFAULT 'Lunch',
        calories INTEGER NOT NULL,
        carbs_g REAL NOT NULL DEFAULT 0.0,
        protein_g REAL NOT NULL DEFAULT 0.0,
        fat_g REAL NOT NULL DEFAULT 0.0,
        portion_label TEXT NOT NULL DEFAULT '1 serving',
        recorded_at TEXT NOT NULL,
        FOREIGN KEY (profile_id) REFERENCES profiles(id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE daily_routines (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        profile_id INTEGER NOT NULL,
        title TEXT NOT NULL,
        time_of_day TEXT NOT NULL DEFAULT 'Morning',
        done_date TEXT NOT NULL DEFAULT '',
        streak INTEGER NOT NULL DEFAULT 0,
        FOREIGN KEY (profile_id) REFERENCES profiles(id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE mood_journal_logs (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        profile_id INTEGER NOT NULL,
        date TEXT NOT NULL,
        mood TEXT NOT NULL DEFAULT 'Good',
        triggers_json TEXT NOT NULL DEFAULT '',
        note TEXT NOT NULL DEFAULT '',
        gratitude TEXT NOT NULL DEFAULT '',
        UNIQUE(profile_id, date),
        FOREIGN KEY (profile_id) REFERENCES profiles(id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE quit_trackers (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        profile_id INTEGER NOT NULL,
        habit_name TEXT NOT NULL,
        quit_at TEXT NOT NULL,
        daily_cost REAL NOT NULL DEFAULT 0.0,
        currency TEXT NOT NULL DEFAULT '৳',
        FOREIGN KEY (profile_id) REFERENCES profiles(id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE caffeine_logs (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        profile_id INTEGER NOT NULL,
        drink_name TEXT NOT NULL,
        mg INTEGER NOT NULL,
        recorded_at TEXT NOT NULL,
        FOREIGN KEY (profile_id) REFERENCES profiles(id) ON DELETE CASCADE
      )
    ''');

    await _upgradeToV6(db);

    await db.execute('CREATE INDEX idx_vitals_profile_type ON vitals_logs(profile_id, type, recorded_at)');
    await db.execute('CREATE INDEX idx_meds_profile ON medicines(profile_id, is_active)');
    await db.execute('CREATE INDEX idx_symptoms_profile ON symptom_logs(profile_id, recorded_at)');
    await db.execute('CREATE INDEX idx_water_logs_profile ON water_logs(profile_id, recorded_at)');
    await db.execute('CREATE INDEX idx_food_logs_profile ON food_logs(profile_id, recorded_at)');
  }

  Future<void> _seedInitialData(Database db) async {
    final profileId = await db.insert('profiles', {
      'name': 'Jubayer',
      'relation': 'Self',
      'dob': '1995-01-01',
      'gender': 'Male',
      'blood_group': 'O+',
      'height_cm': 170.0,
      'weight_kg': 68.0,
      'allergies': 'None',
      'emergency_contact': '+880 1700-000000',
      'active_mode': 'standard',
      'nickname': 'Jubayer',
      'bio': 'Stay hydrated, active & consistent',
      'activity_level': 'Moderate',
      'known_conditions': '',
      'emergency_name': 'Family Contact',
      'emergency_relation': 'Parent',
      'show_ice': 1,
    });

    final today = DateTime.now().toIso8601String().substring(0, 10);
    await db.insert('daily_wellness', {
      'profile_id': profileId,
      'date': today,
      'water_ml': 1250,
      'water_target_ml': AppConstants.defaultWaterTargetMl,
      'steps': 4200,
      'sleep_hours': 7.0,
      'mood_score': 4,
    });

    await db.insert('water_logs', {
      'profile_id': profileId,
      'amount_ml': 500,
      'drink_type': 'Water',
      'recorded_at': DateTime.now().subtract(const Duration(hours: 3)).toIso8601String(),
    });
    await db.insert('water_logs', {
      'profile_id': profileId,
      'amount_ml': 750,
      'drink_type': 'Water',
      'recorded_at': DateTime.now().subtract(const Duration(hours: 1)).toIso8601String(),
    });

    await db.insert('medicines', {
      'profile_id': profileId,
      'name': 'Vitamin D3 2000 IU',
      'dosage': '1 Capsule',
      'schedule_type': 'daily',
      'times_json': '["09:00"]',
      'stock_qty': 14,
      'refill_threshold': 5,
      'expiry_date': '2027-12-31',
      'instructions': 'After breakfast',
      'is_active': 1,
    });

    final now = DateTime.now();
    await db.insert('vitals_logs', {
      'profile_id': profileId,
      'type': 'bp',
      'value_primary': 118.0,
      'value_secondary': 78.0,
      'context_tag': 'left_arm',
      'recorded_at': now.subtract(const Duration(days: 2)).toIso8601String(),
      'note': 'Morning check',
    });
    await db.insert('vitals_logs', {
      'profile_id': profileId,
      'type': 'bp',
      'value_primary': 122.0,
      'value_secondary': 80.0,
      'context_tag': 'left_arm',
      'recorded_at': now.subtract(const Duration(days: 1)).toIso8601String(),
      'note': 'Evening check',
    });
    await db.insert('vitals_logs', {
      'profile_id': profileId,
      'type': 'sugar',
      'value_primary': 5.3,
      'value_secondary': 0.0,
      'context_tag': 'fasting',
      'recorded_at': now.subtract(const Duration(days: 1)).toIso8601String(),
      'note': 'Fasting check',
    });

    for (final item in SeedData.labDictionary) {
      await db.insert(
        'offline_lab_dictionary',
        item,
        conflictAlgorithm: ConflictAlgorithm.ignore,
      );
    }

    final defaultRoutines = [
      ('Morning Water (1 Glass)', 'Morning'),
      ('Sunlight 10 Minutes', 'Morning'),
      ('Brush Teeth (AM)', 'Morning'),
      ('Desk Stretch (5 Min)', 'Daytime'),
      ('Brush Teeth (PM)', 'Night'),
    ];
    for (final r in defaultRoutines) {
      await db.insert('daily_routines', {
        'profile_id': profileId,
        'title': r.$1,
        'time_of_day': r.$2,
        'done_date': '',
        'streak': 0,
      });
    }
  }

  // ---------------- Profiles ----------------
  Future<List<Map<String, dynamic>>> getProfiles() async {
    final db = await database;
    return db.query('profiles', orderBy: 'id ASC');
  }

  Future<int> insertProfile(Map<String, dynamic> data) async {
    final db = await database;
    return db.insert('profiles', data);
  }

  Future<void> updateProfile(int id, Map<String, dynamic> data) async {
    final db = await database;
    await db.update('profiles', data, where: 'id = ?', whereArgs: [id]);
  }

  Future<void> deleteProfile(int id) async {
    final db = await database;
    await db.delete('profiles', where: 'id = ?', whereArgs: [id]);
  }

  // ---------------- Daily Wellness & Hydration Logs ----------------
  Future<Map<String, dynamic>> getOrCreateTodayWellness(int profileId) async {
    final db = await database;
    final today = DateTime.now().toIso8601String().substring(0, 10);
    final rows = await db.query(
      'daily_wellness',
      where: 'profile_id = ? AND date = ?',
      whereArgs: [profileId, today],
    );
    if (rows.isNotEmpty) return rows.first;

    final id = await db.insert('daily_wellness', {
      'profile_id': profileId,
      'date': today,
      'water_ml': 0,
      'water_target_ml': AppConstants.defaultWaterTargetMl,
      'steps': 0,
      'sleep_hours': 0.0,
      'mood_score': 3,
    });
    final created = await db.query('daily_wellness', where: 'id = ?', whereArgs: [id]);
    return created.first;
  }

  Future<void> addWater(
    int profileId,
    int deltaMl, {
    String drinkType = 'Water',
  }) async {
    final db = await database;
    final row = await getOrCreateTodayWellness(profileId);
    final current = (row['water_ml'] as int?) ?? 0;
    final updated = (current + deltaMl).clamp(0, 15000);
    await db.update(
      'daily_wellness',
      {'water_ml': updated},
      where: 'id = ?',
      whereArgs: [row['id']],
    );
    if (deltaMl > 0) {
      await db.insert('water_logs', {
        'profile_id': profileId,
        'amount_ml': deltaMl,
        'drink_type': drinkType,
        'recorded_at': DateTime.now().toIso8601String(),
      });
    }
  }

  Future<List<Map<String, dynamic>>> getTodayWaterLogs(int profileId) async {
    final db = await database;
    final today = DateTime.now().toIso8601String().substring(0, 10);
    return db.query(
      'water_logs',
      where: 'profile_id = ? AND recorded_at LIKE ?',
      whereArgs: [profileId, '$today%'],
      orderBy: 'recorded_at DESC',
    );
  }

  Future<void> deleteWaterLog(int logId, int profileId, int amountMl) async {
    final db = await database;
    await db.delete('water_logs', where: 'id = ?', whereArgs: [logId]);
    final row = await getOrCreateTodayWellness(profileId);
    final current = (row['water_ml'] as int?) ?? 0;
    final updated = (current - amountMl).clamp(0, 15000);
    await db.update(
      'daily_wellness',
      {'water_ml': updated},
      where: 'id = ?',
      whereArgs: [row['id']],
    );
  }

  Future<void> updateTodayWellness(int profileId, Map<String, dynamic> values) async {
    final db = await database;
    final row = await getOrCreateTodayWellness(profileId);
    await db.update('daily_wellness', values, where: 'id = ?', whereArgs: [row['id']]);
  }

  Future<List<Map<String, dynamic>>> getRecentWellness(int profileId, {int days = 7}) async {
    final db = await database;
    return db.query(
      'daily_wellness',
      where: 'profile_id = ?',
      whereArgs: [profileId],
      orderBy: 'date DESC',
      limit: days,
    );
  }

  // ---------------- Medicines & Smart Stock Engine ----------------
  Future<List<Map<String, dynamic>>> getMedicines(int profileId) async {
    final db = await database;
    return db.query(
      'medicines',
      where: 'profile_id = ? AND is_active = 1',
      whereArgs: [profileId],
      orderBy: 'id DESC',
    );
  }

  Future<int> insertMedicine(Map<String, dynamic> data) async {
    final db = await database;
    return db.insert('medicines', data);
  }

  Future<void> deleteMedicine(int medicineId) async {
    final db = await database;
    await db.update('medicines', {'is_active': 0}, where: 'id = ?', whereArgs: [medicineId]);
  }

  Future<void> refillMedicine(int medicineId, int addQty) async {
    final db = await database;
    await db.rawUpdate(
      'UPDATE medicines SET stock_qty = stock_qty + ? WHERE id = ?',
      [addQty, medicineId],
    );
  }

  Future<Map<String, int>> markMedicineTaken(int medicineId, {String note = ''}) async {
    final db = await database;
    return db.transaction((txn) async {
      await txn.insert('medicine_logs', {
        'medicine_id': medicineId,
        'scheduled_at': DateTime.now().toIso8601String(),
        'status': 'taken',
        'note': note,
      });

      final rows = await txn.query('medicines', where: 'id = ?', whereArgs: [medicineId]);
      if (rows.isEmpty) return {'stock_qty': 0, 'refill_threshold': 0};

      final currentStock = (rows.first['stock_qty'] as int?) ?? 0;
      final threshold = (rows.first['refill_threshold'] as int?) ?? 5;
      final newStock = (currentStock - 1).clamp(0, 99999);

      await txn.update(
        'medicines',
        {'stock_qty': newStock},
        where: 'id = ?',
        whereArgs: [medicineId],
      );
      return {'stock_qty': newStock, 'refill_threshold': threshold};
    });
  }

  /// Counts distinct active medications taken today for the active profile.
  Future<int> getTodayTakenMedsCount(int profileId) async {
    final db = await database;
    final today = DateTime.now().toIso8601String().substring(0, 10);
    final res = await db.rawQuery('''
      SELECT COUNT(DISTINCT ml.medicine_id) as cnt FROM medicine_logs ml
      INNER JOIN medicines m ON m.id = ml.medicine_id
      WHERE m.profile_id = ? AND m.is_active = 1 AND ml.status = 'taken' AND ml.scheduled_at LIKE ?
    ''', [profileId, '$today%']);
    return Sqflite.firstIntValue(res) ?? 0;
  }

  Future<List<Map<String, dynamic>>> getMedicineLogsForProfile(int profileId, {int limit = 50}) async {
    final db = await database;
    return db.rawQuery('''
      SELECT ml.*, m.name as medicine_name FROM medicine_logs ml
      INNER JOIN medicines m ON m.id = ml.medicine_id
      WHERE m.profile_id = ? AND m.is_active = 1
      ORDER BY ml.scheduled_at DESC
      LIMIT ?
    ''', [profileId, limit]);
  }

  // ---------------- Vitals Logs ----------------
  Future<int> insertVital(Map<String, dynamic> data) async {
    final db = await database;
    return db.insert('vitals_logs', data);
  }

  Future<List<Map<String, dynamic>>> getVitals(int profileId, {String? type, int limit = 30}) async {
    final db = await database;
    if (type != null) {
      return db.query(
        'vitals_logs',
        where: 'profile_id = ? AND type = ?',
        whereArgs: [profileId, type],
        orderBy: 'recorded_at DESC',
        limit: limit,
      );
    }
    return db.query(
      'vitals_logs',
      where: 'profile_id = ?',
      whereArgs: [profileId],
      orderBy: 'recorded_at DESC',
      limit: limit,
    );
  }

  // ---------------- Symptom Logs ----------------
  Future<int> insertSymptom(Map<String, dynamic> data) async {
    final db = await database;
    return db.insert('symptom_logs', data);
  }

  Future<List<Map<String, dynamic>>> getSymptoms(int profileId, {int limit = 30}) async {
    final db = await database;
    return db.query(
      'symptom_logs',
      where: 'profile_id = ?',
      whereArgs: [profileId],
      orderBy: 'recorded_at DESC',
      limit: limit,
    );
  }

  // ---------------- Lab Dictionary ----------------
  Future<List<Map<String, dynamic>>> searchLabDictionary(String query) async {
    final db = await database;
    if (query.trim().isEmpty) {
      return db.query('offline_lab_dictionary', orderBy: 'name_en ASC');
    }
    final q = '%${query.trim()}%';
    return db.query(
      'offline_lab_dictionary',
      where: 'name_en LIKE ? OR name_bn LIKE ? OR code LIKE ?',
      whereArgs: [q, q, q],
      orderBy: 'name_en ASC',
    );
  }

  // ---------------- Expenses ----------------
  Future<int> insertExpense(Map<String, dynamic> data) async {
    final db = await database;
    return db.insert('health_expenses', data);
  }

  Future<List<Map<String, dynamic>>> getExpenses(int profileId) async {
    final db = await database;
    return db.query(
      'health_expenses',
      where: 'profile_id = ?',
      whereArgs: [profileId],
      orderBy: 'date DESC',
    );
  }

  // ---------------- Custom Foods & Food Logs ----------------
  Future<List<Map<String, dynamic>>> getCustomFoods() async {
    final db = await database;
    return db.query('custom_foods', orderBy: 'id DESC');
  }

  Future<int> insertCustomFood(Map<String, dynamic> data) async {
    final db = await database;
    return db.insert('custom_foods', data);
  }

  Future<void> updateCustomFood(int id, Map<String, dynamic> data) async {
    final db = await database;
    await db.update('custom_foods', data, where: 'id = ?', whereArgs: [id]);
  }

  Future<void> deleteCustomFood(int id) async {
    final db = await database;
    await db.delete('custom_foods', where: 'id = ?', whereArgs: [id]);
  }

  Future<List<Map<String, dynamic>>> getTodayFoodLogs(int profileId) async {
    final db = await database;
    final today = DateTime.now().toIso8601String().substring(0, 10);
    return db.query(
      'food_logs',
      where: 'profile_id = ? AND recorded_at LIKE ?',
      whereArgs: [profileId, '$today%'],
      orderBy: 'recorded_at DESC',
    );
  }

  Future<int> insertFoodLog(Map<String, dynamic> data) async {
    final db = await database;
    return db.insert('food_logs', data);
  }

  Future<void> deleteFoodLog(int id) async {
    final db = await database;
    await db.delete('food_logs', where: 'id = ?', whereArgs: [id]);
  }

  // ---------------- Daily Routines, Mood/Journal, Quit & Caffeine ----------------
  Future<List<Map<String, dynamic>>> getDailyRoutines(int profileId) async {
    final db = await database;
    final rows = await db.query(
      'daily_routines',
      where: 'profile_id = ?',
      whereArgs: [profileId],
      orderBy: 'id ASC',
    );
    if (rows.isEmpty) {
      final defaults = [
        ('Morning Water (1 Glass)', 'Morning'),
        ('Sunlight 10 Minutes', 'Morning'),
        ('Brush Teeth (AM)', 'Morning'),
        ('Desk Stretch (5 Min)', 'Daytime'),
        ('Brush Teeth (PM)', 'Night'),
      ];
      for (final r in defaults) {
        await db.insert('daily_routines', {
          'profile_id': profileId,
          'title': r.$1,
          'time_of_day': r.$2,
          'done_date': '',
          'streak': 0,
        });
      }
      return db.query(
        'daily_routines',
        where: 'profile_id = ?',
        whereArgs: [profileId],
        orderBy: 'id ASC',
      );
    }
    return rows;
  }

  Future<int> insertDailyRoutine(Map<String, dynamic> data) async {
    final db = await database;
    return db.insert('daily_routines', data);
  }

  Future<void> toggleDailyRoutine(int id, bool markDone, int currentStreak) async {
    final db = await database;
    final today = DateTime.now().toIso8601String().substring(0, 10);
    await db.update(
      'daily_routines',
      {
        'done_date': markDone ? today : '',
        'streak': markDone ? (currentStreak + 1) : (currentStreak - 1).clamp(0, 9999),
      },
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> deleteDailyRoutine(int id) async {
    final db = await database;
    await db.delete('daily_routines', where: 'id = ?', whereArgs: [id]);
  }

  Future<List<Map<String, dynamic>>> getMoodJournalLogs(int profileId) async {
    final db = await database;
    return db.query(
      'mood_journal_logs',
      where: 'profile_id = ?',
      whereArgs: [profileId],
      orderBy: 'date DESC',
      limit: 35,
    );
  }

  Future<void> upsertMoodJournal(int profileId, String date, Map<String, dynamic> values) async {
    final db = await database;
    final existing = await db.query(
      'mood_journal_logs',
      where: 'profile_id = ? AND date = ?',
      whereArgs: [profileId, date],
    );
    if (existing.isEmpty) {
      await db.insert('mood_journal_logs', {
        'profile_id': profileId,
        'date': date,
        ...values,
      });
    } else {
      await db.update(
        'mood_journal_logs',
        values,
        where: 'id = ?',
        whereArgs: [existing.first['id']],
      );
    }
  }

  Future<List<Map<String, dynamic>>> getQuitTrackers(int profileId) async {
    final db = await database;
    return db.query(
      'quit_trackers',
      where: 'profile_id = ?',
      whereArgs: [profileId],
      orderBy: 'id DESC',
    );
  }

  Future<int> insertQuitTracker(Map<String, dynamic> data) async {
    final db = await database;
    return db.insert('quit_trackers', data);
  }

  Future<void> resetQuitTracker(int id) async {
    final db = await database;
    await db.update(
      'quit_trackers',
      {'quit_at': DateTime.now().toIso8601String()},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> deleteQuitTracker(int id) async {
    final db = await database;
    await db.delete('quit_trackers', where: 'id = ?', whereArgs: [id]);
  }

  Future<List<Map<String, dynamic>>> getTodayCaffeineLogs(int profileId) async {
    final db = await database;
    final today = DateTime.now().toIso8601String().substring(0, 10);
    return db.query(
      'caffeine_logs',
      where: 'profile_id = ? AND recorded_at LIKE ?',
      whereArgs: [profileId, '$today%'],
      orderBy: 'recorded_at DESC',
    );
  }

  Future<int> insertCaffeineLog(Map<String, dynamic> data) async {
    final db = await database;
    return db.insert('caffeine_logs', data);
  }

  Future<void> deleteCaffeineLog(int id) async {
    final db = await database;
    await db.delete('caffeine_logs', where: 'id = ?', whereArgs: [id]);
  }

  // ---------------- V6 Clinical, Sensory, Donation, Women's & Badges ----------------
  Future<List<Map<String, dynamic>>> getMedicineBox(int profileId) async {
    final db = await database;
    return db.query('medicine_box',
        where: 'profile_id = ?', whereArgs: [profileId], orderBy: 'expiry_date ASC');
  }

  Future<int> insertMedicineBoxItem(Map<String, dynamic> data) async {
    final db = await database;
    return db.insert('medicine_box', data);
  }

  Future<void> updateMedicineBoxQty(int id, int qty) async {
    final db = await database;
    await db.update('medicine_box', {'qty': qty}, where: 'id = ?', whereArgs: [id]);
  }

  Future<void> deleteMedicineBoxItem(int id) async {
    final db = await database;
    await db.delete('medicine_box', where: 'id = ?', whereArgs: [id]);
  }

  Future<List<Map<String, dynamic>>> getAppointments(int profileId) async {
    final db = await database;
    return db.query('appointments',
        where: 'profile_id = ?', whereArgs: [profileId], orderBy: 'visit_at ASC');
  }

  Future<int> insertAppointment(Map<String, dynamic> data) async {
    final db = await database;
    return db.insert('appointments', data);
  }

  Future<void> updateAppointment(int id, Map<String, dynamic> data) async {
    final db = await database;
    await db.update('appointments', data, where: 'id = ?', whereArgs: [id]);
  }

  Future<void> deleteAppointment(int id) async {
    final db = await database;
    await db.delete('appointments', where: 'id = ?', whereArgs: [id]);
  }

  Future<List<Map<String, dynamic>>> getVaccinations(int profileId) async {
    final db = await database;
    return db.query('vaccinations',
        where: 'profile_id = ?', whereArgs: [profileId], orderBy: 'id DESC');
  }

  Future<int> insertVaccination(Map<String, dynamic> data) async {
    final db = await database;
    return db.insert('vaccinations', data);
  }

  Future<void> updateVaccinationStatus(int id, String status, String completedDate) async {
    final db = await database;
    await db.update(
      'vaccinations',
      {'status': status, 'completed_date': completedDate},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> deleteVaccination(int id) async {
    final db = await database;
    await db.delete('vaccinations', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> deleteExpense(int id) async {
    final db = await database;
    await db.delete('health_expenses', where: 'id = ?', whereArgs: [id]);
  }

  Future<List<Map<String, dynamic>>> getScreenerLogs(int profileId) async {
    final db = await database;
    return db.query('screener_logs',
        where: 'profile_id = ?', whereArgs: [profileId], orderBy: 'recorded_at DESC');
  }

  Future<int> insertScreenerLog(Map<String, dynamic> data) async {
    final db = await database;
    return db.insert('screener_logs', data);
  }

  Future<List<Map<String, dynamic>>> getSensoryLogs(int profileId) async {
    final db = await database;
    return db.query('sensory_logs',
        where: 'profile_id = ?', whereArgs: [profileId], orderBy: 'recorded_at DESC');
  }

  Future<int> insertSensoryLog(Map<String, dynamic> data) async {
    final db = await database;
    return db.insert('sensory_logs', data);
  }

  Future<List<Map<String, dynamic>>> getBloodDonations(int profileId) async {
    final db = await database;
    return db.query('blood_donations',
        where: 'profile_id = ?', whereArgs: [profileId], orderBy: 'donated_at DESC');
  }

  Future<int> insertBloodDonation(Map<String, dynamic> data) async {
    final db = await database;
    return db.insert('blood_donations', data);
  }

  Future<void> deleteBloodDonation(int id) async {
    final db = await database;
    await db.delete('blood_donations', where: 'id = ?', whereArgs: [id]);
  }

  Future<List<Map<String, dynamic>>> getCycleLogs(int profileId) async {
    final db = await database;
    return db.query('cycle_logs',
        where: 'profile_id = ?', whereArgs: [profileId], orderBy: 'date DESC');
  }

  Future<void> upsertCycleLog(int profileId, String date, Map<String, dynamic> data) async {
    final db = await database;
    final existing = await db.query('cycle_logs',
        where: 'profile_id = ? AND date = ?', whereArgs: [profileId, date]);
    if (existing.isEmpty) {
      await db.insert('cycle_logs', {'profile_id': profileId, 'date': date, ...data});
    } else {
      await db.update('cycle_logs', data,
          where: 'id = ?', whereArgs: [existing.first['id']]);
    }
  }

  Future<void> deleteCycleLog(int id) async {
    final db = await database;
    await db.delete('cycle_logs', where: 'id = ?', whereArgs: [id]);
  }

  Future<List<Map<String, dynamic>>> getPregnancyLogs(int profileId, {String? logType}) async {
    final db = await database;
    if (logType != null) {
      return db.query('pregnancy_logs',
          where: 'profile_id = ? AND log_type = ?',
          whereArgs: [profileId, logType],
          orderBy: 'recorded_at DESC');
    }
    return db.query('pregnancy_logs',
        where: 'profile_id = ?', whereArgs: [profileId], orderBy: 'recorded_at DESC');
  }

  Future<int> insertPregnancyLog(Map<String, dynamic> data) async {
    final db = await database;
    return db.insert('pregnancy_logs', data);
  }

  Future<void> deletePregnancyLog(int id) async {
    final db = await database;
    await db.delete('pregnancy_logs', where: 'id = ?', whereArgs: [id]);
  }

  Future<List<Map<String, dynamic>>> getUnlockedBadges(int profileId) async {
    final db = await database;
    return db.query('unlocked_badges',
        where: 'profile_id = ?', whereArgs: [profileId], orderBy: 'unlocked_at DESC');
  }

  Future<void> unlockBadge(int profileId, String badgeId) async {
    final db = await database;
    await db.insert(
      'unlocked_badges',
      {
        'profile_id': profileId,
        'badge_id': badgeId,
        'unlocked_at': DateTime.now().toIso8601String(),
      },
      conflictAlgorithm: ConflictAlgorithm.ignore,
    );
  }

  Future<void> deleteSymptom(int id) async {
    final db = await database;
    await db.delete('symptom_logs', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> deleteVital(int id) async {
    final db = await database;
    await db.delete('vitals_logs', where: 'id = ?', whereArgs: [id]);
  }

  // ---------------- Backup, Storage Summary & Reset ----------------
  Future<Map<String, int>> getStorageSummary() async {
    final db = await database;
    final profiles = Sqflite.firstIntValue(await db.rawQuery('SELECT COUNT(*) FROM profiles')) ?? 0;
    final meds = Sqflite.firstIntValue(await db.rawQuery('SELECT COUNT(*) FROM medicines WHERE is_active = 1')) ?? 0;
    final doseLogs = Sqflite.firstIntValue(await db.rawQuery('SELECT COUNT(*) FROM medicine_logs')) ?? 0;
    final vitals = Sqflite.firstIntValue(await db.rawQuery('SELECT COUNT(*) FROM vitals_logs')) ?? 0;
    final water = Sqflite.firstIntValue(await db.rawQuery('SELECT COUNT(*) FROM water_logs')) ?? 0;
    final wellness = Sqflite.firstIntValue(await db.rawQuery('SELECT COUNT(*) FROM daily_wellness')) ?? 0;
    final symptoms = Sqflite.firstIntValue(await db.rawQuery('SELECT COUNT(*) FROM symptom_logs')) ?? 0;
    final customFoods = Sqflite.firstIntValue(await db.rawQuery('SELECT COUNT(*) FROM custom_foods')) ?? 0;
    final foodLogs = Sqflite.firstIntValue(await db.rawQuery('SELECT COUNT(*) FROM food_logs')) ?? 0;
    final routines = Sqflite.firstIntValue(await db.rawQuery('SELECT COUNT(*) FROM daily_routines')) ?? 0;
    final moods = Sqflite.firstIntValue(await db.rawQuery('SELECT COUNT(*) FROM mood_journal_logs')) ?? 0;
    final quits = Sqflite.firstIntValue(await db.rawQuery('SELECT COUNT(*) FROM quit_trackers')) ?? 0;
    final caffeine = Sqflite.firstIntValue(await db.rawQuery('SELECT COUNT(*) FROM caffeine_logs')) ?? 0;
    final appointments = Sqflite.firstIntValue(await db.rawQuery('SELECT COUNT(*) FROM appointments')) ?? 0;
    final vaccines = Sqflite.firstIntValue(await db.rawQuery('SELECT COUNT(*) FROM vaccinations')) ?? 0;
    final expenses = Sqflite.firstIntValue(await db.rawQuery('SELECT COUNT(*) FROM health_expenses')) ?? 0;
    final medBox = Sqflite.firstIntValue(await db.rawQuery('SELECT COUNT(*) FROM medicine_box')) ?? 0;
    final screeners = Sqflite.firstIntValue(await db.rawQuery('SELECT COUNT(*) FROM screener_logs')) ?? 0;
    final donations = Sqflite.firstIntValue(await db.rawQuery('SELECT COUNT(*) FROM blood_donations')) ?? 0;
    final cycle = Sqflite.firstIntValue(await db.rawQuery('SELECT COUNT(*) FROM cycle_logs')) ?? 0;
    return {
      'profiles': profiles,
      'meds': meds,
      'dose_logs': doseLogs,
      'vitals': vitals,
      'water': water,
      'wellness': wellness,
      'symptoms': symptoms,
      'custom_foods': customFoods,
      'food_logs': foodLogs,
      'routines': routines,
      'moods': moods,
      'quits': quits,
      'caffeine': caffeine,
      'appointments': appointments,
      'vaccines': vaccines,
      'expenses': expenses,
      'med_box': medBox,
      'screeners': screeners,
      'donations': donations,
      'cycle': cycle,
    };
  }

  Future<String> exportAllDataJson() async {
    final db = await database;
    final payload = {
      'version': 6,
      'exported_at': DateTime.now().toIso8601String(),
      'profiles': await db.query('profiles'),
      'medicines': await db.query('medicines'),
      'medicine_logs': await db.query('medicine_logs'),
      'vitals_logs': await db.query('vitals_logs'),
      'daily_wellness': await db.query('daily_wellness'),
      'water_logs': await db.query('water_logs'),
      'symptom_logs': await db.query('symptom_logs'),
      'custom_foods': await db.query('custom_foods'),
      'food_logs': await db.query('food_logs'),
      'medicine_box': await db.query('medicine_box'),
      'appointments': await db.query('appointments'),
      'vaccinations': await db.query('vaccinations'),
      'health_expenses': await db.query('health_expenses'),
      'screener_logs': await db.query('screener_logs'),
      'sensory_logs': await db.query('sensory_logs'),
      'blood_donations': await db.query('blood_donations'),
      'cycle_logs': await db.query('cycle_logs'),
      'pregnancy_logs': await db.query('pregnancy_logs'),
      'unlocked_badges': await db.query('unlocked_badges'),
    };
    return const JsonEncoder.withIndent('  ').convert(payload);
  }

  Future<Map<String, int>> restoreFromJson(String jsonStr) async {
    final decoded = jsonDecode(jsonStr);
    if (decoded is! Map<String, dynamic> || !decoded.containsKey('profiles')) {
      throw const FormatException('Invalid CarePulse backup JSON format.');
    }

    final db = await database;
    final profiles = (decoded['profiles'] as List? ?? []).cast<Map<String, dynamic>>();
    final meds = (decoded['medicines'] as List? ?? []).cast<Map<String, dynamic>>();
    final medLogs = (decoded['medicine_logs'] as List? ?? []).cast<Map<String, dynamic>>();
    final vitals = (decoded['vitals_logs'] as List? ?? []).cast<Map<String, dynamic>>();
    final wellness = (decoded['daily_wellness'] as List? ?? []).cast<Map<String, dynamic>>();
    final water = (decoded['water_logs'] as List? ?? []).cast<Map<String, dynamic>>();
    final symptoms = (decoded['symptom_logs'] as List? ?? []).cast<Map<String, dynamic>>();
    final customFoods = (decoded['custom_foods'] as List? ?? []).cast<Map<String, dynamic>>();
    final foodLogs = (decoded['food_logs'] as List? ?? []).cast<Map<String, dynamic>>();

    await db.transaction((txn) async {
      await txn.delete('medicine_logs');
      await txn.delete('medicines');
      await txn.delete('vitals_logs');
      await txn.delete('water_logs');
      await txn.delete('symptom_logs');
      await txn.delete('daily_wellness');
      await txn.delete('food_logs');
      await txn.delete('custom_foods');
      await txn.delete('daily_routines');
      await txn.delete('mood_journal_logs');
      await txn.delete('quit_trackers');
      await txn.delete('caffeine_logs');
      await txn.delete('medicine_box');
      await txn.delete('appointments');
      await txn.delete('vaccinations');
      await txn.delete('screener_logs');
      await txn.delete('sensory_logs');
      await txn.delete('blood_donations');
      await txn.delete('cycle_logs');
      await txn.delete('pregnancy_logs');
      await txn.delete('unlocked_badges');
      await txn.delete('profiles');

      for (final row in profiles) {
        await txn.insert('profiles', row, conflictAlgorithm: ConflictAlgorithm.replace);
      }
      for (final row in meds) {
        await txn.insert('medicines', row, conflictAlgorithm: ConflictAlgorithm.replace);
      }
      for (final row in medLogs) {
        await txn.insert('medicine_logs', row, conflictAlgorithm: ConflictAlgorithm.replace);
      }
      for (final row in vitals) {
        await txn.insert('vitals_logs', row, conflictAlgorithm: ConflictAlgorithm.replace);
      }
      for (final row in wellness) {
        await txn.insert('daily_wellness', row, conflictAlgorithm: ConflictAlgorithm.replace);
      }
      for (final row in water) {
        await txn.insert('water_logs', row, conflictAlgorithm: ConflictAlgorithm.replace);
      }
      for (final row in symptoms) {
        await txn.insert('symptom_logs', row, conflictAlgorithm: ConflictAlgorithm.replace);
      }
      for (final row in customFoods) {
        await txn.insert('custom_foods', row, conflictAlgorithm: ConflictAlgorithm.replace);
      }
      for (final row in foodLogs) {
        await txn.insert('food_logs', row, conflictAlgorithm: ConflictAlgorithm.replace);
      }
      for (final table in [
        'medicine_box',
        'appointments',
        'vaccinations',
        'health_expenses',
        'screener_logs',
        'sensory_logs',
        'blood_donations',
        'cycle_logs',
        'pregnancy_logs',
        'unlocked_badges',
      ]) {
        final rows = (decoded[table] as List? ?? []).cast<Map<String, dynamic>>();
        for (final row in rows) {
          await txn.insert(table, row, conflictAlgorithm: ConflictAlgorithm.replace);
        }
      }
    });

    return {
      'profiles': profiles.length,
      'meds': meds.length,
      'vitals': vitals.length,
      'water': water.length,
    };
  }

  Future<int> clearDemoDataDetailed(int profileId) async {
    final db = await database;
    int removed = 0;
    await db.transaction((txn) async {
      removed += await txn.delete('medicine_logs');
      removed += await txn.delete('medicines', where: 'profile_id = ?', whereArgs: [profileId]);
      removed += await txn.delete('vitals_logs', where: 'profile_id = ?', whereArgs: [profileId]);
      removed += await txn.delete('water_logs', where: 'profile_id = ?', whereArgs: [profileId]);
      removed += await txn.delete('symptom_logs', where: 'profile_id = ?', whereArgs: [profileId]);
      removed += await txn.delete('food_logs', where: 'profile_id = ?', whereArgs: [profileId]);
      await txn.update(
        'daily_wellness',
        {'water_ml': 0, 'steps': 0, 'sleep_hours': 0.0},
        where: 'profile_id = ?',
        whereArgs: [profileId],
      );
    });
    return removed;
  }

  Future<void> clearDemoData(int profileId) async {
    await clearDemoDataDetailed(profileId);
  }

  Future<void> resetAllAppData() async {
    final db = await database;
    await db.transaction((txn) async {
      await txn.delete('medicine_logs');
      await txn.delete('medicines');
      await txn.delete('vitals_logs');
      await txn.delete('water_logs');
      await txn.delete('symptom_logs');
      await txn.delete('daily_wellness');
      await txn.delete('health_expenses');
      await txn.delete('food_logs');
      await txn.delete('custom_foods');
      await txn.delete('daily_routines');
      await txn.delete('mood_journal_logs');
      await txn.delete('quit_trackers');
      await txn.delete('caffeine_logs');
      await txn.delete('medicine_box');
      await txn.delete('appointments');
      await txn.delete('vaccinations');
      await txn.delete('screener_logs');
      await txn.delete('sensory_logs');
      await txn.delete('blood_donations');
      await txn.delete('cycle_logs');
      await txn.delete('pregnancy_logs');
      await txn.delete('unlocked_badges');
      await txn.delete('profiles');
      await txn.delete('offline_lab_dictionary');
      await txn.rawDelete('DELETE FROM sqlite_sequence');
    });
    await _seedInitialData(db);
  }
}
