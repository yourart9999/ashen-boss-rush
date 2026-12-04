# คู่มือการ Export เกมสำหรับ PC (Windows/Linux) และ Mobile (Android)

โปรเจกต์ **Ashen Boss Rush** ตั้งค่า Renderer `GL Compatibility`, ความละเอียด `640×360` (`canvas_items` + `expand`), และ `handheld/orientation=4` (แนวนอน) พร้อมสำหรับ Export ทั้ง PC และมือถือไว้แล้ว

---

## 1. Export เป็นไฟล์เล่นบน PC (Windows `.exe` / Linux)
1. เปิด Godot 4 → เมนู **Editor → Manage Export Templates → Download and Install** (ทำครั้งเดียว)
2. เมนู **Project → Export... → Add... → Windows Desktop** (หรือ **Linux**)
3. กด **Export Project...** → บันทึกเป็น `AshenBossRush.exe`
   - แนะนำติ๊ก **Embed PCK** ในแท็บ Options เพื่อให้ได้ไฟล์ `.exe` ไฟล์เดียวจบ

---

## 2. Export เป็นไฟล์มือถือ Android (`.apk` / `.aab`)
1. ติดตั้ง **OpenJDK 17** และ **Android Studio / Android SDK** (Platform Tools + Build-Tools)
2. ใน Godot 4 ไปที่ **Editor → Editor Settings → Export → Android**:
   - ระบุพาธ `Java SDK Path` และ `Android SDK Path`
   - กดสร้างหรือชี้ Debug Keystore (`debug.keystore`)
3. เมนู **Project → Export... → Add... → Android**:
   - **Package → Unique Name**: `com.yourart9999.ashenbossrush`
   - **Architectures**: ติ๊ก `arm64-v8a` (มือถือรุ่นใหม่เกือบทั้งหมด)
   - **Screen → Orientation**: `Sensor Landscape`
4. กด **Export Project...** → เลือกบันทึกเป็น `AshenBossRush.apk` เพื่อนำลงมือถือ Android ทดสอบได้ทันที (หรือ `.aab` สำหรับอัปขึ้น Google Play)

> **เคล็ดลับทดสอบปุ่มมือถือก่อน Export**: สามารถเปิดหน้า **ตั้งค่า (Settings)** ในเกม แล้วเปลี่ยน `ปุ่มสัมผัสมือถือ (Mobile HUD)` เป็น `เปิดตลอด (ON)` และปรับสไลเดอร์ `ขนาดปุ่มมือถือ` (75%–135%) เพื่อทดสอบบน PC ได้ทันที
