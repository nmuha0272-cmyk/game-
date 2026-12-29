"""Splits the steering wheel and the two wipers off the car's body, so the game can turn
them. Nothing moves or changes shape. (tools/convert_car.py makes car.glb first.)

    BLENDER_PYTHON tools/split_car.py CAR_IN.glb assets/models/cars/car.glb
"""
import sys
import bpy, bmesh, numpy as np
from mathutils import Matrix, Vector
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components

SOURCE, OUT = sys.argv[-2], sys.argv[-1]
ROUND = 1.19
# name: (box the loose parts must fit in: x, y up, z forward), where it turns
PARTS = {"SteeringWheel": (((.13, .63), (.81, 1.18), (.28, .50)), (.379, .996, .39)),
         "Wiper_A": (((-.21, .57), (1.17, 1.30), (.97, 1.07)), None), "Wiper_B": (((-.68, .08), (1.18, 1.29), (.90, 1.13)), None)}

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=SOURCE)
body = bpy.data.objects["Body"]
for name, (box, pivot) in PARTS.items():
    me = body.data; n = len(me.vertices); co = np.empty(n * 3); me.vertices.foreach_get("co", co)
    co = co.reshape(-1, 3); y_up = np.stack([co[:, 0], co[:, 2], -co[:, 1]], 1)
    colour = np.zeros(n); lv = np.empty(len(me.loops), np.int32); me.loops.foreach_get("vertex_index", lv)
    pm = np.empty(len(me.polygons), np.int32); me.polygons.foreach_get("material_index", pm)
    pn = np.empty(len(me.polygons), np.int32); me.polygons.foreach_get("loop_total", pn); colour[lv] = np.repeat(pm, pn)
    _, same = np.unique(np.c_[co.round(4), colour], axis=0, return_inverse=True); same = same.ravel()
    e = np.empty(len(me.edges) * 2, np.int32); me.edges.foreach_get("vertices", e); e = same[e.reshape(-1, 2)]
    # parts of different colours are different loose parts even where they touch
    k, lab = connected_components(coo_matrix((np.ones(len(e)), (e[:, 0], e[:, 1])), (same.max() + 1,) * 2), False); lab = lab[same]
    lo, hi = np.full((k, 3), 9.0), np.full((k, 3), -9.0); np.minimum.at(lo, lab, y_up); np.maximum.at(hi, lab, y_up)
    ok = np.all([(lo[:, i] >= box[i][0]) & (hi[:, i] <= box[i][1]) for i in range(3)], 0)
    if name.startswith("Wiper"): ok &= (hi[:, 0] - lo[:, 0]) > .3
    pick = ok[lab]
    print(name, "loose parts", int(ok.sum()), "points", int(pick.sum()), "box", y_up[pick].min(0).round(3), y_up[pick].max(0).round(3))
    new = body.copy(); new.data = me.copy(); new.name = name; bpy.context.scene.collection.objects.link(new)
    for ob, keep in ((new, True), (body, False)):
        bm = bmesh.new(); bm.from_mesh(ob.data); bm.verts.ensure_lookup_table()
        bmesh.ops.delete(bm, geom=[v for v in bm.verts if bool(pick[v.index]) != keep], context="VERTS"); bm.to_mesh(ob.data); bm.free()
    if pivot is None:  # a wiper turns at the driver's end (+x)
        p = y_up[pick]; end = p[p[:, 0] > p[:, 0].max() - .02].mean(0); pivot = tuple(end)
    at = Vector((pivot[0], -pivot[2], pivot[1]))
    new.data.transform(Matrix.Translation(-at)); new.location = body.matrix_world @ at
    if name == "SteeringWheel":  # the whole car was stretched upward: make the wheel round again
        new.data.transform(Matrix.Scale(ROUND, 4, Vector((0, -.5, .867)).normalized()))
bpy.ops.export_scene.gltf(filepath=OUT)
