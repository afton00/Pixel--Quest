"""Rebuild the original modular GLB with Blender 4.3+.

Run blender -b -t 2 -P tools/build_voxel_kit.py from the project root.
Coordinates and dimensions use Godot's axes (front points toward -Z).
"""
import math
from pathlib import Path
import bpy

bpy.ops.object.select_all(action='SELECT')
bpy.ops.object.delete(use_global=False)

PALETTE = {
    'Ink': '201a27', 'Iron': '46536b', 'Edge': '7888a1', 'Shade': '303848',
    'Bronze': 'b47c43', 'Gold': 'e1b773', 'Oak': '513335', 'Leather': '79513d',
    'Cloth': 'bc573c', 'Hem': '75362e', 'Skin': 'ba805f', 'SkinLight': 'e8ae7d',
    'Hair': '392529', 'HairLight': '6b4336', 'Eye': '1d1928', 'White': 'fce4b8',
    'Violet': 'bb86de', 'Pale': 'abc5cb', 'Graphite': '363748', 'CopperSkin': 'a26a50',
    'Ivory': 'd8c6ab', 'IaraCloth': '663853', 'IaraEdge': 'a25467', 'Lantern': 'ffc369',
    'Moss': '6a8162', 'MossShade': '405945', 'Stone': '64687b', 'Crystal': 'a584eb',
}


def linear(v):
    return v / 12.92 if v < .04045 else ((v + .055) / 1.055) ** 2.4


def material(label, hexadecimal):
    value = tuple(linear(int(hexadecimal[i:i+2], 16) / 255) for i in (0, 2, 4))
    m = bpy.data.materials.new(label)
    m.diffuse_color = (*value, 1)
    m.use_nodes = True
    shader = m.node_tree.nodes.get('Principled BSDF')
    shader.inputs['Base Color'].default_value = (*value, 1)
    shader.inputs['Roughness'].default_value = .86
    return m


colors = {label: material(label, rgb) for label, rgb in PALETTE.items()}
pieces = []


def color_mesh(obj, color, bevel):
    obj.data.materials.append(colors[color])
    if bevel > 0:
        modifier = obj.modifiers.new('Cut corners', 'BEVEL')
        modifier.width = bevel
        modifier.segments = 1
        bpy.ops.object.modifier_apply(modifier=modifier.name)
    pieces.append(obj)


def box(at, size, color, bevel=.022, angle=0):
    x, y, z = at
    sx, sy, sz = size
    bpy.ops.mesh.primitive_cube_add(size=1, location=(x, -z, y))
    obj = bpy.context.object
    obj.scale = (sx, sz, sy)
    obj.rotation_euler.y = math.radians(-angle)
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    color_mesh(obj, color, bevel)


def plate(at, polygon, thickness, color, bevel=.012):
    x, y, z = at
    n = len(polygon)
    vertices = [(x + px, -(z + d), y + py) for d in (-thickness / 2, thickness / 2) for px, py in polygon]
    faces = [list(range(n)), list(reversed(range(n, 2 * n)))]
    faces.extend([[i, i + n, (i + 1) % n + n, (i + 1) % n] for i in range(n)])
    mesh = bpy.data.meshes.new('Forged plate')
    mesh.from_pydata(vertices, [], faces)
    mesh.update()
    obj = bpy.data.objects.new('Forged plate', mesh)
    bpy.context.collection.objects.link(obj)
    bpy.ops.object.select_all(action='DESELECT')
    bpy.context.view_layer.objects.active = obj
    obj.select_set(True)
    bpy.ops.object.mode_set(mode='EDIT')
    bpy.ops.mesh.select_all(action='SELECT')
    bpy.ops.mesh.normals_make_consistent(inside=False)
    bpy.ops.object.mode_set(mode='OBJECT')
    color_mesh(obj, color, bevel)


