import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../models/weather_snapshot.dart';
import 'city_catalog.dart';

/// ประเภทข้อผิดพลาดตามตาราง HTTP response ในบทเรียน
enum WeatherErrorKind {
  missingKey,
  unauthorized,
  rateLimited,
  server,
  http,
  timeout,
  offline,
  invalidData,
}

class WeatherException implements Exception {
  const WeatherException(this.kind, this.message, {this.statusCode});

  final WeatherErrorKind kind;

  /// ข้อความภาษาไทยสำหรับแสดงผู้ใช้ (ไม่มี API key)
  final String message;
  final int? statusCode;

  @override
  String toString() => 'WeatherException($kind, $statusCode): $message';
}

/// ส่ง request ไป OpenWeather Current Weather และตรวจ response
///
/// API key ส่งเข้ามาจากภายนอก (เช่น --dart-define) ห้ามฝังในโค้ด
class WeatherApi {
  WeatherApi({
    required this.apiKey,
    http.Client? client,
    this.timeout = const Duration(seconds: 10),
    DateTime Function()? clock,
  })  : _client = client ?? http.Client(),
        _clock = clock ?? DateTime.now;

  /// อ่าน key จาก `--dart-define=OPENWEATHER_API_KEY=...`
  factory WeatherApi.fromEnvironment({http.Client? client}) => WeatherApi(
        apiKey: const String.fromEnvironment('OPENWEATHER_API_KEY'),
        client: client,
      );

  final String apiKey;
  final Duration timeout;
  final http.Client _client;
  final DateTime Function() _clock;

  Uri buildUri(CatalogCity city) => Uri.https(
        'api.openweathermap.org',
        '/data/2.5/weather',
        {
          'lat': '${city.latitude}',
          'lon': '${city.longitude}',
          'appid': apiKey,
          'units': 'metric',
        },
      );

  Future<WeatherSnapshot> fetchCurrent(CatalogCity city) async {
    if (apiKey.isEmpty) {
      throw const WeatherException(
        WeatherErrorKind.missingKey,
        'ยังไม่ได้ตั้งค่า API key (รันด้วย --dart-define=OPENWEATHER_API_KEY=...)',
      );
    }

    final http.Response response;
    try {
      response = await _client.get(buildUri(city)).timeout(timeout);
    } on TimeoutException {
      throw WeatherException(
        WeatherErrorKind.timeout,
        'รอข้อมูลเกิน ${timeout.inSeconds} วินาที กรุณาลองใหม่',
      );
    } on SocketException {
      throw const WeatherException(
        WeatherErrorKind.offline,
        'เชื่อมต่ออินเทอร์เน็ตไม่ได้',
      );
    } on http.ClientException {
      throw const WeatherException(
        WeatherErrorKind.offline,
        'เชื่อมต่อบริการข้อมูลอากาศไม่ได้',
      );
    }

    final status = response.statusCode;
    if (status != 200) {
      throw switch (status) {
        401 => WeatherException(WeatherErrorKind.unauthorized,
            'คำขอไม่ได้รับอนุญาต กรุณาตรวจสอบ API key',
            statusCode: status),
        429 => WeatherException(WeatherErrorKind.rateLimited,
            'เรียกบริการเกินข้อกำหนด กรุณาลองใหม่ภายหลังและตรวจ quota',
            statusCode: status),
        >= 500 => WeatherException(WeatherErrorKind.server,
            'ผู้ให้บริการมีปัญหา ไม่สามารถดึงข้อมูลได้',
            statusCode: status),
        _ => WeatherException(
            WeatherErrorKind.http, 'ดึงข้อมูลไม่สำเร็จ (HTTP $status)',
            statusCode: status),
      };
    }

    try {
      final decoded = jsonDecode(response.body);
      if (decoded is! Map<String, dynamic>) {
        throw const FormatException('Expected a JSON object');
      }
      return WeatherSnapshot.fromJson(decoded,
          city: city, fetchedAtUtc: _clock());
    } on FormatException catch (e) {
      throw WeatherException(
        WeatherErrorKind.invalidData,
        'ข้อมูลอากาศไม่ถูกต้อง: ${e.message}',
      );
    }
  }
}
