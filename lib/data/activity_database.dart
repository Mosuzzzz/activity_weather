import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

/// version 1: activities
/// version 2: + weather_cache (Week 7 Act 4)
const activityDatabaseVersion = 2;

Future<Database> openActivityDatabase() async {
  final dbPath = p.join(await getDatabasesPath(), 'activity_weather.db');
  return openDatabase(
    dbPath,
    version: activityDatabaseVersion,
    onCreate: onCreateActivityDatabase,
    onUpgrade: onUpgradeActivityDatabase,
  );
}

/// แยกออกมาเพื่อให้ test ใช้ callback เดียวกับแอป
Future<void> onCreateActivityDatabase(Database db, int version) async {
  await createActivitiesTable(db);
  await createWeatherCache(db);
}

/// อัปเกรดฐานข้อมูลเดิมโดยไม่ลบตาราง activities
Future<void> onUpgradeActivityDatabase(
    Database db, int oldVersion, int newVersion) async {
  if (oldVersion < 2) {
    await createWeatherCache(db);
  }
}

/// แยกออกมาเพื่อให้ test ใช้ schema เดียวกับแอป
Future<void> createActivitiesTable(DatabaseExecutor db) async {
  await db.execute('''
    CREATE TABLE activities (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      user_id TEXT NOT NULL,
      title TEXT NOT NULL,
      category TEXT NOT NULL,
      started_at TEXT NOT NULL,
      note TEXT
    )
  ''');
}

/// ตารางข้อมูลอากาศที่บันทึกไว้ แยกจาก activities
/// หนึ่งแถวต่อหนึ่งเมือง (city_key = CatalogCity.id) เวลาเก็บเป็น UTC ISO 8601
Future<void> createWeatherCache(DatabaseExecutor db) async {
  await db.execute('''
    CREATE TABLE IF NOT EXISTS weather_cache (
      city_key TEXT PRIMARY KEY,
      city_name TEXT NOT NULL,
      latitude REAL NOT NULL,
      longitude REAL NOT NULL,
      temperature REAL NOT NULL,
      description TEXT NOT NULL,
      observed_at_utc TEXT NOT NULL,
      fetched_at_utc TEXT NOT NULL
    )
  ''');
}