def finish(label):
    bpy.ops.object.select_all(action='DESELECT')
    for p in pieces:
        p.select_set(True)
    bpy.context.view_layer.objects.active = pieces[0]
    bpy.ops.object.join()
    obj = bpy.context.object
    obj.name = label
    obj.data.name = label
    bpy.context.scene.cursor.location = (0, 0, 0)
    bpy.ops.object.origin_set(type='ORIGIN_CURSOR')
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
    pieces.clear()


def torso():
    box((0, 1.00, .01), (.64, .62, .46), 'Ink', .045)
    box((0, .91, .005), (.55, .43, .50), 'Cloth', .025)
    box((0, .71, -.025), (.61, .155, .50), 'Oak')
    box((0, .71, -.295), (.156, .11, .06), 'Gold', .015)
    box((0, .712, -.332), (.07, .05, .03), 'Ink', .008)
    pts = [(-.30, .19), (-.15, .25), (.18, .23), (.31, .12), (.25, -.14), (0, -.23), (-.24, -.14)]
    plate((0, 1.076, -.273), pts, .103, 'Shade')
    plate((0, 1.087, -.334), [(x * .84, y * .80) for x, y in pts], .045, 'Iron')
    for dx, dy in [(-.22, .108), (.22, .108), (-.194, -.085), (.194, -.085)]:
        box((dx, dy + 1.07, -.367), (.044, .044, .028), 'Bronze', .006)
    box((-.015, 1.11, -.371), (.105, .105, .024), 'Gold', .007, 45)
    box((-.015, 1.11, -.389), (.055, .055, .024), 'Violet', .006, 45)
    box((0, 1.33, .01), (.42, .14, .38), 'Cloth')
    for y in (0.94, 1.02, 1.10):
        plate((-.13, y, -.353), [(-.10,.02),(-.08,.038),(.08,.012),(.10,-.018),(.08,-.036),(-.08,-.011)], .025, 'Bronze', .005)
    box((.25, .81, -.293), (.105, .13, .066), 'Leather', .014, -8)
    box((.25, .85, -.332), (.079, .027, .022), 'Gold', .004)
    for side in (-1, 1):
        box((side * .29, .66, .07), (.145, .26, .28), 'Leather', .024, side * -8)
        box((side * .29, .69, -.083), (.119, .045, .028), 'Bronze', .007)
    finish('Torso')


def head():
    box((0, 1.61, -.012), (.562, .51, .50), 'Skin', .047)
    box((0, 1.594, -.205), (.467, .35, .17), 'SkinLight', .024)
    box((0, 1.545, -.302), (.096, .089, .065), 'Skin', .008)
    box((0, 1.44, -.297), (.103, .023, .02), 'HairLight', .003)
    for side in (-1, 1):
        box((side * .288, 1.58, -.028), (.077, .11, .11), 'Skin', .016)
        box((side * .121, 1.616, -.299), (.079, .068, .022), 'White', .003)
        box((side * .114, 1.617, -.313), (.04, .058, .018), 'Eye', .002)
        box((side * .12, 1.676, -.309), (.112, .03, .021), 'Hair', .004, side * 8)
    box((0, 1.855, .008), (.61, .26, .54), 'Hair', .050, -7)
    box((.02, 1.89, -.226), (.50, .137, .16), 'HairLight', .023, -9)
    box((-.19, 1.79, -.276), (.176, .135, .064), 'Hair', .018, 16)
    box((.231, 1.807, -.246), (.127, .19, .184), 'Hair', .024, -18)
    box((-.24, 1.71, .028), (.11, .22, .38), 'Hair', .025)
    box((.258, 1.704, .095), (.11, .22, .28), 'Hair', .020)
    box((.04, 1.992, -.015), (.487, .071, .36), 'HairLight', .019, -7)
    box((-.280, 1.544, -.104), (.047,.062,.073), 'Bronze', .008)
    box((.22, 1.931, -.18), (.197,.084,.084), 'Hair', .022, -20)
    box((.01, 1.929, -.283), (.201,.049,.035), 'HairLight', .009, -10)
    finish('Head')


