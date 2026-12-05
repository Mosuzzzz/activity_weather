import 'package:supabase_flutter/supabase_flutter.dart';

class Profile {
  const Profile({required this.displayName, this.preferredCity});

  final String displayName;
  final String? preferredCity;
}

/// อ่านและบันทึกแถวของผู้ใช้หนึ่งคนในตาราง public.profiles
class ProfileActions {
  ProfileActions(this.client, this.userId);
  final SupabaseClient client;
  final String userId;

  /// คืน null ถ้ายังไม่เคยบันทึก profile
  Future<Profile?> load() async {
    final row = await client
        .from('profiles')
        .select('display_name, preferred_city')
        .eq('user_id', userId)
        .maybeSingle();
    if (row == null) return null;
    return Profile(
      displayName: row['display_name'] as String,
      preferredCity: row['preferred_city'] as String?,
    );
  }

  Future<void> save(Profile profile) async {
    await client.from('profiles').upsert({
      'user_id': userId,
      'display_name': profile.displayName,
      'preferred_city': profile.preferredCity,
    });
  }
}
