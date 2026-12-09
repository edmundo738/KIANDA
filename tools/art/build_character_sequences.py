#!/usr/bin/env python3
"""Build pixel-aligned front-view locomotion and spear-thrust frames from hero cutouts.

Requires Pillow. This is a deterministic, editable interim animation pass, not
new hand-painted final art. Limb masks/pivots are specific to the supplied front
turnaround and should be reviewed in the sprite editor before shipping.
"""
from pathlib import Path
from PIL import Image, ImageDraw, ImageFilter

ROOT = Path(__file__).resolve().parents[2]
SOURCE = ROOT / "art/prototype/hero/front.png"
OUT = ROOT / "art/generated/kiala"
SIZE = (260, 702)

LEFT_LEG = [(84, 444), (116, 447), (124, 468), (121, 520), (117, 559), (122, 587), (115, 618), (111, 648), (102, 686), (39, 686), (39, 667), (52, 640), (57, 613), (63, 586), (62, 540), (62, 487), (70, 463)]
RIGHT_LEG = [(140, 444), (173, 447), (185, 469), (190, 520), (181, 559), (179, 586), (187, 608), (193, 639), (220, 674), (218, 686), (151, 686), (146, 659), (143, 628), (133, 595), (132, 556), (133, 509), (132, 469)]


def limb_layer(source: Image.Image, polygon: list[tuple[int, int]]) -> Image.Image:
    mask = Image.new("L", SIZE, 0)
    ImageDraw.Draw(mask).polygon(polygon, fill=255)
    mask = mask.filter(ImageFilter.MaxFilter(5))
    layer = source.copy()
    layer.putalpha(Image.composite(layer.getchannel("A"), Image.new("L", SIZE, 0), mask))
    return layer


def clear_polygon(image: Image.Image, polygon: list[tuple[int, int]]) -> None:
    mask = Image.new("L", SIZE, 0)
    ImageDraw.Draw(mask).polygon(polygon, fill=255)
    mask = mask.filter(ImageFilter.MaxFilter(5))
    alpha = image.getchannel("A")
    image.putalpha(Image.composite(Image.new("L", SIZE, 0), alpha, mask))


def walk_frames(source: Image.Image) -> None:
    left = limb_layer(source, LEFT_LEG)
    right = limb_layer(source, RIGHT_LEG)
    torso = source.copy()
    clear_polygon(torso, LEFT_LEG)
    clear_polygon(torso, RIGHT_LEG)
    # Six phases, alternating planted leg and passing swing. Nearest resampling
    # preserves the authored pixel edges and every frame shares one canvas/pivot.
    left_angles = (6, 3, -5, -6, -3, 5)
    for frame, angle in enumerate(left_angles):
        canvas = torso.copy()
        left_pose = left.rotate(angle, resample=Image.Resampling.NEAREST, center=(101, 451))
        right_pose = right.rotate(-angle, resample=Image.Resampling.NEAREST, center=(157, 451))
        canvas.alpha_composite(left_pose)
        canvas.alpha_composite(right_pose)
        if frame in (1, 4):
            # Minimal vertical suspension in passing phase; retain common feet baseline.
            lifted = Image.new("RGBA", SIZE, (0, 0, 0, 0))
            lifted.alpha_composite(canvas, (0, -2))
            canvas = lifted
        canvas.save(OUT / f"walk_front_{frame:02d}.png", optimize=True)


def draw_spear(canvas: Image.Image, start_x: int, end_x: int, y: int, angle: int = 0) -> None:
    draw = ImageDraw.Draw(canvas)
    tip_x = end_x + 17
    tip_y = y - angle
    draw.line((start_x, y + 2, tip_x, tip_y + 2), fill=(35, 27, 22, 255), width=10)
    draw.line((start_x, y, tip_x - 4, tip_y), fill=(133, 90, 48, 255), width=5)
    draw.line((start_x + 2, y - 1, tip_x - 7, tip_y - 1), fill=(193, 145, 81, 255), width=1)
    draw.polygon([(tip_x - 5, tip_y - 4), (tip_x + 15, tip_y - 1), (tip_x - 5, tip_y + 3)], fill=(178, 183, 170, 255), outline=(42, 39, 32, 255))


def attack_frames(source: Image.Image) -> None:
    # Three clear key poses: preparation, committed thrust/cut, and follow-through.
    poses = ((72, 185, 392, 0), (62, 222, 387, -5), (66, 218, 387, 6), (82, 184, 392, 0))
    for index, (start_x, end_x, y, angle) in enumerate(poses):
        frame = source.copy()
        # Compress/lean the sprite a few pixels during the active frame. This is
        # intentional squash-and-stretch, not a claim of limb-by-limb character art.
        if index in (1, 2):
            frame = frame.transform(SIZE, Image.Transform.AFFINE, (1.0, -0.035, 7.0, 0.0, 1.0, 0.0), resample=Image.Resampling.NEAREST, fillcolor=(0, 0, 0, 0))
        draw_spear(frame, start_x, end_x, y, angle)
        frame.save(OUT / f"attack_front_{index:02d}.png", optimize=True)


def write_sprite_frames() -> None:
    original = ["front", "back", "profile_right", "profile_left"]
    generated = [f"walk_front_{i:02d}" for i in range(6)] + [f"attack_front_{i:02d}" for i in range(4)]
    identifiers = {name: index + 1 for index, name in enumerate(original + generated)}
    resource = [f"[gd_resource type=\"SpriteFrames\" load_steps={len(identifiers) + 1} format=3]", ""]
    for name in original:
        resource.append(f"[ext_resource type=\"Texture2D\" path=\"res://art/prototype/hero/{name}.png\" id=\"{identifiers[name]}\"]")
    for name in generated:
        resource.append(f"[ext_resource type=\"Texture2D\" path=\"res://art/generated/kiala/{name}.png\" id=\"{identifiers[name]}\"]")
    resource.extend(["", "[resource]", "animations = ["])
    cardinal = [("north", "front"), ("northeast", "front"), ("east", "profile_right"), ("southeast", "profile_right"), ("south", "back"), ("southwest", "back"), ("west", "profile_left"), ("northwest", "profile_left")]
    animations = []
    for direction, view in cardinal:
        animations.append((f"idle_{direction}", 1.0, True, [view]))
    animations.append(("walk_north", 8.0, True, [f"walk_front_{i:02d}" for i in range(6)]))
    animations.append(("attack_north", 12.0, False, [f"attack_front_{i:02d}" for i in range(4)]))
    for anim_index, (name, speed, loop, frame_names) in enumerate(animations):
        frames = ", ".join(f'{{"duration": 1.0, "texture": ExtResource("{identifiers[frame]}")}}' for frame in frame_names)
        record = f'{{\n"frames": [{frames}],\n"loop": {str(loop).lower()},\n"name": &"{name}",\n"speed": {speed:.1f}\n}}'
        animations[anim_index] = record
    resource.append(",\n".join(animations))
    resource.extend(["]", ""])
    (ROOT / "art/prototype/hero/directional_frames.tres").write_text("\n".join(resource), encoding="utf-8")


def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    source = Image.open(SOURCE).convert("RGBA")
    if source.size != SIZE:
        raise SystemExit(f"Expected {SIZE} front pose, got {source.size}")
    if source.getpixel((0, 0))[3] != 0:
        raise SystemExit("Front pose must first have a transparent background; run extract_hero_alpha.py")
    walk_frames(source)
    attack_frames(source)
    write_sprite_frames()
    print(f"Wrote 6 walk + 4 spear attack frames and updated directional_frames.tres")


if __name__ == "__main__":
    main()
