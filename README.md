# Ashen Boss Rush (Godot 4 — 2D Top-Down Pixel Art Souls-like)

เกมต่อสู้กับบอสสไตล์ **Dark Souls / Elden Ring / Eldest Souls** แบบ **2D Top-Down 360°** ภาพพิกเซลอาร์ต (`32×32`, `64×64`, `96×96`, `128×128`) รองรับทั้ง **PC** และ **Mobile (Android/iOS)** — วางระบบพื้นฐานครบชุดพร้อมโหมด **Greybox Placeholder** สำหรับเติมภาพ/แอนิเมชันและเสียงจริงทีหลังได้ทันที

## ระบบพื้นฐานที่พร้อมใช้งานครบแล้ว
1. **หน้าจอหลัก & ระบบเซฟ (`TitleScreen` + `GameState`)**: เล่นต่อ (Continue), เริ่มเกมใหม่พร้อมยืนยันล้างเซฟ, บันทึกความคืบหน้าลง JSON (`user://ashen_boss_rush_save.json`)
2. **ระบบต่อสู้ 2D Top-Down 360° (`Player` + `BossBase`)**:
   - คอมโบ 3 จังหวะ (`COMBO_1 → 2 → 3`), ตีหนัก, **สกิลเฉพาะอาวุธ (Weapon Art)** 5 สกิล
   - กลิ้งหลบ 360° มี **i-frames** + Input Buffer + ฝุ่นพิกเซล
   - **แพร์รี่ (Parry/Deflect)** เมื่อบอสง้างตีแสงสีขาว-ทอง → Hitstop + สะสม Posture → สวนคริติคอล **Riposte**
   - ท่า **Crimson AoE** วงแดงที่ห้ามแพร์รี่ (ต้องหลบเท่านั้น) + ลูกพลัง **Projectile Volley** (`[PROJ 32x32]`)
   - **ระบบล็อกเป้า (Lock-On)** แสดงเป้าสีทองบนตัวบอส (`Tab` / คลิกกลาง / R3)
3. **บอสครบ 4 ระดับ + โหมด HEROIC + โหมด Boss Rush (Gauntlet)**:
   - บอส 4 ตัว (`Tier 1: Iron Warden 64×64` → `Tier 2: Abyssal Hound 96×96` → `Tier 3: Ashen Dragon 128×128` → `Tier 4: Crimson Seraph 128×128`)
   - **โหมด HEROIC**: บอสเลือด +60%, ดาเมจ +35%, รางวัล **2× EXP**, **2× Shards**, และโบนัสค่า LCK
   - **BOSS RUSH GAUNTLET**: ลุยบอสต่อเนื่อง 4 ตัวรวดพร้อมจับเวลาและโบนัสเคลียร์มหาศาล
4. **กองไฟอัพสแตต + โรงตีเหล็กตีบวกอาวุธ (`+0` ถึง `+10`)**:
   - อัพสแตต 5 ค่า (`VIT / END / STR / DEX / LCK`), อาวุธ 5 ระดับ (`Common → Legendary`)
   - ตีบวกอาวุธด้วย **Boss Shards + EXP** (ดรอปอาวุธซ้ำแปลงเป็น Shards เพิ่มอัตโนมัติ) + EXP ปลอบใจเมื่อแพ้
5. **UI, Pause Menu, ตั้งค่า และปุ่มมือถือ (`SettingsManager` + `PauseMenu` + `MobileControls`)**:
   - ฟอนต์ภาษาไทย (`Sarabun-Regular.ttf`) พร้อมใช้งานทุกหน้าจอ
   - ปรับระดับเสียง SFX (สังเคราะห์ในตัว), เปิด/ปิดสั่นจอ, โหมดปุ่มมือถือ + **ปรับขนาดปุ่มสัมผัส 75%–135%**, ช่วงเวลาแพร์รี่ (มาตรฐาน/เป็นมิตร), เปิด/ปิดป้าย Placeholder (`L`)
   - ปุ่มหยุดเกม `||` มุมขวาบนสำหรับมือถือ และ `Esc` บน PC

## การควบคุม (PC & Mobile)
- `WASD` / ลูกศร / Virtual Joystick: เดิน 360°
- `คลิกซ้าย` หรือ `J`: ตีเบา (คอมโบ 3 จังหวะ)
- `คลิกขวา` หรือ `K`: ตีหนัก
- `E` / ปุ่ม `SKILL`: สกิลเฉพาะอาวุธ (Weapon Art)
- `Space` หรือ `Shift` / ปุ่ม `DODGE`: กลิ้งหลบ (i-frames)
- `F` / ปุ่ม `PARRY`: แพร์รี่ (กดตอนเห็นแสงเตือนขาว-ทอง)
- `R` / ปุ่ม `HEAL`: ดื่มขวดยา (Flask)
- `Tab` / คลิกกลาง: เปิด/ปิดล็อกเป้าบอส
- `Esc` / ปุ่ม `||`: หยุดเกม (Pause Menu)
- `M`: สลับโหมดปุ่มมือถือ | `L`: เปิด/ปิดป้ายข้อความ Placeholder

## เอกสารเพิ่มเติม
- คู่มือช่องเติมงานภาพ & เสียง: `docs/ASSET_PLACEHOLDER_GUIDE.md`
- คู่มือ Export เล่นบน PC และ Android: `docs/BUILD_PC_AND_MOBILE.md`
- ตรวจสอบโปรเจกต์: `python3 tools/validate_project.py`
- รัน Unit Tests (Godot Headless): `godot --headless --path . res://tests/verify_logic.tscn`
