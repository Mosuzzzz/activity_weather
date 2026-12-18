"""สร้างไฟล์ act-2_aka_no.md จากผลใน act2_output/ (ไม่มี API key อยู่ในไฟล์ใดเลย)

ใช้: python3 tools/act2_make_md.py <out_dir> <md_path> <lat> <lon> <redacted_url> <status>
"""
import json
import sys
from pathlib import Path

out_dir, md_path, lat, lon, redacted_url, status = sys.argv[1:7]
response_path = Path(out_dir) / "response.json"

FIELDS = [
    ("coord.lat", ["coord", "lat"]),
    ("coord.lon", ["coord", "lon"]),
    ("main.temp", ["main", "temp"]),
    ("weather[0].description", ["weather", 0, "description"]),
    ("dt", ["dt"]),
]


def dig(data, path):
    for key in path:
        if isinstance(key, int):
            if not isinstance(data, list) or len(data) <= key:
                return None, False
        elif not isinstance(data, dict) or key not in data:
            return None, False
        data = data[key]
    return data, True


def json_type(value):
    if isinstance(value, bool):
        return "boolean"
    if isinstance(value, (int, float)):
        return "number"
    if isinstance(value, str):
        return "string"
    if isinstance(value, list):
        return "array"
    if isinstance(value, dict):
        return "object"
    return "null"


lines = [
    "# Action 2: ทดลอง Current Weather",
    "",
    "เมือง: Nakhon Ratchasima (เมือง A จาก City Catalog)",
]

body = None
if status == "200":
    try:
        body = json.loads(response_path.read_text(encoding="utf-8"))
    except (OSError, ValueError):
        body = None

if status == "200" and isinstance(body, dict):
    lines += [
        "แหล่งข้อมูล: บริการจริง (OpenWeather Current Weather API)",
        f"พิกัด: latitude {lat}, longitude {lon}",
        f"Request: GET {redacted_url}",
        f"HTTP status: {status}",
        "",
        "| Field ใน JSON | ชนิดข้อมูล | ตัวอย่างค่า |",
        "| --- | --- | --- |",
    ]
    for name, path in FIELDS:
        value, found = dig(body, path)
        if found:
            lines.append(f"| {name} | {json_type(value)} | {value} |")
        else:
            lines.append(f"| {name} | (ไม่พบใน response) | - |")
    lines += [
        "",
        "หมายเหตุ: ค่าในตารางนำมาจาก response จริงที่บันทึกใน act2_output/response.json",
        "ลบ API key ออกจาก URL แล้ว (appid=<ซ่อน API key>)",
    ]
else:
    if status == "network-error":
        reason = "เชื่อมต่อไม่ได้หรือรอเกิน 10 วินาที (ออฟไลน์ / timeout)"
    elif status == "200":
        reason = "status 200 แต่ response ไม่ใช่ JSON object"
    elif status == "401":
        reason = "HTTP 401 คำขอไม่ได้รับอนุญาต (API key ไม่ถูกต้องหรือยังไม่เปิดใช้งาน)"
    elif status == "429":
        reason = "HTTP 429 เรียกบริการเกิน quota"
    else:
        reason = f"HTTP {status}"
    lines += [
        "แหล่งข้อมูล: ยังไม่ได้ผลจากบริการจริง",
        f"สาเหตุ: {reason}",
        f"พิกัด: latitude {lat}, longitude {lon}",
        f"Request: GET {redacted_url}",
        f"HTTP status ที่ได้จริง: {status}",
        "",
        "ตารางด้านล่างเป็น **ข้อมูลจำลอง** (ไม่ใช่ผลจริง) ใช้แสดงรูปแบบ field เท่านั้น",
        "",
        "| Field ใน JSON | ชนิดข้อมูล | ตัวอย่างค่า (ข้อมูลจำลอง) |",
        "| --- | --- | --- |",
        "| coord.lat | number | 14.98 |",
        "| coord.lon | number | 102.10 |",
        "| main.temp | number | 32.5 |",
        "| weather[0].description | string | light rain |",
        "| dt | number | 1764666000 |",
    ]

lines += [
    "",
    "## คำถาม: HTTP 200 ยืนยันอะไร และยังต้องตรวจอะไรต่อ?",
    "",
    "HTTP 200 ยืนยันเพียงว่า server รับคำขอและตอบกลับสำเร็จ แต่ไม่ได้รับประกันว่าเนื้อหาถูกต้องครบถ้วน",
    "จึงต้องตรวจต่อว่า (1) body แปลงเป็น JSON ได้และเป็น object (Map)",
    "(2) มี field ที่ต้องใช้ครบ เช่น main.temp, weather[0].description, dt",
    "(3) ชนิดข้อมูลถูกต้อง เช่น main.temp เป็น number, description เป็น string, weather เป็น list ที่ไม่ว่าง",
    "(4) coord ที่ได้กลับมาตรงกับพิกัดเมืองที่ส่งไป ก่อนนำข้อมูลไปแสดงผล",
    "",
]

Path(md_path).write_text("\n".join(lines), encoding="utf-8")
print(f"เขียน {md_path} แล้ว")
