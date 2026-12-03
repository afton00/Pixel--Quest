"""Generate Nexoria's original modular character atlas and GLB in Blender.

Run: blender -b -t 2 -P tools/build_hero_kit.py
Models are assembled in Godot coordinates with each part localized to its socket.
"""
from pathlib import Path
import math
import struct
import zlib

import bpy
import bmesh

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "assets/heroes"
OUT.mkdir(parents=True, exist_ok=True)

# The last three rows keep the same first three columns for complexion and iris.
PALETTE = {
    "ink": (0, "241c2b"), "iron": (1, "526582"), "iron_shadow": (2, "344255"),
    "iron_edge": (3, "a9bed1"), "brass": (4, "ba844f"), "gold": (5, "e8c581"),
    "gold_shadow": (6, "705142"), "dark_leather": (7, "513734"),
    "leather": (8, "885c3f"), "wood": (9, "75432f"), "wood_light": (10, "be885c"),
    "red": (11, "a44b40"), "red_light": (12, "dc8162"), "ivory": (13, "f8e3b9"),
    "sage": (14, "52785f"), "algae": (15, "3b594d"), "leaf": (16, "8faa71"),
    "teal": (17, "478f87"), "teal_shadow": (18, "295b59"), "yellow": (19, "e4b363"),
    "indigo": (20, "474564"), "purple": (21, "78577e"), "amethyst": (22, "a882b8"),
    "plum": (23, "522f56"), "velvet": (24, "884a7c"), "violet_edge": (25, "dbacd3"),
    "cyan": (26, "65c9d0"), "ice": (27, "b4f2ed"), "crystal_dark": (28, "3a83a2"),
    "hair_dark": (29, "332d3c"), "hair_dark_light": (30, "5a4657"), "hair_russet": (31, "793f32"),
    "hair_russet_light": (32, "c07858"), "hair_lilac": (33, "b1abc9"),
    "hair_lilac_light": (34, "dbd2e6"), "lip": (35, "6c373e"), "white": (36, "f6e2c9"),
    "linen": (37, "b0a185"), "slate": (38, "66727d"), "rose": (39, "dc927c"),
    "skin": (56, "b37654"), "skin_light": (57, "e2a778"), "eyes": (58, "597c76"),
    "skin_fair": (48, "c68770"), "skin_fair_light": (49, "f4c19f"), "eyes_brown": (50, "8a5736"),
    "skin_deep": (40, "82503f"), "skin_deep_light": (41, "b07457"), "eyes_blue": (42, "658fbd"),
}


def trace_png(path):
    """A nearest-sampled 8×8 atlas with 16-pixel swatches and bounded colour noise."""
    width = 128
    raw = bytearray()
    colors = {i: tone for i, tone in PALETTE.values()}
    for yy in range(width):
        raw.append(0)
        for xx in range(width):
            col, row = xx // 16, yy // 16
            index = row * 8 + col
            tone = colors.get(index, "241c2b")
            color = [int(tone[i:i + 2], 16) for i in (0, 2, 4)]
            x, y = xx % 16, yy % 16
            # This value distribution is periodic by design for consistent texture seams.
            grain = ((x * 79 + y * 109 + x * y * 25 + col * 13) % 17 - 8)
            if index in (1, 2, 3, 4, 5, 6, 26, 27, 28, 38):
                grain += 9 if (x - y) % 11 == 0 else -7 if (x - y) % 11 == 5 else 0
            elif index in (8, 9, 10):
                grain += 6 if (x + (y // 4)) % 5 == 0 else -5
            elif row < 5:
                grain += 4 if (x + y) % 3 else -3
            else:
                grain = grain // 3
            raw.extend(max(0, min(255, value + grain)) for value in color)
    def chunk(kind, payload):
        return struct.pack(">I", len(payload)) + kind + payload + struct.pack(">I", zlib.crc32(kind + payload))
    png = b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">2I5B", width, width, 8, 2, 0, 0, 0))
    path.write_bytes(png + chunk(b"IDAT", zlib.compress(raw, 9)) + chunk(b"IEND", b""))


