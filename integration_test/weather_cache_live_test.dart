// Live test: OpenWeather จริง + SQLite จริงบนอุปกรณ์ (ไม่ใช้ mock)
// รัน 2 รอบ:
//   1) ออนไลน์:  --dart-define=PHASE=online   → ดึงข้อมูลจริงและบันทึก cache
//   2) ปิดเน็ต (airplane mode) แล้ว --dart-define=PHASE=offline → ต้องแสดง cache
import 'dart:io';

import 'package:activity_weather/data/activity_database.dart';
import 'package:activity_weather/data/city_catalog.dart';
import 'package:activity_weather/data/weather_cache_repository.dart';
import 'package:activity_weather/screens/weather_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

const phase = String.fromEnvironment('PHASE');

Future<void> pumpUntilFound(WidgetTester tester, Finder f,
    {Duration timeout = const Duration(seconds: 20)}) async {
  final end = DateTime.now().add(timeout);
  while (DateTime.now().isBefore(end)) {
    await tester.pump(const Duration(milliseconds: 250));
    if (f.evaluate().isNotEmpty) return;
  }
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('weather live: phase=$phase', (tester) async {
    final db = await openActivityDatabase();
    final cache = WeatherCacheRepository(db);
    final city = cityCatalog.first;

    await tester.pumpWidget(
        MaterialApp(home: WeatherPage(cache: cache)));

    if (phase == 'online') {
      await pumpUntilFound(tester, find.byKey(const Key('weather_data')));
      expect(find.byKey(const Key('weather_error')), findsNothing);
      expect(find.byKey(const Key('weather_data')), findsOneWidget);
      final row = await cache.read(city.id);
      expect(row, isNotNull, reason: 'ต้องบันทึกลง weather_cache');
      // ignore: avoid_print
      print('LIVE online: ${row!.cityName} ${row.temperatureC} °C '
          '"${row.description}" fetched ${row.fetchedAtUtc.toIso8601String()}');
    } else if (phase == 'offline') {
      // ignore: avoid_print
      print('LIVE offline: cache row before fetch = '
          '${await cache.read(city.id) != null}');
      await pumpUntilFound(tester, find.byKey(const Key('cached_label')));
      final err = find.byKey(const Key('weather_error'));
      if (err.evaluate().isNotEmpty) {
        final texts = find
            .descendant(of: err, matching: find.byType(Text))
            .evaluate()
            .map((e) => (e.widget as Text).data);
        // ignore: avoid_print
        print('LIVE offline error shown: $texts');
      }
      expect(find.byKey(const Key('weather_cached')), findsOneWidget);
      expect(find.byKey(const Key('cached_label')), findsOneWidget);
      final label = tester.widget<Text>(find.descendant(
          of: find.byKey(const Key('cached_label')),
          matching: find.byType(Text)).first);
      // ignore: avoid_print
      print('LIVE offline label: ${label.data}');
    } else if (phase == 'both') {
      // 1) ออนไลน์: ดึงจริงและบันทึก cache
      await pumpUntilFound(tester, find.byKey(const Key('weather_data')));
      expect(find.byKey(const Key('weather_data')), findsOneWidget);
      final row = await cache.read(city.id);
      expect(row, isNotNull, reason: 'ต้องบันทึกลง weather_cache');
      // ignore: avoid_print
      print('LIVE online: ${row!.cityName} ${row.temperatureC} °C '
          '"${row.description}" fetched ${row.fetchedAtUtc.toIso8601String()}');
      // ignore: avoid_print
      print('LIVE waiting for airplane mode');

      // 2) รอให้เครื่องออฟไลน์จริง (ผู้ทดสอบเปิด airplane mode)
      var offline = false;
      for (var i = 0; i < 90 && !offline; i++) {
        await tester.runAsync(() => Future<void>.delayed(const Duration(seconds: 1)));
        final ok = await tester.runAsync(() async {
          try {
            final s = await Socket.connect('8.8.8.8', 53,
                timeout: const Duration(seconds: 2));
            s.destroy();
            return true;
          } catch (_) {
            return false;
          }
        });
        if (ok == false) offline = true;
      }
      expect(offline, isTrue, reason: 'เครื่องยังไม่ออฟไลน์');
      // ignore: avoid_print
      print('LIVE device offline confirmed');

      // 3) กดดึงข้อมูลอีกครั้งขณะออฟไลน์
      await tester.tap(find.byKey(const Key('refresh_weather_button')));
      await pumpUntilFound(tester, find.byKey(const Key('cached_label')));
      expect(find.byKey(const Key('weather_cached')), findsOneWidget);
      final label = tester.widget<Text>(find.descendant(
          of: find.byKey(const Key('cached_label')),
          matching: find.byType(Text)).first);
      // ignore: avoid_print
      print('LIVE offline label: ${label.data}');
    } else {
      fail('ต้องใส่ --dart-define=PHASE=online หรือ offline');
    }
  });
}
