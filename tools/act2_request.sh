#!/usr/bin/env bash
# Act 2: ส่ง GET ไป OpenWeather Current Weather ด้วยพิกัดจาก City Catalog
# - ถาม API key แบบซ่อนตัวอักษร ไม่บันทึก key ลงไฟล์หรือ log
# - บันทึก URL ที่ลบ appid แล้ว, HTTP status และ JSON response ไว้ใน act2_output/
#
# รันในเทอร์มินัลของคุณเอง (ไม่ใช่ผ่าน "!" ในแชต เพื่อไม่ให้ key เข้า transcript):
#   bash tools/act2_request.sh act-2_ชื่อเล่น_เลขที่.md
set -euo pipefail

# เมือง A จาก lib/data/city_catalog.dart (Nakhon Ratchasima, GeoNames 1608529)
LAT="14.97066"
LON="102.10196"

cd "$(dirname "$0")/.."
OUT_DIR="act2_output"
mkdir -p "$OUT_DIR"

read -r -s -p "OpenWeather API key: " API_KEY
echo
if [[ -z "$API_KEY" ]]; then
  echo "ไม่ได้ใส่ API key" >&2
  exit 1
fi
# ตรวจรูปแบบโดยไม่แสดงค่า key: OpenWeather key คือ hex 32 ตัว
API_KEY="$(printf '%s' "$API_KEY" | tr -d '[:space:]"'\''')"
if [[ ! "$API_KEY" =~ ^[0-9a-f]{32}$ ]]; then
  echo "รูปแบบ key ไม่ถูกต้อง: ยาว ${#API_KEY} ตัว (ต้องเป็น a-f/0-9 จำนวน 32 ตัว) — copy ใหม่จากหน้า API keys" >&2
  exit 1
fi
echo "รูปแบบ key ถูกต้อง (32 ตัว)"

BASE="https://api.openweathermap.org/data/2.5/weather"
REDACTED_URL="${BASE}?lat=${LAT}&lon=${LON}&appid=REDACTED&units=metric"

# ส่ง URL ผ่าน stdin (-K -) เพื่อไม่ให้ key ไปโผล่ใน process list
STATUS=$(printf 'url = "%s?lat=%s&lon=%s&appid=%s&units=metric"\n' \
  "$BASE" "$LAT" "$LON" "$API_KEY" |
  curl -sS -K - -o "$OUT_DIR/response.json" -w '%{http_code}' --max-time 10) || STATUS="network-error"
unset API_KEY

{
  echo "Request: GET ${REDACTED_URL}"
  echo "HTTP status: ${STATUS}"
  echo "Fetched at (UTC): $(date -u +%Y-%m-%dT%H:%M:%SZ)"
} > "$OUT_DIR/request.txt"

cat "$OUT_DIR/request.txt"
echo "--- response body ---"
cat "$OUT_DIR/response.json" 2>/dev/null || true
echo

# สร้างไฟล์ .md ตาม template (ชื่อไฟล์: argument แรก หรือ act-2_aka_no.md)
MD_NAME="${1:-act-2_aka_no.md}"
REDACTED_MD_URL="${BASE}?lat=${LAT}&lon=${LON}&appid=<ซ่อน API key>&units=metric"
python3 -I tools/act2_make_md.py "$OUT_DIR" "$MD_NAME" "$LAT" "$LON" "$REDACTED_MD_URL" "$STATUS"
