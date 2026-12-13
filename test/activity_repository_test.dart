import 'package:activity_weather/data/activity_database.dart';
import 'package:activity_weather/data/activity_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

const userA = 'user-a';
const userB = 'user-b';
const userEmpty = 'user-empty';

Map<String, Object?> activity(String title, String startedAt) => {
      'title': title,
      'category': 'วิ่ง',
      'started_at': startedAt,
    };

void main() {
  late Database db;

  setUpAll(sqfliteFfiInit);

  // ฐานข้อมูลใหม่ใน memory ทุก test ไม่แตะไฟล์ฐานข้อมูลจริง
  setUp(() async {
    db = await databaseFactoryFfi.openDatabase(
      inMemoryDatabasePath,
      options: OpenDatabaseOptions(
        version: 1,
        singleInstance: false,
        onCreate: (db, _) => createActivitiesTable(db),
      ),
    );
  });

  tearDown(() => db.close());

  test('A เพิ่มกิจกรรม -> รายการปรากฏในรายการของ A', () async {
    final id = await createActivity(
        db, activity('วิ่งตอนเช้า', '2026-12-13T06:00:00'), userA);

    final list = await listActivities(db, userA);
    expect(list, hasLength(1));
    expect(list.single['id'], id);
    expect(list.single['title'], 'วิ่งตอนเช้า');
    expect(list.single['user_id'], userA);
  });

  test('A แก้ชื่อกิจกรรม -> อ่านอีกครั้งแล้วเห็นชื่อใหม่', () async {
    final id = await createActivity(
        db, activity('วิ่งตอนเช้า', '2026-12-13T06:00:00'), userA);

    final changed =
        await updateActivity(db, id, {'title': 'วิ่ง 5 กม.'}, userA);

    expect(changed, 1);
    final list = await listActivities(db, userA);
    expect(list.single['title'], 'วิ่ง 5 กม.');
  });

  test('A ลบกิจกรรม -> รายการที่ลบไม่ปรากฏ', () async {
    final keep = await createActivity(
        db, activity('ปั่นจักรยาน', '2026-12-13T17:00:00'), userA);
    final remove = await createActivity(
        db, activity('วิ่งตอนเช้า', '2026-12-13T06:00:00'), userA);

    final deleted = await deleteActivity(db, remove, userA);

    expect(deleted, 1);
    final ids = (await listActivities(db, userA)).map((r) => r['id']);
    expect(ids, [keep]);
  });

  test('บัญชีที่ไม่มีรายการ -> ได้รายการว่าง', () async {
    await createActivity(
        db, activity('วิ่งตอนเช้า', '2026-12-13T06:00:00'), userA);

    expect(await listActivities(db, userEmpty), isEmpty);
  });

  test('id ไม่มี หรือเจ้าของไม่ตรง -> ไม่มีรายการอื่นถูกแก้ไขหรือลบ', () async {
    final aId = await createActivity(
        db, activity('วิ่งตอนเช้า', '2026-12-13T06:00:00'), userA);
    final bId = await createActivity(
        db, activity('ปั่นจักรยาน', '2026-12-13T17:00:00'), userB);
    final before = await db.query('activities', orderBy: 'id');

    // id ที่ไม่มีอยู่
    expect(await updateActivity(db, 999, {'title': 'x'}, userA), 0);
    expect(await deleteActivity(db, 999, userA), 0);
    // B พยายามแก้/ลบของ A
    expect(await updateActivity(db, aId, {'title': 'โดนแก้'}, userB), 0);
    expect(await deleteActivity(db, aId, userB), 0);
    // A พยายามแก้/ลบของ B
    expect(await updateActivity(db, bId, {'title': 'โดนแก้'}, userA), 0);
    expect(await deleteActivity(db, bId, userA), 0);

    final after = await db.query('activities', orderBy: 'id');
    expect(after, before);
  });
}
