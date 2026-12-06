import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// สถานะ loading / ข้อความ ที่หน้าเข้าใช้และหน้าสมัครใช้ร่วมกัน
mixin AuthRunner<T extends StatefulWidget> on State<T> {
  bool isLoading = false;
  String? message;
  bool isError = false;

  /// รัน [action] พร้อมแสดง loading แล้วแสดงข้อความที่ได้ หรือ error
  /// คืน true ถ้าสำเร็จ
  Future<bool> run(Future<String?> Function() action) async {
    if (isLoading) return false;
    setState(() {
      isLoading = true;
      message = null;
    });

    String? text;
    var failed = false;
    try {
      text = await action();
    } on AuthException catch (error) {
      text = authErrorText(error);
      failed = true;
    } catch (_) {
      text = 'เกิดข้อผิดพลาด กรุณาลองใหม่';
      failed = true;
    }

    if (!mounted) return !failed;
    setState(() {
      isLoading = false;
      message = text;
      isError = failed;
    });
    return !failed;
  }
}

String authErrorText(AuthException error) {
  if (error is AuthRetryableFetchException) {
    return 'เชื่อมต่อเซิร์ฟเวอร์ไม่ได้ กรุณาลองใหม่';
  }
  return switch (error.code) {
    'invalid_credentials' => 'อีเมลหรือรหัสผ่านไม่ถูกต้อง',
    'user_already_exists' || 'email_exists' => 'อีเมลนี้สมัครไว้แล้ว',
    'email_not_confirmed' => 'ยังไม่ได้ยืนยันอีเมล',
    _ => error.message,
  };
}

/// โครงหน้าเดียวกันของหน้าเข้าใช้และหน้าสมัคร
class AuthLayout extends StatelessWidget {
  const AuthLayout({
    super.key,
    required this.title,
    required this.heading,
    required this.formKey,
    required this.children,
  });

  final String title;
  final String heading;
  final GlobalKey<FormState> formKey;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: Form(
        key: formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const SizedBox(height: 8),
            Icon(
              Icons.account_circle,
              size: 72,
              color: Theme.of(context).colorScheme.primary,
            ),
            const SizedBox(height: 8),
            Text(
              heading,
              key: const Key('auth_status'),
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 24),
            ...children,
          ],
        ),
      ),
    );
  }
}

class AuthMessage extends StatelessWidget {
  const AuthMessage({
    super.key,
    required this.isLoading,
    required this.message,
    required this.isError,
  });

  final bool isLoading;
  final String? message;
  final bool isError;

  @override
  Widget build(BuildContext context) {
    if (isLoading) return const Center(child: CircularProgressIndicator());
    if (message == null) return const SizedBox.shrink();
    return Text(
      message!,
      key: const Key('auth_message'),
      textAlign: TextAlign.center,
      style: TextStyle(color: isError ? Colors.red : Colors.green),
    );
  }
}

class EmailField extends StatelessWidget {
  const EmailField({
    super.key,
    required this.controller,
    required this.enabled,
  });

  final TextEditingController controller;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      key: const Key('email_input'),
      controller: controller,
      enabled: enabled,
      keyboardType: TextInputType.emailAddress,
      autocorrect: false,
      decoration: const InputDecoration(
        labelText: 'อีเมล',
        prefixIcon: Icon(Icons.email_outlined),
        border: OutlineInputBorder(),
      ),
      validator: (value) => (value ?? '').trim().contains('@')
          ? null
          : 'กรุณากรอกอีเมลให้ถูกต้อง',
    );
  }
}

class PasswordField extends StatelessWidget {
  const PasswordField({
    super.key,
    required this.controller,
    required this.enabled,
  });

  final TextEditingController controller;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      key: const Key('password_input'),
      controller: controller,
      enabled: enabled,
      obscureText: true,
      decoration: const InputDecoration(
        labelText: 'รหัสผ่าน',
        prefixIcon: Icon(Icons.lock_outline),
        border: OutlineInputBorder(),
      ),
      validator: (value) => (value ?? '').length >= 6
          ? null
          : 'รหัสผ่านต้องมีอย่างน้อย 6 ตัวอักษร',
    );
  }
}
