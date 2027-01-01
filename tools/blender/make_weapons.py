"""Builds Deepwell's own weapon models in Blender. Made from nothing: no downloaded parts.
Run:  python tools/blender/make_weapons.py <machete|improvised_axe|revolver|shotgun> <out folder>   (needs the `bpy` module)
In here +Y is forward (the muzzle or the blade), +Z is up. In the game that becomes -Z and +Y.
Everything is in metres, and (0, 0, 0) is where the game holds it."""
import bpy, bmesh, sys, math, os, random
from mathutils import Vector, Matrix
NAME, OUT = sys.argv[1], sys.argv[2]
SIZE = 1024
random.seed(7)
bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
PARTS = []

# ---------------------------------------------------------------- materials
def material(name, a, b, metal=0.0, rough=(.4, .6), wear=None, wear_amount=0.0, grain=None, scale=90.0, bump=.15,
             rust=0.0, scratches=0.0, blood=None, upright=False):
    """a/b: two colours that mix in patches. wear: colour on rubbed edges. grain: wood lines along Y.
    blood: (from y, to y) - more and more of it toward `to`."""
    m = bpy.data.materials.new(name); m.use_nodes = True
    N, L = m.node_tree.nodes, m.node_tree.links
    def node(kind, **values):
        n = N.new('ShaderNode' + kind)
        for k, v in values.items(): setattr(n, k, v)
        return n
    def math_(op, x, y=None, clamp=False):
        n = node('Math', operation=op, use_clamp=clamp)
        for i, v in enumerate((x, y)):
            if v is None: continue
            if isinstance(v, (int, float)): n.inputs[i].default_value = v
            else: L.new(v, n.inputs[i])
        return n.outputs[0]
    def mix(f, x, y):
        n = node('Mix', data_type='RGBA'); ins = [n.inputs[0], n.inputs[6], n.inputs[7]]
        for i, v in zip(ins, (f, x, y)):
            if isinstance(v, (int, float)): i.default_value = v
            elif isinstance(v, tuple): i.default_value = (*v, 1)
            else: L.new(v, i)
        return n.outputs[2]
    def ramp(v, lo, hi): return math_('MULTIPLY', math_('SUBTRACT', v, lo), 1.0 / (hi - lo), True)
    where = node('TexCoord').outputs['Object']
    def noise(s, stretch=(1, 1, 1), detail=5.0):
        mp = node('Mapping'); mp.inputs['Scale'].default_value = [s * k for k in stretch]; L.new(where, mp.inputs[0])
        t = node('TexNoise'); t.inputs['Scale'].default_value = 1.0; t.inputs['Detail'].default_value = detail
        L.new(mp.outputs[0], t.inputs[0]); return t.outputs[0]
    patches, fine = noise(scale), noise(scale * 9)
    colour = mix(ramp(patches, .35, .65), a, b)
    roughness = math_('ADD', math_('MULTIPLY', patches, rough[1] - rough[0]), rough[0])
    metallic = math_('ADD', metal, 0.0); height = fine
    if grain:
        lines = noise(1.0, (420, 190, 12) if upright else (420, 9, 420), 3.0); wide = noise(1.0, (110, 60, 7) if upright else (110, 4, 110), 4.0)
        colour = mix(ramp(lines, .42, .62), colour, grain); colour = mix(math_('MULTIPLY', ramp(wide, .5, .7), .6), colour, tuple(c * .35 for c in grain))
        height = math_('ADD', math_('MULTIPLY', lines, .8), math_('MULTIPLY', fine, .2))
    if scratches:
        s = math_('MAXIMUM', ramp(noise(1.0, (30, 700, 90), 1.0), .69, .73), ramp(noise(1.0, (60, 190, 1500), 1.0), .70, .74))
        s = math_('MULTIPLY', s, scratches); colour = mix(s, colour, tuple(min(1, c * 2.2 + .1) for c in b)); height = math_('SUBTRACT', height, s)
    geo = node('NewGeometry')
    if wear:
        bev = node('Bevel', samples=8); bev.inputs[0].default_value = .0022
        dot = node('VectorMath', operation='DOT_PRODUCT'); L.new(bev.outputs[0], dot.inputs[0]); L.new(geo.outputs['Normal'], dot.inputs[1])
        edge = math_('MULTIPLY', math_('SUBTRACT', 1.0, dot.outputs['Value']), 14.0, True)
        edge = math_('MULTIPLY', edge, math_('ADD', ramp(noise(scale * 2.2), .38, .6), .15), True)
        edge = math_('MULTIPLY', math_('MAXIMUM', edge, math_('MULTIPLY', ramp(noise(scale * 1.3), .66, .7), .6)), wear_amount, True)
        colour = mix(edge, colour, wear); roughness = math_('SUBTRACT', roughness, math_('MULTIPLY', edge, .1))
        if not grain: metallic = math_('MAXIMUM', metallic, math_('MULTIPLY', edge, .75))
    ao = node('AmbientOcclusion', samples=8); ao.inputs['Distance'].default_value = .012
    dirt = math_('SUBTRACT', 1.0, ao.outputs['AO'])
    if rust:
        r = math_('MULTIPLY', math_('ADD', ramp(noise(scale * .8), .5, .66), math_('MULTIPLY', dirt, .9)), rust, True)
        colour = mix(r, colour, mix(ramp(fine, .4, .6), (.17, .062, .022), (.07, .028, .014)))
        roughness = math_('MAXIMUM', roughness, math_('MULTIPLY', r, .88)); metallic = math_('MULTIPLY', metallic, math_('SUBTRACT', 1.0, math_('MULTIPLY', r, .85)))
        height = math_('ADD', height, math_('MULTIPLY', r, math_('MULTIPLY', fine, 1.6)))
    colour = mix(math_('MULTIPLY', dirt, .85, True), colour, (.012, .010, .008))
    if blood:
        sep = node('SeparateXYZ'); L.new(where, sep.inputs[0])
        along = math_('MULTIPLY', math_('SUBTRACT', sep.outputs[1], blood[0]), 1.0 / (blood[1] - blood[0]), True)
        splat = math_('ADD', math_('MULTIPLY', noise(70.0, (1, 1.5, .55), 9.0), .62), math_('ADD', math_('MULTIPLY', noise(330.0, (1, 1, .5)), .40), math_('MULTIPLY', noise(24.0), .24)))
        k = ramp(math_('ADD', splat, math_('MULTIPLY', along, .17)), .745, .80)
        k = math_('MULTIPLY', k, math_('GREATER_THAN', along, .001))
        colour = mix(k, colour, mix(ramp(patches, .3, .7), (.085, .003, .002), (.022, .002, .0015)))
        roughness = math_('ADD', math_('MULTIPLY', roughness, math_('SUBTRACT', 1.0, k)), math_('MULTIPLY', k, .28)); metallic = math_('MULTIPLY', metallic, math_('SUBTRACT', 1.0, k))
        height = math_('ADD', height, math_('MULTIPLY', k, .5))
    b_ = N['Principled BSDF']; bp = node('Bump'); bp.inputs['Strength'].default_value = bump; bp.inputs['Distance'].default_value = .0012
    L.new(height, bp.inputs['Height']); L.new(bp.outputs[0], b_.inputs['Normal'])
    orm = node('CombineColor'); orm.inputs[0].default_value = 1; L.new(roughness, orm.inputs[1]); L.new(metallic, orm.inputs[2])
    m['ready'] = 1; SOCKETS[m.name] = (colour, orm.outputs[0]); return m
