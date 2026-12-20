// ทดสอบ RLS ของตาราง profiles กับ Supabase จริง ด้วยผู้ใช้ทดสอบ 2 คน (A, B)
// ข้อมูล profile ของ A และ B จะถูกเขียนทับ: ใช้บัญชีทดสอบเท่านั้น
//
// flutter test test/rls_profiles_test.dart \
//   --dart-define=SUPABASE_URL=... --dart-define=SUPABASE_PUBLISHABLE_KEY=... \
//   --dart-define=RLS_A_EMAIL=... --dart-define=RLS_A_PASSWORD=... \
//   --dart-define=RLS_B_EMAIL=... --dart-define=RLS_B_PASSWORD=...
//
// ไม่ใส่ค่า -> test ถูก skip (flutter test ปกติจึงไม่ต่อ network)
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

const url = String.fromEnvironment('SUPABASE_URL');
const key = String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY');
const aEmail = String.fromEnvironment('RLS_A_EMAIL');
const aPassword = String.fromEnvironment('RLS_A_PASSWORD');
const bEmail = String.fromEnvironment('RLS_B_EMAIL');
const bPassword = String.fromEnvironment('RLS_B_PASSWORD');

final configured = [
  url,
  key,
  aEmail,
  aPassword,
  bEmail,
  bPassword,
].every((v) => v.isNotEmpty);

/// client แยกของแต่ละคน (session เก็บในหน่วยความจำ ไม่ปนกัน)
Future<SupabaseClient> signIn(String email, String password) async {
  final client = SupabaseClient(
    url,
    key,
    authOptions: const AuthClientOptions(autoRefreshToken: false),
  );
  await client.auth.signInWithPassword(email: email, password: password);
  return client;
}

Future<Map<String, dynamic>?> readOwn(SupabaseClient c, String uid) => c
    .from('profiles')
    .select('display_name, preferred_city')
    .eq('user_id', uid)
    .maybeSingle();

void main() {
  late SupabaseClient a;
  late SupabaseClient b;
  late String aId;
  late String bId;
  final aProfile = {'display_name': 'A original', 'preferred_city': 'Korat'};
  final bProfile = {
    'display_name': 'B original',
    'preferred_city': 'Khon Kaen',
  };

  setUpAll(() async {
    if (!configured) return;
    a = await signIn(aEmail, aPassword);
    b = await signIn(bEmail, bPassword);
    aId = a.auth.currentUser!.id;
    bId = b.auth.currentUser!.id;
    expect(aId, isNot(bId), reason: 'A และ B ต้องเป็นคนละบัญชี');
  });

  tearDownAll(() async {
    if (!configured) return;
    await a.dispose();
    await b.dispose();
  });

  final skip = configured ? null : 'ไม่ได้ใส่ --dart-define สำหรับ RLS test';

  test('1. A อ่านและแก้ข้อมูล A ได้ · B อ่านและแก้ข้อมูล B ได้', () async {
    await a.from('profiles').upsert({'user_id': aId, ...aProfile});
    expect(await readOwn(a, aId), aProfile);

    await b.from('profiles').upsert({'user_id': bId, ...bProfile});
    expect(await readOwn(b, bId), bProfile);
  }, skip: skip);

  test('2. B ขออ่านและแก้ข้อมูล A แล้วไม่ได้ข้อมูลหรือแถวที่แก้ได้', () async {
    // อ่าน: RLS กรองแถวของ A ออก -> ไม่มีแถว
    expect(await readOwn(b, aId), isNull);
    final all = await b.from('profiles').select('user_id');
    expect(all.map((r) => r['user_id']), isNot(contains(aId)));

    // แก้/ลบ: ไม่มีแถวที่ B มองเห็น -> แก้ได้ 0 แถว (ไม่ error)
    final updated = await b
        .from('profiles')
        .update({'display_name': 'hacked by B'})
        .eq('user_id', aId)
        .select();
    expect(updated, isEmpty);
    // ลบ: ต้องลบแถวของ A ไม่ได้ ยอมรับได้ 2 แบบ
    //  - RLS กรองแถว → ลบได้ 0 แถว
    //  - role authenticated ไม่มีสิทธิ์ DELETE บนตาราง → PostgrestException 42501
    try {
      final deleted = await b
          .from('profiles')
          .delete()
          .eq('user_id', aId)
          .select();
      // ignore: avoid_print
      print('RLS delete by B → ${deleted.length} rows');
      expect(deleted, isEmpty);
    } on PostgrestException catch (e) {
      // ignore: avoid_print
      print('RLS delete by B → denied (${e.code}: ${e.message})');
      expect(e.code, '42501');
    }

    // upsert ด้วย user_id ของ A -> INSERT/UPDATE policy ปฏิเสธ
    await expectLater(
      b.from('profiles').upsert({
        'user_id': aId,
        'display_name': 'hacked by B',
        'preferred_city': 'Nowhere',
      }),
      throwsA(isA<PostgrestException>()),
    );
    // ignore: avoid_print
    print('RLS upsert by B with A user_id → rejected');
  }, skip: skip);

  test('3. กลับเข้า A ตรวจว่าข้อมูลเดิมไม่เปลี่ยน', () async {
    await a.auth.signOut();
    a = await signIn(aEmail, aPassword);
    expect(await readOwn(a, aId), aProfile);
  }, skip: skip);
}
