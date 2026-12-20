// Live integration test: Supabase Auth จริง + SQLite จริงบนอุปกรณ์ (ไม่ใช้ mock)
// flutter test integration_test/app_test.dart -d <device> \
//   --dart-define-from-file=dart_defines.local.json
// ใช้บัญชีทดสอบ A และ B เท่านั้น · ไม่ print อีเมล/รหัสผ่าน
import 'package:activity_weather/data/activity_database.dart';
import 'package:activity_weather/main.dart';
import 'package:activity_weather/screens/activity_form_page.dart';
import 'package:activity_weather/state/activity_store.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

const url = String.fromEnvironment('SUPABASE_URL');
const key = String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY');
const aEmail = String.fromEnvironment('RLS_A_EMAIL');
const aPassword = String.fromEnvironment('RLS_A_PASSWORD');
const bEmail = String.fromEnvironment('RLS_B_EMAIL');
const bPassword = String.fromEnvironment('RLS_B_PASSWORD');

// ignore: avoid_print
void log(String m) => print('LIVE ${DateTime.now().toIso8601String()} $m');

Future<void> pumpUntil(WidgetTester tester, bool Function() done,
    {Duration timeout = const Duration(seconds: 20)}) async {
  final end = DateTime.now().add(timeout);
  while (DateTime.now().isBefore(end)) {
    await tester.pump(const Duration(milliseconds: 250));
    if (done()) return;
  }
}

Future<void> pumpUntilFound(WidgetTester tester, Finder f) =>
    pumpUntil(tester, () => f.evaluate().isNotEmpty);

