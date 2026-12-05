# คู่มือช่องใส่งานภาพ Pixel Art & เสียง (Asset Placeholder Guide)

เอกสารนี้ระบุ **ทุกตำแหน่งที่ต้องเติมงานภาพและเสียงในอนาคต** เพื่อให้ช่วงพัฒนาเกม (Greyboxing) ใช้กล่องระบุขนาด + ป้ายข้อความแทนไปก่อน และเมื่อมีงานภาพหรือเสียงจริงสามารถวางทับพาธเดิมได้ทันทีโดยไม่ต้องแก้โค้ด

> **เปิด/ปิดป้าย Placeholder ในเกม**: กดปุ่ม **`L`** (หรือในเมนูตั้งค่า `Settings`)

---

## 1. งานภาพสิ่งแวดล้อม, Hazard & โปรเจกไทล์ (`16×16` / `32×32` / `64×64 px`)

| ช่อง (Slot) | พาธไฟล์ | ขนาด (px) | ป้าย Placeholder / หมายเหตุ |
| :--- | :--- | :---: | :--- |
| พื้นลานประลอง | `assets/sprites/tiles_32/arena_floor.png` | `32×32` | ปูซ้ำแบบ Tile รอบลานประลอง |
| เสาหินกำบัง (พังได้) | `assets/sprites/tiles_32/arena_pillar.png` | `32×32` | `[PILLAR 32x32]` → เมื่อถูกบอสทุบพังจะขึ้น `[BROKEN PILLAR]` |
| ไอคอนอาวุธ | `assets/sprites/items_32/weapon_icon.png` | `32×32` | ใช้แสดงในหน้า Hub / Codex / Loot |
| *(อนาคต)* ขอบกำแพงลาน | `assets/sprites/tiles_32/arena_wall.png` | `32×32` | วางรอบขอบสนาม |
| *(อนาคต)* ลูกพลังบอส | `assets/sprites/fx_32/projectile.png` | `32×32` | ปัจจุบันวาด `[PROJ 32x32]` อัตโนมัติ |
| *(อนาคต)* มีดปาผู้เล่น | `assets/sprites/fx_16/throwing_knife.png` | `16×16` | ปัจจุบันวาด `[KNIFE 16x16]` อัตโนมัติ |
| *(อนาคต)* บ่อไฟบนพื้น (Ashen Dragon) | `assets/sprites/fx_64/fire_zone.png` | `64×64` | ปัจจุบันวาด `[FIRE ZONE 64x64]` อัตโนมัติ |

---

## 2. งานภาพผู้เล่น (`64×64 px`)

- **พาธหลักปัจจุบัน**: `assets/sprites/player_64/knight_idle.png` (`64×64`)
- **แอนิเมชันที่ต้องเติมในอนาคต** (ในเกมจะขึ้นป้ายชื่อ State เหล่านี้บนหัวผู้เล่นตลอด):
  1. `IDLE` (ยืนหายใจ 4 เฟรม)
  2. `MOVE` (วิ่ง 4 ทิศ / ซ้าย-ขวา flip 6 เฟรม)
  3. `COMBO_1` / `COMBO_2` / `COMBO_3` (คอมโบฟันเบา 3 ท่า)
  4. `ATK_HEAVY` (ฟันหนัก 6 เฟรม)
  5. `GUARD / BLOCK` & `GUARD COUNTER!` (ยกโล่กัน / ฟันสวนหลังบล็อก)
  6. `SKILL` (ท่า Weapon Art เฉพาะอาวุธ)
  7. `DODGE (i-frames)` (กลิ้งหลบอมตะ 5 เฟรม)
  8. `PARRY` / `PARRY ACTIVE` (ปัดป้อง 3 เฟรม)
  9. `HEAL` (ดื่มขวดยา 4 เฟรม)
  10. `HURT` / `GUARD BROKEN!` / `DEAD`

---

## 3. งานภาพบอสครบ 4 ระดับ (`64×64` / `96×96` / `128×128 px`)

บอสที่ยังไม่มีไฟล์รูปภาพจริง เกมจะวาด **กล่องกรอบขนาดจริงตามพิกเซล + ป้ายชื่อบอสและ State ปัจจุบัน** ให้อัตโนมัติ และปรับขนาดวง Hurtbox ตามขนาดบอส (`64px→r30`, `96px→r48`, `128px→r66`)