SOCKETS = {}

STEEL = lambda **k: material('steel', (.075, .08, .092), (.12, .125, .138), .7, (.34, .55), (.42, .41, .39), .9, scratches=.45, rust=.35, **k)
BARE = lambda **k: material('bare', (.26, .26, .255), (.40, .39, .375), .72, (.32, .6), (.6, .59, .57), .8, scratches=.7, rust=.95, **k)
WOOD = lambda **k: material('wood', (.135, .060, .026), (.185, .088, .038), 0, (.5, .68), (.36, .22, .12), .55, grain=(.050, .021, .010), bump=.35, **k)
BLACK = lambda **k: material('black', (.018, .018, .02), (.032, .031, .03), 0, (.55, .78), (.10, .098, .095), .6, bump=.3, **k)

# ---------------------------------------------------------------- shapes
def done(mesh, mat, bevel=0.0, segments=2, name='part'):
    ob = bpy.data.objects.new(name, mesh); scene.collection.objects.link(ob); mesh.materials.append(mat)
    if bevel:
        m = ob.modifiers.new('b', 'BEVEL'); m.width = bevel; m.segments = segments; m.limit_method = 'ANGLE'; m.angle_limit = math.radians(32); m.use_clamp_overlap = True
    PARTS.append(ob); return ob
