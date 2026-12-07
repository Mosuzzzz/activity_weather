import 'dart:async';
import 'dart:convert';

import 'package:activity_weather/screens/auth_page.dart';
import 'package:activity_weather/state/auth_actions.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class FakeAuthActions extends AuthActions {
  FakeAuthActions()
    : super(
        SupabaseClient(
          'http://localhost',
          'test-key',
          authOptions: const AuthClientOptions(autoRefreshToken: false),
        ),
      );

  final result = Completer<AuthResponse>();
  int calls = 0;

  @override
  Future<AuthResponse> signIn(String email, String password) {
    calls++;
    return result.future;
  }

  String? signUpName;

  @override
  Future<AuthResponse> signUp(String email, String password, String name) {
    calls++;
    signUpName = name;
    return result.future;
  }
}

/// client ที่มี session อยู่แล้ว (ไม่ต่อ network) และออกจากระบบได้
class SignedInAuthActions extends FakeAuthActions {
  bool signedIn = true;
  final _signedOut = SupabaseClient(
    'http://localhost',
    'test-key',
    authOptions: const AuthClientOptions(autoRefreshToken: false),
  );

  @override
  SupabaseClient get client => signedIn ? super.client : _signedOut;

  Future<void> signInForTest() => super.client.auth.setInitialSession(
    jsonEncode({
      'access_token': 'token',
      'token_type': 'bearer',
      'expires_in': 3600,
      'refresh_token': 'refresh',
      'user': {
        'id': 'user-a',
        'aud': 'authenticated',
        'email': 'a@test.dev',
        'created_at': '2026-01-01T00:00:00Z',
        'app_metadata': {},
        'user_metadata': {},
      },
    }),
  );

  @override
  Future<void> signOut() async => signedIn = false;
}

void main() {
  Future<FakeAuthActions> open(WidgetTester tester) async {
    final actions = FakeAuthActions();
    await tester.pumpWidget(MaterialApp(home: AuthPage(actions: actions)));
    return actions;
  }

  Future<void> fill(WidgetTester tester) async {
    await tester.enterText(find.byKey(const Key('email_input')), 'a@test.dev');
    await tester.enterText(find.byKey(const Key('password_input')), 'secret1');
  }

  testWidgets('ข้อมูลไม่ครบ -> ไม่เรียก Auth', (tester) async {
    final actions = await open(tester);
    await tester.tap(find.byKey(const Key('sign_in_button')));
    await tester.pump();
    expect(find.text('กรุณากรอกอีเมลให้ถูกต้อง'), findsOneWidget);
    expect(actions.calls, 0);
  });

  testWidgets('เข้าใช้ไม่ผ่าน -> แสดง loading แล้วแสดง error', (tester) async {
    final actions = await open(tester);
    await fill(tester);
    await tester.tap(find.byKey(const Key('sign_in_button')));
    await tester.pump();
    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    actions.result.completeError(
      const AuthException('Invalid login', code: 'invalid_credentials'),
    );
    await tester.pumpAndSettle();
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.text('อีเมลหรือรหัสผ่านไม่ถูกต้อง'), findsOneWidget);
  });

  testWidgets('สมัครโดยไม่กรอกชื่อ -> ไม่เรียก Auth', (tester) async {
    final actions = await open(tester);
    await tester.tap(find.byKey(const Key('go_sign_up_button')));
    await tester.pumpAndSettle();
    await fill(tester);
    await tester.tap(find.byKey(const Key('sign_up_button')));
    await tester.pump();
    expect(find.text('กรุณากรอกชื่อ'), findsOneWidget);
    expect(actions.calls, 0);
  });

  testWidgets(
    'สมัครแล้วไม่มี session -> กลับหน้าเข้าใช้และแจ้งให้ยืนยันอีเมล',
    (tester) async {
      final actions = await open(tester);
      await tester.tap(find.byKey(const Key('go_sign_up_button')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('name_input')), findsOneWidget);

      await tester.enterText(find.byKey(const Key('name_input')), 'Mo');
      await fill(tester);
      await tester.tap(find.byKey(const Key('sign_up_button')));
      actions.result.complete(AuthResponse());
      await tester.pumpAndSettle();

      expect(actions.signUpName, 'Mo');
      expect(find.byKey(const Key('name_input')), findsNothing);
      expect(find.byKey(const Key('sign_in_button')), findsOneWidget);
      expect(
        find.text('สมัครแล้ว กรุณายืนยันอีเมลก่อนเข้าใช้'),
        findsOneWidget,
      );
    },
  );

  testWidgets('เข้าใช้แล้วเห็นหน้า profile, ออกจากระบบแล้วกลับหน้าเข้าใช้', (
    tester,
  ) async {
    final actions = SignedInAuthActions();
    await tester.runAsync(actions.signInForTest);
    await tester.pumpWidget(MaterialApp(home: AuthPage(actions: actions)));
    expect(find.text('เข้าใช้ด้วย a@test.dev'), findsOneWidget);
    expect(find.byKey(const Key('sign_out_button')), findsOneWidget);

    await tester.tap(find.byKey(const Key('sign_out_button')));
    await tester.pumpAndSettle();
    expect(find.text('ยังไม่ได้เข้าใช้'), findsOneWidget);
    expect(find.byKey(const Key('sign_in_button')), findsOneWidget);
    expect(find.text('ออกจากระบบแล้ว'), findsOneWidget);
  });
}
