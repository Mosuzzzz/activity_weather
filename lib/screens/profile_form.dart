import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../data/profile_repository.dart';

class ProfileForm extends StatefulWidget {
  const ProfileForm({super.key, required this.repository});

  final ProfileRepository repository;

  @override
  State<ProfileForm> createState() => _ProfileFormState();
}

class _ProfileFormState extends State<ProfileForm> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _cityController = TextEditingController();

  bool _isLoading = false;
  // ยังโหลดไม่สำเร็จจะไม่ให้บันทึก เพื่อไม่ให้ทับข้อมูลเดิม
  bool _isLoaded = false;
  String? _message;
  bool _isError = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _cityController.dispose();
    super.dispose();
  }

  Future<void> _run(Future<String?> Function() action) async {
    if (_isLoading) return;
    setState(() {
      _isLoading = true;
      _message = null;
    });

    String? message;
    var isError = false;
    try {
      message = await action();
    } on PostgrestException catch (error) {
      message = error.message;
      isError = true;
    } on StateError catch (error) {
      // saveProfile โยนเมื่อไม่มี session
      message = error.message;
      isError = true;
    } catch (_) {
      message = 'เกิดข้อผิดพลาด กรุณาลองใหม่';
      isError = true;
    }

    if (!mounted) return;
    setState(() {
      _isLoading = false;
      _message = message;
      _isError = isError;
    });
  }

  Future<void> _load() => _run(() async {
    final row = await widget.repository.readProfile();
    if (!mounted) return null;
    // ยังไม่มี row (null) -> แสดง form ว่าง โดยใช้ชื่อที่กรอกตอนสมัครถ้ามี
    final signUpName =
        widget.repository.client.auth.currentUser?.userMetadata?['display_name']
            as String?;
    _nameController.text = row?['display_name'] as String? ?? signUpName ?? '';
    _cityController.text = row?['preferred_city'] as String? ?? '';
    _isLoaded = true;
    return null;
  });

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    final name = _nameController.text.trim();
    final city = _cityController.text.trim();
    _run(() async {
      await widget.repository.saveProfile(name: name, city: city);
      return 'บันทึกโปรไฟล์แล้ว';
    });
  }

  @override
  Widget build(BuildContext context) {
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_isLoaded) ...[
            TextFormField(
              key: const Key('display_name_input'),
              controller: _nameController,
              enabled: !_isLoading,
              decoration: const InputDecoration(
                labelText: 'ชื่อที่แสดง',
                border: OutlineInputBorder(),
              ),
              validator: (value) =>
                  (value ?? '').trim().isEmpty ? 'กรุณากรอกชื่อที่แสดง' : null,
            ),
            const SizedBox(height: 16),
            TextFormField(
              key: const Key('preferred_city_input'),
              controller: _cityController,
              enabled: !_isLoading,
              decoration: const InputDecoration(
                labelText: 'เมืองที่ชอบ',
                border: OutlineInputBorder(),
              ),
              validator: (value) =>
                  (value ?? '').trim().isEmpty ? 'กรุณากรอกเมืองที่ชอบ' : null,
            ),
            const SizedBox(height: 16),
          ],
          if (_isLoading)
            const Center(child: CircularProgressIndicator())
          else if (_message != null)
            Text(
              _message!,
              key: const Key('profile_message'),
              textAlign: TextAlign.center,
              style: TextStyle(color: _isError ? Colors.red : Colors.green),
            ),
          const SizedBox(height: 16),
          FilledButton(
            key: const Key('profile_button'),
            onPressed: _isLoading ? null : (_isLoaded ? _save : _load),
            child: Text(
              _isLoaded || _isLoading ? 'บันทึกโปรไฟล์' : 'ลองโหลดใหม่',
            ),
          ),
        ],
      ),
    );
  }
}