def smooth(points, n=6, closed=True):
    """A soft curve through the points."""
    out = []; c = len(points)
    for i in range(c if closed else c - 1):
        p = [Vector(points[(i + k) % c] if closed else points[min(max(i + k, 0), c - 1)]) for k in (-1, 0, 1, 2)]
        for j in range(n):
            t = j / n
            out.append(.5 * ((2 * p[1]) + (p[2] - p[0]) * t + (2 * p[0] - 5 * p[1] + 4 * p[2] - p[3]) * t * t + (3 * p[1] - p[0] - 3 * p[2] + p[3]) * t ** 3))
    if not closed: out.append(Vector(points[-1]))
    return out
def plate(outline, half, mat, bevel=.001, segments=2, x=0.0):
    """A side view (y, z) given a thickness."""
    bm = bmesh.new(); f = bm.faces.new([bm.verts.new((x - half, p[0], p[1])) for p in outline])
    for v in [g for g in bmesh.ops.extrude_face_region(bm, geom=[f])['geom'] if isinstance(g, bmesh.types.BMVert)]: v.co.x = x + half
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces); me = bpy.data.meshes.new('plate'); bm.to_mesh(me); return done(me, mat, bevel, segments)
def box(size, at, mat, bevel=.0008, tilt=0.0):
    bm = bmesh.new(); bmesh.ops.create_cube(bm, size=1, matrix=Matrix.Translation(at) @ Matrix.Rotation(math.radians(tilt), 4, 'X') @ Matrix.Diagonal((*size, 1)))
    me = bpy.data.meshes.new('box'); bm.to_mesh(me); return done(me, mat, bevel)
def turned(profile, mat, at=(0, 0, 0), sides=32, squash=(1, 1), axis='Y', wobble=0.0, bevel=0.0):
    """A round thing: profile = [(along, radius), ...]."""
    bm = bmesh.new(); rings = []
    for y, r in profile:
        ring = []
        for i in range(sides):
            a = math.tau * i / sides; k = r * (1 + wobble * math.sin(a * 3 + y * 260) + wobble * .7 * math.sin(a * 5 - y * 410))
            v = Vector((math.cos(a) * k * squash[0], y, math.sin(a) * k * squash[1]))
            if axis == 'X': v = Vector((v.y, v.x, v.z))
            ring.append(bm.verts.new(v + Vector(at)))
        rings.append(ring)
    for r0, r1 in zip(rings, rings[1:]):
        for i in range(sides): bm.faces.new((r0[i], r0[(i + 1) % sides], r1[(i + 1) % sides], r1[i]))
    bm.faces.new(rings[0]); bm.faces.new(rings[-1]); bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    me = bpy.data.meshes.new('turned'); bm.to_mesh(me); return done(me, mat, bevel)
def strip(path, half_x, half_t, mat, x=0.0, taper=1.0):
    """A flat bar bent along a (y, z) path."""
    pts = smooth(path, 6, False); bm = bmesh.new(); rings = []
    for i, p in enumerate(pts):
        d = (pts[min(i + 1, len(pts) - 1)] - pts[max(i - 1, 0)]).normalized(); n = Vector((-d.y, d.x)); k = 1 + (taper - 1) * i / (len(pts) - 1)
        rings.append([bm.verts.new((x + sx * half_x, *(p + n * sn * half_t * k))) for sx, sn in ((-1, -1), (1, -1), (1, 1), (-1, 1))])
    for a, b in zip(rings, rings[1:]):
        for i in range(4): bm.faces.new((a[i], a[(i + 1) % 4], b[(i + 1) % 4], b[i]))
    bm.faces.new(rings[0]); bm.faces.new(rings[-1]); bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    me = bpy.data.meshes.new('strip'); bm.to_mesh(me); return done(me, mat, min(half_x, half_t) * .5)
