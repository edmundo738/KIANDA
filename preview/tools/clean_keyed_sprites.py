"""Remove generated flat-color backdrops from original sprite PNGs.

The farmer source uses white; the baobab source uses key magenta. This edits
only pixels visually similar to the key and connected to the image border where
possible; the magenta fringe cleanup is global because the generator leaves
small disconnected magenta holes between branches.
"""
from collections import deque
from pathlib import Path
from PIL import Image

ASSETS = Path(__file__).resolve().parents[1] / "public" / "farm-assets"


def remove_border_key(image: Image.Image, key: tuple[int, int, int], tolerance: int) -> None:
    pixels = image.load()
    width, height = image.size
    seen = bytearray(width * height)
    queue = deque()
    for x in range(width):
        queue.append((x, 0)); queue.append((x, height - 1))
    for y in range(1, height - 1):
        queue.append((0, y)); queue.append((width - 1, y))
    while queue:
        x, y = queue.popleft()
        idx = y * width + x
        if seen[idx]:
            continue
        seen[idx] = 1
        r, g, b, a = pixels[x, y]
        if a == 0 or sum(abs(c - k) for c, k in zip((r, g, b), key)) > tolerance:
            continue
        pixels[x, y] = (r, g, b, 0)
        if x: queue.append((x - 1, y))
        if x + 1 < width: queue.append((x + 1, y))
        if y: queue.append((x, y - 1))
        if y + 1 < height: queue.append((x, y + 1))


def main() -> None:
    for filename, key, tolerance in (
        ("farmer.png", (255, 255, 255), 115),
        ("baobab.png", (255, 0, 255), 75),
    ):
        path = ASSETS / filename
        image = Image.open(path).convert("RGBA")
        remove_border_key(image, key, tolerance)
        if filename == "baobab.png":
            px = image.load()
            for y in range(image.height):
                for x in range(image.width):
                    r, g, b, alpha = px[x, y]
                    if alpha and r > g + 38 and b > g + 32 and min(r, b) > 95:
                        if r > g + 105 and b > g + 90:
                            px[x, y] = (r, g, b, 0)
                        else:
                            fringe = max(0, min(1, (min(r - g, b - g) - 24) / 80))
                            px[x, y] = (r, g, b, int(alpha * (1 - fringe)))
        bounds = image.getchannel("A").getbbox()
        if bounds:
            image = image.crop(bounds)
        image.save(path, optimize=True)
        print(f"Cleaned {filename}: {image.size}, alpha={image.getchannel('A').getextrema()}")


if __name__ == "__main__":
    main()
