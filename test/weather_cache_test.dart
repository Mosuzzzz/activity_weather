import 'dart:convert';
import 'dart:io';

import 'package:activity_weather/data/activity_database.dart';
import 'package:activity_weather/data/city_catalog.dart';
import 'package:activity_weather/data/weather_api.dart';
import 'package:activity_weather/data/weather_cache_repository.dart';
import 'package:activity_weather/models/weather_snapshot.dart';
import 'package:activity_weather/screens/weather_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// ข้อมูลจำลองทั้งหมด ไม่ได้เรียกบริการจริง
final cityA = cityCatalog[0]; // Nakhon Ratchasima
final cityB = cityCatalog[1]; // Khon Kaen
final fetchedA = DateTime.utc(2026, 12, 18, 3, 30); // 10:30 น. (UTC+7)

WeatherSnapshot snapshotFor(CatalogCity c, double temp, DateTime fetched) =>
    WeatherSnapshot(
      cityId: c.id,
      cityName: c.name,
      latitude: c.latitude,
      longitude: c.longitude,
      temperatureC: temp,
      description: 'light rain',
      observedAtUtc: DateTime.utc(2026, 12, 18, 3, 20),
      fetchedAtUtc: fetched,
    );

String jsonFor(double temp) => jsonEncode({
      'coord': {'lon': 102.102, 'lat': 14.9707},
      'weather': [
        {'description': 'light rain'}
      ],
      'main': {'temp': temp},
      'dt': 1797564000,
    });

WeatherApi onlineApi(double temp) => WeatherApi(
      apiKey: 'test-key-not-real',
      clock: () => fetchedA,
      client: MockClient((_) async => http.Response(jsonFor(temp), 200)),
    );

/// จำลองออฟไลน์: ทุก request โยน SocketException
WeatherApi offlineApi() => WeatherApi(
      apiKey: 'test-key-not-real',
      client: MockClient(
          (_) async => throw const SocketException('Network is unreachable')),
    );

Future<Database> openTestDb() => databaseFactoryFfi.openDatabase(
      inMemoryDatabasePath,
      options: OpenDatabaseOptions(
        version: activityDatabaseVersion,
        singleInstance: false,
        onCreate: onCreateActivityDatabase,
        onUpgrade: onUpgradeActivityDatabase,
      ),
    );