def ribbon(points, half, thick, mat):
    """Tape laid over things: a flat band through (x, y, z) points, its width up and down."""
    rings = []
    for i, p in enumerate(points):
        k = half * (1 + .05 * math.sin(i * 2.3)); t = thick if p[0] > 0 else -thick
        rings.append([(p[0], p[1], p[2] - k), (p[0] + t, p[1], p[2] - k), (p[0] + t, p[1], p[2] + k), (p[0], p[1], p[2] + k)])
    return loft(rings, mat)
def apply(ob):
    bpy.context.view_layer.objects.active = ob; ob.select_set(True)
    for m in list(ob.modifiers): bpy.ops.object.modifier_apply(modifier=m.name)
    ob.select_set(False)
def cut(ob, *tools):
    """Takes the tools' shapes out of ob."""
    first = ob.modifiers[0] if ob.modifiers else None
    for t in tools:
        apply(t); m = ob.modifiers.new('c', 'BOOLEAN'); m.object = t; m.operation = 'DIFFERENCE'; m.solver = 'EXACT'
        if first: ob.modifiers.move(len(ob.modifiers) - 1, 0)
    apply(ob)
    for t in tools: PARTS.remove(t); bpy.data.objects.remove(t)
def loft(rings, mat, bevel=0.0):
    bm = bmesh.new(); rs = [[bm.verts.new(p) for p in r] for r in rings]; n = len(rs[0])
    for a, b in zip(rs, rs[1:]):
        for i in range(n): bm.faces.new((a[i], a[(i + 1) % n], b[(i + 1) % n], b[i]))
    bm.faces.new(rs[0]); bm.faces.new(rs[-1]); bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    me = bpy.data.meshes.new('loft'); bm.to_mesh(me); return done(me, mat, bevel)
def tape(y0, y1, r, mat, turns, wobble=.02, **k):
    """Tape wound round and round: every turn lies a little over the last one."""
    prof = [(y0, r * .9)]; step = (y1 - y0) / turns
    for i in range(turns):
        a = y0 + i * step; prof += [(a + step * .03, r * (1.05 + random.uniform(-.015, .03))), (a + step * .5, r * 1.0), (a + step * .97, r * .975)]
    return turned(prof + [(y1, r * .9)], mat, wobble=wobble, sides=40, **k)
def screw(y, z, x, r, mat):
    s = turned([(-.0012, r), (.0006, r), (.0012, r * .7)] if x > 0 else [(.0012, r), (-.0006, r), (-.0012, r * .7)], mat, (x, y, z), 16, axis='X')
    cut(s, box((.0016, r * 2.4, r * .32), (x + (.0012 if x > 0 else -.0012), y, z), mat, 0)); return s

# ---------------------------------------------------------------- the weapons
def machete():
    blade = BARE(blood=(.02, .42)); wood = WOOD(blood=(-.10, .30)); brass = material('brass', (.33, .2, .07), (.42, .27, .1), .7, (.35, .5), (.6, .45, .2), .7)
    top = smooth([(.0, .020), (.12, .0215), (.24, .0235), (.33, .0240), (.385, .0185), (.425, .006), (.436, -.004)], 9, False)
    low = smooth([(.0, -.014), (.022, -.0155), (.05, -.0215), (.15, -.0235), (.26, -.0300), (.345, -.0385), (.392, -.0345), (.424, -.0190), (.436, -.0065)], 7, False)
    def at(line, y):
        for p, q in zip(line, line[1:]):
            if p.x <= y <= q.x: return p.y + (q.y - p.y) * (y - p.x) / max(q.x - p.x, 1e-6)
        return line[-1].y
    nicks = [(.085, .0022), (.131, .0012), (.198, .0030), (.214, .0014), (.287, .0020), (.352, .0026)]
    rings = []; n = 130
    for i in range(n + 1):
        y = .4355 * i / n; t, l = at(top, y), at(low, y); h = t - l
        for ny, d in nicks: l += d * max(0, 1 - abs(y - ny) / .0042)
        grind = min(1, max(0, (y - .03) / .02)); thick = .0019 * (1 - .45 * y / .436)
        edge = thick * (1 - grind) + .00012 * grind; shoulder = l + min(.011, h * .42)
        rings.append([(-thick, y, t), (thick, y, t), (thick * .96, y, shoulder), (edge, y, l), (-edge, y, l), (-thick * .96, y, shoulder)])
    loft(rings, blade)
    grip = smooth([(.006, .0175), (-.03, .0165), (-.075, .0170), (-.112, .0155), (-.126, .006), (-.127, -.016), (-.121, -.0265), (-.109, -.0265), (-.096, -.0195), (-.07, -.0165), (-.045, -.0185), (-.02, -.0175), (-.006, -.0205), (.006, -.0165)], 5)
    plate([(p.x, p.y) for p in grip], .0019, blade, .0004, 1)
    for side in (-1, 1):
        s = plate([(p.x * .985, p.y * .95) for p in grip], .0052, wood, .0038, 4, side * .0069)
        for y in (-.014, -.056, -.098):
            if side == 1: turned([(-.0125, .0042), (-.0122, .0042), (.0122, .0042), (.0125, .0038)], brass, (0, y, -.001), 20, axis='X')
    # a dirty strip of cloth someone tied round the front of the grip
    cloth = material('cloth', (.30, .25, .18), (.19, .15, .105), 0, (.85, .95), bump=.8, scale=160, blood=(-.09, .03))
    tape(-.034, .003, .0172, cloth, 4, .035, squash=(.80, 1.12))
    strip([(-.006, -.018), (-.012, -.032), (-.004, -.046), (-.011, -.060)], .005, .0006, cloth, .004)
    strip([(-.014, -.018), (-.024, -.030), (-.026, -.046)], .0042, .0006, cloth, -.003)

