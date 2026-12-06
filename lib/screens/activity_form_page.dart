import 'package:flutter/material.dart';

import '../state/activity_store.dart';

class ActivityFormPage extends StatefulWidget {
  const ActivityFormPage({super.key, this.store, this.activity});

  final ActivityStore? store;
  final Activity? activity;

  @override
  State<ActivityFormPage> createState() => _ActivityFormPageState();
}

class _ActivityFormPageState extends State<ActivityFormPage> {
  final _formKey = GlobalKey<FormState>();

  final _nameController = TextEditingController();
  final _noteController = TextEditingController();

  String? _category;
  bool _isSubmitting = false;
  bool _simulateFailure = false;
  String? _submitMessage;
  bool _submitSucceeded = false;

  final List<String> categories = ['สุขภาพ', 'การเรียน', 'พักผ่อน'];

  @override
  void initState() {
    super.initState();
    final activity = widget.activity;
    if (activity != null) {
      _nameController.text = activity.title;
      _noteController.text = activity.detail;
      _category = activity.category;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _submitForm() async {
    if (_isSubmitting) return;
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _isSubmitting = true;
      _submitMessage = null;
    });

    try {
      await (widget.store ?? ActivityStore()).fakeSubmit(
        fail: _simulateFailure,
      );

      if (!mounted) return;
      final now = DateTime.now();
      const thaiMonths = [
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
      final formattedDate =
          '${now.day} ${thaiMonths[now.month]} ${now.year + 543}';
      final activity = Activity(
        id:
            widget.activity?.id ??
            DateTime.now().microsecondsSinceEpoch.toString(),
        title: _nameController.text.trim(),
        category: _category!,
        detail: _noteController.text.trim(),
        date: widget.activity?.date ?? formattedDate,
      );

      if (widget.store != null) {
        if (widget.activity == null) {
          widget.store!.add(activity);
        } else {
          widget.store!.update(activity);
        }
      }

      setState(() {
        _submitSucceeded = true;
        _submitMessage = 'บันทึกสำเร็จ';
        _isSubmitting = false;
      });
      // Keep the result visible briefly, then return to the activity list.
      await Future<void>.delayed(const Duration(milliseconds: 1500));
      if (mounted) Navigator.pop(context, activity);
    } catch (_) {
      if (mounted) {
        setState(() {
          _submitSucceeded = false;
          _submitMessage = 'บันทึกไม่สำเร็จ';
        });
      }
    } finally {
      if (mounted) {
        setState(() {
          _isSubmitting = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.activity == null ? 'เพิ่มกิจกรรม' : 'แก้ไขกิจกรรม'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: ListView(
            children: [
              // 1. Activity Name: Max 60 chars, Required
              TextFormField(
                key: const Key('name_input'),
                controller: _nameController,
                decoration: const InputDecoration(
                  labelText: 'ชื่อกิจกรรม',
                  hintText: 'กรอกชื่อกิจกรรม',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.edit_note),
                ),
                validator: (value) {
                  final trimmed = value?.trim() ?? '';
                  if (trimmed.isEmpty) {
                    return 'กรุณากรอกชื่อ';
                  }
                  if ((value ?? '').length > 60 || trimmed.length > 60) {
                    return 'ชื่อยาวเกิน 60 ตัวอักษร';
                  }
                  return null;
                },
              ),

              const SizedBox(height: 20),

              // 2. Category: Required
              DropdownButtonFormField<String>(
                key: const Key('category_dropdown'),
                initialValue: _category,
                decoration: const InputDecoration(
                  labelText: 'หมวดหมู่',
                  hintText: 'เลือกหมวดหมู่',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.category),
                ),
                items: categories.map((category) {
                  return DropdownMenuItem(
                    value: category,
                    child: Text(category),
                  );
                }).toList(),
                onChanged: (value) {
                  setState(() {
                    _category = value;
                  });
                },
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'กรุณาเลือกหมวดหมู่';
                  }
                  return null;
                },
              ),

              const SizedBox(height: 20),

              // 3. Note: Max 240 chars, Optional
              TextFormField(
                key: const Key('note_input'),
                controller: _noteController,
                maxLines: 4,
                decoration: const InputDecoration(
                  labelText: 'หมายเหตุ',
                  hintText: 'กรอกหมายเหตุ (ไม่บังคับ)',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.notes),
                ),
                validator: (value) {
                  if (value != null && value.length > 240) {
                    return 'หมายเหตุยาวเกิน 240 ตัวอักษร';
                  }
                  return null;
                },
              ),

              const SizedBox(height: 24),

              SwitchListTile(
                key: const Key('simulate_failure_switch'),
                contentPadding: EdgeInsets.zero,
                title: const Text('จำลองผลผิดพลาด'),
                subtitle: const Text('ใช้ทดลองกรณีบันทึกไม่สำเร็จ'),
                value: _simulateFailure,
                onChanged: _isSubmitting
                    ? null
                    : (value) => setState(() => _simulateFailure = value),
              ),

              if (_isSubmitting) ...[
                const SizedBox(height: 8),
                const Center(child: CircularProgressIndicator()),
                const SizedBox(height: 8),
                const Center(child: Text('กำลังรอผล…')),
              ] else if (_submitMessage != null) ...[
                const SizedBox(height: 8),
                Text(
                  _submitMessage!,
                  key: const Key('submit_result'),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: _submitSucceeded ? Colors.green : Colors.red,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],

              const SizedBox(height: 12),

              // Submit Button
              ElevatedButton(
                key: const Key('submit_button'),
                onPressed: _isSubmitting ? null : _submitForm,
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                child: Text(
                  _isSubmitting ? 'กำลังบันทึก…' : 'บันทึกกิจกรรม',
                  style: const TextStyle(fontSize: 16),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
