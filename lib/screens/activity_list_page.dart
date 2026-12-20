import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../data/activity_repository.dart';
import '../data/weather_cache_repository.dart';
import '../state/activity_store.dart';
import '../state/auth_actions.dart';
import 'activity_detail_page.dart';
import 'activity_form_page.dart';
import 'auth_page.dart';
import 'weather_page.dart';

class ActivityListPage extends StatefulWidget {
  const ActivityListPage({super.key, this.store});

  final ActivityStore? store;

  @override
  State<ActivityListPage> createState() => _ActivityListPageState();
}

class _ActivityListPageState extends State<ActivityListPage> {
  late final ActivityStore _store = widget.store ?? ActivityStore();

  Future<void> _openForm([Activity? activity]) async {
    // ใช้ฐานข้อมูลจริงแต่ยังไม่ login: ไม่เปิดฟอร์ม เพราะบันทึกไม่ได้ (ไม่มี user_id)
    if (_store.db != null && _store.currentUserId?.call() == null) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('กรุณาเข้าสู่ระบบก่อน')));
      return;
    }
    await Navigator.push<void>(
      context,
      MaterialPageRoute<void>(
        builder: (_) => ActivityFormPage(store: _store, activity: activity),
      ),
    );
  }

  Future<void> _delete(Activity activity) async {
    final shouldDelete = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('ลบกิจกรรม?'),
        content: Text('ต้องการลบ “${activity.title}” หรือไม่'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('ยกเลิก'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('ลบ'),
          ),
        ],
      ),
    );
    if (shouldDelete != true) return;
    try {
      await _store.removeById(activity.id);
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('ลบไม่สำเร็จ: $error')));
    }
  }

  /// เครื่องมือทดสอบเท่านั้น: ลองแก้/ลบกิจกรรมด้วย id ที่พิมพ์เอง
  /// (ใช้ทดสอบว่าบัญชีอื่นแก้/ลบของเจ้าของไม่ได้) แสดงเฉพาะ debug mode
  Future<void> _openOwnerCheck() async {
    final db = _store.db;
    final uid = _store.currentUserId?.call();
    if (db == null || uid == null) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('กรุณาเข้าสู่ระบบก่อน')));
      return;
    }
    final idController = TextEditingController();
    String? result;
    await showDialog<void>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) {
          Future<void> attempt(bool delete) async {
            final id = int.tryParse(idController.text.trim());
            if (id == null) {
              setDialogState(() => result = 'กรุณาใส่ id เป็นตัวเลข');
              return;
            }
            final count = delete
                ? await deleteActivity(db, id, uid)
                : await updateActivity(
                    db, id, {'title': 'ถูกแก้โดยบัญชีอื่น'}, uid);
            setDialogState(() => result =
                '${delete ? 'ลบ' : 'แก้'}ได้ $count แถว (id $id)');
            await _store.load();
          }

          return AlertDialog(
            title: const Text('ทดสอบเจ้าของ (debug)'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('ผู้ใช้ปัจจุบัน: $uid',
                    style: const TextStyle(fontSize: 12)),
                TextField(
                  key: const Key('owner_check_id'),
                  controller: idController,
                  keyboardType: TextInputType.number,
                  decoration:
                      const InputDecoration(labelText: 'id ของกิจกรรม'),
                ),
                if (result != null) ...[
                  const SizedBox(height: 12),
                  Text(result!, key: const Key('owner_check_result')),
                ],
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => attempt(false),
                child: const Text('ลองแก้'),
              ),
              TextButton(
                onPressed: () => attempt(true),
                child: const Text('ลองลบ'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('ปิด'),
              ),
            ],
          );
        },
      ),
    );
    idController.dispose();
  }

  @override
  void dispose() {
    if (widget.store == null) _store.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('กิจกรรม'),
        actions: [
          if (kDebugMode && _store.db != null)
            IconButton(
              key: const Key('owner_check_button'),
              tooltip: 'ทดสอบเจ้าของ',
              icon: const Icon(Icons.bug_report_outlined),
              onPressed: _openOwnerCheck,
            ),
          IconButton(
            key: const Key('weather_button'),
            tooltip: 'ข้อมูลอากาศ',
            icon: const Icon(Icons.wb_sunny_outlined),
            onPressed: () => Navigator.push<void>(
              context,
              MaterialPageRoute<void>(
                builder: (_) => WeatherPage(
                  cache: _store.db == null
                      ? null
                      : WeatherCacheRepository(_store.db!),
                ),
              ),
            ),
          ),
          IconButton(
            key: const Key('account_button'),
            tooltip: 'บัญชีผู้ใช้',
            icon: const Icon(Icons.account_circle_outlined),
            onPressed: () => Navigator.push<void>(
              context,
              MaterialPageRoute<void>(
                builder: (_) =>
                    AuthPage(actions: AuthActions(Supabase.instance.client)),
              ),
            ),
          ),
        ],
      ),
      body: ListenableBuilder(
        listenable: _store,
        builder: (context, _) {
          final activities = _store.activities;
          if (activities.isEmpty)
            return const Center(child: Text('ยังไม่มีกิจกรรม'));
          return ListView.separated(
            itemCount: activities.length,
            separatorBuilder: (_, __) => const Divider(height: 1),
            itemBuilder: (context, index) {
              final activity = activities[index];
              return ListTile(
                key: ValueKey(activity.id),
                onTap: () => _openForm(activity),
                title: Text(activity.title),
                subtitle: Text(kDebugMode && _store.db != null
                    ? '#${activity.id} · ${activity.date}'
                    : activity.date),
                leading: IconButton(
                  tooltip: 'ดูรายละเอียด',
                  icon: const Icon(Icons.info_outline),
                  onPressed: () => Navigator.push<void>(
                    context,
                    MaterialPageRoute<void>(
                      builder: (_) => ActivityDetailPage(
                        item: {
                          'title': activity.title,
                          'date': activity.date,
                          'detail': activity.detail,
                          'category': activity.category,
                        },
                      ),
                    ),
                  ),
                ),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (activity.category.isNotEmpty)
                      Chip(label: Text(activity.category)),
                    IconButton(
                      key: Key('delete_${activity.id}'),
                      tooltip: 'ลบกิจกรรม',
                      icon: const Icon(Icons.delete_outline),
                      onPressed: () => _delete(activity),
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        key: const Key('add_activity_fab'),
        onPressed: () => _openForm(),
        tooltip: 'เพิ่มกิจกรรม',
        child: const Icon(Icons.add),
      ),
    );
  }
}
