import 'package:flutter/material.dart';

import '../state/auth_actions.dart';
import 'auth_form.dart';

/// หน้าสมัครสมาชิก: pop กลับพร้อมข้อความผลลัพธ์เมื่อสมัครสำเร็จ
class RegisterPage extends StatefulWidget {
  const RegisterPage({
    super.key,
    required this.actions,
    this.initialEmail = '',
  });

  final AuthActions actions;
  final String initialEmail;

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> with AuthRunner {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  late final _emailController = TextEditingController(
    text: widget.initialEmail,
  );
  final _passwordController = TextEditingController();

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _signUp() async {
    if (!_formKey.currentState!.validate()) return;
    String? result;
    final ok = await run(() async {
      final response = await widget.actions.signUp(
        _emailController.text.trim(),
        _passwordController.text,
        _nameController.text.trim(),
      );
      // ไม่มี session แปลว่า project ยังเปิด Confirm email อยู่
      result = response.session == null
          ? 'สมัครแล้ว กรุณายืนยันอีเมลก่อนเข้าใช้'
          : 'สมัครสำเร็จ';
      return result;
    });
    if (ok && mounted) Navigator.of(context).pop(result);
  }

  @override
  Widget build(BuildContext context) {
    return AuthLayout(
      title: 'สมัครสมาชิก',
      heading: 'สร้างบัญชีใหม่',
      formKey: _formKey,
      children: [
        TextFormField(
          key: const Key('name_input'),
          controller: _nameController,
          enabled: !isLoading,
          textCapitalization: TextCapitalization.words,
          decoration: const InputDecoration(
            labelText: 'ชื่อ',
            prefixIcon: Icon(Icons.person_outline),
            border: OutlineInputBorder(),
          ),
          validator: (value) =>
              (value ?? '').trim().isEmpty ? 'กรุณากรอกชื่อ' : null,
        ),
        const SizedBox(height: 16),
        EmailField(controller: _emailController, enabled: !isLoading),
        const SizedBox(height: 16),
        PasswordField(controller: _passwordController, enabled: !isLoading),
        const SizedBox(height: 16),
        AuthMessage(isLoading: isLoading, message: message, isError: isError),
        const SizedBox(height: 16),
        FilledButton(
          key: const Key('sign_up_button'),
          onPressed: isLoading ? null : _signUp,
          child: const Text('สมัคร'),
        ),
        const SizedBox(height: 8),
        TextButton(
          key: const Key('go_sign_in_button'),
          onPressed: isLoading ? null : () => Navigator.of(context).pop(),
          child: const Text('มีบัญชีแล้ว? เข้าใช้'),
        ),
      ],
    );
  }
}
