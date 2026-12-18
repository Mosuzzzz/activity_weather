import 'dart:async';
import 'dart:convert';

import 'package:activity_weather/data/city_catalog.dart';
import 'package:activity_weather/data/weather_api.dart';
import 'package:activity_weather/screens/weather_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

/// ข้อมูลจำลอง (ไม่ได้เรียกบริการจริง) รูปแบบเดียวกับ OpenWeather Current Weather
Map<String, dynamic> validJson() => {
      'coord': <String, dynamic>{'lon': 102.102, 'lat': 14.9707},
      'weather': [
        {'id': 500, 'main': 'Rain', 'description': 'light rain', 'icon': '10d'}
      ],
      'main': <String, dynamic>{'temp': 32.5, 'humidity': 60},
      'dt': 1764666000,
      'name': 'Nakhon Ratchasima',
      'cod': 200,
    };

const fakeKey = 'test-key-not-real';
final city = cityCatalog.first;
final fixedNow = DateTime.utc(2026, 12, 18, 3, 30);

WeatherApi apiReturning(int status, Object body,
        {Duration timeout = const Duration(seconds: 10)}) =>
    WeatherApi(
      apiKey: fakeKey,
      timeout: timeout,
      clock: () => fixedNow,
      client: MockClient((_) async =>
          http.Response(body is String ? body : jsonEncode(body), status)),
    );

Future<WeatherException> expectWeatherError(WeatherApi api) async {
  try {
    await api.fetchCurrent(city);
  } on WeatherException catch (e) {
    return e;
  }
  fail('ควร throw WeatherException');
}

