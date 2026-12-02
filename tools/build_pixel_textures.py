"""Draw the original low-resolution material and HUD sprites. Requires Pillow."""
from argparse import ArgumentParser
from pathlib import Path
from random import Random
from PIL import Image, ImageDraw, ImageOps

root = Path(__file__).resolve().parents[1] / "assets" / "textures"

# Material swatches are neutral intensity masks. The Godot material supplies the pigment.
families = {
    "moss": (64, "terrain"), "dirt": (32, "terrain"), "sand": (32, "terrain"),
    "mud": (32, "terrain"), "road": (32, "terrain"), "paving": (32, "terrain"),
    "cliff": (64, "environment"), "brick": (32, "environment"),
    "plaster": (32, "environment"), "roof": (32, "environment"), "wood": (32, "environment"),
    "bark": (32, "vegetation"), "leaves": (32, "vegetation"), "petals": (16, "vegetation"),
    "water": (64, "environment"), "ore": (32, "equipment"), "crystal": (32, "equipment"),
    "metal": (32, "equipment"), "linen": (32, "characters"),
    "leather": (32, "characters"), "skin": (16, "characters"), "hair": (32, "characters"),
    "scales": (32, "characters"), "veil": (16, "effects"),
}

def draw_material(name, size):
    random = Random(471 + sum(ord(letter) * (1 + at) for at, letter in enumerate(name)))
    image = Image.new("L", (size, size), 177)
    pen = ImageDraw.Draw(image)

    def shape(points, value):
        for ox in [-size, 0, size]:
            for oy in [-size, 0, size]:
                pen.polygon([(x + ox, y + oy) for x, y in points], fill=value)

    def line(points, value):
        for ox in [-size, 0, size]:
            for oy in [-size, 0, size]:
                pen.line([(x + ox, y + oy) for x, y in points], fill=value)

    def clusters(amount, low, high, size_scale):
        for _ in range(amount):
            x, y = random.randrange(size), random.randrange(size)
            span = random.randrange(2, size_scale + 1)
            shape([(x,y),(x+span,y),(x+span,y+1),(x+span-1,y+1),(x+span-1,y+3),
                   (x-1,y+3),(x-1,y+1)], random.randint(low, high))

    if name in {"moss", "dirt", "sand", "mud", "plaster", "leaves", "skin", "petals", "ore"}:
        big = 12 if name in {"moss", "leaves"} else 6
        clusters(size + 6, 112 if name != "skin" else 162, 216, big)
        clusters(size // 2, 188, 252, 4)
        if name in {"moss", "leaves"}:
            for _ in range(size // 2):
                x, y = random.randrange(size), random.randrange(size)
                line([(x,y),(x+2,y-3),(x+2,y-6)], 220)
                line([(x+2,y-3),(x+4,y-4),(x+5,y-4)], 210)
        if name == "ore":
            for _ in range(10):
                x, y = random.randrange(size), random.randrange(size)
                shape([(x,y),(x+4,y-1),(x+6,y+2),(x+4,y+5),(x+1,y+4)], 239)
    elif name in {"road", "paving", "cliff", "brick", "roof", "scales"}:
        unit = {"road": 8, "paving": 16, "cliff": 16, "brick": 8, "roof": 8, "scales": 8}[name]
        pen.rectangle((0, 0, size, size), fill=89 if name in {"road", "brick"} else 113)
        for row in range(size // unit):
            for col in range(-1, size // unit):
                x = col * unit + (unit // 2 if row % 2 else 0)
                y = row * unit
                tone = random.randint(153, 210)
                shape([(x+2,y),(x+unit-3,y),(x+unit-1,y+2),(x+unit-1,y+unit-3),
                       (x+unit-3,y+unit-1),(x+2,y+unit-1),(x,y+unit-3),(x,y+2)], tone)
                line([(x+1,y+2),(x+2,y+1),(x+unit-4,y+1)], min(tone + 37, 255))
                line([(x+3,y+unit-2),(x+unit-3,y+unit-2),(x+unit-2,y+unit-3)], tone - 40)
                if name == "cliff":
                    line([(x+3,y+2),(x+6,y+6),(x+3,y+7),(x+7,y+10)], tone - 62)
        clusters(size // 2, 137, 219, 4)
    elif name in {"wood", "bark", "hair", "linen", "leather", "metal"}:
        for y in range(0, size, 8):
            pen.rectangle((0, y, size, y + 7), fill=random.randint(143, 196))
            if name in {"wood", "metal", "linen"}:
                pen.line((0, y + 7, size, y + 7), fill=101)
                pen.line((0, y + 1, size, y + 1), fill=207)
            for _ in range(8):
                x = random.randrange(size)
                stroke = random.randrange(3, 13)
                line([(x, y+3), (x+stroke//2,y+3), (x+stroke//2+1,y+4), (x+stroke,y+4)], random.randint(109, 227))
            if name in {"linen", "metal"}:
                for x in range(2, size, 8):
                    line([(x,y+5),(x+1,y+5)], 233)
        if name in {"bark", "hair"}:
            image = image.transpose(Image.Transpose.ROTATE_90)
    elif name == "crystal":
        for x in range(0, size, 8):
            shape([(x,0),(x+4,0),(x+7,11),(x+4,31),(x,31),(x+2,16)], random.randint(113, 226))
            line([(x+3,2),(x+5,10),(x+3,21)], 248)
    else:
        pen.rectangle((0, 0, size, size), fill=106)
        for _ in range(size + 9):
            x, y = random.randrange(size), random.randrange(size)
            width = random.randrange(2, 12)
            line([(x,y),(x+width,y),(x+width+2,y+1)], random.randint(127, 250))
    return image.convert("RGB")

parser = ArgumentParser()
parser.add_argument("--reference", type=Path, help="Optional original Nexoria 4 × 3 reference sheet.")
options = parser.parse_args()
reference = Image.open(options.reference).convert("L") if options.reference else None
reference_tiles = {"moss": 0, "dirt": 1, "road": 2, "cliff": 3, "bark": 4, "wood": 5,
                   "roof": 6, "brick": 7, "water": 8, "metal": 9, "linen": 10, "crystal": 11}

def finish_material(name, size):
    image = draw_material(name, size)
    if reference is None or name not in reference_tiles:
        return image
    index = reference_tiles[name]
    width, height = reference.size
    x, y = index % 4, index // 4
    cut = reference.crop((round(x * width / 4) + 8, round(y * height / 3) + 8,
                          round((x + 1) * width / 4) - 8, round((y + 1) * height / 3) - 8))
    cut = ImageOps.autocontrast(cut.resize((size, size), Image.Resampling.BOX), cutoff=2)
    cut = cut.point(lambda value: int(100 + 145 * (value // 18) / 14))
    return Image.blend(image, cut.convert("RGB"), .43 if name in {"metal", "linen"} else .55)

for name, (size, category) in families.items():
    destination = root / category
    destination.mkdir(parents=True, exist_ok=True)
    finish_material(name, size).save(destination / (name + ".png"))

ui = root / "interface"
ui.mkdir(parents=True, exist_ok=True)
frame = Image.new("RGBA", (64, 64), (21, 20, 32, 250))
draw = ImageDraw.Draw(frame)
draw.rectangle((2, 2, 61, 61), outline=(62, 45, 56, 255), width=2)
draw.rectangle((4, 4, 59, 59), outline=(160, 109, 67, 255), width=1)
draw.rectangle((6, 6, 57, 57), outline=(45, 39, 57, 255), width=1)
for x, y, dx, dy in [(3,3,1,1),(60,3,-1,1),(3,60,1,-1),(60,60,-1,-1)]:
    draw.line([(x,y+6*dy),(x,y),(x+6*dx,y)], fill=(230, 167, 102, 255), width=2)
    draw.point([(x+3*dx,y+3*dy)], fill=(244, 196, 145, 255))
for y in range(8, 58, 4):
    for x in range(8, 58, 4):
        if (x*11+y*7) % 13 < 3:
            draw.point((x,y), fill=(33, 29, 42, 255))
frame.save(ui / "bronze_frame.png")

icons = {
    "blade": ([(6,22),(21,5),(25,5),(25,9),(11,24),(8,24)], "#bfd4dc", [(4,20),(7,18),(15,26),(12,29)], "#bf884f"),
    "guard": ([(6,7),(16,4),(26,7),(25,18),(22,23),(16,28),(10,23),(7,18)], "#c88958", [(9,10),(16,7),(23,10),(22,18),(16,24),(10,18)], "#66779d"),
    "dash": ([(4,7),(10,7),(18,16),(10,25),(4,25),(12,16)], "#f5ba72", [(15,7),(21,7),(29,16),(21,25),(15,25),(23,16)], "#cea060"),
    "seal": ([(16,3),(25,10),(28,17),(16,29),(5,18),(7,10)], "#a165cf", [(16,7),(22,15),(16,24),(11,16)], "#f0c5fa"),
}
for name, (outline, base, accent, highlight) in icons.items():
    im = Image.new("RGBA", (32, 32))
    d = ImageDraw.Draw(im)
    d.polygon(outline, fill="#100f1d")
    d.polygon([(x, y - 1) for x, y in outline], fill=base)
    d.polygon(accent, fill=highlight)
    d.point((18, 10), fill="#f5dfb2")
    im.save(ui / (name + ".png"))
