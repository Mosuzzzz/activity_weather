import '../data/city_catalog.dart';

/// ข้อมูลอากาศที่ตรวจแล้ว พร้อมใช้ในแอป
///
/// สร้างได้ทางเดียวผ่าน [WeatherSnapshot.fromJson] ซึ่งตรวจ field ที่จำเป็น
/// และชนิดข้อมูลก่อน หากไม่ครบหรือชนิดผิดจะ throw [FormatException]
class WeatherSnapshot {
  const WeatherSnapshot({
    required this.cityId,
    required this.cityName,
    required this.latitude,
    required this.longitude,
    required this.temperatureC,
    required this.description,
    required this.observedAtUtc,
    required this.fetchedAtUtc,
  });

  final String cityId;
  final String cityName;

  /// พิกัดที่ผู้ให้บริการตอบกลับ (coord.lat / coord.lon)
  final double latitude;
  final double longitude;

  /// main.temp เมื่อขอด้วย units=metric
  final double temperatureC;

  /// weather[0].description
  final String description;

  /// dt: เวลาของข้อมูลจากผู้ให้บริการ (Unix timestamp → UTC)
  final DateTime observedAtUtc;

  /// เวลาที่แอปดึงข้อมูลสำเร็จ
  final DateTime fetchedAtUtc;

  /// แปลง JSON object ของ OpenWeather Current Weather เป็น [WeatherSnapshot]
  factory WeatherSnapshot.fromJson(
    Map<String, dynamic> json, {
    required CatalogCity city,
    required DateTime fetchedAtUtc,
  }) {
    final coord = _map(json, 'coord');
    final main = _map(json, 'main');
    final weather = json['weather'];
    if (weather is! List || weather.isEmpty) {
      throw const FormatException('weather ต้องเป็น list ที่ไม่ว่าง');
    }
    final first = weather.first;
    if (first is! Map<String, dynamic>) {
      throw const FormatException('weather[0] ต้องเป็น object');
    }
    final description = first['description'];
    if (description is! String || description.trim().isEmpty) {
      throw const FormatException('weather[0].description ต้องเป็น string');
    }

    final latitude = _number(coord, 'lat', 'coord.lat');
    final longitude = _number(coord, 'lon', 'coord.lon');
    if (latitude < -90 || latitude > 90 || longitude < -180 || longitude > 180) {
      throw const FormatException('coord อยู่นอกช่วงพิกัด');
    }

    final dt = json['dt'];
    if (dt is! int) {
      throw const FormatException('dt ต้องเป็นจำนวนเต็ม (Unix timestamp)');
    }

    return WeatherSnapshot(
      cityId: city.id,
      cityName: city.name,
      latitude: latitude,
      longitude: longitude,
      temperatureC: _number(main, 'temp', 'main.temp'),
      description: description,
      observedAtUtc:
          DateTime.fromMillisecondsSinceEpoch(dt * 1000, isUtc: true),
      fetchedAtUtc: fetchedAtUtc.toUtc(),
    );
  }

  static Map<String, dynamic> _map(Map<String, dynamic> json, String key) {
    final value = json[key];
    if (value is! Map<String, dynamic>) {
      throw FormatException('$key ต้องเป็น object');
    }
    return value;
  }

  static double _number(Map<String, dynamic> json, String key, String path) {
    final value = json[key];
    if (value is! num) {
      throw FormatException('$path ต้องเป็น number');
    }
    return value.toDouble();
  }
}