void main() {
  group('WeatherApi request', () {
    test('ส่ง lat, lon, appid, units=metric ไปที่ /data/2.5/weather', () async {
      late Uri sent;
      final api = WeatherApi(
        apiKey: fakeKey,
        client: MockClient((req) async {
          sent = req.url;
          return http.Response(jsonEncode(validJson()), 200);
        }),
      );
      await api.fetchCurrent(city);
      expect(sent.host, 'api.openweathermap.org');
      expect(sent.path, '/data/2.5/weather');
      expect(sent.queryParameters, {
        'lat': '${city.latitude}',
        'lon': '${city.longitude}',
        'appid': fakeKey,
        'units': 'metric',
      });
    });

    test('ไม่มี API key: ไม่ส่ง request และแจ้งข้อผิดพลาด', () async {
      var called = false;
      final api = WeatherApi(
        apiKey: '',
        client: MockClient((_) async {
          called = true;
          return http.Response('{}', 200);
        }),
      );
      final e = await expectWeatherError(api);
      expect(e.kind, WeatherErrorKind.missingKey);
      expect(called, isFalse);
    });
  });

  group('Act 3 กรณีทดลอง (ข้อมูลจำลอง)', () {
    test('1. ข้อมูลถูกต้อง: ได้ WeatherSnapshot ครบ', () async {
      final s = await apiReturning(200, validJson()).fetchCurrent(city);
      expect(s.cityId, city.id);
      expect(s.cityName, city.name);
      expect(s.latitude, 14.9707);
      expect(s.longitude, 102.102);
      expect(s.temperatureC, 32.5);
      expect(s.description, 'light rain');
      expect(s.observedAtUtc, DateTime.utc(2025, 12, 2, 9, 0));
      expect(s.fetchedAtUtc, fixedNow);
    });

    test('2. ข้อมูลไม่ครบ: ไม่มี main.temp → invalidData', () async {
      final json = validJson();
      (json['main'] as Map).remove('temp');
      final e = await expectWeatherError(apiReturning(200, json));
      expect(e.kind, WeatherErrorKind.invalidData);
      expect(e.message, contains('main.temp'));
    });

    test('3a. HTTP 401 → unauthorized', () async {
      final e = await expectWeatherError(
          apiReturning(401, {'cod': 401, 'message': 'Invalid API key.'}));
      expect(e.kind, WeatherErrorKind.unauthorized);
      expect(e.statusCode, 401);
      expect(e.message, contains('API key'));
    });

    test('3b. HTTP 429 → rateLimited', () async {
      final e = await expectWeatherError(apiReturning(429, {'cod': 429}));
      expect(e.kind, WeatherErrorKind.rateLimited);
      expect(e.statusCode, 429);
    });

    test('4. Timeout: server ไม่ตอบภายในเวลาที่กำหนด → timeout', () async {
      final api = WeatherApi(
        apiKey: fakeKey,
        timeout: const Duration(milliseconds: 50),
        client: MockClient((_) => Completer<http.Response>().future),
      );
      final e = await expectWeatherError(api);
      expect(e.kind, WeatherErrorKind.timeout);
    });
  });

  group('ตรวจชนิดข้อมูลหลัง jsonDecode', () {
    test('HTTP 200 แต่ body เป็น JSON array → invalidData', () async {
      final e = await expectWeatherError(apiReturning(200, [1, 2, 3]));
      expect(e.kind, WeatherErrorKind.invalidData);
    });

    test('HTTP 200 แต่ body ไม่ใช่ JSON → invalidData', () async {
      final e = await expectWeatherError(apiReturning(200, '<html>oops'));
      expect(e.kind, WeatherErrorKind.invalidData);
    });

    test('main.temp เป็น string → invalidData', () async {
      final json = validJson();
      (json['main'] as Map)['temp'] = '32.5';
      final e = await expectWeatherError(apiReturning(200, json));
      expect(e.kind, WeatherErrorKind.invalidData);
    });

    test('weather เป็น list ว่าง → invalidData', () async {
      final json = validJson()..['weather'] = [];
      final e = await expectWeatherError(apiReturning(200, json));
      expect(e.kind, WeatherErrorKind.invalidData);
    });

    test('HTTP 503 → server', () async {
      final e = await expectWeatherError(apiReturning(503, 'down'));
      expect(e.kind, WeatherErrorKind.server);
    });
  });

  group('WeatherPage UI', () {
    Future<void> pumpPage(WidgetTester tester, WeatherApi api) =>
        tester.pumpWidget(MaterialApp(home: WeatherPage(api: api)));

    testWidgets('แสดง loading ก่อน แล้วแสดงข้อมูล', (tester) async {
      final gate = Completer<http.Response>();
      await pumpPage(
          tester,
          WeatherApi(
              apiKey: fakeKey, client: MockClient((_) => gate.future)));
      await tester.pump();
      expect(find.byKey(const Key('weather_loading')), findsOneWidget);

      gate.complete(http.Response(jsonEncode(validJson()), 200));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('weather_loading')), findsNothing);
      expect(find.byKey(const Key('weather_data')), findsOneWidget);
      expect(find.text('32.5 °C'), findsOneWidget);
      expect(find.text('light rain'), findsOneWidget);
    });

    testWidgets('ข้อมูลไม่ครบ: หยุด loading และแจ้งข้อมูลไม่ถูกต้อง',
        (tester) async {
      final json = validJson();
      (json['main'] as Map).remove('temp');
      await pumpPage(tester, apiReturning(200, json));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('weather_loading')), findsNothing);
      expect(find.byKey(const Key('weather_error')), findsOneWidget);
      expect(find.textContaining('ข้อมูลอากาศไม่ถูกต้อง'), findsOneWidget);
    });

    testWidgets('HTTP 401: หยุด loading และแสดงข้อความตรวจ API key',
        (tester) async {
      await pumpPage(tester, apiReturning(401, {'cod': 401}));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('weather_loading')), findsNothing);
      expect(find.textContaining('ตรวจสอบ API key'), findsOneWidget);
    });

    testWidgets('Timeout: หยุด loading และแจ้ง timeout', (tester) async {
      await pumpPage(
        tester,
        WeatherApi(
          apiKey: fakeKey,
          timeout: const Duration(seconds: 10),
          client: MockClient((_) => Completer<http.Response>().future),
        ),
      );
      await tester.pump();
      expect(find.byKey(const Key('weather_loading')), findsOneWidget);
      await tester.pump(const Duration(seconds: 11));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('weather_loading')), findsNothing);
      expect(find.textContaining('เกิน 10 วินาที'), findsOneWidget);
    });
  });
}
