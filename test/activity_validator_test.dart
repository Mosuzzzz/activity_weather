import 'package:activity_weather/validators/activity_validator.dart';
import 'package:flutter_test/flutter_test.dart';

// Unit test: ตรวจตรรกะของ validateActivityName โดยไม่สร้างหน้าจอ
void main() {
  group('validateActivityName', () {
    // ข้อกำหนด: ชื่อว่าง → ตัวตรวจปฏิเสธ
    test('ชื่อว่าง → "กรุณากรอกชื่อ"', () {
      expect(validateActivityName(''), 'กรุณากรอกชื่อ');
    });

    test('null → "กรุณากรอกชื่อ"', () {
      expect(validateActivityName(null), 'กรุณากรอกชื่อ');
    });

    test('มีแต่ช่องว่าง → "กรุณากรอกชื่อ"', () {
      expect(validateActivityName('   '), 'กรุณากรอกชื่อ');
    });

    // ข้อกำหนด: ชื่อยาวไม่เกิน 60 ตัวอักษร
    test('ชื่อ 61 ตัวอักษร → "ชื่อยาวเกิน 60 ตัวอักษร"', () {
      expect(validateActivityName('A' * 61), 'ชื่อยาวเกิน 60 ตัวอักษร');
    });

    // กรณีที่ถูกต้อง: ต้องผ่าน (คืน null)
    test('ชื่อปกติ → ผ่าน (null)', () {
      expect(validateActivityName('วิ่งตอนเช้า'), isNull);
    });

    test('ชื่อ 60 ตัวอักษรพอดี → ผ่าน (null)', () {
      expect(validateActivityName('A' * 60), isNull);
    });
  });
}