def start():
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.object.delete(use_global=False)
    atlas = bpy.data.materials.new("Atlas de Nexoria")
    atlas.use_nodes = True
    tree = atlas.node_tree
    shader = tree.nodes.get("Principled BSDF")
    shader.inputs["Roughness"].default_value = 0.82
    tex = tree.nodes.new("ShaderNodeTexImage")
    tex.interpolation = "Closest"
    tex.image = bpy.data.images.load(str(OUT / "hero_atlas.png"))
    tree.links.new(tex.outputs["Color"], shader.inputs["Base Color"])
    return atlas


class Piece:
    def __init__(self):
        self.vertices, self.faces, self.colors = [], [], []

    def extrude(self, polygon, center, depth, color, angle=0):
        radians = math.radians(angle)
        sin, cos = math.sin(radians), math.cos(radians)
        ax, ay, az = center
        initial = len(self.vertices)
        n = len(polygon)
        for dz in (-depth / 2, depth / 2):
            for x, y in polygon:
                self.vertices.append((ax + x * cos - y * sin, -(az + dz), ay + x * sin + y * cos))
        face_list = [list(range(n)), list(reversed(range(n, n * 2)))]
        face_list.extend([i, n + i, n + (i + 1) % n, (i + 1) % n] for i in range(n))
        self.faces.extend([initial + k for k in face] for face in face_list)
        self.colors.extend([color] * len(face_list))

    def box(self, center, size, color, angle=0):
        x, y, z = (value / 2 for value in size)
        self.extrude([(-x, -y), (x, -y), (x, y), (-x, y)], center, z * 2, color, angle)

    def chamfer(self, center, size, color, corner=0.035, angle=0):
        x, y, z = (value / 2 for value in size)
        k = min(corner, x * .75, y * .75)
        self.extrude([(-x + k, -y), (x - k, -y), (x, -y + k), (x, y - k), (x - k, y),
                      (-x + k, y), (-x, y - k), (-x, -y + k)], center, z * 2, color, angle)

    def finish(self, name):
        lookup = {frozenset(face): color for face, color in zip(self.faces, self.colors, strict=True)}
        mesh = bpy.data.meshes.new(name)
        mesh.from_pydata(self.vertices, [], self.faces)
        mesh.update()
        model = bmesh.new()
        model.from_mesh(mesh)
        bmesh.ops.recalc_face_normals(model, faces=list(model.faces))
        model.to_mesh(mesh)
        model.free()
        uv = mesh.uv_layers.new(name="Pixel Atlas").data
        for face in mesh.polygons:
            index = PALETTE[lookup[frozenset(face.vertices)]][0]
            col, row = index % 8, index // 8
            normal = face.normal
            flat = max(range(3), key=lambda a: abs(normal[a]))
            x, y = [a for a in range(3) if a != flat]
            coords = [mesh.vertices[mesh.loops[i].vertex_index].co for i in face.loop_indices]
            low_x, low_y = min(at[x] for at in coords), min(at[y] for at in coords)
            span_x = max(0.001, max(at[x] for at in coords) - low_x)
            span_y = max(0.001, max(at[y] for at in coords) - low_y)
            for loop, at in zip(face.loop_indices, coords, strict=True):
                dx = .14 + (at[x] - low_x) / span_x * .72
                dy = .14 + (at[y] - low_y) / span_y * .72
                uv[loop].uv = ((col + dx) / 8, 1 - (row + dy) / 8)
        mesh.materials.append(ATLAS)
        obj = bpy.data.objects.new(name, mesh)
        bpy.context.collection.objects.link(obj)


CLASS = {
    "guardian": ("iron", "iron_shadow", "iron_edge", "brass", "gold", "red", "red_light"),
    "explorer": ("sage", "algae", "leaf", "leather", "gold", "teal", "yellow"),
    "arcanist": ("purple", "plum", "amethyst", "indigo", "cyan", "velvet", "violet_edge"),
}


