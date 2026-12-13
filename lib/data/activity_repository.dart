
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


/// Create: ใส่ user_id จาก session เสมอ ไม่เชื่อค่า id / user_id ที่มากับ values
Future<int> createActivity(
  Database db, Map<String, Object?> values, String currentUserId,
) async {
  final row = Map<String, Object?>.of(values)
    ..remove('id')
    ..['user_id'] = currentUserId;
  return db.insert('activities', row); // คืน id ของแถวใหม่
}

/// Update: แก้ได้เฉพาะแถวที่ id ตรงและเป็นของผู้ใช้ปัจจุบัน
/// คืนจำนวนแถวที่ถูกแก้ (1 = สำเร็จ, 0 = ไม่พบหรือไม่ใช่เจ้าของ)
Future<int> updateActivity(
  Database db, int id, Map<String, Object?> values, String currentUserId,
) async {
  final row = Map<String, Object?>.of(values)
    ..remove('id')
    ..remove('user_id'); // ห้ามย้ายเจ้าของผ่าน update
  if (row.isEmpty) return 0;
  return db.update('activities', row,
    where: 'id = ? AND user_id = ?',
    whereArgs: [id, currentUserId],
  );
}

/// Delete: ลบได้เฉพาะแถวที่ id ตรงและเป็นของผู้ใช้ปัจจุบัน
/// คืนจำนวนแถวที่ถูกลบ (1 = สำเร็จ, 0 = ไม่พบหรือไม่ใช่เจ้าของ)
Future<int> deleteActivity(Database db, int id, String currentUserId) async {
  return db.delete('activities',
    where: 'id = ? AND user_id = ?',
    whereArgs: [id, currentUserId],
  );
}
