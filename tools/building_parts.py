"""Cuts the metal parts we use out of the "Abandoned Building Environment" model.

    python tools/building_parts.py building.fbx folder-with-pictures

The folder holds <part>_base.png, <part>_normal.png and <part>_rough.png for grill, pillar,
fences and top, and building_base.png. Writes assets/models/building/ (private, see .gitignore):
parts.glb (one node for each part, standing on the ground, facing +Z) and two pictures that
repeat: rust.jpg / rust_rough.jpg and concrete.jpg.
"""
import math
import os
import random
import sys

import bpy
import bmesh  # (only there after bpy)
from mathutils import Matrix, Vector
from PIL import Image

OUT = os.path.join(os.path.dirname(__file__), "..", "assets", "models", "building")
PARTS = {  # our name -> what it is called in the model
    "Mesh": ["Grill.001"],
    "Sign": ["Restricted Keep Out"],
    "BarrierLong": ["barrier"],
    "BarrierShort": ["barrier.001"],
    "Rail": ["barrier.002"],
    "Cone": ["barrier.004"],
    "Dishes": ["antenna", "antenna.001", "antenna.002", "antenna.003", "wall.003"],
    "RoofHut": ["wall.002", "antenna.008"],
}
LOOKS = {"Grill": ("grill", 0.55), "Grill pillar": ("pillar", 0.3), "Fences": ("fences", 0.0), "Building Top": ("top", 0.2)}


def paint(material, pictures):
    name, metal = LOOKS[material.name.replace("_", " ")]
    material.use_nodes = True
    nodes, link = material.node_tree.nodes, material.node_tree.links.new
    nodes.clear()
    out, look = nodes.new("ShaderNodeOutputMaterial"), nodes.new("ShaderNodeBsdfPrincipled")
    link(look.outputs[0], out.inputs[0])
    look.inputs["Metallic"].default_value = metal
    for kind, slot in (("base", "Base Color"), ("rough", "Roughness"), ("normal", "Normal")):
        small = os.path.join(bpy.app.tempdir, f"{name}_{kind}.png")
        Image.open(os.path.join(pictures, f"{name}_{kind}.png")).convert("RGB").resize((1024, 1024), Image.LANCZOS).save(small)
        node = nodes.new("ShaderNodeTexImage")
        node.image = bpy.data.images.load(small)
        if kind != "base":
            node.image.colorspace_settings.name = "Non-Color"
        if kind == "normal":
            bump = nodes.new("ShaderNodeNormalMap")
            link(node.outputs[0], bump.inputs["Color"])
            node = bump
        link(node.outputs[0], look.inputs[slot])


def cut(name, sources):
    """One mesh of these objects, with its middle over 0,0 and its lowest point at 0."""
    whole = bmesh.new()
    looks = []
    for source in sources:
        thing = bpy.data.objects[source]
        mesh = thing.data.copy()
        mesh.transform(thing.matrix_world)
        if thing.matrix_world.determinant() < 0:
            mesh.flip_normals()
        look = thing.data.materials[0]
        if look not in looks:
            looks.append(look)
        for face in mesh.polygons:
            face.material_index = looks.index(look)
        mesh.uv_layers[0].name = "UVMap"
        whole.from_mesh(mesh)
    low = Vector([min(v.co[i] for v in whole.verts) for i in range(3)])
    high = Vector([max(v.co[i] for v in whole.verts) for i in range(3)])
    bmesh.ops.translate(whole, verts=whole.verts, vec=-Vector(((low.x + high.x) / 2, (low.y + high.y) / 2, low.z)))
    mesh = bpy.data.meshes.new(name)
    whole.to_mesh(mesh)
    for look in looks:
        mesh.materials.append(look)
    print("PART", name, [round(x, 2) for x in high - low], len(mesh.polygons))
    return bpy.data.objects.new(name, mesh)