def base(key):
    main, shade, light, trim, gem, cloth, stitch = CLASS[key]
    p = Piece()
    width = .67 if key == "guardian" else .54 if key == "explorer" else .59
    p.chamfer((0, .157, .028), (width, .578, .422), "ink", .071)
    p.chamfer((0, .151, .012), (width - .041, .534, .455), main, .062)
    p.chamfer((0, -.141, 0), (width - .025, .15, .382), shade, .034)
    p.box((0, -.095, -.226), (width - .018, .064, .065), "dark_leather")
    p.chamfer((.045, -.094, -.273), (.129, .096, .043), trim, .021)
    p.box((.045, -.095, -.301), (.054, .049, .016), shade)
    p.chamfer((0, .402, .008), (.343, .120, .330), shade, .033)
    for side in (-1, 1):
        p.chamfer((side * (width / 2 - .043), -.138, .04), (.098, .146, .213), cloth, .023, side * 7)
    p.finish(f"{key}_body")
    p = Piece()
    if key == "guardian":
        p.extrude([(-.19, .012), (.25, .012), (.235, -.62), (.26, -.76), (.17, -.84),
                   (-.18, -.82), (-.24, -.67)], (0, 0, .052), .085, shade)
        p.extrude([(-.165, 0), (.214, 0), (.207, -.62), (.225, -.74), (.14, -.797),
                   (-.155, -.78), (-.20, -.62)], (0, 0, .10), .029, cloth)
        p.box((.016, -.69, .123), (.283, .034, .022), trim)
    elif key == "explorer":
        p.chamfer((.17, -.235, .011), (.155, .583, .16), "dark_leather", .055, -14)
        p.chamfer((.196, -.236, .09), (.142, .53, .093), "leather", .035, -14)
        p.box((.274, -.012, .07), (.154, .075, .16), trim, -14)
        for index in range(4):
            xx = .229 + index * .034
            yy = .112 + index * .015
            p.box((xx, yy, .076), (.018, .251, .022), "wood_light", -14)
            p.box((xx + .024, yy + .096, .079), (.040, .081, .018), stitch, -17)
    else:
        shape = [(-.29, .025), (.28, .025), (.24, -.38), (.30, -.60), (.21, -.83),
                 (.03, -.75), (-.12, -.82), (-.28, -.68)]
        p.extrude(shape, (0, 0, .055), .072, shade)
        p.extrude([(x * .88, y * .94) for x, y in shape], (0, 0, .101), .034, cloth)
        p.chamfer((0, -.30, .129), (.123, .126, .022), gem, .018, 45)
        p.box((0, -.493, .125), (.021, .184, .025), stitch)
    p.finish(f"{key}_cape")


def attire(key, option):
    main, shade, light, trim, gem, cloth, stitch = CLASS[key]
    tag = f"{key}_clothes{option}"
    p = Piece()
    for side in (-1, 1):
        if key == "guardian":
            if option != 1:
                p.chamfer((.132 * side, .291, -.235), (.188, .091, .092), cloth, .017, side * 17)
                p.box((.116 * side, .296, -.286), (.093, .031, .035), stitch, side * 16)
            else:
                p.chamfer((.25 * side, -.005, -.215), (.091, .356, .101), "red_light", .028, side * -9)
            if option == 2:
                p.box((.231 * side, -.097, -.245), (.148, .153, .060), shade, side * 12)
            continue
        if key == "explorer":
            p.chamfer((.145 * side, .236, -.235), (.196, .202, .088), cloth if option == 1 else stitch, .028, side * 22)
            p.box((side * .215, -.03, -.237), (.097, .134, .083), "leather" if option == 0 else gem, side * 9)
            if option == 2:
                p.box((.082 * side, -.141, -.243), (.123, .196, .052), "teal_shadow", side * 12)
            continue
        # Arcanist coats are slit and rotate with the legs through separate cloth geometry.
        width = .175 if option != 1 else .205
        p.chamfer((side * .121, .191, -.238), (width, .309, .064), cloth if option != 1 else shade, .034, side * -17)
        p.box((side * .167, .206, -.278), (.040, .234, .024), stitch, side * -17)
        if option == 2:
            p.chamfer((side * .195, -.024, -.254), (.097, .170, .046), gem, .024, side * 18)
    p.finish(tag)


