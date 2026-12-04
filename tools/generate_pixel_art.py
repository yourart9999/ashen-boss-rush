#!/usr/bin/env python3
"""Generate crisp dark-fantasy pixel art sprites (32x32, 64x64, 128x128) for Ashen Boss Rush."""

from pathlib import Path
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parent.parent
SPRITES = ROOT / "assets" / "sprites"


def save_img(img: Image.Image, rel_path: str) -> None:
    out = SPRITES / rel_path
    out.parent.mkdir(parents=True, exist_ok=True)
    img.save(out, "PNG")
    print(f"Generated {rel_path} ({img.size[0]}x{img.size[1]})")


def make_arena_floor_32() -> None:
    img = Image.new("RGBA", (32, 32), (28, 25, 33, 255))
    px = img.load()
    # Gothic flagstone pattern with subtle cracks and bevels
    for y in range(32):
        for x in range(32):
            if y in (0, 16) or (x == 0 and y < 16) or (x == 16 and y >= 16):
                px[x, y] = (17, 15, 22, 255)
            elif y in (1, 17) or (x == 1 and y < 16) or (x == 17 and y >= 16):
                px[x, y] = (41, 37, 48, 255)
            elif (x + y * 3) % 19 == 0:
                px[x, y] = (34, 30, 41, 255)
            elif (x * 5 + y * 7) % 29 == 0:
                px[x, y] = (23, 20, 29, 255)
    # Subtle stone crack
    for cx, cy in [(6, 5), (7, 6), (8, 6), (9, 7), (22, 22), (23, 23), (24, 23)]:
        px[cx, cy] = (18, 16, 23, 255)
    save_img(img, "tiles_32/arena_floor.png")


