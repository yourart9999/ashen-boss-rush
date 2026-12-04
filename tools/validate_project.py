#!/usr/bin/env python3
"""Static validator for Ashen Boss Rush Godot 4 project (paths, sprites, unique names, settings)."""

import re
import sys
from pathlib import Path
from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
ERRORS: list[str] = []


def check(cond: bool, msg: str) -> None:
    if not cond:
        ERRORS.append(msg)


def validate_project_godot() -> None:
    proj = (ROOT / "project.godot").read_text(encoding="utf-8")
    check('default_texture_filter=0' in proj, "project.godot missing Nearest texture filter (0)")
    check('snap_2d_transforms_to_pixel=true' in proj, "project.godot missing snap_2d_transforms_to_pixel=true")
    check('viewport_width=640' in proj and 'viewport_height=360' in proj, "project.godot missing 640x360 viewport")
    check('handheld/orientation=4' in proj, "project.godot missing mobile landscape orientation")
    check('gl_compatibility' in proj, "project.godot missing gl_compatibility renderer")


def validate_sprites() -> None:
    expected = {
        "assets/sprites/tiles_32/arena_floor.png": (32, 32),
        "assets/sprites/tiles_32/arena_pillar.png": (32, 32),
        "assets/sprites/items_32/weapon_icon.png": (32, 32),
        "assets/sprites/player_64/knight_idle.png": (64, 64),
        "assets/sprites/bosses_64/iron_warden.png": (64, 64),
        "assets/sprites/bosses_128/crimson_seraph.png": (128, 128),
    }
    for rel, size in expected.items():
        path = ROOT / rel
        check(path.exists(), f"Missing sprite: {rel}")
        if path.exists():
            with Image.open(path) as img:
                check(img.size == size, f"Sprite {rel} size {img.size} != expected {size}")


def validate_res_paths() -> None:
    res_pattern = re.compile(r'res://([A-Za-z0-9_./\-]+)')
    for ext in ("*.gd", "*.tscn", "project.godot"):
        for f in ROOT.rglob(ext):
            text = f.read_text(encoding="utf-8")
            for match in res_pattern.findall(text):
                target = ROOT / match
                check(target.exists(), f"Broken res://{match} referenced in {f.relative_to(ROOT)}")


def validate_unique_names() -> None:
    # Check that every %UniqueName used in a script attached to a scene exists in that scene
    for tscn in ROOT.rglob("*.tscn"):
        content = tscn.read_text(encoding="utf-8")
        script_match = re.search(r'type="Script" path="res://([^"]+)"', content)
        if not script_match:
            continue
        script_path = ROOT / script_match.group(1)
        if not script_path.exists():
            continue
        script_text = script_path.read_text(encoding="utf-8")
        needed = set(re.findall(r'(?<![A-Za-z0-9_])%([A-Z][A-Za-z0-9_]+)', script_text))
        # Find nodes with unique_name_in_owner = true
        present: set[str] = set()
        blocks = content.split("[node ")
        for blk in blocks[1:]:
            if "unique_name_in_owner = true" in blk:
                name_m = re.match(r'name="([^"]+)"', blk)
                if name_m:
                    present.add(name_m.group(1))
        for req in sorted(needed):
            check(
                req in present,
                f"Scene {tscn.relative_to(ROOT)} missing unique node %{req} required by {script_match.group(1)}",
            )


def main() -> int:
    validate_project_godot()
    validate_sprites()
    validate_res_paths()
    validate_unique_names()
    if ERRORS:
        print(f"VALIDATION FAILED ({len(ERRORS)} errors):")
        for e in ERRORS:
            print(f"  - {e}")
        return 1
    print("VALIDATION PASSED: 0 errors (project.godot, 32/64/128 sprites, res:// paths, %UniqueNames OK)")
    return 0


if __name__ == "__main__":
    sys.exit(main())
