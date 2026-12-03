"""Build Nexoria's original low-poly forest kit with Blender 4.3.

Run from the repository root with:
    blender --background --python world/forest/build_meshes.py
"""
from pathlib import Path

import bpy
from mathutils import Vector


def box(name, center, dimensions, bevel=0.0):
    bpy.ops.mesh.primitive_cube_add(size=1, location=center)
    part = bpy.context.object
    part.name = name
    part.dimensions = dimensions
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    if bevel:
        edge = part.modifiers.new("Cantos talhados", "BEVEL")
        edge.width = bevel
        edge.segments = 1
        bpy.ops.object.modifier_apply(modifier=edge.name)
    return part


def branch(start, end, width):
    direction = Vector(end) - Vector(start)
    blade = box("Galho", (Vector(end) + Vector(start)) * 0.5,
                (width, width, direction.length), width * 0.13)
    blade.rotation_euler = direction.to_track_quat("Z", "Y").to_euler()
    return blade


def combine(name, pieces):
    bpy.ops.object.select_all(action="DESELECT")
    for part in pieces:
        part.select_set(True)
    bpy.context.view_layer.objects.active = pieces[0]
    bpy.ops.object.join()
    model = bpy.context.object
    model.name = name
    bpy.context.scene.cursor.location = (0, 0, 0)
    bpy.ops.object.origin_set(type="ORIGIN_CURSOR", center="MEDIAN")
    model.data.name = name
    return model


def make_trunk():
    pieces = [
        box("Base", (0, 0, 0.51), (0.79, 0.64, 1.02), 0.10),
        box("Lenho", (0.02, -0.02, 1.31), (0.61, 0.52, 1.13), 0.09),
        box("Topo", (-0.06, -0.05, 2.40), (0.47, 0.43, 1.36), 0.07),
        branch((0, 0, 1.60), (-0.91, 0.31, 2.62), 0.28),
        branch((0, 0, 1.95), (0.77, -0.36, 2.82), 0.22),
        branch((0, 0, 2.26), (0.27, 0.71, 2.99), 0.19),
    ]
    for end in [(-0.81, 0.34, 0.08), (0.95, -0.14, 0.08),
                (-0.34, -0.71, 0.05), (0.07, 0.83, 0.06)]:
        pieces.append(branch((0, 0, 0.41), end, 0.19))
    combine("Tronco", pieces)


def make_canopies():
    main = [
        ((0.05, 0.04, 3.10), (2.15, 1.52, 0.84)),
        ((-0.72, 0.12, 2.86), (1.20, 1.32, 0.74)),
        ((0.76, -0.44, 3.10), (1.20, 1.18, 0.71)),
        ((0.35, 0.82, 3.24), (1.40, 1.25, 0.64)),
        ((-0.22, -0.24, 3.61), (1.40, 1.43, 0.60)),
        ((0.10, 0.05, 3.95), (0.95, 0.95, 0.27)),
    ]
    combine("Copa", [box("Folhas", p, size, 0.15) for p, size in main])
    combine("CopaBaixa", [
        box("Silhueta", (0, 0.11, 3.09), (2.42, 2.17, 0.88), 0.27),
        box("Silhueta", (-0.08, -0.10, 3.69), (1.44, 1.52, 0.67), 0.23),
    ])


def make_fern():
    pieces = [box("Centro", (0, 0, 0.12), (0.09, 0.09, 0.30))]
    for x, y in [(0.28, 0.18), (-0.28, 0.16), (0.24, -0.23), (-0.17, -0.26)]:
        pieces.append(branch((0, 0, 0.04), (x * 0.72, y * 0.72, 0.25), 0.067))
        pieces.append(box("Pina", (x, y, 0.23), (0.19, 0.13, 0.04), 0.014))
    combine("Samambaia", pieces)


def make_lichen_stone():
    combine("Seixo", [
        box("Lasca", (0.0, 0.0, 0.16), (0.58, 0.47, 0.34), 0.10),
        box("Lasca", (-0.20, 0.08, 0.06), (0.39, 0.33, 0.13), 0.05),
    ])


bpy.ops.object.select_all(action="SELECT")
bpy.ops.object.delete(use_global=False)
make_trunk()
make_canopies()
make_fern()
make_lichen_stone()
destination = Path(__file__).resolve().with_name("primordial_kit.glb")
bpy.ops.export_scene.gltf(filepath=str(destination), export_format="GLB",
                          export_yup=True, export_materials="NONE")
