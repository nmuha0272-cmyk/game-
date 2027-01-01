"""Makes a dead tree out of one of the trees in the Abandoned Building file.

    python tools/dead_tree.py <Abandoned_Building_Environment.fbx>

Needs bpy, numpy and scipy. The file itself is only read. Every branch, twig and leaf in it is a loose
piece, so: keep all the branches, the longer twigs, and a few leaves that never fell off.
Writes assets/models/building/dead_tree.glb (1 unit tall, standing on the ground)."""
import os, sys
import bpy, numpy as np
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "models", "building", "dead_tree.glb")
TWIGS, LEAVES = 620, 1100

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.fbx(filepath=sys.argv[-1])
o = bpy.data.objects["tree.002"]; me = o.data; me.calc_loop_triangles()
v = np.empty(len(me.vertices) * 3); me.vertices.foreach_get("co", v)
M = np.array(o.matrix_world); v = v.reshape(-1, 3) @ M[:3, :3].T + M[:3, 3]
t = np.empty(len(me.loop_triangles) * 3, int); me.loop_triangles.foreach_get("vertices", t); t = t.reshape(-1, 3)

# Weld, and find the loose pieces.
v, same = np.unique(np.round(v, 4), axis=0, return_inverse=True); t = same.ravel()[t]
t = t[(t[:, 0] != t[:, 1]) & (t[:, 1] != t[:, 2]) & (t[:, 0] != t[:, 2])]
graph = coo_matrix((np.ones(len(t) * 2), (np.r_[t[:, 0], t[:, 1]], np.r_[t[:, 1], t[:, 2]])), shape=(len(v),) * 2)
count, label = connected_components(graph, directed=False); piece = label[t[:, 0]]
tris = np.bincount(piece, minlength=count)
lo = np.full((count, 3), 1e9); hi = -lo
np.minimum.at(lo, label, v); np.maximum.at(hi, label, v)
long = np.linalg.norm(hi - lo, axis=1)
dice = np.random.default_rng(7)
leaf = (tris > 0) & (tris <= 4); twig = tris == 24; branch = (tris > 4) & ~twig
twigs = np.flatnonzero(twig)[np.argsort(-long[twig])[:TWIGS]]
leaves = dice.choice(np.flatnonzero(leaf), LEAVES, replace=False)
# The trunk is the piece that stands on the ground; the tree is moved so that it stands on 0,0,0.
low = v[v[:, 2] < v[:, 2].min() + 0.05]; foot = np.array([*low[:, :2].mean(0), v[:, 2].min()])
tall = v[:, 2].max() - foot[2]
v = (v - foot) / tall
if True:  # a leaf hangs on a twig that is still there
    tips = (lo[twigs] + hi[twigs]) / 2; at = (lo[leaves] + hi[leaves]) / 2
    far = np.sqrt(((at[:, None] - tips[None]) ** 2).sum(2)).min(1); leaves = leaves[far < 0.35]

for x in list(bpy.data.objects): bpy.data.objects.remove(x)
def part(name, pieces, color):
    f = t[np.isin(piece, pieces)]; used, f = np.unique(f, return_inverse=True)
    m = bpy.data.meshes.new(name); m.from_pydata(v[used].tolist(), [], f.reshape(-1, 3).tolist()); m.update()
    m.polygons.foreach_set("use_smooth", [name != "Leaves"] * len(m.polygons))
    mat = bpy.data.materials.new(name); mat.use_nodes = True
    mat.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = color; m.materials.append(mat)
    bpy.context.scene.collection.objects.link(bpy.data.objects.new(name, m)); print("TREE", name, len(m.polygons))
part("Wood", np.r_[np.flatnonzero(branch), twigs], (0.05, 0.04, 0.03, 1))
part("Leaves", leaves, (0.12, 0.05, 0.02, 1))
bpy.ops.export_scene.gltf(filepath=OUT, export_format="GLB", export_texcoords=False)