def improvised_axe():
    iron = BARE(); paint = material('paint', (.26, .018, .012), (.17, .012, .009), 0, (.4, .62), (.40, .39, .37), 1.0, scratches=.6, rust=.75, blood=(.28, .40))
    duct = material('duct', (.27, .275, .285), (.20, .205, .21), .25, (.42, .6), (.10, .10, .10), .5, scale=150, bump=.5, blood=(.24, .46))
    grip = BLACK(scale=170)
    threads = [(.388 + i * .0022, .0158 if i % 2 else .0142) for i in range(14)]
    pipe = turned([(-.212, .0155), (.386, .0155)] + threads + [(.4195, .0138)], iron, sides=36)
    cut(pipe, turned([(.38, .0115), (.43, .0115)], iron, sides=24), turned([(-.23, .0115), (-.18, .0115)], iron, sides=24))
    cut(turned([(-.222, .0198), (-.220, .0205), (-.186, .0205), (-.184, .0198)], iron, sides=8, bevel=.0012), turned([(-.24, .0125), (-.204, .0125)], iron, sides=24))
    # the head: an eye round the pipe, a neck, then it spreads to the edge; a pick at the back
    n = 9; rings = []
    for z, y0, y1, hx, bow in ((-.016, .323, .391, .0195, 0), (-.030, .327, .388, .0150, 0), (-.050, .326, .389, .0095, -.001), (-.078, .315, .397, .0062, -.004), (-.101, .303, .407, .0040, -.007), (-.113, .297, .412, .0026, -.009), (-.121, .294, .415, .0002, -.011)):
        row = [(y0 + (y1 - y0) * i / n, z + bow * (1 - (2 * i / n - 1) ** 2) + (.0022 if z < -.12 and i in (3, 7) else 0)) for i in range(n + 1)]
        rings.append([(-hx, y, zz) for y, zz in row] + [(hx, y, zz) for y, zz in reversed(row)])
    loft(rings, paint, .0006)
    eye = plate([(.323, -.018), (.323, .020), (.330, .025), (.384, .025), (.391, .020), (.391, -.018)], .0205, paint, .004, 3)
    loft([[(-x, y0, z), (x, y0, z), (x, y1, z), (-x, y1, z)] for z, y0, y1, x in ((.022, .334, .380, .0135), (.045, .341, .371, .0095), (.066, .343, .362, .0055), (.084, .338, .344, .0012))], paint, .0015)
    tape(.262, .322, .0178, duct, 4, .03); tape(.392, .4105, .0186, duct, 2, .03)
    # straps of tape crossing over the head, both sides
    for side in (-1, 1):
        for lean, lift in ((.0125, 0), (-.0115, .0006)):
            ribbon([(side * (x + lift), y, .002 + lean * k) for x, y, k in ((.0165, .298, -1.15), (.0185, .312, -.95), (.0209, .324, -.8), (.0210, .357, 0), (.0209, .390, .8), (.0185, .400, .95), (.0170, .409, 1.1))], .0078, .0006, duct)
    for z, hy in ((.0262, .020), ): box((.040, .017, .0011), (0, .357, z), duct, .0004)
    tape(-.176, -.03, .0186, grip, 9, .012)

