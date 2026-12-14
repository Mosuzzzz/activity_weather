/// แคตตาล็อกเมืองที่ตรวจพิกัดแล้ว (ยังไม่เรียก API ในกิจกรรมนี้)
///
/// แหล่งหลัก: GeoNames (ระบุ geonameId เปิดตรวจได้)
/// แหล่งเทียบ: Wikipedia (infobox Coordinates) — ต่างจาก GeoNames ไม่เกิน ~2 กม.
/// เพราะแต่ละแหล่งเลือกจุด "ใจกลางเมือง" ต่างกัน จึงถือว่าตรงกับเมืองเดียวกัน
/// ตรวจสอบเมื่อ 2026-12-14
class CatalogCity {
  const CatalogCity({
    required this.id,
    required this.name,
    required this.latitude,
    required this.longitude,
    required this.sourceUrl,
    required this.crossCheckUrl,
  })  : assert(latitude >= -90 && latitude <= 90, 'latitude out of range'),
        assert(longitude >= -180 && longitude <= 180, 'longitude out of range');

  final String id;
  final String name;
  final double latitude;
  final double longitude;

  /// แหล่งที่ใช้เป็นค่าพิกัดจริง
  final String sourceUrl;

  /// แหล่งที่สองที่ใช้เทียบว่าพิกัดตรงกับเมือง
  final String crossCheckUrl;
}

const List<CatalogCity> cityCatalog = [
  // GeoNames 1608529: 14.97066, 102.10196 (N 14°58′14″, E 102°06′07″)
  // Wikipedia: 14.98056, 102.10000
  CatalogCity(
    id: 'nakhon-ratchasima',
    name: 'Nakhon Ratchasima (Korat)',
    latitude: 14.97066,
    longitude: 102.10196,
    sourceUrl: 'https://www.geonames.org/1608529',
    crossCheckUrl: 'https://en.wikipedia.org/wiki/Nakhon_Ratchasima',
  ),
  // GeoNames 1609776: 16.44671, 102.83300 (N 16°26′48″, E 102°49′59″)
  // Wikipedia: 16.433, 102.833
  CatalogCity(
    id: 'khon-kaen',
    name: 'Khon Kaen',
    latitude: 16.44671,
    longitude: 102.83300,
    sourceUrl: 'https://www.geonames.org/1609776',
    crossCheckUrl: 'https://en.wikipedia.org/wiki/Khon_Kaen',
  ),
  // GeoNames 1609350: 13.75398, 100.50144 (N 13°45′14″, E 100°30′05″)
  // Wikipedia: 13.75250, 100.49417
  CatalogCity(
    id: 'bangkok',
    name: 'Bangkok',
    latitude: 13.75398,
    longitude: 100.50144,
    sourceUrl: 'https://www.geonames.org/1609350',
    crossCheckUrl: 'https://en.wikipedia.org/wiki/Bangkok',
  ),
];
