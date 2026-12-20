import 'package:activity_weather/data/city_catalog.dart';
import 'package:activity_weather/models/weather_snapshot.dart';
import 'package:flutter_test/flutter_test.dart';

// Fixture: JSON อากาศจำลอง (ไม่ได้เรียกบริการจริง)
Map<String, dynamic> validFixture() => {
      'coord': {'lat': 13.75, 'lon': 100.50},
      'main': {'temp': 31.5},
      'weather': [
        {'description': 'light rain'},
      ],
      'dt': 1792830600,
    };

final city = cityCatalog.first;
final fetchedAt = DateTime.utc(2026, 12, 20, 10);

WeatherSnapshot parse(Map<String, dynamic> json) =>
    WeatherSnapshot.fromJson(json, city: city, fetchedAtUtc: fetchedAt);

void main() {
  // กรณีถูกต้อง: ตัวอย่างจากผู้สอน (ปรับให้ตรงกับ fromJson ของโปรเจกต์)
  test('parses temperature and description', () {
    final result = parse(validFixture());

    expect(result.temperatureC, 31.5);
    expect(result.description, 'light rain');
  });

  // กรณี JSON ผิดรูปแบบ: ผลที่คาด = throw FormatException
  test('throws FormatException when main.temp is missing', () {
    final json = validFixture()..['main'] = <String, dynamic>{};

    expect(() => parse(json), throwsFormatException);
  });

  test('throws FormatException when weather list is empty', () {
    final json = validFixture()..['weather'] = <dynamic>[];

    expect(() => parse(json), throwsFormatException);
  });
}