def armor(key, option):
    main, shade, light, trim, gem, cloth, stitch = CLASS[key]
    p = Piece()
    if key == "guardian":
        w = (.26, .294, .222)[option]
        plate = [(-w, .132), (-w * .73, .199), (w * .73, .199), (w, .132),
                 (w * .83, -.095), (0, -.188), (-w * .83, -.095)]
        p.extrude(plate, (0, .123, -.252), .126, shade)
        p.extrude([(x * .85, y * .84) for x, y in plate], (0, .139, -.316), .053, main)
        p.chamfer((0, .148, -.353), (.153, .151, .039), trim if option != 1 else light, .023, 45)
        p.chamfer((0, .148, -.375), (.087, .087, .021), gem if option != 2 else "red_light", .013, 45)
        for side in (-1, 1):
            for row in range(2 + option):
                p.box((side * .164, .185 - row * .059, -.348), (.127, .029, .028), light, -side * 11)
    elif key == "explorer":
        p.chamfer((0, .098, -.265), (.407, .294, .095), "dark_leather", .039)
        p.chamfer((0, .112, -.322), (.335, .249, .046), trim if option != 2 else light, .033)
        p.box((0, .13, -.351), (.078, .332, .023), shade, 25 + option * 9)
        p.chamfer((.015, .134, -.368), (.093, .069, .035), "gold" if option != 2 else "cyan", .021)
        for i in range(4):
            p.box((i * .057 - .088, -.015, -.350), (.024, .034, .024), stitch)
        if option == 1:
            p.chamfer((.24, .218, -.299), (.116, .25, .055), "wood_light", .030, -15)
    else:
        p.chamfer((0, .25, -.278), (.417, .127, .078), shade, .031)
        p.chamfer((0, .207, -.329), (.198, .165, .061), light if option == 1 else "gold_shadow", .04, 45)
        p.chamfer((0, .22, -.371), (.075 + option * .023, .092 + option * .020, .048), gem, .020, 45)
        p.box((0, .102, -.318), (.028, .133, .042), stitch)
        if option == 2:
            p.chamfer((0, -.009, -.289), (.144, .111, .052), trim, .018, 45)
    p.finish(f"{key}_armor{option}")


def shoulders(key, side, option):
    main, shade, light, trim, gem, cloth, stitch = CLASS[key]
    p = Piece()
    wide = .334 if key == "guardian" else .236 if key == "explorer" else .287
    p.chamfer((0, -.101, 0), (.225, .288, .248), shade, .035)
    sizex = wide + (.038 if side == -1 else .01) + option * .012
    p.chamfer((side * .02, -.014, -.009), (sizex, .231 if key == "guardian" else .17, .341), "ink", .043, side * -11)
    p.chamfer((side * .02, .006, -.022), (sizex - .049, .181 if key == "guardian" else .136, .341), main if option != 1 else cloth, .032, side * -11)
    p.box((.025 * side, -.015, -.198), (sizex - .102, .050, .052), trim, side * -11)
    if option == 2 or key == "arcanist":
        p.chamfer((.073 * side, .082, -.024), (.128, .126, .131), light, .026, side * -24)
        p.box((.078 * side, .122, -.097), (.046, .048, .040), gem, side * -15)
    elif key == "explorer":
        p.box((.025 * side, -.085, -.144), (.164, .052, .077), stitch)
    p.finish(f"{key}_shoulder{'L' if side < 0 else 'R'}{option}")


