import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../state/activity_store.dart';
import '../state/auth_actions.dart';
import 'activity_detail_page.dart';
import 'activity_form_page.dart';
import 'auth_page.dart';

class ActivityListPage extends StatefulWidget {
  const ActivityListPage({super.key, this.store});

  final ActivityStore? store;

  @override
  State<ActivityListPage> createState() => _ActivityListPageState();
}

class _ActivityListPageState extends State<ActivityListPage> {
  late final ActivityStore _store = widget.store ?? ActivityStore();

  Future<void> _openForm([Activity? activity]) async {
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
    if (shouldDelete == true) _store.removeById(activity.id);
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
                subtitle: Text(activity.date),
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