def arm(side):
    box((0, -.09, 0), (.265, .28, .285), 'Ink', .036)
    box((side * .017, .005, -.018), (.348, .218 if side == -1 else .25, .416), 'Shade', .047, side * -13)
    box((side * .023, .054, -.024), (.317, .127, .37), 'Iron', .035, side * -13)
    box((side * .018, .004, -.246), (.229, .067, .057), 'Edge', .017)
    finish('LeftArm' if side == -1 else 'RightArm')


def forearm():
    box((0, -.062, -.013), (.26, .22, .293), 'Ink', .036)
    box((0, -.062, -.055), (.254, .205, .298), 'Iron', .028)
    box((0, -.085, -.218), (.182, .098, .038), 'Edge', .014)
    box((0, -.16, -.064), (.184, .143, .213), 'Leather', .023)
    for offset in (-.046, 0, .046):
        box((offset, -.188, -.173), (.027, .069, .031), 'Bronze', .006)
    finish('Gauntlet')


def leg():
    box((0, -.11, .014), (.267, .31, .28), 'Ink', .03)
    box((0, -.151, -.091), (.214, .182, .15), 'Iron', .025)
    finish('Thigh')
    box((0, -.091, .014), (.234, .244, .266), 'Ink', .024)
    box((0, -.017, -.117), (.216, .152, .12), 'Iron', .026)
    box((0, -.018, -.191), (.173, .076, .036), 'Edge', .012)
    finish('Greave')
    box((0, -.035, -.067), (.289, .19, .37), 'Oak', .033)
    box((0, -.063, -.185), (.27, .121, .178), 'Leather', .026)
    box((0, -.108, -.083), (.30, .052, .421), 'Ink', .012)
    box((0, -.016, -.247), (.155, .036, .027), 'Bronze', .008)
    finish('Boot')


def cape():
    shape = [(-.26, .01), (.26, .01), (.26, -.44), (.32, -.73), (.04, -.79), (-.27, -.70)]
    plate((0, 0, .022), shape, .09, 'Hem')
    plate((0, -.035, .083), [(x * .89, y * .93) for x, y in shape], .044, 'Cloth')
    for x in [-.15, -.10, .12]:
        box((x, -.37, .112), (.035, .56, .028), 'Hem', .004)
    box((0, -.42, .129), (.12, .12, .018), 'Bronze', .006, 45)
    finish('Cape')


def arms_and_shields():
    box((0, .04, 0), (.10, .25, .13), 'Oak')
    box((0, -.11, 0), (.14, .10, .15), 'Bronze')
    box((0, .19, 0), (.34, .09, .14), 'Bronze')
    blade = [(-.10, .24), (.101, .24), (.115, .64), (.06, .825), (.005, .923), (-.09, .83)]
    plate((0, 0, 0), blade, .082, 'Pale')
    plate((.008, 0, -.051), [(-.041, .254), (.043, .254), (.06, .687), (0, .864), (-.038, .757)], .027, 'Iron', .006)
    box((0, .318, -.071), (.057, .075, .022), 'Violet', .006, 45)
    finish('Blade')
    box((0, .16, 0), (.10, .59, .13), 'Oak')
    box((0, .406, 0), (.13, .12, .16), 'Bronze')
    box((0, .54, 0), (.44, .25, .28), 'Shade', .037)
    box((0, .54, 0), (.265, .28, .29), 'Iron', .038)
    for x in (-.208, .208):
        box((x, .54, 0), (.103, .295, .318), 'Bronze', .023)
    box((0, .548, -.164), (.092, .092, .065), 'Violet', .012, 45)
    finish('Mallet')
    for label, width, height in [('Kite', .58, .76), ('Ward', .68, .69)]:
        if label == 'Kite':
            shape = [(-.40, .41), (0, .50), (.40, .41), (.49, .16), (.41, -.14), (0, -.50), (-.41, -.14), (-.49, .16)]
        else:
            shape = [(-.32, .44), (.32, .44), (.48, .26), (.48, -.21), (.30, -.45), (-.30, -.45), (-.48, -.21), (-.48, .26)]
        plate((0, 0, 0), [(x * width, y * height) for x, y in shape], .115, 'Shade')
        plate((0, 0, -.068), [(x * width * .95, y * height * .95) for x, y in shape], .041, 'Bronze')
        plate((0, 0, -.096), [(x * width * .80, y * height * .81) for x, y in shape], .036, 'Iron' if label == 'Kite' else 'MossShade')
        box((0, 0, -.129), (.244, .036, .027), 'Gold', .007)
        box((0, 0, -.134), (.039, .28, .027), 'Gold', .007)
        box((0, 0, -.162), (.111, .111, .064), 'Violet' if label == 'Kite' else 'Pale', .018, 45)
        for x in (-.192, .192):
            box((x, .17, -.133), (.035, .035, .023), 'Gold', .007)
        finish(label)