def legs(key, option):
    main, shade, light, trim, gem, cloth, stitch = CLASS[key]
    p = Piece()
    p.chamfer((0, -.096, .02), (.276, .287, .248), shade, .038)
    if key == "arcanist":
        p.extrude([(-.13, .109), (.13, .109), (.148, -.11), (.116, -.249),
                   (-.145, -.235), (-.16, -.10)], (0, -.10, -.015), .245, cloth if option != 1 else shade)
        p.box((0, -.218, -.125), (.239, .036, .044), stitch)
    elif key == "explorer":
        p.chamfer((0, -.125, -.085), (.243, .174, .120), main if option != 1 else cloth, .029)
        p.box((0, -.064, -.149), (.267, .032, .032), trim)
        if option == 2:
            p.box((.05, -.137, -.153), (.105, .117, .045), cloth)
    else:
        p.chamfer((0, -.11, -.079), (.226, .212, .182), main if option != 1 else cloth, .036)
        p.box((0, -.194, -.18), (.161, .037, .043), trim)
    p.finish(f"{key}_thigh{option}")


def shin(key):
    main, shade, light, trim, gem, cloth, stitch = CLASS[key]
    p = Piece()
    p.chamfer((0, -.086, .012), (.230, .230, .238), shade, .028)
    p.chamfer((0, -.037, -.088), (.190, .170, .140), main if key != "arcanist" else cloth, .027)
    p.box((0, -.067, -.167), (.146, .048, .039), light)
    p.finish(f"{key}_shin")


def boots(key, option):
    main, shade, light, trim, gem, cloth, stitch = CLASS[key]
    p = Piece()
    w = (.273, .296, .236)[option]
    toe = (.339, .410, .312)[option]
    p.chamfer((0, -.077, -.066), (w, .088, toe), "ink", .022)
    p.chamfer((0, -.04, -.068), (w - .022, .131, toe - .024), "dark_leather" if option != 2 else shade, .022)
    p.chamfer((0, .017, -.012), (w - .042, .142 if option != 2 else .203, .263), main if option != 1 else trim, .027)
    p.chamfer((0, -.014, -.159), (w - .077, .114, .139), light if key == "guardian" else shade, .024)
    p.box((0, .052, -.158), (w - .048, .036, .025), stitch if option == 2 else trim)
    if option == 1:
        for side in (-1, 1):
            p.box((side * .109, -.077, -.165), (.065, .045, .102), trim)
    p.finish(f"{key}_boots{option}")


def gloves(key, option):
    main, shade, light, trim, gem, cloth, stitch = CLASS[key]
    p = Piece()
    p.chamfer((0, -.060, .005), (.220, .208, .241), shade, .029)
    p.chamfer((0, -.084, -.06), (.197 + .022 * option, .176, .228), main if option != 1 else cloth, .025)
    p.chamfer((0, -.163, -.075), (.170, .123, .172), "dark_leather" if option != 2 else "skin", .025)
    p.box((0, -.066, -.192), (.168, .055, .039), trim)
    if option == 1:
        for xx in (-.058, 0, .058):
            p.box((xx, -.147, -.169), (.031, .053, .048), "gold")
    if option == 2:
        p.chamfer((0, -.017, -.187), (.100, .093, .037), gem, .015, 45)
    p.finish(f"{key}_gloves{option}")