def make_arena_pillar_32() -> None:
    img = Image.new("RGBA", (32, 32), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    # Drop shadow
    d.ellipse((4, 24, 28, 31), fill=(0, 0, 0, 120))
    # Stone base
    d.rectangle((6, 20, 25, 28), fill=(48, 44, 56, 255), outline=(18, 16, 24, 255))
    # Pillar shaft
    d.rectangle((8, 6, 23, 22), fill=(68, 64, 78, 255), outline=(18, 16, 24, 255))
    # Highlight & shading flutes
    d.rectangle((10, 8, 12, 21), fill=(92, 88, 104, 255))
    d.rectangle((19, 8, 21, 21), fill=(44, 40, 52, 255))
    # Pillar cap
    d.rectangle((5, 2, 26, 8), fill=(82, 78, 94, 255), outline=(18, 16, 24, 255))
    d.line((6, 3, 25, 3), fill=(116, 110, 128, 255))
    save_img(img, "tiles_32/arena_pillar.png")


def make_weapon_icon_32() -> None:
    img = Image.new("RGBA", (32, 32), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    # Diagonal pixel greatsword
    for i in range(16):
        x, y = 11 + i, 20 - i
        d.rectangle((x - 1, y - 1, x + 1, y + 1), fill=(195, 205, 220, 255))
        d.point((x, y), fill=(245, 248, 255, 255))
    # Crossguard
    d.line((7, 17, 15, 25), fill=(196, 154, 68, 255), width=2)
    # Grip & pommel
    d.line((6, 26, 11, 21), fill=(96, 52, 38, 255), width=2)
    d.rectangle((4, 25, 7, 28), fill=(220, 180, 86, 255))
    save_img(img, "items_32/weapon_icon.png")


def make_player_knight_64() -> None:
    """64x64 top-down 3/4 dark fantasy knight (body ~30px tall, generous swing margin)."""
    img = Image.new("RGBA", (64, 64), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    # Drop shadow under feet
    d.ellipse((20, 44, 44, 52), fill=(0, 0, 0, 130))
    # Crimson tattered cape behind
    d.polygon([(23, 27), (41, 27), (44, 45), (37, 43), (32, 46), (27, 43), (20, 45)],
              fill=(138, 28, 38, 255), outline=(28, 12, 18, 255))
    # Boots / legs
    d.rectangle((25, 41, 30, 48), fill=(52, 56, 68, 255), outline=(18, 18, 24, 255))
    d.rectangle((34, 41, 39, 48), fill=(52, 56, 68, 255), outline=(18, 18, 24, 255))
    # Armored torso
    d.rectangle((24, 28, 40, 42), fill=(96, 104, 120, 255), outline=(18, 18, 26, 255))
    d.rectangle((26, 30, 38, 35), fill=(134, 144, 162, 255))
    # Belt & gold buckle
    d.rectangle((24, 37, 40, 39), fill=(58, 38, 28, 255))
    d.rectangle((30, 37, 34, 39), fill=(224, 184, 78, 255))
    # Knight helmet
    d.rectangle((25, 16, 39, 28), fill=(122, 132, 148, 255), outline=(18, 18, 26, 255))
    d.rectangle((27, 18, 37, 21), fill=(168, 178, 196, 255))
    # Visor slit + faint ember eyes
    d.rectangle((27, 22, 37, 24), fill=(20, 18, 24, 255))
    d.point((29, 23), fill=(255, 200, 90, 255))
    d.point((35, 23), fill=(255, 200, 90, 255))
    # Left buckler shield (for parry)
    d.ellipse((15, 29, 25, 41), fill=(76, 84, 98, 255), outline=(22, 22, 30, 255))
    d.ellipse((18, 32, 22, 38), fill=(214, 172, 72, 255))
    # Right broadsword
    d.rectangle((42, 14, 45, 36), fill=(214, 224, 238, 255), outline=(24, 26, 34, 255))
    d.line((43, 15, 43, 34), fill=(250, 252, 255, 255))
    d.rectangle((39, 34, 48, 36), fill=(214, 172, 72, 255))
    d.rectangle((42, 36, 45, 40), fill=(92, 54, 36, 255))
    save_img(img, "player_64/knight_idle.png")


def make_miniboss_iron_warden_64() -> None:
    """64x64 Tier 1 Mini-Boss: Iron Warden (heavier dark iron knight with halberd)."""
    img = Image.new("RGBA", (64, 64), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    # Shadow
    d.ellipse((14, 48, 50, 58), fill=(0, 0, 0, 145))
    # Dark cloak
    d.polygon([(18, 22), (46, 22), (50, 50), (32, 53), (14, 50)],
              fill=(44, 34, 52, 255), outline=(14, 12, 18, 255))
    # Heavy greaves
    d.rectangle((22, 42, 30, 52), fill=(58, 60, 70, 255), outline=(16, 16, 22, 255))
    d.rectangle((34, 42, 42, 52), fill=(58, 60, 70, 255), outline=(16, 16, 22, 255))
    # Plate torso + shoulder pauldrons
    d.rectangle((20, 24, 44, 43), fill=(76, 80, 94, 255), outline=(16, 16, 22, 255))
    d.ellipse((13, 21, 25, 33), fill=(94, 98, 114, 255), outline=(16, 16, 22, 255))
    d.ellipse((39, 21, 51, 33), fill=(94, 98, 114, 255), outline=(16, 16, 22, 255))
    # Horned greathelm
    d.rectangle((24, 10, 40, 24), fill=(88, 92, 108, 255), outline=(16, 16, 22, 255))
    d.polygon([(24, 14), (17, 6), (22, 17)], fill=(175, 168, 152, 255), outline=(18, 16, 20, 255))
    d.polygon([(40, 14), (47, 6), (42, 17)], fill=(175, 168, 152, 255), outline=(18, 16, 20, 255))
    # Glowing crimson visor
    d.rectangle((26, 17, 38, 20), fill=(24, 10, 14, 255))
    d.rectangle((28, 18, 36, 19), fill=(255, 72, 62, 255))
    # Halberd pole & axe head
    d.rectangle((50, 6, 53, 54), fill=(108, 76, 48, 255), outline=(18, 14, 14, 255))
    d.polygon([(53, 8), (62, 14), (60, 26), (53, 22)],
              fill=(204, 212, 226, 255), outline=(20, 22, 28, 255))
    save_img(img, "bosses_64/iron_warden.png")


def make_superboss_crimson_seraph_128() -> None:
    """128x128 Tier 4 Superboss: Crimson Seraph (winged fallen god with colossal blade)."""
    img = Image.new("RGBA", (128, 128), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    # Massive drop shadow
    d.ellipse((24, 98, 104, 118), fill=(0, 0, 0, 150))
    # Outer dark crimson wings
    d.polygon([(52, 46), (8, 18), (4, 52), (18, 78), (48, 68)],
              fill=(112, 18, 32, 255), outline=(22, 8, 14, 255))
    d.polygon([(76, 46), (120, 18), (124, 52), (110, 78), (80, 68)],
              fill=(112, 18, 32, 255), outline=(22, 8, 14, 255))
    # Inner glowing ember feathers
    d.polygon([(50, 50), (18, 32), (16, 54), (46, 62)], fill=(196, 42, 52, 255))
    d.polygon([(78, 50), (110, 32), (112, 54), (82, 62)], fill=(196, 42, 52, 255))
    # Halo crown behind head
    d.ellipse((46, 8, 82, 44), outline=(242, 186, 72, 255), width=3)
    # Royal tattered robe / lower armor
    d.polygon([(46, 68), (82, 68), (92, 108), (74, 104), (64, 112), (54, 104), (36, 108)],
              fill=(54, 20, 30, 255), outline=(18, 10, 14, 255))
    # Torso obsidian-gold armor
    d.rectangle((46, 42, 82, 74), fill=(52, 48, 64, 255), outline=(16, 14, 22, 255))
    d.polygon([(52, 46), (76, 46), (64, 68)], fill=(214, 168, 66, 255))
    # Pauldrons
    d.ellipse((34, 38, 54, 58), fill=(78, 72, 92, 255), outline=(214, 168, 66, 255), width=2)
    d.ellipse((74, 38, 94, 58), fill=(78, 72, 92, 255), outline=(214, 168, 66, 255), width=2)
    # Crowned Seraph Helm
    d.rectangle((52, 20, 76, 42), fill=(84, 78, 98, 255), outline=(18, 16, 24, 255))
    d.polygon([(52, 22), (56, 12), (60, 22), (64, 10), (68, 22), (72, 12), (76, 22)],
              fill=(238, 192, 82, 255), outline=(24, 18, 14, 255))
    # Glowing eyes
    d.rectangle((56, 30, 72, 34), fill=(18, 10, 14, 255))
    d.rectangle((58, 31, 62, 33), fill=(255, 226, 110, 255))
    d.rectangle((66, 31, 70, 33), fill=(255, 226, 110, 255))
    # Colossal Bloodmoon Greatsword held upright-right
    d.polygon([(98, 10), (108, 22), (106, 86), (94, 86), (92, 22)],
              fill=(220, 62, 74, 255), outline=(24, 10, 16, 255))
    d.line((100, 16, 100, 82), fill=(255, 196, 170, 255), width=2)
    d.rectangle((86, 84, 114, 90), fill=(238, 192, 82, 255), outline=(22, 16, 12, 255))
    d.rectangle((97, 90, 103, 104), fill=(74, 34, 28, 255), outline=(18, 12, 12, 255))
    save_img(img, "bosses_128/crimson_seraph.png")


if __name__ == "__main__":
    make_arena_floor_32()
    make_arena_pillar_32()
    make_weapon_icon_32()
    make_player_knight_64()
    make_miniboss_iron_warden_64()
    make_superboss_crimson_seraph_128()
    print("All pixel art assets generated successfully.")
