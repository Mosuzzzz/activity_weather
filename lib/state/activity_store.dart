import 'package:flutter/foundation.dart';
import 'package:sqflite/sqflite.dart';

import '../data/activity_repository.dart';

const _thaiMonths = [
  '',
  'ม.ค.',
  'ก.พ.',
  'มี.ค.',
  'เม.ย.',
  'พ.ค.',
  'มิ.ย.',
  'ก.ค.',
  'ส.ค.',
  'ก.ย.',
  'ต.ค.',
  'พ.ย.',
  'ธ.ค.',
];

String formatThaiDate(DateTime d) =>
    '${d.day} ${_thaiMonths[d.month]} ${d.year + 543}';

class Activity {
  final String id;
  final String title;
  final String date;
  final String detail;
  final String category;

  /// เวลาเริ่มแบบ ISO 8601 (คอลัมน์ started_at)
  final String startedAt;

  const Activity({
    required this.id,
    required this.title,
    this.date = '',
    this.detail = '',
    this.category = '',
    this.startedAt = '',
  });

  /// แปลงแถวจากตาราง activities เป็น Activity
  factory Activity.fromRow(Map<String, Object?> row) {
    final startedAt = row['started_at'] as String;
    return Activity(
      id: '${row['id']}',
      title: row['title'] as String,
      category: row['category'] as String,
      detail: (row['note'] as String?) ?? '',
      startedAt: startedAt,
      date: formatThaiDate(DateTime.parse(startedAt)),
    );
  }

  /// ค่าที่ส่งให้ repository (ไม่มี id / user_id: repository จัดการเอง)
  Map<String, Object?> toValues() => {
        'title': title,
        'category': category,
        'started_at':
            startedAt.isEmpty ? DateTime.now().toIso8601String() : startedAt,
        'note': detail.isEmpty ? null : detail,
      };

  Activity copyWith({
    String? id,
    String? title,
    String? date,
    String? detail,
    String? category,
    String? startedAt,
  }) {
    return Activity(
      id: id ?? this.id,
      title: title ?? this.title,
      date: date ?? this.date,
      detail: detail ?? this.detail,
      category: category ?? this.category,
      startedAt: startedAt ?? this.startedAt,
    );
  }
}

/// ไม่ส่ง [db] = เก็บใน memory (ใช้ใน test เดิม)
/// ส่ง [db] = เก็บใน SQLite และกรองตาม user_id จาก [currentUserId]
class ActivityStore extends ChangeNotifier {
  ActivityStore({this.db, this.currentUserId});

  final Database? db;

  /// คืน id ของผู้ใช้ที่ login อยู่ (จาก session) หรือ null ถ้ายังไม่ login
  final String? Function()? currentUserId;

  final List<Activity> _activities = [];

  List<Activity> get activities => List.unmodifiable(_activities);

  String _requireUserId() {
    final uid = currentUserId?.call();
    if (uid == null) throw StateError('กรุณาเข้าสู่ระบบก่อน');
    return uid;
  }

  /// โหลดรายการของผู้ใช้ปัจจุบันใหม่ ถ้ายังไม่ login จะได้รายการว่าง
  Future<void> load() async {
    final database = db;
    if (database == null) return;
    final uid = currentUserId?.call();
    final rows = uid == null
        ? const <Map<String, Object?>>[]
        : await listActivities(database, uid);
    _activities
      ..clear()
      ..addAll(rows.map(Activity.fromRow));
    notifyListeners();
  }

  Future<void> add(Activity activity) async {
    final database = db;
    if (database == null) {
      _activities.add(activity);
      notifyListeners();
      return;
    }
    await createActivity(database, activity.toValues(), _requireUserId());
    await load();
  }

  Future<void> update(Activity activity) async {
    final database = db;
    if (database == null) {
      final index = _activities.indexWhere((item) => item.id == activity.id);
      if (index == -1) return;
      _activities[index] = activity;
      notifyListeners();
      return;
    }
    final changed = await updateActivity(
      database,
      int.parse(activity.id),
      activity.toValues(),
      _requireUserId(),
    );
    if (changed == 0) throw StateError('ไม่พบกิจกรรม หรือไม่ใช่เจ้าของ');
    await load();
  }

  Future<void> removeById(String id) async {
    final database = db;
    if (database == null) {
      final index = _activities.indexWhere((item) => item.id == id);
      if (index == -1) return;
      _activities.removeAt(index);
      notifyListeners();
      return;
    }
    final deleted =
        await deleteActivity(database, int.parse(id), _requireUserId());
    if (deleted == 0) throw StateError('ไม่พบกิจกรรม หรือไม่ใช่เจ้าของ');
    await load();
  }

  Future<void> fakeSubmit({required bool fail}) async {
    await Future.delayed(const Duration(seconds: 1));

    if (fail) {
      throw Exception('Mock submit failed');
    }
  }
}