def iara():
    box((0, .29, .06), (.62, .54, .43), 'IaraCloth', .07)
    box((0, .67, .024), (.51, .64, .38), 'IaraCloth', .046)
    box((0, 1.035, 0), (.61, .39, .39), 'IaraEdge', .048)
    box((0, .75, -.206), (.488, .10, .075), 'Oak', .014)
    box((.12, .92, -.228), (.161, .592, .057), 'Gold', .015, -22)
    box((.18, .62, -.231), (.14, .18, .09), 'Oak', .01)
    box((0, 1.45, -.018), (.514, .486, .465), 'CopperSkin', .042)
    box((0, 1.694, .055), (.553, .215, .49), 'Ivory', .044, 6)
    box((-.20, 1.62, -.232), (.193, .216, .107), 'Ivory', .023, 12)
    box((.23, 1.59, .057), (.14, .299, .421), 'Ivory', .025)
    box((-.035, 1.402, -.261), (.073, .07, .057), 'Skin', .012)
    for x in [-.104, .099]:
        box((x, 1.48, -.254), (.064, .058, .022), 'White', .003)
        box((x + .010, 1.478, -.269), (.029, .052, .022), 'Eye', .003)
        box((x, .079, -.135), (.218, .125, .31), 'Oak', .018)
    box((-.377, 1.01, -.06), (.224, .406, .22), 'IaraCloth', .035, -16)
    box((-.405, .825, -.10), (.167, .127, .165), 'CopperSkin', .02)
    box((.401, .981, -.097), (.214, .425, .217), 'IaraCloth', .031, 17)
    box((.46, .768, -.15), (.16, .13, .16), 'CopperSkin', .02)
    box((-.449, .589, -.173), (.193, .211, .173), 'Lantern', .022)
    for y in (.474, .711):
        box((-.449, y, -.173), (.231, .046, .202), 'Oak', .012)
    finish('Iara')


def sentinel():
    for side in (-1, 1):
        box((side * .24, .225, -.06), (.28, .4, .39), 'MossShade', .059, side * -9)
        box((side * .51, .813, .024), (.31, .47, .38), 'Stone', .075, side * 16)
        box((side * .56, .66, -.12), (.18, .21, .11), 'Moss', .038)
    box((0, .651, .015), (.71, .60, .435), 'Stone', .092)
    box((0, 1.143, -.008), (.64, .47, .56), 'MossShade', .078)
    box((0, 1.198, -.287), (.42, .144, .047), 'Graphite', .027)
    for x in (-.124, .124):
        box((x, 1.198, -.321), (.093, .053, .026), 'Crystal', .014)
    box((0, .776, -.246), (.19, .19, .069), 'Crystal', .025, 45)
    box((0, 1.421, .025), (.427, .143, .40), 'Moss', .035, -7)
    finish('Sentinel')


