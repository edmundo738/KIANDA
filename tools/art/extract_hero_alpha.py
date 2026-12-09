#!/usr/bin/env python3
"""Remove the near-neutral grey page around the supplied hero turnaround crops.

Requires Pillow: python -m pip install pillow
The flood fill is edge-connected so pale metal highlights inside the silhouette
are retained instead of being globally keyed out.
"""
from collections import deque
from pathlib import Path
import sys

from PIL import Image


ROOT = Path(__file__).resolve().parents[2]
DEFAULT_DIR = ROOT / "art" / "prototype" / "hero"
NAMES = ("front", "back", "profile_right", "profile_left")


def is_backdrop(rgb: tuple[int, int, int]) -> bool:
    low, high = min(rgb), max(rgb)
    return low >= 142 and high - low <= 32


def make_alpha(path: Path) -> tuple[int, int]:
    image = Image.open(path).convert("RGBA")
    width, height = image.size
    pixels = image.load()
    visited = bytearray(width * height)
    queue: deque[int] = deque()

    def add_if_backdrop(x: int, y: int) -> None:
        index = y * width + x
        if visited[index]:
            return
        if is_backdrop(pixels[x, y][:3]):
            visited[index] = 1
            queue.append(index)

    for x in range(width):
        add_if_backdrop(x, 0)
        add_if_backdrop(x, height - 1)
    for y in range(height):
        add_if_backdrop(0, y)
        add_if_backdrop(width - 1, y)

    while queue:
        index = queue.popleft()
        x, y = index % width, index // width
        for ny in range(max(0, y - 1), min(height, y + 2)):
            for nx in range(max(0, x - 1), min(width, x + 2)):
                add_if_backdrop(nx, ny)

    rgba = bytearray(image.tobytes())
    removed = sum(visited)
    for index, is_bg in enumerate(visited):
        if is_bg:
            rgba[index * 4 + 3] = 0
    Image.frombytes("RGBA", image.size, bytes(rgba)).save(path, optimize=True)
    return removed, width * height


def main() -> int:
    directory = Path(sys.argv[1]).resolve() if len(sys.argv) > 1 else DEFAULT_DIR
    failures = 0
    for name in NAMES:
        path = directory / f"{name}.png"
        if not path.exists():
            print(f"MISSING {path}")
            failures += 1
            continue
        removed, total = make_alpha(path)
        print(f"{path.name}: transparent {removed}/{total} pixels ({removed / total:.1%})")
    return 1 if failures else 0


if __name__ == "__main__":
    raise SystemExit(main())
