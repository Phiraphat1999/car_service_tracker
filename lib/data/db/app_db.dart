import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

class AppDb {
  AppDb._();
  static final AppDb instance = AppDb._();

  static const _dbName = 'car_service_tracker.db';
  static const _dbVersion = 7;

  Database? _db;

  Future<Database> get database async {
    final db = _db;
    if (db != null) return db;
    _db = await _open();
    return _db!;
  }

  Future<Database> _open() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, _dbName);

    return openDatabase(
      path,
      version: _dbVersion,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: (db, version) async {
        await _createV1(db);
        await _createV2(db);
        await _createServiceLogPhotos(db);
        await _createCarDocuments(db);
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await _createV2(db);
        }
        if (oldVersion < 3) {
          await db.execute(
            "ALTER TABLE cars ADD COLUMN carModelKey TEXT NOT NULL DEFAULT 'mazda2_diesel_2017';",
          );
        }
        if (oldVersion >= 2 && oldVersion < 4) {
          await _createFeedbackRequests(db);
        }
        if (oldVersion < 5) {
          await db.execute('ALTER TABLE cars ADD COLUMN photoPath TEXT;');
        }
        if (oldVersion < 6) {
          await db.execute('ALTER TABLE service_logs ADD COLUMN shopName TEXT;');
          await _createServiceLogPhotos(db);
        }
        if (oldVersion < 7) {
          await _createCarDocuments(db);
        }
      },
    );
  }

  Future<void> _createV1(Database db) async {
    await db.execute('''
      CREATE TABLE cars (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        plate TEXT NOT NULL,
        currentOdo INTEGER NOT NULL,
        carModelKey TEXT NOT NULL DEFAULT 'mazda2_diesel_2017',
        photoPath TEXT,
        createdAt TEXT NOT NULL
      );
    ''');
  }

  Future<void> _createV2(Database db) async {
    await db.execute('''
      CREATE TABLE service_templates (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        carModelKey TEXT NOT NULL,
        title TEXT NOT NULL,
        category TEXT NOT NULL,
        intervalKm INTEGER,
        intervalDays INTEGER,
        isDefault INTEGER NOT NULL DEFAULT 1
      );
    ''');

    await db.execute('''
      CREATE TABLE service_logs (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        carId INTEGER NOT NULL,
        templateId INTEGER NOT NULL,
        odoAtService INTEGER NOT NULL,
        dateAtService TEXT NOT NULL,
        cost REAL NOT NULL DEFAULT 0,
        shopName TEXT,
        note TEXT,
        FOREIGN KEY(carId) REFERENCES cars(id),
        FOREIGN KEY(templateId) REFERENCES service_templates(id)
      );
    ''');

    await db.execute('CREATE INDEX idx_logs_car_template ON service_logs(carId, templateId);');
    await _createFeedbackRequests(db);
  }

  Future<void> _createServiceLogPhotos(Database db) async {
    await db.execute('''
      CREATE TABLE service_log_photos (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        logId INTEGER NOT NULL,
        path TEXT NOT NULL,
        createdAt TEXT NOT NULL,
        FOREIGN KEY (logId) REFERENCES service_logs(id) ON DELETE CASCADE
      );
    ''');
  }

  Future<void> _createCarDocuments(Database db) async {
    await db.execute('''
      CREATE TABLE car_documents (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        carId INTEGER NOT NULL,
        type TEXT NOT NULL,
        expiryDate TEXT NOT NULL,
        note TEXT,
        createdAt TEXT NOT NULL,
        FOREIGN KEY (carId) REFERENCES cars(id) ON DELETE CASCADE
      );
    ''');
  }

  Future<void> _createFeedbackRequests(Database db) async {
    await db.execute('''
      CREATE TABLE feedback_requests (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        createdAt TEXT NOT NULL,
        type TEXT NOT NULL,
        message TEXT NOT NULL
      );
    ''');
  }
}