def face(option):
    p = Piece()
    width = (.527, .568, .478)[option]
    p.chamfer((0, .245, .008), (width, .475, .465), "skin", .062)
    p.chamfer((0, .214, -.181), (width - .063, .351, .149), "skin_light", .049)
    p.chamfer((0, .075, -.178), (width - .102, .105, .138), "skin", .037)
    if option == 1:
        p.chamfer((0, .181, -.273), (.106, .103, .057), "skin", .020)
    else:
        p.box((0, .178, -.265), (.073, .088, .063), "skin")
    for side in (-1, 1):
        p.chamfer((side * (width / 2 + .006), .227, -.006), (.083, .105, .105), "skin", .023)
        p.box((side * (width / 2 + .028), .229, -.061), (.031, .054, .027), "skin_light")
        dist = (.118, .122, .101)[option]
        p.box((side * dist, .245, -.262), (.103 if option != 1 else .087, .060 if option != 1 else .043, .024), "ink")
        p.box((side * dist, .241, -.275), (.086 if option != 1 else .069, .043, .017), "white")
        p.box((side * (dist - .014), .242, -.285), (.043, .043, .013), "eyes")
        p.box((side * (dist - .018), .244, -.292), (.018, .031, .012), "ink")
        p.box((side * (dist - .024), .254, -.299), (.014, .014, .008), "white")
        p.box((side * dist, .300, -.268), (.114, .022 if option != 1 else .031, .029), "hair_dark_light", side * (-10 if option == 0 else 16 if option == 1 else 3))
        if option == 2:
            p.box((side * .187, .173, -.249), (.056, .028, .023), "rose", side * 8)
    p.box((0, .115, -.257), (.091 if option != 1 else .110, .021, .021), "lip", -6 if option == 2 else 0)
    if option == 0:
        p.box((0, .102, -.260), (.059, .012, .023), "skin_light")
    elif option == 1:
        p.box((0, .066, -.249), (.124, .046, .018), "hair_dark_light")
    else:
        p.box((.037, .127, -.262), (.035, .014, .018), "lip", 16)
    p.finish(f"face{option}")


def hair(key, option):
    colors = {"guardian": ("hair_russet", "hair_russet_light"),
              "explorer": ("hair_dark", "hair_dark_light"),
              "arcanist": ("hair_lilac", "hair_lilac_light")}
    dark, gleam = colors[key]
    p = Piece()
    style = (option + {"guardian": 0, "explorer": 1, "arcanist": 2}[key]) % 3
    if style == 0:
        p.chamfer((0, .468, .02), (.598, .248, .512), dark, .056, -3)
        p.chamfer((.024, .576, -.016), (.472, .139, .401), gleam, .036, -10)
        p.chamfer((.154, .426, -.260), (.246, .133, .094), dark, .028, -23)
        p.box((.168, .435, -.315), (.152, .051, .029), gleam, -23)
        p.box((-.23, .352, -.144), (.108, .14, .193), dark)
    elif style == 1:
        p.chamfer((0, .442, .027), (.568, .221, .487), dark, .047)
        for i in range(7):
            x = -.235 + i % 4 * .145
            z = -.158 if i < 4 else .112
            h = .520 + i % 3 * .031
            p.chamfer((x, h, z), (.173, .123, .167), dark if i % 2 == 0 else gleam, .030, 8 * (i % 5 - 2))
        p.chamfer((.087, .599, .196), (.246, .225, .200), dark, .037)
        p.box((.080, .516, .233), (.220, .041, .186), "gold")
        p.chamfer((.181, .413, .255), (.169, .296, .172), dark, .028, -25)
    else:
        p.chamfer((0, .459, .020), (.596, .243, .493), dark, .048, 2)
        p.chamfer((0, .485, -.230), (.558, .134, .134), gleam, .036, 10)
        p.chamfer((-.235, .301, .005), (.123, .412, .426), dark, .028, -6)
        p.chamfer((.234, .292, .069), (.124, .396, .354), gleam, .030, 8)
        p.box((.209, .452, -.258), (.119, .032, .034), "amethyst", -21)
    p.finish(f"{key}_hair{option}")


