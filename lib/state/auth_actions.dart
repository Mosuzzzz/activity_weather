import 'package:supabase_flutter/supabase_flutter.dart';

class AuthActions {
  AuthActions(this.client);
  final SupabaseClient client;

  /// สมัครพร้อมเก็บชื่อไว้ใน user metadata (display_name)
  /// ถ้าได้ session ทันที จะบันทึกชื่อลงตาราง profiles ด้วย
  Future<AuthResponse> signUp(String email, String password, String name) async {
    final response = await client.auth.signUp(
      email: email,
      password: password,
      data: {'display_name': name},
    );
    final user = response.user;
    if (response.session != null && user != null) {
      try {
        await client.from('profiles').upsert({
          'user_id': user.id,
          'display_name': name,
        });
      } catch (_) {
        // ชื่อยังอยู่ใน metadata ProfileForm จะใช้ค่านั้นแทน
      }
    }
    return response;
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