Future<void> pumpUntilGone(WidgetTester tester, Finder f) =>
    pumpUntil(tester, () => f.evaluate().isEmpty);

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('ออกจากระบบ และเปลี่ยนบัญชี A → B (live)', (tester) async {
    expect([url, key, aEmail, aPassword, bEmail, bPassword].every((v) => v.isNotEmpty),
        isTrue,
        reason: 'ต้องใส่ค่าใน dart_defines.local.json');

    await Supabase.initialize(url: url, publishableKey: key);
    final auth = Supabase.instance.client.auth;
    await auth.signOut();

    final db = await openActivityDatabase();
    final store = ActivityStore(db: db, currentUserId: () => auth.currentUser?.id);
    auth.onAuthStateChange.listen((_) => store.load());

    await tester.pumpWidget(MyApp(store: store));
    await tester.pump();

    final title = 'W8 live A ${DateTime.now().millisecondsSinceEpoch}';
    final titleFinder = find.text(title);

    Future<void> openAccount() async {
      await tester.tap(find.byKey(const Key('account_button')));
      await pumpUntil(
          tester,
          () =>
              find.byKey(const Key('sign_in_button')).evaluate().isNotEmpty ||
              find.byKey(const Key('sign_out_button')).evaluate().isNotEmpty);
    }

    Future<void> backToList() async {
      await tester.pageBack();
      await pumpUntilFound(tester, find.byKey(const Key('add_activity_fab')));
      await tester.pump(const Duration(seconds: 1)); // รอ store.load()
    }

    Future<void> signIn(String email, String password, String who) async {
      await openAccount();
      await tester.enterText(find.byKey(const Key('email_input')), email);
      await tester.enterText(find.byKey(const Key('password_input')), password);
      await tester.tap(find.byKey(const Key('sign_in_button')));
      await pumpUntilFound(tester, find.byKey(const Key('sign_out_button')));
      expect(find.byKey(const Key('sign_out_button')), findsOneWidget,
          reason: 'เข้าสู่ระบบ $who ไม่สำเร็จ');
      log('signed in as $who');
      await backToList();
    }

    Future<void> signOut(String who) async {
      await openAccount();
      await tester.tap(find.byKey(const Key('sign_out_button')));
      await pumpUntilFound(tester, find.byKey(const Key('sign_in_button')));
      expect(find.byKey(const Key('sign_in_button')), findsOneWidget);
      expect(auth.currentUser, isNull);
      log('signed out $who (session cleared)');
      await backToList();
    }

    /// คืนข้อความผลการบันทึกที่หน้าจอแสดง
    Future<String?> addActivity(String name) async {
      await tester.tap(find.byKey(const Key('add_activity_fab')));
      await pumpUntilFound(tester, find.byKey(const Key('name_input')));
      await tester.enterText(find.byKey(const Key('name_input')), name);
      await tester.tap(find.byKey(const Key('category_dropdown')));
      await pumpUntilFound(tester, find.text('สุขภาพ'));
      await tester.tap(find.text('สุขภาพ').last);
      await tester.pump(const Duration(milliseconds: 500));
      await tester.tap(find.byKey(const Key('submit_button')));
      await pumpUntilFound(tester, find.byKey(const Key('submit_result')));
      final resultFinder = find.byKey(const Key('submit_result'));
      final result = resultFinder.evaluate().isEmpty
          ? null
          : (resultFinder.evaluate().first.widget as Text).data;
      log('form still open after submit: '
          '${find.byType(ActivityFormPage).evaluate().isNotEmpty}');
      await pumpUntilGone(tester, find.byType(ActivityFormPage));
      if (find.byType(ActivityFormPage).evaluate().isNotEmpty) {
        await tester.pageBack();
      }
      await pumpUntilFound(tester, find.byKey(const Key('add_activity_fab')));
      await tester.pump(const Duration(seconds: 1));
      return result;
    }

    // 1) A เข้าสู่ระบบ สร้างกิจกรรม
    await signIn(aEmail, aPassword, 'A');
    final aResult = await addActivity(title);
    log('A add activity → "$aResult"');
    expect(titleFinder, findsOneWidget, reason: 'A ต้องเห็นกิจกรรมที่สร้าง');
    log('A sees own activity: true (items=${store.activities.length})');

    // 1b) เปิดแอปใหม่: สร้าง store และเปิดฐานข้อมูลใหม่ แล้ว pump แอปใหม่ทั้งหมด
    //     (จำลองการเปิดแอปใหม่ใน process เดิม · session ของ Supabase ยังอยู่)
    await tester.pumpWidget(const SizedBox());
    final db2 = await openActivityDatabase();
    final store2 =
        ActivityStore(db: db2, currentUserId: () => auth.currentUser?.id);
    await store2.load();
    await tester.pumpWidget(MyApp(store: store2));
    await pumpUntilFound(tester, titleFinder);
    log('after reopen: signed in=${auth.currentUser != null} '
        'A activity visible=${titleFinder.evaluate().isNotEmpty}');
    expect(titleFinder, findsOneWidget, reason: 'เปิดแอปใหม่แล้วกิจกรรมต้องยังอยู่');
    // กลับไปใช้ store เดิมต่อ (ผูกกับ onAuthStateChange แล้ว)
    // ถอดหน้าจอออกก่อน เพื่อไม่ให้ State ของหน้ารายการยังอ้าง store2
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(MyApp(store: store));
    await tester.pump(const Duration(seconds: 1));

    // 2) ออกจากระบบ
    await signOut('A');
    log('after sign out: A activity visible=${titleFinder.evaluate().isNotEmpty} '
        'items=${store.activities.length}');
    expect(titleFinder, findsNothing);
    expect(store.activities, isEmpty);

    // 2b) ยังไม่ login แล้วกดเพิ่มกิจกรรม: ต้องแจ้ง "กรุณาเข้าสู่ระบบก่อน" และไม่เปิดฟอร์ม
    await tester.tap(find.byKey(const Key('add_activity_fab')));
    await pumpUntilFound(tester, find.text('กรุณาเข้าสู่ระบบก่อน'));
    log('signed-out tap add: snackbar=${find.text('กรุณาเข้าสู่ระบบก่อน').evaluate().isNotEmpty} '
        'form opened=${find.byType(ActivityFormPage).evaluate().isNotEmpty} '
        'items=${store.activities.length}');
    expect(find.text('กรุณาเข้าสู่ระบบก่อน'), findsOneWidget);
    expect(find.byType(ActivityFormPage), findsNothing);
    expect(store.activities, isEmpty);
    await tester.pump(const Duration(seconds: 5)); // รอ SnackBar หาย

    // 3) B เข้าสู่ระบบ ต้องไม่เห็นกิจกรรมของ A
    await signIn(bEmail, bPassword, 'B');
    log('B sees A activity: ${titleFinder.evaluate().isNotEmpty} '
        '(B items=${store.activities.length})');
    expect(titleFinder, findsNothing, reason: 'B ต้องไม่เห็นกิจกรรมของ A');
    await signOut('B');

    // 4) กลับเข้า A กิจกรรมเดิมต้องยังอยู่
    await signIn(aEmail, aPassword, 'A');
    log('A again sees own activity: ${titleFinder.evaluate().isNotEmpty}');
    expect(titleFinder, findsOneWidget);

    // ล้างข้อมูลทดสอบ
    await db.delete('activities', where: 'title = ?', whereArgs: [title]);
    await auth.signOut();
  });
}
