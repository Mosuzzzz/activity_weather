import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// เครื่องมือทดสอบ RLS (แสดงเฉพาะ debug build)
/// จงใจส่ง user_id ที่กรอกเองไปยัง profiles เพื่อดูว่า RLS กันข้อมูลคนอื่นได้จริง
/// ห้ามใช้วิธีนี้ในโค้ดจริง: โค้ดจริงต้องใช้ currentUser.id (ดู ProfileRepository)
class RlsDebugPanel extends StatefulWidget {
  const RlsDebugPanel({super.key, required this.client});

  final SupabaseClient client;

  @override
  State<RlsDebugPanel> createState() => _RlsDebugPanelState();
}

class _RlsDebugPanelState extends State<RlsDebugPanel> {
  final _targetController = TextEditingController();
  bool _isLoading = false;
  String? _result;

  @override
  void dispose() {
    _targetController.dispose();
    super.dispose();
  }

  Future<void> _try(Future<String> Function(String targetId) action) async {
    final targetId = _targetController.text.trim();
    if (targetId.isEmpty || _isLoading) return;
    setState(() {
      _isLoading = true;
      _result = null;
    });
    String result;
    try {
      result = await action(targetId);
    } on PostgrestException catch (error) {
      result = 'ถูกปฏิเสธ: ${error.message} (code ${error.code})';
    } catch (error) {
      result = 'error: $error';
    }
    if (!mounted) return;
    setState(() {
      _isLoading = false;
      _result = result;
    });
  }

  Future<String> _read(String targetId) async {
    final row = await widget.client
        .from('profiles')
        .select('display_name, preferred_city')
        .eq('user_id', targetId)
        .maybeSingle();
    return row == null
        ? 'อ่าน: ไม่พบข้อมูล (0 แถว)'
        : 'อ่าน: ได้ข้อมูล ${row['display_name']} / ${row['preferred_city']}';
  }

  Future<String> _update(String targetId) async {
    final rows = await widget.client
        .from('profiles')
        .update({'display_name': 'hacked'})
        .eq('user_id', targetId)
        .select();
    return 'แก้: เปลี่ยนได้ ${rows.length} แถว';
  }

  Future<String> _upsert(String targetId) async {
    await widget.client.from('profiles').upsert({
      'user_id': targetId,
      'display_name': 'hacked',
      'preferred_city': 'hacked',
    });
    return 'upsert: สำเร็จ (RLS ไม่ได้กัน!)';
  }

  @override
  Widget build(BuildContext context) {
    final myId = widget.client.auth.currentUser?.id ?? '-';
    return Card(
      color: Theme.of(context).colorScheme.errorContainer,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'ทดสอบ RLS (debug เท่านั้น)',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: SelectableText(
                    'user id ของฉัน: $myId',
                    key: const Key('rls_my_id'),
                  ),
                ),
                IconButton(
                  tooltip: 'คัดลอก',
                  icon: const Icon(Icons.copy),
                  onPressed: () => Clipboard.setData(ClipboardData(text: myId)),
                ),
              ],
            ),
            const SizedBox(height: 8),
            TextField(
              key: const Key('rls_target_input'),
              controller: _targetController,
              enabled: !_isLoading,
              decoration: const InputDecoration(
                labelText: 'user id ของคนอื่น',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: [
                OutlinedButton(
                  key: const Key('rls_read_button'),
                  onPressed: _isLoading ? null : () => _try(_read),
                  child: const Text('อ่าน'),
                ),
                OutlinedButton(
                  key: const Key('rls_update_button'),
                  onPressed: _isLoading ? null : () => _try(_update),
                  child: const Text('แก้'),
                ),
                OutlinedButton(
                  key: const Key('rls_upsert_button'),
                  onPressed: _isLoading ? null : () => _try(_upsert),
                  child: const Text('upsert'),
                ),
              ],
            ),
            const SizedBox(height: 8),
            if (_isLoading)
              const Center(child: CircularProgressIndicator())
            else if (_result != null)
              Text(_result!, key: const Key('rls_result')),
          ],
        ),
      ),
    );
  }
}