def helmet(key, option):
    main, shade, light, trim, gem, cloth, stitch = CLASS[key]
    p = Piece()
    if key == "guardian":
        p.chamfer((0, .480, .022), (.665, .125 if option == 1 else .235, .553), "ink", .041)
        p.chamfer((0, .499, -.009), (.633, .108 if option == 1 else .202, .564), main, .034)
        p.chamfer((0, .440, -.264), (.637, .066, .101), "gold", .032)
        p.chamfer((0, .483, -.326), (.115, .104, .049), light, .016, 45)
        if option == 2:
            for side in (-1, 1):
                p.chamfer((side * .286, .287, -.021), (.114, .292, .435), shade, .028)
                p.box((side * .297, .295, -.255), (.090, .200, .056), trim)
            p.chamfer((.040, .666, .051), (.191, .211, .429), cloth, .035, 13)
    elif key == "explorer":
        p.chamfer((0, .470, .016), (.669, .099, .568), "dark_leather", .044, 4)
        p.chamfer((0, .492, .022), (.590, .118, .448), main, .045, 4)
        p.box((-.182, .457, -.296), (.262, .053, .105), stitch, 12)
        if option == 2:
            p.chamfer((0, .579, .046), (.543, .218, .404), shade, .075, 8)
            p.chamfer((.252, .653, .112), (.115, .273, .098), light, .027, -23)
    else:
        p.chamfer((0, .458, .011), (.631, .076, .551), trim, .035)
        p.extrude([(-.231, -.04), (.231, -.04), (.171, .020), (.090, .023), (0, .096),
                   (-.086, .024), (-.177, .020)], (0, .488, -.302), .068, stitch if option == 1 else shade)
        p.chamfer((0, .520, -.354), (.089, .081, .048), gem, .015, 45)
        if option == 2:
            p.extrude([(-.267, -.121), (.257, -.12), (.195, .10), (.089, .20),
                       (-.049, .235), (-.188, .111)], (0, .641, .030), .456, "plum")
            p.box((0, .564, -.220), (.364, .054, .056), stitch)
    p.finish(f"{key}_helmet{option}")


def accessory(key, option):
    _, _, _, trim, gem, cloth, stitch = CLASS[key]
    p = Piece()
    if option == 0:
        p.chamfer((.257, -.147, -.145), (.168, .191, .197), "dark_leather", .033, 7)
        p.chamfer((.260, -.104, -.252), (.149, .084, .041), trim, .018, 8)
        p.box((.261, -.143, -.264), (.046, .042, .021), stitch, 8)
    elif option == 1:
        for x in (-.163, .163):
            p.box((x, .331, -.25), (.042, .199, .032), "gold_shadow", 26 if x < 0 else -26)
        p.chamfer((0, .288, -.376), (.099, .095, .039), "gold", .014, 45)
        p.chamfer((0, .288, -.402), (.060, .048, .022), gem, .009, 45)
    else:
        p.chamfer((-.245, -.131, -.161), (.204, .204, .173), cloth, .042, -15)
        p.box((-.230, -.136, -.269), (.151, .157, .035), stitch, -15)
        p.chamfer((-.230, -.136, -.291), (.071, .074, .022), trim, .014, 45)
    p.finish(f"{key}_accessory{option}")