def torn(name, whole, holes, seed):
    """A copy of the wire with ragged holes. `holes`: middle and size as parts of the width and
    height. The wire round each hole is bent outward."""
    luck = random.Random(seed)
    mesh = whole.data.copy()
    mesh.name = name
    net = bmesh.new()
    net.from_mesh(mesh)
    low = [min(v.co[i] for v in net.verts) for i in (0, 2)]
    size = [max(v.co[i] for v in net.verts) - low[k] for k, i in enumerate((0, 2))]
    waves = [[luck.uniform(0, math.tau) for _ in range(3)] for _ in holes]

    def far(point, hole, wave):
        """0 in the middle of the hole, 1 on its ragged edge."""
        x = (point.x - low[0] - hole[0] * size[0]) / (hole[2] * size[0])
        y = (point.z - low[1] - hole[1] * size[1]) / (hole[3] * size[1])
        turn = math.atan2(y, x)
        ragged = 1 + 0.22 * math.sin(3 * turn + wave[0]) + 0.16 * math.sin(7 * turn + wave[1]) + 0.12 * math.sin(13 * turn + wave[2])
        return math.hypot(x, y) / ragged

    gone = [f for f in net.faces if any(far(f.calc_center_median(), h, w) < 1 for h, w in zip(holes, waves))]
    bmesh.ops.delete(net, geom=gone, context="FACES")
    for v in net.verts:
        flat = v.co.copy()
        for h, w in zip(holes, waves):
            near = max(0.0, 1.0 - (far(flat, h, w) - 1.0) / 0.7)
            v.co.y -= 0.16 * near * near  # (-Y here is +Z in the game)
            v.co.z -= 0.05 * near * near
    net.to_mesh(mesh)
    print("PART", name, len(mesh.polygons))
    return bpy.data.objects.new(name, mesh)


def repeating(picture, box, size):
    """Mirrored both ways, so the edges always meet."""
    piece = Image.open(picture).convert("RGB").crop(box).resize((size // 2, size // 2), Image.LANCZOS)
    whole = Image.new("RGB", (size, size))
    for x in range(2):
        for y in range(2):
            part = piece.transpose(Image.FLIP_LEFT_RIGHT) if x else piece
            whole.paste(part.transpose(Image.FLIP_TOP_BOTTOM) if y else part, (x * size // 2, y * size // 2))
    return whole


def main():
    model, pictures = sys.argv[-2:]
    os.makedirs(OUT, exist_ok=True)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.fbx(filepath=model)
    bpy.context.view_layer.update()
    made = [cut(name, sources) for name, sources in PARTS.items()]
    made.append(torn("MeshTornA", made[0], [(0.30, 0.42, 0.13, 0.27), (0.78, 0.85, 0.09, 0.20)], 3))
    made.append(torn("MeshTornB", made[0], [(0.66, 0.30, 0.19, 0.36), (0.12, 0.80, 0.07, 0.15)], 8))
    made.append(torn("MeshTornC", made[0], [(0.95, 0.95, 0.36, 0.52), (0.25, 0.25, 0.08, 0.16)], 5))
    for thing in list(bpy.data.objects):
        if thing not in made:
            bpy.data.objects.remove(thing)
    for thing in made:
        bpy.context.scene.collection.objects.link(thing)
    for material in {m for thing in made for m in thing.data.materials}:
        paint(material, pictures)
    bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, "parts.glb"), export_format="GLB", export_image_format="JPEG", export_image_quality=88, export_tangents=True)
    for kind, name in (("base", "rust.jpg"), ("rough", "rust_rough.jpg")):
        Image.open(os.path.join(pictures, f"grill_{kind}.png")).convert("RGB").crop((0, 0, 1000, 1000)).resize((1024, 1024), Image.LANCZOS).save(os.path.join(OUT, name), quality=88)
    repeating(os.path.join(pictures, "building_base.png"), (900, 1240, 1430, 1770), 1024).save(os.path.join(OUT, "concrete.jpg"), quality=88)


main()
