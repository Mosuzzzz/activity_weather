
import 'package:sqflite/sqflite.dart';

Future<List<Map<String, Object?>>> listActivities(
  Database db, String currentUserId,
) async {
  return db.query('activities',
    where: 'user_id = ?',
    whereArgs: [currentUserId],
    orderBy: 'started_at DESC',
  );
}

