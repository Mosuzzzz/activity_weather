import 'package:supabase_flutter/supabase_flutter.dart';

class AuthActions {
  AuthActions(this.client);
  final SupabaseClient client;

  /// สมัครพร้อมเก็บชื่อไว้ใน user metadata (display_name)
  /// row ใน profiles สร้างตอนผู้ใช้กรอกเมืองและกดบันทึกใน ProfileForm
  /// (preferred_city บังคับกรอก จึงสร้าง row ตอนสมัครไม่ได้)
  Future<AuthResponse> signUp(
    String email,
    String password,
    String name,
  ) async {
    return await client.auth.signUp(
      email: email,
      password: password,
      data: {'display_name': name},
    );
  }

  Future<AuthResponse> signIn(String email, String password) async {
    return await client.auth.signInWithPassword(
      email: email,
      password: password,
    );
  }

  Future<void> signOut() async {
    await client.auth.signOut();
  }
}