def revolver():
    steel = STEEL(); bare = BARE(); wood = WOOD(upright=True); brass = material('brass', (.33, .2, .07), (.42, .27, .1), .7, (.35, .5), (.6, .45, .2), .7)
    bore = .0128
    frame = plate([(.040, .0235), (-.020, .0262), (-.034, .0262), (-.047, .0185), (-.053, .007), (-.060, .002), (-.066, -.006), (-.064, -.022), (-.054, -.034), (-.040, -.034), (-.034, -.0285), (.022, -.0275), (.036, -.022), (.042, -.006)], .0098, steel, .0022, 3)
    cut(frame, box((.06, .0455, .0405), (0, .0005, -.0005), steel, 0))
    plate([(-.012, .0262), (-.012, .0285), (-.034, .0285), (-.036, .0255)], .0042, steel, .0006)          # rear sight
    cyl = turned([(-.0212, .0176), (-.0205, .0186), (.0190, .0186), (.0212, .0168)], steel, sides=60)
    tools = []
    for i in range(6):
        a = math.tau * i / 6; tools.append(turned([(-.004, .0005), (-.0005, .0040), (.030, .0046)], steel, (math.cos(a) * .0212, 0, math.sin(a) * .0212), 18))
        a = math.tau * i / 6 + math.pi / 2; tools.append(turned([(.004, .0046), (.030, .0046)], steel, (math.cos(a) * bore, 0, math.sin(a) * bore), 18))
    cut(cyl, *tools)
    for i in range(6):
        a = math.tau * i / 6 + math.pi / 2; turned([(-.0222, .0052), (-.0208, .0054)], brass, (math.cos(a) * bore, 0, math.sin(a) * bore), 18)
        turned([(.006, .0043), (.011, .0040), (.0145, .0022), (.0155, .0006)], brass, (math.cos(a) * bore, 0, math.sin(a) * bore), 14)
    barrel = turned([(.036, .0100), (.044, .0092), (.136, .0084), (.1385, .0074)], steel, (0, 0, bore), 36); cut(barrel, turned([(.10, .0045), (.15, .0045)], steel, (0, 0, bore), 20))
    plate([(.036, bore + .004), (.036, bore + .0112), (.134, bore + .0105), (.134, bore + .004)], .0030, steel, .0006)   # rib
    plate([(.108, bore + .010), (.126, bore + .0205), (.1315, bore + .0205), (.1335, bore + .010)], .0017, steel, .0005)  # front sight
    plate([(.036, .010), (.036, -.0085), (.092, -.0085), (.101, -.002), (.106, .008)], .0056, steel, .0035, 3)           # rod housing
    turned([(.030, .0028), (.100, .0028), (.101, .0040), (.106, .0040), (.1068, .0032)], bare, (0, 0, -.0022), 16)
    strip([(.021, -.027), (.0195, -.041), (.008, -.0520), (-.012, -.0535), (-.028, -.0465), (-.0365, -.033)], .0042, .0013, steel)
    strip([(-.010, -.026), (-.0085, -.035), (-.0115, -.0425), (-.0065, -.0485)], .0030, .0019, bare, taper=.6)
    plate(smooth([(-.038, .014), (-.041, .030), (-.049, .0375), (-.0605, .0395), (-.0625, .0365), (-.054, .0315), (-.0505, .022), (-.050, .010)], 4), .0034, bare, .0007)
    back = smooth([(-.040, -.022), (-.046, -.044), (-.056, -.070), (-.067, -.098), (-.072, -.113), (-.088, -.1195), (-.106, -.113), (-.105, -.098), (-.096, -.072), (-.084, -.044), (-.074, -.022), (-.067, -.006), (-.056, -.008)], 5)
    plate(back, .0052, steel, .0012)
    mid = Vector((-.075, -.06))
    for side in (-1, 1):
        plate([tuple(mid + (p - mid) * .955) for p in back], .0060, wood, .0050, 4, side * .0098)
        screw(-.0805, -.071, side * .0160, .0036, bare)
        turned([(-.0005, .0068), (.0012, .0064)] if side > 0 else [(.0005, .0068), (-.0012, .0064)], brass, (side * .0150, -.0615, -.030), 24, axis='X')
        screw(-.040, -.022, side * .0100, .0027, bare); screw(.030, -.0165, side * .0098, .0024, bare)
    box((.0030, .012, .0075), (-.0112, -.034, .0085), bare, .0009)

