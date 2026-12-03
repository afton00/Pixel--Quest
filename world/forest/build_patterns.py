"""Generate Nexoria's authored 16px biome masks without external dependencies."""
from pathlib import Path
from random import Random
from struct import pack
from zlib import compress, crc32


def chunk(tag, data):
    return pack(">I", len(data)) + tag + data + pack(">I", crc32(tag + data))


def save_mask(name, pixels):
    rows = b"".join(b"\0" + bytes(row) for row in pixels)
    payload = b"\x89PNG\r\n\x1a\n"
    payload += chunk(b"IHDR", pack(">IIBBBBB", 16, 16, 8, 0, 0, 0, 0))
    payload += chunk(b"IDAT", compress(rows))
    payload += chunk(b"IEND", b"")
    Path(__file__).resolve().with_name(name + ".png").write_bytes(payload)


def dapple(rng, x, y):
    knots = ((2, 5), (7, 11), (11, 2), (14, 13), (4, 15))
    shade = any(abs(x - a) + abs(y - b) < 3 for a, b in knots)
    streak = (x * 3 + y * 5) % 17 == 0
    return max(0, min(255, 169 + rng.randrange(-18, 18) - 52 * shade + 43 * streak))


def fiber(rng, x, y):
    x_margin = (x + (y // 4) * 3) % 8
    fiber_highlight = x_margin == 2 or x_margin == 4
    bark_notch = (y + x % 3) % 8 == 0 and x_margin <= 2
    return 126 + rng.randrange(-14, 15) + 48 * fiber_highlight - 54 * bark_notch


for name, pattern in [("primordial_dapple", dapple), ("primordial_fiber", fiber)]:
    seed = Random(94124)
    save_mask(name, [[pattern(seed, x, y) for x in range(16)] for y in range(16)])
