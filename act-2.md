# Action 2: ทดลอง Current Weather

เมือง: Nakhon Ratchasima (เมือง A จาก City Catalog)
แหล่งข้อมูล: บริการจริง (OpenWeather Current Weather API)
พิกัด: latitude 14.97066, longitude 102.10196
Request: GET https://api.openweathermap.org/data/2.5/weather?lat=14.97066&lon=102.10196&appid=<ซ่อน API key>&units=metric
HTTP status: 200

| Field ใน JSON | ชนิดข้อมูล | ตัวอย่างค่า |
| --- | --- | --- |
| coord.lat | number | 14.9707 |
| coord.lon | number | 102.102 |
| main.temp | number | 29.38 |
| weather[0].description | string | overcast clouds |
| dt | number | 1797609142 |

หมายเหตุ: ค่าในตารางนำมาจาก response จริงที่บันทึกใน act2_output/response.json
ลบ API key ออกจาก URL แล้ว (appid=<ซ่อน API key>)

## คำถาม: HTTP 200 ยืนยันอะไร และยังต้องตรวจอะไรต่อ?

HTTP 200 ยืนยันเพียงว่า server รับคำขอและตอบกลับสำเร็จ แต่ไม่ได้รับประกันว่าเนื้อหาถูกต้องครบถ้วน
จึงต้องตรวจต่อว่า (1) body แปลงเป็น JSON ได้และเป็น object (Map)
(2) มี field ที่ต้องใช้ครบ เช่น main.temp, weather[0].description, dt
(3) ชนิดข้อมูลถูกต้อง เช่น main.temp เป็น number, description เป็น string, weather เป็น list ที่ไม่ว่าง
(4) coord ที่ได้กลับมาตรงกับพิกัดเมืองที่ส่งไป ก่อนนำข้อมูลไปแสดงผล