void main() {
  setUpAll(sqfliteFfiInit);

  group('schema และ migration', () {
    test('weather_cache เป็นตารางแยกจาก activities', () async {
      final db = await openTestDb();
      final tables = (await db.query('sqlite_master',
              columns: ['name'], where: "type = 'table'"))
          .map((r) => r['name'])
          .toSet();
      expect(tables, containsAll(['activities', 'weather_cache']));
      await db.close();
    });

    test('อัปเกรดจาก version 1 → 2: เพิ่ม weather_cache และกิจกรรมเดิมยังอยู่',
        () async {
      final dir = await Directory.systemTemp.createTemp('w7act4');
      final path = '${dir.path}/copy.db';
      // สร้างสำเนาฐานข้อมูล version 1 (มีแค่ activities) พร้อมข้อมูลเดิม
      final v1 = await databaseFactoryFfi.openDatabase(path,
          options: OpenDatabaseOptions(
              version: 1, onCreate: (db, _) => createActivitiesTable(db)));
      await v1.insert('activities', {
        'user_id': 'u1',
        'title': 'วิ่งตอนเช้า',
        'category': 'วิ่ง',
        'started_at': '2026-12-13T06:00:00',
      });
      await v1.close();

      final v2 = await databaseFactoryFfi.openDatabase(path,
          options: OpenDatabaseOptions(
            version: activityDatabaseVersion,
            onCreate: onCreateActivityDatabase,
            onUpgrade: onUpgradeActivityDatabase,
          ));
      expect(await v2.getVersion(), 2);
      expect(await v2.query('activities'), hasLength(1));
      await WeatherCacheRepository(v2)
          .save(snapshotFor(cityA, 32.5, fetchedA));
      expect(await v2.query('weather_cache'), hasLength(1));
      await v2.close();
      await dir.delete(recursive: true);
    });
  });

  group('WeatherCacheRepository', () {
    late Database db;
    late WeatherCacheRepository repo;
    setUp(() async {
      db = await openTestDb();
      repo = WeatherCacheRepository(db);
    });
    tearDown(() => db.close());

    test('บันทึกแล้วอ่านกลับได้ครบ เวลาเป็น UTC', () async {
      await repo.save(snapshotFor(cityA, 32.5, fetchedA));
      final s = await repo.read(cityA.id);
      expect(s, isNotNull);
      expect(s!.cityId, cityA.id);
      expect(s.cityName, cityA.name);
      expect(s.temperatureC, 32.5);
      expect(s.description, 'light rain');
      expect(s.fetchedAtUtc, fetchedA);
      expect(s.fetchedAtUtc.isUtc, isTrue);
      final row = await repo.readRow(cityA.id);
      expect(row!['fetched_at_utc'], '2026-12-18T03:30:00.000Z');
    });

    test('เมืองที่ยังไม่เคยบันทึก → null', () async {
      await repo.save(snapshotFor(cityA, 32.5, fetchedA));
      expect(await repo.read(cityB.id), isNull);
    });

    test('บันทึกซ้ำเมืองเดิม → ทับแถวเดิม ไม่ปนกับเมืองอื่น', () async {
      await repo.save(snapshotFor(cityA, 30, fetchedA));
      await repo.save(snapshotFor(cityB, 28, fetchedA));
      await repo.save(snapshotFor(cityA, 33, fetchedA));
      expect(await db.query('weather_cache'), hasLength(2));
      expect((await repo.read(cityA.id))!.temperatureC, 33);
      expect((await repo.read(cityB.id))!.temperatureC, 28);
    });
  });

  group('Act 4 กรณีทดลองบนหน้าจอ (ข้อมูลจำลอง)', () {
    late Database db;
    late WeatherCacheRepository repo;
    setUp(() async {
      db = await openTestDb();
      repo = WeatherCacheRepository(db);
    });
    tearDown(() => db.close());

    Future<void> pumpPage(WidgetTester tester, WeatherApi api) async {
      await tester.pumpWidget(
          MaterialApp(home: WeatherPage(api: api, cache: repo)));
      // sqflite ffi ทำงานนอก fake async ของ widget test
      await tester.runAsync(() => Future<void>.delayed(
          const Duration(milliseconds: 200)));
      await tester.pumpAndSettle();
    }

    Future<void> selectCity(WidgetTester tester, CatalogCity city) async {
      await tester.tap(find.byKey(const Key('city_dropdown')));
      await tester.pumpAndSettle();
      await tester.tap(find.text(city.name).last);
      await tester.runAsync(() => Future<void>.delayed(
          const Duration(milliseconds: 200)));
      await tester.pumpAndSettle();
    }

    testWidgets('1. ดึงสำเร็จ: แสดงข้อมูลสดและบันทึกลง weather_cache',
        (tester) async {
      await pumpPage(tester, onlineApi(32.5));
      expect(find.byKey(const Key('weather_data')), findsOneWidget);
      expect(find.byKey(const Key('cached_label')), findsNothing);
      final saved = await tester.runAsync(() => repo.read(cityA.id));
      expect(saved!.temperatureC, 32.5);
      expect(saved.fetchedAtUtc, fetchedA);
    });

    testWidgets('2. ออฟไลน์ มีข้อมูล: แสดง cache พร้อมป้ายและเวลาที่ดึง',
        (tester) async {
      await tester.runAsync(() => repo.save(snapshotFor(cityA, 32.5, fetchedA)));
      await pumpPage(tester, offlineApi());
      expect(find.byKey(const Key('weather_loading')), findsNothing);
      expect(find.byKey(const Key('weather_cached')), findsOneWidget);
      expect(find.textContaining('ข้อมูลที่บันทึกไว้ · ดึงข้อมูลล่าสุด'),
          findsOneWidget);
      expect(find.text(cityA.name), findsWidgets);
      expect(find.text('32.5 °C'), findsOneWidget);
    });

    testWidgets('3. ออฟไลน์ ไม่มีข้อมูล: แจ้งว่าไม่มีข้อมูลที่บันทึกไว้',
        (tester) async {
      await pumpPage(tester, offlineApi());
      expect(find.byKey(const Key('weather_loading')), findsNothing);
      expect(find.byKey(const Key('weather_error')), findsOneWidget);
      expect(find.textContaining('ไม่มีข้อมูลที่บันทึกไว้ของ ${cityA.name}'),
          findsOneWidget);
    });

    testWidgets('4. เปลี่ยนเมืองขณะออฟไลน์: ไม่แสดงข้อมูลเมือง A',
        (tester) async {
      await tester.runAsync(() => repo.save(snapshotFor(cityA, 32.5, fetchedA)));
      await pumpPage(tester, offlineApi());
      expect(find.text('32.5 °C'), findsOneWidget);

      await selectCity(tester, cityB);
      expect(find.text('32.5 °C'), findsNothing);
      expect(find.byKey(const Key('weather_cached')), findsNothing);
      expect(find.textContaining('ไม่มีข้อมูลที่บันทึกไว้ของ ${cityB.name}'),
          findsOneWidget);
    });

    testWidgets('4b. เปลี่ยนเมืองขณะออฟไลน์ และเมือง B มี cache: แสดงของ B',
        (tester) async {
      await tester.runAsync(() async {
        await repo.save(snapshotFor(cityA, 32.5, fetchedA));
        await repo.save(snapshotFor(cityB, 27.0, fetchedA));
      });
      await pumpPage(tester, offlineApi());
      await selectCity(tester, cityB);
      expect(find.text('32.5 °C'), findsNothing);
      expect(find.text('27.0 °C'), findsOneWidget);
      expect(find.byKey(const Key('cached_label')), findsOneWidget);
    });

    testWidgets('บันทึก SQLite ไม่สำเร็จ: แสดงข้อมูลสด แจ้งเตือน ไม่ติดป้าย cache',
        (tester) async {
      await tester.runAsync(() => db.execute('DROP TABLE weather_cache'));
      await pumpPage(tester, onlineApi(31.0));
      expect(find.byKey(const Key('weather_data')), findsOneWidget);
      expect(find.byKey(const Key('cached_label')), findsNothing);
      expect(find.text('บันทึกข้อมูลลงเครื่องไม่สำเร็จ'), findsOneWidget);
    });
  });
}
