import 'package:supabase_flutter/supabase_flutter.dart';

/// อ่าน/บันทึกแถวของผู้ใช้ที่เข้าสู่ระบบอยู่ในตาราง public.profiles
/// uid มาจาก session เสมอ ไม่รับ user_id จาก form
class ProfileRepository {
  ProfileRepository(this.client);

  final SupabaseClient client;

  /// คืน null ถ้ายังไม่ได้เข้าสู่ระบบ หรือยังไม่มี row (maybeSingle)
  Future<Map<String, dynamic>?> readProfile() async {
    final uid = client.auth.currentUser?.id;
    if (uid == null) return null;

    return await client
        .from('profiles')
        .select('display_name, preferred_city')
        .eq('user_id', uid)
        .maybeSingle();
  }

  /// upsert ต้องมีทั้ง INSERT และ UPDATE policy ใน RLS
  Future<void> saveProfile({
    required String name,
    required String? city,
  }) async {
    final uid = client.auth.currentUser?.id;
    if (uid == null) {
      throw StateError('กรุณาเข้าสู่ระบบก่อนบันทึก');
    }

    await client.from('profiles').upsert({
      'user_id': uid,
      'display_name': name,
      'preferred_city': city,
    });
  }
}
