# Act 2 · Unit และ Widget test

## ไฟล์ทดสอบและผลที่คาด

| ไฟล์ใน test/ | ชนิด | กรณีทดสอบ | ผลที่คาด | ผลจริง |
|---|---|---|---|---|
| activity_validator_test.dart | Unit | ชื่อว่าง / null / มีแต่ช่องว่าง | `validateActivityName` คืน "กรุณากรอกชื่อ" | ผ่าน |
| activity_validator_test.dart | Unit | ชื่อ 61 ตัวอักษร | คืน "ชื่อยาวเกิน 60 ตัวอักษร" | ผ่าน |
| activity_validator_test.dart | Unit | กรณีถูกต้อง: ชื่อปกติ, ชื่อ 60 ตัวอักษร | คืน null (ผ่าน) | ผ่าน |
| weather_parser_test.dart | Unit | JSON ไม่มี main.temp / weather เป็น list ว่าง | `WeatherSnapshot.fromJson` throw `FormatException` | ผ่าน |
| weather_parser_test.dart | Unit | กรณีถูกต้อง: temp 31.5, "light rain" | `temperatureC` = 31.5, `description` = "light rain" | ผ่าน |
| activity_form_test.dart | Widget | กดบันทึกโดยไม่กรอกชื่อ (เคส 1, 8) | หน้าจอแสดง "กรุณากรอกชื่อ" ไม่มีรายการถูกบันทึก และยังอยู่หน้าฟอร์ม | ผ่าน |
| activity_form_test.dart | Widget | กรณีถูกต้อง: กรอกครบแล้วกดบันทึก (เคส 5, 6) | แสดง "บันทึกสำเร็จ" ไม่มีข้อความเตือน | ผ่าน |

## ผลการรัน

```
flutter test test/activity_validator_test.dart test/weather_parser_test.dart test/activity_form_test.dart
00:01 +17: All tests passed!     (20/12/2026 19:46)

flutter test   (ทั้งโปรเจกต์)
00:04 +63 ~3: All tests passed!  (~3 = rls_profiles_test ถูก skip เมื่อไม่ใส่ --dart-define)
```

## ข้อผิดพลาดที่พบและการแก้

- **พบ:** รัน `flutter test` ครั้งแรกไม่ผ่าน 3 test (activity_form_test เคส 5, 6 และ widget_test) ข้อความ `'!timersPending'` และหน้าฟอร์มไม่ปิด
- **สาเหตุ:** หลังกดบันทึก ฟอร์มรอ `fakeSubmit` 1 วินาที และหน่วงอีก 1.5 วินาทีก่อนปิดหน้า แต่ test ใช้ `pumpAndSettle()` ซึ่งไม่เลื่อนเวลาผ่าน `Future.delayed` จึงจบ test ทั้งที่ timer ยังค้าง (ปัญหาอยู่ที่ test ไม่ใช่แอป)
- **แก้:** ใช้ `tester.pump(Duration(seconds: ...))` ให้เวลาผ่านครบก่อนตรวจ แล้วรันซ้ำ ผ่านทั้งหมด
- **แยก Validator:** ย้ายตัวตรวจชื่อจาก `ActivityFormPage` ไปเป็น `validateActivityName` ใน `lib/validators/activity_validator.dart` (ข้อความเดิมทุกตัว) เพื่อให้ Unit test เรียกได้โดยไม่สร้างหน้าจอ และรัน activity_form_test ซ้ำแล้วยังผ่าน

## คำถาม: expect ข้อใดตรวจข้อกำหนดใด และ Mock แยกส่วนใด

| expect | ตรวจข้อกำหนด |
|---|---|
| `expect(validateActivityName(''), 'กรุณากรอกชื่อ')` | ชื่อกิจกรรมห้ามว่าง (ระดับตรรกะ) |
| `expect(validateActivityName('A' * 60), isNull)` | ชื่อยาวได้สูงสุด 60 ตัวอักษร (ขอบเขตที่ยังถูกต้อง) |
| `expect(() => parse(json), throwsFormatException)` | JSON ผิดรูปแบบต้องเกิดข้อผิดพลาดตามที่กำหนด ไม่สร้างข้อมูลผิด |
| `expect(result.temperatureC, 31.5)` | แปลง main.temp จาก JSON ได้ถูกต้อง |
| `expect(find.text('กรุณากรอกชื่อ'), findsOneWidget)` | หน้าจอแจ้งให้กรอกชื่อเมื่อกดบันทึกโดยไม่กรอก |
| `expect(store.activities, isEmpty)` | ชื่อว่างต้องไม่บันทึกรายการ |

**Mock แยกส่วนใด:**
- weather_parser_test ใช้ fixture JSON แทนการเรียก OpenWeather จริง จึงแยกเครือข่ายและ API key ออก ตรวจเฉพาะการแปลงข้อมูล
- activity_form_test ใช้ `ActivityStore()` แบบไม่มี db (เก็บใน memory) เป็น fake repository แทน SQLite plugin จึงแยกฐานข้อมูลในเครื่องออก ตรวจเฉพาะหน้าจอและการกดปุ่ม
- activity_validator_test ไม่มี dependency เลย ตรวจเฉพาะฟังก์ชัน

ผลเหล่านี้จึงยืนยันตรรกะและหน้าจอเท่านั้น ไม่ยืนยันการเชื่อมต่อบริการจริงหรือสิทธิ์ RLS ซึ่งต้องตรวจด้วย live test (Act 3)
