# คู่มือช่องใส่งานภาพ Pixel Art & เสียง (Asset Placeholder Guide)

เอกสารนี้ระบุ **ทุกตำแหน่งที่ต้องเติมงานภาพและเสียงในอนาคต** เพื่อให้ช่วงพัฒนาเกม (Greyboxing) ใช้กล่องระบุขนาด + ป้ายข้อความแทนไปก่อน และเมื่อมีงานภาพจริงสามารถวางทับไฟล์เดิมได้ทันทีโดยไม่ต้องแก้โค้ด

> **เปิด/ปิดป้าย Placeholder ในเกม**: กดปุ่ม **`L`** (หรือปุ่ม `Placeholder Labels: ON/OFF` ที่หน้ากองไฟ Hub)

---

## 1. งานภาพสิ่งแวดล้อม & UI (`32×32 px`)

| ช่อง (Slot) | พาธไฟล์ | ขนาด (px) | สถานะ/หมายเหตุ |
| :--- | :--- | :--- | :--- |
| พื้นลานประลอง | `assets/sprites/tiles_32/arena_floor.png` | `32×32` | ปูซ้ำแบบ Tile รอบลานประลอง |
| เสาหินกำบัง | `assets/sprites/tiles_32/arena_pillar.png` | `32×32` | มีชน (StaticBody2D) + Y-Sort |
| ไอคอนอาวุธ | `assets/sprites/items_32/weapon_icon.png` | `32×32` | ใช้แสดงในหน้า Hub / Loot |
| *(อนาคต)* ขอบกำแพงลาน | `assets/sprites/tiles_32/arena_wall.png` | `32×32` | วางรอบขอบสนาม |
| *(อนาคต)* เอฟเฟกต์ลูกไฟ/คลื่นดาบ | `assets/sprites/fx_32/projectile.png` | `32×32` | สำหรับท่าบอสระยะไกล |

---

## 2. งานภาพผู้เล่น (`64×64 px`)

- **พาธหลักปัจจุบัน**: `assets/sprites/player_64/knight_idle.png` (`64×64`)
- **แอนิเมชันที่ต้องเติมในอนาคต** (ในเกมจะขึ้นป้ายชื่อ State เหล่านี้บนหัวผู้เล่นตลอด):
  1. `IDLE` (ยืนหายใจ 4 เฟรม)
  2. `MOVE` (วิ่ง 4 ทิศ / ซ้าย-ขวา flip 6 เฟรม)
  3. `ATK_LIGHT` (ฟันเบา 4 เฟรม)
  4. `ATK_HEAVY` (ฟันหนัก 6 เฟรม)
  5. `DODGE` (กลิ้งหลบอมตะ i-frames 5 เฟรม)
  6. `PARRY` (ยกโล่/ดาบปัดป้อง 3 เฟรม)
  7. `HEAL` (ดื่มขวดยา 4 เฟรม)
  8. `HURT` / `DEAD` (โดนตี 2 เฟรม / ล้ม 4 เฟรม)

---

## 3. งานภาพบอสครบ 4 ระดับ (`64×64` / `96×96` / `128×128 px`)

บอสที่ยังไม่มีไฟล์รูปภาพจริง เกมจะวาด **กล่องกรอบขนาดจริงตามพิกเซล + ป้ายชื่อบอสและ State ปัจจุบัน** ให้อัตโนมัติ

| Tier | ชื่อบอส | ขนาด Canvas | พาธไฟล์รูป (วางไฟล์ตรงนี้ได้เลย) | รางวัล EXP | แอนิเมชันที่ต้องเติม |
| :---: | :--- | :---: | :--- | :---: | :--- |
| **Tier 1** | **Iron Warden** (Mini-Boss) | `64×64` | `assets/sprites/bosses_64/iron_warden.png` | `1,000` | `CHASE`, `TELEGRAPH`, `ATTACK`, `RECOVER`, `STAGGERED`, `DEAD` |
| **Tier 2** | **Abyssal Hound** (Main Boss) | `96×96` | `assets/sprites/bosses_96/abyssal_hound.png` *(ยังใช้กล่อง Placeholder)* | `5,500` | `CHASE`, `TELEGRAPH`, `ATTACK`, `RECOVER`, `STAGGERED`, `DEAD` |
| **Tier 3** | **Ashen Dragon** (Brutal Boss 2 เฟส) | `128×128` | `assets/sprites/bosses_128/ashen_dragon.png` *(ยังใช้กล่อง Placeholder)* | `18,000` | เพิ่ม `PHASE_2_ROAR` + ท่า AoE |
| **Tier 4** | **Crimson Seraph** (Superboss 2 เฟส) | `128×128` | `assets/sprites/bosses_128/crimson_seraph.png` | `45,000` | เพิ่ม `PHASE_2_ROAR` + ปีกเพลิง |

---

## 4. รายการอาวุธ 5 ระดับความหายาก (สำหรับทำไอคอน `32×32` & เอฟเฟกต์ฟัน)

| ID อาวุธ | ชื่ออาวุธ | ระดับ (Rarity) | ดรอปจากบอส |
| :--- | :--- | :--- | :--- |
| `rusty_shortsword` | Rusty Shortsword | Common | อาวุธเริ่มต้น |
| `wardens_halberd` | Warden's Halberd | Uncommon | Iron Warden (Tier 1) |
| `moonlit_katana` | Moonlit Katana | Rare | Iron Warden / Abyssal Hound (Tier 1–2) |
| `ashen_greataxe` | Ashen Dragon Greataxe | Epic | Abyssal Hound / Ashen Dragon (Tier 2–3) |
| `bloodmoon_greatsword` | Bloodmoon Greatsword | Legendary | Ashen Dragon / Crimson Seraph (Tier 3–4) |

---

## 5. ช่องใส่เสียง SFX & BGM (เฟส 4)
- `assets/audio/sfx_slash.wav` — เสียงฟันดาบ
- `assets/audio/sfx_dodge.wav` — เสียงกลิ้งหลบ
- `assets/audio/sfx_parry_clang.wav` — เสียงเหล็กกระทบตอน Perfect Parry
- `assets/audio/sfx_riposte.wav` — เสียงแทงคริติคอล Riposte
- `assets/audio/sfx_boss_roar.wav` — เสียงคำรามเข้า Phase 2
- `assets/audio/bgm_boss.ogg` — เพลงสู้บอส
