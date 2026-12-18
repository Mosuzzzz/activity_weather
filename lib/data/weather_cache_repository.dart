import 'package:sqflite/sqflite.dart';

import '../models/weather_snapshot.dart';

/// บันทึกและอ่านข้อมูลอากาศของแต่ละเมืองจากตาราง weather_cache
///
/// ใช้ [WeatherSnapshot.cityId] (CatalogCity.id) เป็น city_key ทั้งตอนบันทึกและอ่าน
/// เพื่อไม่ให้ข้อมูลปะปนข้ามเมือง
class WeatherCacheRepository {
  const WeatherCacheRepository(this.db);

  final DatabaseExecutor db;

  static const table = 'weather_cache';

  /// บันทึกทับแถวเดิมของเมืองนั้น (เก็บเฉพาะข้อมูลล่าสุดต่อเมือง)
  Future<void> save(WeatherSnapshot snapshot) async {
    await db.insert(
      table,
      {
        'city_key': snapshot.cityId,
        'city_name': snapshot.cityName,
        'latitude': snapshot.latitude,
        'longitude': snapshot.longitude,
        'temperature': snapshot.temperatureC,
        'description': snapshot.description,
        'observed_at_utc': snapshot.observedAtUtc.toUtc().toIso8601String(),
        'fetched_at_utc': snapshot.fetchedAtUtc.toUtc().toIso8601String(),
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  /// อ่านข้อมูลที่บันทึกไว้ของเมือง [cityKey]; ไม่มี → null
  Future<WeatherSnapshot?> read(String cityKey) async {
    final row = await readRow(cityKey);
    if (row == null) return null;
    return WeatherSnapshot(
      cityId: row['city_key'] as String,
      cityName: row['city_name'] as String,
      latitude: (row['latitude'] as num).toDouble(),
      longitude: (row['longitude'] as num).toDouble(),
      temperatureC: (row['temperature'] as num).toDouble(),
      description: row['description'] as String,
      observedAtUtc: DateTime.parse(row['observed_at_utc'] as String).toUtc(),
      fetchedAtUtc: DateTime.parse(row['fetched_at_utc'] as String).toUtc(),
    );
  }

  /// แถวดิบในฐานข้อมูล (ใช้แสดงเป็นหลักฐานใน debug mode)
  Future<Map<String, Object?>?> readRow(String cityKey) async {
    final rows = await db.query(
      table,
      where: 'city_key = ?',
      whereArgs: [cityKey],
      limit: 1,
    );
    return rows.isEmpty ? null : rows.first;
  }
}
