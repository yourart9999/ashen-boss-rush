# คู่มือช่องใส่งานภาพ Pixel Art & เสียง (Asset Placeholder Guide — Ashen Crown)

เอกสารนี้ระบุ **ทุกตำแหน่งที่ต้องเติมงานภาพและเสียงในอนาคต** เพื่อให้ช่วงพัฒนาเกม (Greyboxing) ใช้กล่องระบุขนาด + ป้ายข้อความแทนไปก่อน (เปิด/ปิดด้วยปุ่ม **`L`**) และวางไฟล์จริงทับพาธเดิมได้ทันทีโดยไม่ต้องแก้โค้ด

---

## 1. สิ่งแวดล้อม, วัตถุสำรวจโลก & โปรเจกไทล์ (`16×16` / `32×32` / `64×64 px`)

| ช่อง (Slot) | พาธไฟล์ | ขนาด (px) | ป้าย Placeholder ในเกม |
| :--- | :--- | :---: | :--- |
| พื้นลาน/ทางเดิน | `assets/sprites/tiles_32/arena_floor.png` | `32×32` | ปูซ้ำรอบทั้ง 6 โซนพร้อมโทนสีประจำโซน |
| เสาหินพังได้ | `assets/sprites/tiles_32/arena_pillar.png` | `32×32` | `[PILLAR 32x32]` → `[BROKEN PILLAR]` |
| กองไฟ (Bonfire) | `assets/sprites/props_32/bonfire.png` | `32×32` | `[BONFIRE (UNLIT/LIT)]` |
| หีบสมบัติ & คันโยก | `assets/sprites/props_32/chest.png` / `lever.png` | `32×32` | `[CHEST 32x32]` / `[LEVER]` |
| แท่นจารึกศิลา & วิญญาณ | `assets/sprites/props_32/lore_tablet.png` / `bloodstain.png` | `32×32` | วาดศิลาจารึก / `SOULS: X` |
| กำแพงลวงตา & ประตูหมอก | `assets/sprites/props_32/illusory_wall.png` / `fog_gate.png` | `32×32` | `[ILLUSORY WALL]` / `FOG GATE` |
| แท่นบูชามงกุฎ (Zone 4) | `assets/sprites/props_64/ending_altar.png` | `64×64` | `ALTAR OF CROWN` |
| ลูกพลังบอส / มีดปา / บ่อไฟ | `fx_32/projectile.png`, `fx_16/throwing_knife.png`, `fx_64/fire_zone.png` | `16–64` | `[PROJ 32x32]`, `[KNIFE 16x16]`, `[FIRE ZONE 64x64]` |

---

## 2. ผู้เล่น (`64×64`), NPC (`64×64`) และศัตรูทั่วไป (`48×48` – `64×64`)

- **ผู้เล่น (`64×64`)**: `assets/sprites/player_64/knight_idle.png` (ป้าย state ครบทุกท่า)
- **NPC 4 ตัว (`64×64`)**:
  - `assets/sprites/npcs_64/seraphina.png` (หญิงเฝ้าไฟตาบอด)
  - `assets/sprites/npcs_64/bork.png` (ช่างเหล็กต้องคำสาป)
  - `assets/sprites/npcs_64/kael.png` (เซอร์ คาเอล อัศวินพเนจร)
  - `assets/sprites/npcs_64/malakor.png` (นักปราชญ์จันทราเลือด)
- **ศัตรูทั่วไป 4 แม่แบบ (`EnemyBase`)**:
  - `hollow_soldier` (`48×48`) — ทหารโครงกระดูก
  - `shield_knight` (`56×56`) — อัศวินโล่เหล็ก
  - `crossbow_cultist` (`48×48`) — พลหน้าไม้ต้องสาป
  - `elite_warden` (`64×64`) — องครักษ์เถ้าทมิฬ

---

## 3. บอสทั้ง 5 ตัว (`64×64` / `96×96` / `128×128`)

| โซน | บอส | ขนาด | พาธไฟล์ | บทบาทในเนื้อเรื่อง |
| :--- | :--- | :---: | :--- | :--- |
| Zone 1 | **Iron Warden** | `64×64` | `assets/sprites/bosses_64/iron_warden.png` | เศษมงกุฎชิ้นที่ 1 |
| Zone 2 | **Abyssal Hound** | `96×96` | `assets/sprites/bosses_96/abyssal_hound.png` | เศษมงกุฎชิ้นที่ 2 + ตราผนึกมหาวิหาร |
| Secret | **Hollow Executioner** | `96×96` | `assets/sprites/bosses_96/hollow_executioner.png` | มินิบอสลับสุสานใต้ดิน — ดรอปเศษศิลาสุริยุปราคา (Ending C) |
| Zone 3 | **Ashen Dragon** | `128×128` | `assets/sprites/bosses_128/ashen_dragon.png` | เศษมงกุฎชิ้นที่ 3 (2 เฟส) |
| Zone 4 | **Crimson Seraph** | `128×128` | `assets/sprites/bosses_128/crimson_seraph.png` | เศษมงกุฎชิ้นที่ 4 (บอสใหญ่ 2 เฟส) |

---

## 4. ช่องใส่เสียง BGM รายโซน & SFX (Auto-Override อัตโนมัติ)

`AudioManager` สังเคราะห์เสียงทุกตัวในหน่วยความจำให้พร้อมเล่นทันที และจะโหลดไฟล์จริงอัตโนมัติเมื่อวางไว้ใน `assets/audio/`:
- **BGM**: `bgm_sanctuary.ogg`, `bgm_bastion.ogg`, `bgm_mire.ogg`, `bgm_caldera.ogg`, `bgm_catacombs.ogg`, `bgm_cathedral.ogg`, `bgm_hub.ogg`, `bgm_boss.ogg`, `bgm_boss_p2.ogg`
- **SFX โลก & ต่อสู้**: `sfx_bonfire.wav`, `sfx_chest.wav`, `sfx_gate_open.wav`, `sfx_dialogue.wav`, `sfx_fog_enter.wav`, `sfx_bloodstain.wav`, `sfx_illusory_wall.wav`, บวก SFX ต่อสู้ทั้ง 20 เสียงเดิม