def shotgun():
    steel = STEEL(); bare = BARE(); wood = WOOD(); black = BLACK(); red = material('shell', (.34, .022, .016), (.24, .014, .012), 0, (.35, .5), (.42, .10, .08), .4)
    brass = material('brass', (.33, .2, .07), (.42, .27, .1), .7, (.35, .5), (.6, .45, .2), .7)
    body = plate([(.092, .030), (-.085, .030), (-.112, .022), (-.126, .006), (-.126, -.024), (-.105, -.033), (.075, -.033), (.092, -.027)], .0188, steel, .0048, 4)
    cut(body, box((.016, .070, .020), (.0185, .012, .013), steel, .002))
    box((.006, .064, .017), (.0135, .012, .013), bare, .001); box((.010, .012, .006), (.0215, -.014, .013), bare, .0015)   # bolt + its handle
    barrel = turned([(.085, .0152), (.110, .0142), (.140, .0128), (.598, .0116), (.600, .0108)], steel, (0, 0, .0165), 40); cut(barrel, turned([(.54, .0093), (.62, .0093)], steel, (0, 0, .0165), 28))
    turned([(.085, .0120), (.500, .0120), (.501, .0136), (.506, .0140), (.528, .0140), (.533, .0118), (.536, .0060)], steel, (0, 0, -.0140), 32)
    for i in range(8):                                                                             # ridges on the cap
        a = math.tau * i / 8; box((.0018, .020, .0018), (math.cos(a) * .0140, .517, -.014 + math.sin(a) * .0140), steel, .0004)
    plate(smooth([(0, .0335), (.0175, .0165), (.0150, -.014), (0, -.0285), (-.0150, -.014), (-.0175, .0165)], 6), .006, steel, .0012)
    clamp = PARTS[-1]; clamp.rotation_euler = (0, 0, math.pi / 2); clamp.location = (0, .470, 0)
    turned([(0, .0030), (.0035, .0032), (.0055, .0018)], brass, (0, .588, .0262), 14); PARTS[-1].rotation_euler = (math.pi / 2, 0, 0); PARTS[-1].location = (0, .588, .0262); 
    for v in PARTS[-1].data.vertices: v.co -= Vector((0, .588, .0262))
    for side in (-1, 1): box((.0022, .20, .0075), (side * .0142, .165, -.014), bare, .0005)          # the two action bars
    prof = [(.205, .0165), (.210, .0205), (.228, .0222)]
    for i in range(11): y = .236 + i * .0105; prof += [(y, .0222), (y + .0022, .0194), (y + .0050, .0194), (y + .0072, .0222)]
    turned(prof + [(.362, .0222), (.378, .0205), (.383, .0165)], wood, (0, 0, -.0140), 40, (1.0, 1.02))
    stock = smooth([(-.094, .0210), (-.150, .0120), (-.185, .0010), (-.230, -.0010), (-.330, -.0060), (-.430, -.0105), (-.436, -.060), (-.440, -.1260), (-.400, -.1230), (-.320, -.0985), (-.262, -.0785), (-.235, -.0745), (-.214, -.0780), (-.196, -.0760), (-.176, -.0590), (-.150, -.0400), (-.094, -.0300)], 5)
    plate(stock, .0176, wood, .0125, 5)
    plate([(-.429, -.0095), (-.4490, -.0110), (-.4555, -.0650), (-.4590, -.1275), (-.4390, -.1275), (-.4350, -.0600)], .0192, black, .006, 3)
    strip([(.010, -.032), (.008, -.050), (-.006, -.0605), (-.034, -.0615), (-.056, -.0540), (-.066, -.0330)], .0055, .0016, steel)
    strip([(-.024, -.031), (-.021, -.041), (-.0245, -.0490), (-.0185, -.0565)], .0035, .0021, bare, taper=.6)
    screw(-.060, -.020, .0192, .0033, bare); screw(-.060, -.020, -.0192, .0033, bare); screw(.060, -.020, -.0192, .0030, bare)
    plate([(.056, .020), (-.056, .020), (-.056, -.012), (.056, -.012)], .0016, black, .0008, 2, -.0204)          # four spare shells on its side
    for i in range(4):
        y = -.042 + i * .028
        for prof, m in (([(-.030, .0098), (.022, .0098), (.0235, .0080)], red), ([(-.041, .0112), (-.0385, .0112), (-.0380, .0102), (-.029, .0102)], brass)):
            s = turned(prof, m, (0, 0, 0), 22); s.rotation_euler = (math.pi / 2, 0, 0); s.location = (-.0318, y, .006)
        plate([(y - .0125, .012), (y + .0125, .012), (y + .0125, -.002), (y - .0125, -.002)], .0115, black, .004, 3, -.0318)

