import 'package:activity_weather/screens/profile_form.dart';
import 'package:activity_weather/state/profile_actions.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class FakeProfileActions extends ProfileActions {
  FakeProfileActions({this.stored, this.failLoad = false})
      : super(
          SupabaseClient(
            'http://localhost',
            'test-key',
            authOptions: const AuthClientOptions(autoRefreshToken: false),
          ),
          'user-a',
        );

  Profile? stored;
  bool failLoad;

  @override
  Future<Profile?> load() async {
    if (failLoad) throw Exception('offline');
    return stored;
  }

  @override
  Future<void> save(Profile profile) async => stored = profile;
}

void main() {
  Future<void> open(WidgetTester tester, FakeProfileActions actions) async {
    await tester.pumpWidget(
      MaterialApp(home: Scaffold(body: ProfileForm(actions: actions))),
    );
    await tester.pumpAndSettle();
  }

  final name = find.byKey(const Key('display_name_input'));
  final city = find.byKey(const Key('preferred_city_input'));
  final button = find.byKey(const Key('profile_button'));

  testWidgets('แสดง profile เดิม แล้วบันทึกค่าใหม่ เมืองว่างเป็น null',
      (tester) async {
    final actions = FakeProfileActions(
      stored: const Profile(displayName: 'Old', preferredCity: 'Korat'),
    );
    await open(tester, actions);
    expect(find.text('Old'), findsOneWidget);
    expect(find.text('Korat'), findsOneWidget);

    await tester.enterText(name, ' New ');
    await tester.enterText(city, ' ');
    await tester.tap(button);
    await tester.pumpAndSettle();
    expect(find.text('บันทึกโปรไฟล์แล้ว'), findsOneWidget);
    expect(actions.stored!.displayName, 'New');
    expect(actions.stored!.preferredCity, isNull);
  });

  testWidgets('ชื่อว่าง -> ไม่บันทึก', (tester) async {
    final actions = FakeProfileActions();
    await open(tester, actions);
    await tester.tap(button);
    await tester.pumpAndSettle();
    expect(find.text('กรุณากรอกชื่อที่แสดง'), findsOneWidget);
    expect(actions.stored, isNull);
  });

  testWidgets('โหลดไม่ได้ -> ไม่ให้แก้ จนกว่าจะโหลดใหม่สำเร็จ', (tester) async {
    final actions = FakeProfileActions(failLoad: true);
    await open(tester, actions);
    expect(name, findsNothing);

    actions.failLoad = false;
    await tester.tap(button);
    await tester.pumpAndSettle();
    expect(name, findsOneWidget);
  });
}