| Tier | ชื่อบอส | ขนาด Canvas | พาธไฟล์รูป (วางไฟล์ตรงนี้ได้เลย) | รางวัล EXP | แอนิเมชันที่ต้องเติม |
| :---: | :--- | :---: | :--- | :---: | :--- |
| **Tier 1** | **Iron Warden** (Mini-Boss) | `64×64` | `assets/sprites/bosses_64/iron_warden.png` | `1,000` | `CHASE`, `TELEGRAPH`, `ATTACK`, `DOUBLE_SLASH`, `STAGGERED`, `DEAD` |
| **Tier 2** | **Abyssal Hound** (Main Boss) | `96×96` | `assets/sprites/bosses_96/abyssal_hound.png` *(กล่อง Placeholder)* | `5,500` | เพิ่ม `CHAIN_POUNCE` + `PHASE_SHIFT` |
| **Tier 3** | **Ashen Dragon** (Brutal Boss 2 เฟส) | `128×128` | `assets/sprites/bosses_128/ashen_dragon.png` *(กล่อง Placeholder)* | `18,000` | เพิ่ม `PHASE_SHIFT` (คำราม Shockwave) + ท่าพ่นบ่อไฟ |
| **Tier 4** | **Crimson Seraph** (Superboss 2 เฟส) | `128×128` | `assets/sprites/bosses_128/crimson_seraph.png` | `45,000` | เพิ่ม `PHASE_SHIFT` + `BLINK_CLEAVE` + ปีกเพลิง |

---

## 4. รายการอาวุธ 5 ระดับความหายาก (สำหรับทำไอคอน `32×32` & เอฟเฟกต์ V2.0)

| ID อาวุธ | ชื่ออาวุธ | ระดับ (Rarity) | ดรอปจากบอส |
| :--- | :--- | :--- | :--- |
| `rusty_shortsword` | Rusty Shortsword | Common | อาวุธเริ่มต้น |
| `wardens_halberd` | Warden's Halberd | Uncommon | Iron Warden (Tier 1) |
| `moonlit_katana` | Moonlit Katana | Rare | Iron Warden / Abyssal Hound (Tier 1–2) |
| `ashen_greataxe` | Ashen Dragon Greataxe | Epic | Abyssal Hound / Ashen Dragon (Tier 2–3) |
| `bloodmoon_greatsword` | Bloodmoon Greatsword | Legendary | Ashen Dragon / Crimson Seraph (Tier 3–4) |

---

## 5. ช่องใส่เสียง SFX & BGM (รองรับ Auto-Override อัตโนมัติ!)

ปัจจุบัน `AudioManager` สังเคราะห์เสียง SFX และเพลง BGM แนวนักรบยุคกลางมืดมนให้อัตโนมัติ แต่ทันทีที่คุณวางไฟล์เสียงจริงตามชื่อด้านล่าง เกมจะโหลดใช้ไฟล์จริงแทนโดยอัตโนมัติ:

### เพลงพื้นหลัง (Adaptive BGM — `.ogg` แนะนำ)
- `assets/audio/bgm_hub.ogg` — เพลงหน้า Title & กองไฟ Hub (โทนมืดมนสงบ)
- `assets/audio/bgm_boss.ogg` — เพลงสู้บอส Phase 1
- `assets/audio/bgm_boss_p2.ogg` — เพลงสู้บอส Phase 2 (จังหวะเร่งเร้าขึ้นหลัง Shockwave)

### เสียงเอฟเฟกต์ (SFX — `.wav`)
- `assets/audio/sfx_slash.wav` / `sfx_heavy.wav` / `sfx_skill.wav` — เสียงฟันดาบ & สกิลอาวุธ
- `assets/audio/sfx_dodge.wav` / `sfx_perfect_dodge.wav` — เสียงกลิ้งหลบ & Perfect Dodge
- `assets/audio/sfx_parry.wav` / `sfx_block.wav` / `sfx_guard_break.wav` / `sfx_guard_counter.wav` — เสียงแพร์รี่ & บล็อก
- `assets/audio/sfx_riposte.wav` / `sfx_stagger.wav` / `sfx_bleed.wav` — เสียง Riposte, Posture Break, Bleed
- `assets/audio/sfx_swap.wav` / `sfx_knife.wav` / `sfx_resin.wav` / `sfx_physick.wav` / `sfx_heal.wav` — เสียงสลับอาวุธ & ของใช้
- `assets/audio/sfx_boss_roar.wav` / `sfx_victory.wav` / `sfx_defeat.wav` / `sfx_achievement.wav` — เสียงบอสคำราม & ผลลัพธ์
