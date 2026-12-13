import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

Future<Database> openActivityDatabase() async {
  final dbPath = p.join(await getDatabasesPath(), 'activity_weather.db');
  return openDatabase(dbPath, version: 1, onCreate: (db, version) async {
    await createActivitiesTable(db);
  });
}

/// แยกออกมาเพื่อให้ test ใช้ schema เดียวกับแอป
Future<void> createActivitiesTable(Database db) async {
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
