import 'dart:async';

import 'package:activity_weather/data/profile_repository.dart';
import 'package:activity_weather/screens/profile_form.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class FakeProfileRepository extends ProfileRepository {
  FakeProfileRepository({
    this.stored,
    this.failLoad = false,
    this.signedIn = true,
  }) : super(
         SupabaseClient(
           'http://localhost',
           'test-key',
           authOptions: const AuthClientOptions(autoRefreshToken: false),
         ),
       );

  Map<String, dynamic>? stored;
  bool failLoad;
  bool signedIn;

  /// ถ้าตั้งไว้ readProfile จะรอจนกว่า complete (ใช้ดู loading)
  Completer<void>? loadGate;
  bool failSave = false;

  @override
  Future<Map<String, dynamic>?> readProfile() async {
    await loadGate?.future;
    if (failLoad) throw Exception('offline');
    return stored;
  }

  @override
  Future<void> saveProfile({required String name, required String city}) async {
    if (!signedIn) throw StateError('กรุณาเข้าสู่ระบบก่อนบันทึก');
    if (failSave) {
      throw const PostgrestException(message: 'permission denied');
    }
    stored = {'display_name': name, 'preferred_city': city};
  }
}

void main() {
  Future<void> open(WidgetTester tester, FakeProfileRepository repo) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: ProfileForm(repository: repo)),
      ),
    );
    await tester.pumpAndSettle();
  }

  final name = find.byKey(const Key('display_name_input'));
  final city = find.byKey(const Key('preferred_city_input'));
  final button = find.byKey(const Key('profile_button'));

  testWidgets('แสดง profile เดิม แล้วบันทึกค่าใหม่', (tester) async {
    final repo = FakeProfileRepository(
      stored: {'display_name': 'Old', 'preferred_city': 'Korat'},
    );
    await open(tester, repo);
    expect(find.text('Old'), findsOneWidget);
    expect(find.text('Korat'), findsOneWidget);

    await tester.enterText(name, ' New ');
    await tester.enterText(city, ' Khon Kaen ');
    await tester.tap(button);
    await tester.pumpAndSettle();
    expect(find.text('บันทึกโปรไฟล์แล้ว'), findsOneWidget);
    expect(repo.stored!['display_name'], 'New');
    expect(repo.stored!['preferred_city'], 'Khon Kaen');
  });

  testWidgets('เมืองว่าง -> ไม่บันทึก', (tester) async {
    final repo = FakeProfileRepository();
    await open(tester, repo);
    await tester.enterText(name, 'Mo');
    await tester.enterText(city, ' ');
    await tester.tap(button);
    await tester.pumpAndSettle();
    expect(find.text('กรุณากรอกเมืองที่ชอบ'), findsOneWidget);
    expect(repo.stored, isNull);
  });

  testWidgets('ยังไม่มี row -> แสดง form ว่าง, ชื่อว่างไม่บันทึก', (
    tester,
  ) async {
    final repo = FakeProfileRepository();
    await open(tester, repo);
    expect(name, findsOneWidget);
    await tester.tap(button);
    await tester.pumpAndSettle();
    expect(find.text('กรุณากรอกชื่อที่แสดง'), findsOneWidget);
    expect(repo.stored, isNull);
  });

  testWidgets('ไม่มี session ตอนบันทึก -> แสดง error', (tester) async {
    final repo = FakeProfileRepository(signedIn: false);
    await open(tester, repo);
    await tester.enterText(name, 'Mo');
    await tester.enterText(city, 'Korat');
    await tester.tap(button);
    await tester.pumpAndSettle();
    expect(find.text('กรุณาเข้าสู่ระบบก่อนบันทึก'), findsOneWidget);
    expect(repo.stored, isNull);
  });

  testWidgets('โหลดไม่ได้ -> ไม่ให้แก้ จนกว่าจะโหลดใหม่สำเร็จ', (tester) async {
    final repo = FakeProfileRepository(failLoad: true);
    await open(tester, repo);
    expect(name, findsNothing);

    repo.failLoad = false;
    await tester.tap(button);
    await tester.pumpAndSettle();
    expect(name, findsOneWidget);
  });

  testWidgets('ไม่มีข้อมูล -> แสดง loading แล้วแสดง form ว่าง', (tester) async {
    final repo = FakeProfileRepository()..loadGate = Completer<void>();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: ProfileForm(repository: repo)),
      ),
    );
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(name, findsNothing);

    repo.loadGate!.complete();
    await tester.pumpAndSettle();
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(tester.widget<TextFormField>(name).controller!.text, isEmpty);
    expect(tester.widget<TextFormField>(city).controller!.text, isEmpty);
  });

  testWidgets('บันทึกแล้วออกจากหน้า เปิดใหม่ยังเห็นค่าเดิม', (tester) async {
    final repo = FakeProfileRepository();
    await open(tester, repo);
    await tester.enterText(name, 'Mo');
    await tester.enterText(city, 'Korat');
    await tester.tap(button);
    await tester.pumpAndSettle();

    // ออกจากหน้า (ทิ้ง widget เดิม) แล้วเปิดใหม่ -> โหลดจาก repository
    await tester.pumpWidget(const SizedBox());
    await open(tester, repo);
    expect(find.text('Mo'), findsOneWidget);
    expect(find.text('Korat'), findsOneWidget);
  });

  testWidgets('บันทึกไม่ผ่าน (RLS) -> แสดง error', (tester) async {
    final repo = FakeProfileRepository()..failSave = true;
    await open(tester, repo);
    await tester.enterText(name, 'Mo');
    await tester.enterText(city, 'Korat');
    await tester.tap(button);
    await tester.pumpAndSettle();
    expect(find.text('permission denied'), findsOneWidget);
  });
}
