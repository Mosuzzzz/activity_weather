# Action 3 — บันทึกผลทดลอง

แหล่งข้อมูล: **ข้อมูลจำลอง** (JSON จำลอง + `MockClient` ของ package http แทน server ไม่ได้เรียกบริการจริง)
วิธีรัน: `flutter test test/weather_api_test.dart` → `All tests passed!` (16 tests)

| กรณี | เงื่อนไขก่อนทดลอง | สิ่งที่ทดลอง | ผลที่คาดหวัง | ผลที่เกิดขึ้นจริง |
| --- | --- | --- | --- | --- |
| ข้อมูลถูกต้อง | ใช้ JSON จำลองที่มี field ครบ (temp 32.5, light rain) | ส่ง JSON ให้ parser ผ่าน WeatherApi และเปิด WeatherPage | แสดงอุณหภูมิและสภาพอากาศ | ผ่าน: ได้ WeatherSnapshot ครบทุก field, หน้าจอแสดง "32.5 °C" และ "light rain", loading หายไป |
| ข้อมูลไม่ครบ | ใช้ JSON จำลองที่ไม่มี main.temp | ส่ง JSON ให้ parser ผ่าน WeatherApi และเปิด WeatherPage | แจ้งข้อมูลไม่ถูกต้อง | ผ่าน: แจ้ง "ข้อมูลอากาศไม่ถูกต้อง: main.temp ต้องเป็น number", loading หายไป |
| HTTP error | จำลอง status 401 และ 429 | เรียกผ่าน client จำลอง | แจ้งข้อผิดพลาดและหยุดโหลด | ผ่าน: 401 แจ้ง "คำขอไม่ได้รับอนุญาต กรุณาตรวจสอบ API key", 429 แจ้ง "เรียกบริการเกินข้อกำหนด กรุณาลองใหม่ภายหลังและตรวจ quota", loading หายไป |
| Timeout | จำลอง response ที่ไม่ตอบกลับเลย (ช้ากว่า 10 วินาที) | ทดลองเรียก request แล้วรอ 11 วินาที | แจ้ง timeout และหยุดโหลด | ผ่าน: แจ้ง "รอข้อมูลเกิน 10 วินาที กรุณาลองใหม่", loading หายไป |

## รายละเอียดเพิ่มเติม

## ไฟล์ที่แก้ไข
- `pubspec.yaml`, `pubspec.lock` — เพิ่ม package `http: ^1.7.0`
- `lib/models/weather_snapshot.dart` — โครงสร้างข้อมูลอากาศ + parser ที่ตรวจ field และชนิดข้อมูล
- `lib/data/weather_api.dart` — สร้าง URI, ส่ง request (timeout 10 วินาที), ตรวจ status และชนิด JSON
- `lib/screens/weather_page.dart` — หน้าจอเลือกเมืองจาก City Catalog แสดง loading / ข้อมูล / ข้อผิดพลาด
- `lib/screens/activity_list_page.dart` — ปุ่ม ☀ บน AppBar เปิดหน้าข้อมูลอากาศ
- `test/weather_api_test.dart` — ชุดทดสอบกรณีถูกต้องและผิดพลาด

## API key
- ไม่ฝัง key ใน source: รับผ่าน `--dart-define` เฉพาะเครื่อง
  `flutter run --dart-define=OPENWEATHER_API_KEY=<ซ่อน API key> ...`
- ถ้าไม่ได้ตั้งค่า key แอปจะไม่ส่ง request และแจ้ง "ยังไม่ได้ตั้งค่า API key"
- ข้อความ error ที่แสดงผู้ใช้ไม่มี URL หรือ key

## Field ที่กำหนดและการตรวจ (จาก field map Act 2)
| Field | ชนิดที่ต้องเป็น | ใช้ใน WeatherSnapshot |
| --- | --- | --- |
| coord.lat, coord.lon | number (และอยู่ในช่วงพิกัด) | latitude, longitude |
| main.temp | number | temperatureC |
| weather[0].description | string (weather ต้องเป็น list ไม่ว่าง) | description |
| dt | int (Unix timestamp) | observedAtUtc |
| — | เวลาที่แอปดึงสำเร็จ | fetchedAtUtc |

ลำดับการตรวจ: status ต้องเป็น 200 → `jsonDecode` ต้องได้ `Map<String, dynamic>` → ตรวจ field และชนิดทีละตัว
ไม่ผ่านข้อใดข้อหนึ่ง → แสดงข้อผิดพลาด และหยุด loading ทุกกรณี (`finally`)

## ผลการทดลอง

### ก) ทดสอบอัตโนมัติ (ข้อมูลจำลอง)
ผล 4 กรณีหลักอยู่ในตารางด้านบน

กรณีเพิ่มเติม (ผ่านทั้งหมด): body เป็น JSON array, body ไม่ใช่ JSON, `main.temp` เป็น string,
`weather` เป็น list ว่าง, HTTP 503, ไม่มี API key (ไม่ส่ง request), request มี lat/lon/appid/units=metric ถูกต้อง

ผลรวม: `All tests passed!` (16 tests)

### ข) ทดลองกับบริการจริง
| กรณี | เงื่อนไขก่อนทดลอง | สิ่งที่ทดลอง | ผลที่คาดหวัง | ผลจริง |
| --- | --- | --- | --- | --- |
| เรียกบริการจริง | key ของตนเอง, เมือง Nakhon Ratchasima | รันแอป เปิดหน้าข้อมูลอากาศ | แสดงข้อมูลอากาศ | (กรอกหลังรันแอป) |

หมายเหตุ: ใน Act 2 บริการจริงตอบ HTTP 401 "Invalid API key" — หาก key ยังใช้ไม่ได้ แอปจะแสดง
"คำขอไม่ได้รับอนุญาต กรุณาตรวจสอบ API key" และหยุด loading ให้บันทึกผลนั้นตามจริง

## คำถาม: ทำไมต้องตรวจชนิดข้อมูลหลัง jsonDecode()?
`jsonDecode()` คืนค่าเป็น `dynamic` — อาจเป็น Map, List, String, number หรือ null ก็ได้ ขึ้นกับ body ที่ server ส่งมา
ถ้านำไปใช้ทันทีโดยไม่ตรวจ เช่น `data['main']['temp']` เมื่อ body เป็น array หรือ `main.temp` หายไป/เป็น string
แอปจะ crash ตอน runtime หรือแสดงค่าผิด การตรวจว่าเป็น `Map<String, dynamic>` และตรวจทุก field ที่ใช้
ทำให้ข้อมูลผิดรูปแบบกลายเป็นข้อผิดพลาดที่ควบคุมได้ (แจ้งผู้ใช้ + หยุด loading) แทนที่จะพังทั้งหน้าจอ