def weapons():
    p = Piece()
    p.chamfer((0, -.054, -.07), (.094, .211, .103), "dark_leather", .018)
    p.chamfer((0, -.167, -.068), (.125, .079, .133), "brass", .017)
    p.extrude([(-.20, -.038), (.20, -.038), (.176, .008), (.107, .048), (-.106, .048), (-.181, .008)],
              (0, .084, -.071), .131, "gold")
    blade = [(-.081, .144), (.083, .144), (.107, .599), (.087, .725), (0, .822), (-.091, .725)]
    p.extrude(blade, (0, 0, -.066), .089, "iron_shadow")
    p.extrude([(x * .81, y) for x, y in blade], (0, 0, -.117), .025, "iron_edge")
    p.chamfer((0, .39, -.133), (.045, .461, .018), "iron", .008)
    p.finish("guardian_weapon")
    p = Piece()
    shield = [(-.296, .235), (0, .318), (.296, .235), (.270, -.152),
              (.144, -.315), (0, -.393), (-.149, -.328), (-.273, -.155)]
    p.extrude(shield, (-.104, .018, -.209), .097, "iron_shadow")
    p.extrude([(x * .94, y * .94) for x, y in shield], (-.104, .018, -.269), .071, "brass")
    p.extrude([(x * .82, y * .83) for x, y in shield], (-.104, .018, -.317), .049, "iron")
    p.chamfer((-.104, .007, -.353), (.137, .132, .075), "gold", .023, 45)
    p.chamfer((-.104, .007, -.399), (.069, .065, .027), "red_light", .014, 45)
    for side in (-1, 1):
        p.box((-.104 + side * .099, .032, -.351), (.124, .033, .021), "iron_edge", side * -24)
        for yy in (-.14, .16):
            p.box((-.104 + side * .199, yy, -.349), (.042, .041, .021), "gold_shadow", 45)
    p.finish("guardian_shield")
    p = Piece()
    outline = [(-.27, -.58), (-.352, -.570), (-.301, -.435), (-.18, -.33), (-.092, -.176),
               (-.060, 0), (-.091, .178), (-.176, .33), (-.303, .435), (-.351, .570),
               (-.269, .58), (-.245, .461), (-.119, .36), (-.034, .211), (.020, 0),
               (-.034, -.211), (-.119, -.36), (-.245, -.461)]
    p.extrude(outline, (0, 0, -.133), .103, "wood")
    p.extrude([(x - .014, y * .977) for x, y in outline], (0, 0, -.190), .019, "wood_light")
    for sign in (-1, 1):
        p.chamfer((-.307, sign * .547, -.138), (.093, .078, .116), "gold_shadow", .013, sign * 21)
    p.chamfer((-.028, 0, -.138), (.127, .245, .133), "dark_leather", .019)
    for y in (-.060, 0, .060):
        p.box((-.025, y, -.212), (.092, .021, .024), "leather", -10)
    p.box((-.325, 0, -.153), (.016, 1.100, .016), "ivory")
    p.finish("explorer_bow")
    p = Piece()
    p.chamfer((0, .057, -.036), (.084, 1.332, .086), "plum", .017, 3)
    p.box((-.021, .069, -.053), (.118, .259, .126), "indigo", 3)
    for yy in (-.477, -.397, .030, .129, .544):
        p.box((-.026, yy, -.073), (.135, .052, .129), "gold_shadow", 3)
    p.chamfer((-.039, .637, -.025), (.205, .195, .146), "gold", .034, 45)
    for side in (-1, 1):
        p.box((-.035 + side * .117, .770, -.037), (.059, .225, .111), "indigo", side * -17)
        p.box((-.035 + side * .124, .841, -.076), (.047, .116, .073), "amethyst", side * 21)
    p.chamfer((-.036, .819, -.048), (.193, .227, .201), "cyan", .044, 45)
    p.chamfer((-.036, .847, -.155), (.117, .133, .051), "ice", .025, 45)
    p.finish("arcanist_staff")


def tide_charm():
    p = Piece()
    for x in (-.108, .108):
        p.box((x, .358, -.411), (.038, .159, .040), "brass", 36 if x < 0 else -36)
    p.chamfer((0, .298, -.446), (.133, .163, .049), "iron_shadow", .024, 45)
    p.chamfer((0, .298, -.473), (.103, .119, .042), "gold", .020, 45)
    p.chamfer((0, .302, -.500), (.058, .079, .025), "cyan", .013, 45)
    p.box((-.010, .313, -.517), (.027, .042, .015), "ice", 37)
    p.finish("tide_charm")


if __name__ == "__main__":
    trace_png(OUT / "hero_atlas.png")
    ATLAS = start()
    for face_style in range(3):
        face(face_style)
    for hero in CLASS:
        base(hero)
        shin(hero)
        for index in range(3):
            attire(hero, index)
            armor(hero, index)
            legs(hero, index)
            boots(hero, index)
            gloves(hero, index)
            hair(hero, index)
            accessory(hero, index)
            for side in (-1, 1):
                shoulders(hero, side, index)
            if index > 0:
                helmet(hero, index)
    weapons()
    tide_charm()
    filepath = OUT / "hero_kit.glb"
    bpy.ops.export_scene.gltf(filepath=str(filepath), export_format="GLB", export_texcoords=True,
                              export_normals=True, export_cameras=False, export_lights=False)
    print(f"Kit Nexoria: {len(bpy.context.scene.objects)} malhas · {filepath.stat().st_size} bytes")