globals()[NAME]()
# ---------------------------------------------------------------- one mesh, one picture set
for o in PARTS: apply(o)
bpy.ops.object.select_all(action='DESELECT')
for o in PARTS: o.select_set(True)
ob = PARTS[0]; bpy.context.view_layer.objects.active = ob
bpy.ops.object.transform_apply(location=True, rotation=True, scale=True); bpy.ops.object.join()
ob.name = ob.data.name = NAME; me = ob.data
bpy.ops.object.shade_smooth_by_angle(angle=math.radians(38))
for m in list(ob.modifiers): bpy.ops.object.modifier_apply(modifier=m.name)
bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT')
bpy.ops.uv.smart_project(angle_limit=math.radians(60), island_margin=.003); bpy.ops.object.mode_set(mode='OBJECT')
scene.render.engine = 'CYCLES'; scene.cycles.device = 'CPU'; scene.cycles.samples = 6; scene.render.bake.margin = 8; scene.render.bake.use_clear = False
maps = {}
for k, c in dict(colour=(.05, .05, .05, 1), orm=(1, .6, .3, 1), normal=(.5, .5, 1, 1)).items():
    maps[k] = bpy.data.images.new(k, SIZE, SIZE); maps[k].generated_color = c
    if k != 'colour': maps[k].colorspace_settings.name = 'Non-Color'
for k in maps:
    for m in {m for m in me.materials}:
        N, L = m.node_tree.nodes, m.node_tree.links; out = N['Material Output']; t = N.get('target') or N.new('ShaderNodeTexImage'); t.name = 'target'; t.image = maps[k]; N.active = t
        e = N.get('glow') or N.new('ShaderNodeEmission'); e.name = 'glow'
        if k == 'normal': L.new(N['Principled BSDF'].outputs[0], out.inputs[0])
        else: L.new(SOCKETS[m.name][k == 'orm'], e.inputs[0]); L.new(e.outputs[0], out.inputs[0])
    bpy.ops.object.bake(type='NORMAL' if k == 'normal' else 'EMIT')
    scene.render.image_settings.quality = 90; maps[k].filepath_raw = os.path.join(OUT, f'{NAME}_{k}.jpg'); maps[k].file_format = 'JPEG'; maps[k].save()
m = bpy.data.materials.new(NAME); m.use_nodes = True; N, L = m.node_tree.nodes, m.node_tree.links; b = N['Principled BSDF']
def picture(k): t = N.new('ShaderNodeTexImage'); t.image = maps[k]; return t.outputs[0]
L.new(picture('colour'), b.inputs['Base Color']); s = N.new('ShaderNodeSeparateColor'); L.new(picture('orm'), s.inputs[0]); L.new(s.outputs[1], b.inputs['Roughness']); L.new(s.outputs[2], b.inputs['Metallic'])
nm = N.new('ShaderNodeNormalMap'); L.new(picture('normal'), nm.inputs['Color']); L.new(nm.outputs[0], b.inputs['Normal'])
me.materials.clear(); me.materials.append(m); me.polygons.foreach_set('material_index', [0] * len(me.polygons))
bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, NAME + '.glb'), use_selection=True, export_format='GLB', export_image_format='JPEG', export_jpeg_quality=88)
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(OUT, NAME + '.blend'))
me.calc_loop_triangles(); print('DONE', NAME, len(me.loop_triangles), [round(x, 3) for x in ob.dimensions])
