# Ashen Boss Rush (Godot 4 — 2D Top-Down Pixel Art Souls-like)

โปรเจกต์ต้นแบบเฟส 1 + ฐานเฟส 2 ของเกมต่อสู้กับบอสสไตล์ **Dark Souls / Elden Ring / Eldest Souls** แบบ **2D Top-Down 360°** ภาพพิกเซลอาร์ต (`32×32`, `64×64`, `128×128`) รองรับทั้ง **PC** และ **Mobile (Android/iOS)**

## วิธีเปิดเล่นบน PC
1. เปิด **Godot 4.4+** (รองรับ 4.4 – 4.7)
2. กด **Import** แล้วเลือกไฟล์ `project.godot` ในโฟลเดอร์นี้
3. กด **F5 (Run Project)** — เกมจะเปิดที่หน้ากองไฟ (`HubCamp`)

## การควบคุม
- **PC (คีย์บอร์ด + เมาส์ / จอย)**:
  - `WASD` / ลูกศร: เดิน 360°
  - `คลิกซ้าย` หรือ `J`: ตีเบา
  - `คลิกขวา` หรือ `K`: ตีหนัก (ทำลาย Posture บอสสูง)
  - `Space` หรือ `Shift`: กลิ้งหลบ (Dodge Roll + i-frames)
  - `F`: แพร์รี่ (Parry/Deflect — กดตอนเห็นแสงเตือน **สีขาว-ทอง**)
  - `R`: ดื่มขวดยา (Flask 3 ขวด)
  - `M`: เปิด/ปิดปุ่มสัมผัส Mobile HUD เพื่อทดสอบบน PC
- **Mobile (Android / iOS)**:
  - ปุ่มสัมผัส Virtual Joystick 360° + ปุ่ม `DODGE / PARRY / ATK / HEAVY / HEAL` จะแสดงอัตโนมัติเมื่อรันบนอุปกรณ์จอสัมผัส

## สไปรต์ Pixel Art ในโปรเจกต์
- `32×32`: พื้นลานประลอง (`arena_floor.png`), เสาหิน (`arena_pillar.png`), ไอคอนอาวุธ (`weapon_icon.png`)
- `64×64`: ผู้เล่น (`knight_idle.png`) และมินิบอส Tier 1 (`iron_warden.png` — 1,000 EXP)
- `128×128`: บอสระดับ "ยากวัวตายควายล้ม" Tier 4 (`crimson_seraph.png` — 45,000 EXP, มี Phase 2)

## การตรวจสอบโค้ดและเทสต์
- ทดสอบสแตติกในเทอร์มินัล: `python3 tools/validate_project.py`
- ทดสอบ Logic ใน Godot Headless: `godot --headless --path . res://tests/verify_logic.tscn`