def navigator(name, healer=False):
    fabric = 'MossShade' if healer else 'Graphite'
    skin = 'Skin' if healer else 'CopperSkin'
    box((0,.73,.035),(.59,.77,.44),fabric,.055)
    box((0,.98,-.12),(.64,.22,.45),'IaraEdge' if healer else 'Iron',.041)
    box((0,.47,.01),(.62,.35,.47),fabric,.054)
    plate((.10,.64,-.242), [(-.24,.40),(-.16,.41),(.17,-.28),(.04,-.32),(-.043,-.26)], .048, 'Gold' if healer else 'Bronze')
    box((0,.69,-.24),(.68,.092,.065),'Leather',.012)
    box((0,1.41,-.04),(.50,.43,.45),skin,.04)
    for x in (-.102,.102):
        box((x,1.45,-.288),(.095,.049,.027),'Eye',.006)
        box((x,1.50,-.277),(.113,.035,.019),'HairLight',.007)
        box((x*1.7,.15,-.065),(.258,.26,.38),'Oak',.041)
    box((0,1.37,-.296),(.073,.086,.082),'SkinLight',.006)
    for side in (-1,1):
        box((side*.37,.84,-.006),(.205,.46,.27),fabric,.027,side*9)
        box((side*.415,.62,-.084),(.143,.155,.17),skin,.035)
    if healer:
        box((0,1.62,.016),(.53,.27,.50),'Moss',.048)
        box((-.21,1.50,-.18),(.14,.25,.17),'IaraEdge',.027,18)
        box((.37,.48,-.18),(.28,.25,.27),'Leather',.024)
        box((.37,.627,-.18),(.27,.055,.24),'Bronze',.012)
        for x in (.29,.38,.44):
            box((x,.706,-.142),(.051,.18,.065),'Moss',.015,-9)
    else:
        box((0,1.29,-.247),(.33,.16,.09),'Ivory',.021)
        box((0,1.62,0),(.68,.086,.52),'Bronze',.01,-9)
        box((.014,1.755,.026),(.49,.228,.405),'Iron',.046,-7)
        box((-.43,.55,-.21),(.25,.248,.096),'Ivory',.019,13)
        box((-.43,.445,-.213),(.25,.069,.116),'Bronze',.016,13)
    finish(name)


def guardian():
    # A broad, crown-shaped stone silhouette with a split shell and tidal inlays.
    shell = [(-.59,.24),(-.43,.46),(.40,.46),(.59,.24),(.44,-.21),(0,-.39),(-.44,-.21)]
    plate((0,.93,-.19),shell,.44,'Stone',.048)
    plate((0,.93,-.455),[(x*.84,y*.81) for x,y in shell],.15,'Iron',.027)
    plate((0,.95,-.547),[(-.26,.12),(0,.29),(.26,.12),(.18,-.15),(0,-.22),(-.18,-.15)],.06,'Bronze')
    box((0,.99,-.601),(.18,.18,.075),'Crystal',.033,45)
    box((0,1.50,-.05),(.58,.43,.49),'Graphite',.055)
    box((0,1.51,-.315),(.49,.13,.12),'Iron',.015)
    for side in (-1,1):
        box((side*.145,1.53,-.390),(.10,.055,.033),'Crystal',.004)
        box((side*.47,1.40,-.08),(.47,.35,.51),'Bronze',.044,-side*15)
        box((side*.57,1.66,-.07),(.25,.49,.38),'Stone',.057,side*20)
        box((side*.48,.638,.006),(.43,.59,.52),'Stone',.070,-side*12)
        box((side*.55,.582,-.269),(.23,.24,.10),'Iron',.022)
        box((side*.25,.22,-.087),(.38,.39,.53),'Stone',.073)
    box((0,1.775,-.015),(.64,.105,.41),'Bronze',.018)
    box((0,1.895,-.015),(.237,.231,.32),'Crystal',.051,45)
    finish('Guardian')


torso()
head()
arm(-1)
arm(1)
forearm()
leg()
cape()
arms_and_shields()
iara()
sentinel()
navigator('Miro')
navigator('Ayla', True)
guardian()
path = Path.cwd() / 'assets' / 'voxel' / 'vale_kit.glb'
bpy.ops.export_scene.gltf(filepath=str(path), export_format='GLB', export_animations=False)
