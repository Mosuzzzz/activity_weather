import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../data/profile_repository.dart';
import '../state/auth_actions.dart';
import 'auth_form.dart';
import 'profile_form.dart';
import 'register_page.dart';
import 'rls_debug_panel.dart';

/// หน้าเข้าใช้ (และแสดงโปรไฟล์เมื่อเข้าใช้แล้ว)
class AuthPage extends StatefulWidget {
  const AuthPage({super.key, required this.actions});

  final AuthActions actions;

  @override
  State<AuthPage> createState() => _AuthPageState();
}

class _AuthPageState extends State<AuthPage> with AuthRunner {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _signIn() {
    if (!_formKey.currentState!.validate()) return;
    run(() async {
      await widget.actions.signIn(
        _emailController.text.trim(),
        _passwordController.text,
      );
      _passwordController.clear();
      return 'เข้าใช้สำเร็จ';
    });
  }

  void _signOut() {
    run(() async {
      await widget.actions.signOut();
      return 'ออกจากระบบแล้ว';
    });
  }

  Future<void> _openRegister() async {
    final result = await Navigator.of(context).push<String>(
      MaterialPageRoute(
        builder: (_) => RegisterPage(
          actions: widget.actions,
          initialEmail: _emailController.text.trim(),
        ),
      ),
    );
    if (result == null || !mounted) return;
    setState(() {
      message = result;
      isError = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final user = widget.actions.client.auth.currentUser;

    if (user != null) {
      return AuthLayout(
        title: 'บัญชีผู้ใช้',
        heading: 'เข้าใช้ด้วย ${user.email}',
        formKey: _formKey,
        children: [
          ProfileForm(
            key: ValueKey(user.id),
            repository: ProfileRepository(widget.actions.client),
          ),
          const SizedBox(height: 16),
          AuthMessage(isLoading: isLoading, message: message, isError: isError),
          const SizedBox(height: 16),
          TextButton(
            key: const Key('sign_out_button'),
            onPressed: isLoading ? null : _signOut,
            child: const Text('ออกจากระบบ'),
          ),
          if (kDebugMode) ...[
            const SizedBox(height: 24),
            RlsDebugPanel(client: widget.actions.client),
          ],
        ],
      );
    }

    return AuthLayout(
      title: 'เข้าใช้',
      heading: 'ยังไม่ได้เข้าใช้',
      formKey: _formKey,
      children: [
        EmailField(controller: _emailController, enabled: !isLoading),
        const SizedBox(height: 16),
        PasswordField(controller: _passwordController, enabled: !isLoading),
        const SizedBox(height: 16),
        AuthMessage(isLoading: isLoading, message: message, isError: isError),
        const SizedBox(height: 16),
        FilledButton(
          key: const Key('sign_in_button'),
          onPressed: isLoading ? null : _signIn,
          child: const Text('เข้าใช้'),
        ),
        const SizedBox(height: 8),
        TextButton(
          key: const Key('go_sign_up_button'),
          onPressed: isLoading ? null : _openRegister,
          child: const Text('ยังไม่มีบัญชี? สมัครสมาชิก'),
        ),
      ],
    );
  }
}
