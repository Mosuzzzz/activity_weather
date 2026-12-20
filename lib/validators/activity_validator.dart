/// ตรวจชื่อกิจกรรม: คืนข้อความผิดพลาด หรือ null ถ้าผ่าน
///
/// แยกออกจาก ActivityFormPage เพื่อให้ Unit test ตรวจได้โดยไม่ต้องสร้างหน้าจอ
String? validateActivityName(String? value) {
  final trimmed = value?.trim() ?? '';
  if (trimmed.isEmpty) {
    return 'กรุณากรอกชื่อ';
  }
  if ((value ?? '').length > 60 || trimmed.length > 60) {
    return 'ชื่อยาวเกิน 60 ตัวอักษร';
  }
  return null;
}
