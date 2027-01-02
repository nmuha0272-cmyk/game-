"""Builds Deepwell's own weapon models in Blender. Made from nothing: no downloaded parts.
Run:  python tools/blender/make_weapons.py <machete|improvised_axe|revolver|shotgun|rifle|smg|tranq|suppressed_9mm|gear_axe|reinforced_pipe|steel_door> <out folder>   (needs the `bpy` module)
In here +Y is forward (the muzzle or the blade), +Z is up. In the game that becomes -Z and +Y.
Everything is in metres, and (0, 0, 0) is where the game holds it."""
import bpy, bmesh, sys, math, os, random
from mathutils import Vector, Matrix
NAME, OUT = sys.argv[1], sys.argv[2]
SIZE = 2048 if NAME == 'steel_door' else 1024
random.seed(7)
bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
PARTS = []

# ---------------------------------------------------------------- materials
def material(name, a, b, metal=0.0, rough=(.4, .6), wear=None, wear_amount=0.0, grain=None, scale=90.0, bump=.15,
             rust=0.0, scratches=0.0, blood=None, upright=False):
    """a/b: two colours that mix in patches. wear: colour on rubbed edges. grain: wood lines along Y (upright: along Z, or 'X').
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
        lines = noise(1.0, (9, 420, 420) if upright == 'X' else (420, 190, 12) if upright else (420, 9, 420), 3.0); wide = noise(1.0, (4, 110, 110) if upright == 'X' else (110, 60, 7) if upright else (110, 4, 110), 4.0)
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
            if axis == 'Z': v = Vector((v.x, v.z, v.y))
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

def rifle():
    steel = STEEL(); bare = BARE(); wood = WOOD(); black = BLACK(); glass = material('glass', (.03, .05, .09), (.05, .03, .09), .3, (.08, .15))
    # one long piece of wood from the butt to the front
    top = [(-.100, .002), (.090, .004), (.300, .002), (.395, -.002), (.404, -.010), (.398, -.021)]
    low = [(.300, -.031), (.150, -.040), (.060, -.045), (-.060, -.044), (-.098, -.047), (-.122, -.062), (-.150, -.078), (-.172, -.082), (-.192, -.077), (-.215, -.076), (-.300, -.098), (-.410, -.128)]
    back = [(-.440, -.131), (-.436, -.070), (-.432, -.014), (-.330, -.008), (-.235, -.004), (-.190, -.006), (-.150, -.014), (-.122, -.008)]
    plate(smooth(top + low + back, 4), .0178, wood, .0115, 5)
    plate([(-.431, -.0135), (-.4470, -.0140), (-.4530, -.0700), (-.4560, -.1330), (-.4385, -.1330), (-.4350, -.0700)], .0182, black, .005, 3)
    turned([(-.112, .0120), (-.108, .0150), (.085, .0150), (.092, .0142), (.120, .0128), (.160, .0105)], steel, (0, 0, .0125), 32)
    barrel = turned([(.150, .0108), (.300, .0092), (.648, .0078), (.651, .0068)], steel, (0, 0, .0125), 32); cut(barrel, turned([(.60, .0042), (.67, .0042)], steel, (0, 0, .0125), 18))
    plate([(.628, .018), (.632, .032), (.638, .032), (.643, .018)], .0013, steel, .0004)
    for y in (.205, .350): strip([(y - .007, .0235), (y + .007, .0235)], .0125, .0012, steel); box((.026, .012, .030), (0, y, .0075), steel, .005)
    cut(PARTS[[o.data.materials[0] for o in PARTS].index(steel)], box((.03, .070, .018), (.0125, .005, .019), steel, .001))
    turned([(-.150, .0060), (-.146, .0098), (-.118, .0098), (-.108, .0086), (.045, .0086)], bare, (0, 0, .0125), 24)          # the bolt
    arm = turned([(0, .0042), (.040, .0036), (.048, .0070), (.054, .0092), (.061, .0092), (.067, .0068), (.0695, .0030)], bare, (0, 0, 0), 20, axis='X'); arm.location = (.006, -.098, .0110); arm.rotation_euler = (0, .55, 0)
    # the telescope on top
    z = .052
    scope = turned([(-.118, .0150), (-.114, .0168), (-.078, .0168), (-.060, .0127), (.068, .0127), (.095, .0200), (.140, .0205), (.143, .0190)], black, (0, 0, z), 36)
    cut(scope, turned([(-.13, .0135), (-.108, .0135)], black, (0, 0, z), 28), turned([(.130, .0175), (.15, .0175)], black, (0, 0, z), 28))
    turned([(-.1085, .0134), (-.1075, .0134)], glass, (0, 0, z), 28); turned([(.1295, .0174), (.1310, .0174)], glass, (0, 0, z), 28)
    knob = turned([(0, .0095), (.014, .0095), (.0155, .0080)], black, (0, 0, 0), 18); knob.rotation_euler = (math.pi / 2, 0, 0); knob.location = (0, .004, z + .0095)
    turned([(0, .0095), (.014, .0095), (.0155, .0080)], black, (.0095, .004, z), 18, axis='X')
    for y in (-.040, .050):
        box((.016, .014, .020), (0, y, .0325), steel, .002); turned([(y - .007, .0148), (y + .007, .0148)], steel, (0, 0, z), 32, bevel=.0008)
        for side in (-1, 1): screw(y, z - .004, side * .0146, .0028, bare)
    strip([(.000, -.044), (-.003, -.060), (-.018, -.0700), (-.046, -.0700), (-.064, -.0610), (-.074, -.0480)], .0055, .0015, steel)
    strip([(-.032, -.043), (-.030, -.053), (-.0335, -.0605), (-.028, -.0665)], .0033, .0020, bare, taper=.6)
    strap = material('strap', (.13, .085, .045), (.085, .055, .03), 0, (.7, .9), (.24, .17, .1), .6, bump=.6)
    strip([(.300, -.033), (.285, -.047), (.180, -.078), (.040, -.098), (-.110, -.112), (-.260, -.122), (-.345, -.117)], .0110, .0011, strap)
    for y, zz in ((.300, -.034), (-.345, -.114)): box((.027, .005, .009), (0, y, zz), bare, .0015)

def smg():
    steel = STEEL(); bare = BARE(); black = BLACK()
    tube = turned([(-.135, .0170), (-.131, .0200), (.128, .0200), (.131, .0185)], steel, (0, 0, .004), 36)
    cut(tube, box((.03, .060, .016), (.019, .020, .010), steel, .002), box((.03, .100, .0055), (-.019, -.030, .013), steel, .0015))
    turned([(-.100, .0160), (.070, .0160)], bare, (0, 0, .004), 28)
    box((.016, .009, .009), (-.0250, .010, .013), bare, .002)
    shroud = turned([(.126, .0172), (.255, .0172), (.258, .0155)], steel, (0, 0, .004), 32); holes = [turned([(.24, .0135), (.27, .0135)], steel, (0, 0, .004), 24)]
    for y in (.150, .175, .200, .225): holes += [turned([(-.03, .0052), (.03, .0052)], steel, (0, y, .004), 14, axis='X')]
    cut(shroud, *holes)
    for y in (.1625, .1875, .2125): h = turned([(-.03, .0050), (.03, .0050)], steel, (0, 0, 0), 14); h.rotation_euler = (math.pi / 2, 0, 0); h.location = (0, y, .004); cut(shroud, h)
    barrel = turned([(.120, .0080), (.300, .0076), (.302, .0066)], bare, (0, 0, .004), 24); cut(barrel, turned([(.27, .0046), (.32, .0046)], bare, (0, 0, .004), 16))
    plate([(.060, -.008), (-.110, -.008), (-.114, -.026), (-.108, -.034), (.044, -.034), (.060, -.022)], .0155, steel, .003, 3)
    plate([(.108, -.010), (.058, -.010), (.056, -.058), (.104, -.058)], .0155, steel, .003, 3)                                   # the magazine goes in here
    plate(smooth([(.0985, -.050), (.0600, -.050), (.0590, -.110), (.0650, -.170), (.0760, -.224), (.1130, -.216), (.1030, -.165), (.0980, -.110)], 4), .0112, bare, .002, 2)
    plate([(.072, -.222), (.074, -.233), (.118, -.2235), (.1165, -.2125)], .0135, black, .002)
    for z in (-.080, -.110, -.140, -.170): box((.0238, .020, .0026), (0, .0805 + max(0, -z - .1) * .11, z), steel, .0008, -4)
    plate(smooth([(-.050, -.030), (-.056, -.052), (-.067, -.085), (-.079, -.122), (-.084, -.136), (-.116, -.131), (-.113, -.112), (-.100, -.076), (-.093, -.050), (-.099, -.030)], 5), .0140, black, .0055, 4)
    for i in range(7):
        y, z = -.0720 - i * .0033, -.056 - i * .0105
        for side in (-1, 1): box((.0030, .019, .0030), (side * .0135, y - .0055, z), black, .0008, 14)
    strip([(.030, -.033), (.027, -.050), (.012, -.0605), (-.020, -.0620), (-.042, -.0560), (-.053, -.0440)], .0055, .0015, steel)
    strip([(-.016, -.032), (-.013, -.042), (-.0165, -.0495), (-.011, -.0560)], .0034, .0021, bare, taper=.6)
    for side in (-1, 1): strip([(-.125, .012), (-.230, .012), (-.345, .010)], .0032, .0032, bare, side * .0165)                  # the wire stock
    plate(smooth([(-.338, .020), (-.338, -.045), (-.342, -.088), (-.354, -.090), (-.353, -.045), (-.350, .022)], 4), .0200, black, .003, 3)
    box((.036, .012, .012), (0, -.338, .011), steel, .002)
    turned([(-.146, .0130), (-.143, .0185), (-.128, .0208), (-.122, .0208)], steel, (0, 0, .004), 32)
    plate([(.236, .018), (.241, .0345), (.247, .0345), (.252, .018)], .0016, steel, .0005); box((.014, .008, .012), (0, -.100, .0285), steel, .0012)
    screw(-.030, -.021, -.0158, .0030, bare); screw(.030, -.021, -.0158, .0030, bare); screw(-.090, -.018, -.0158, .0027, bare)
    rag = material('rag', (.27, .275, .285), (.20, .205, .21), .2, (.45, .65), scale=150, bump=.5)
    tape(-.315, -.270, .0052, rag, 3, .03); PARTS[-1].location = (.0165, 0, .011)

def tranq():
    steel = STEEL(); bare = BARE(); black = BLACK(); brass = material('brass', (.33, .2, .07), (.42, .27, .1), .7, (.35, .5), (.6, .45, .2), .7)
    green = material('green', (.045, .075, .05), (.03, .052, .036), .1, (.45, .65), (.36, .36, .34), .95, scratches=.5, rust=.3); red = material('feather', (.42, .03, .02), (.30, .02, .015), 0, (.8, .95), bump=.7)
    glass = material('glass', (.22, .42, .40), (.16, .34, .33), .1, (.08, .16)); paper = material('label', (.55, .50, .36), (.42, .37, .25), 0, (.8, .95), scale=70, blood=(-.03, .22))
    plate([(.112, .024), (-.064, .024), (-.082, .012), (-.086, -.008), (-.078, -.024), (.098, -.024), (.112, -.014)], .0150, green, .004, 4)
    barrel = turned([(.100, .0125), (.118, .0112), (.366, .0100), (.368, .0118), (.386, .0118), (.388, .0104)], steel, (0, 0, .012), 32); cut(barrel, turned([(.34, .0070), (.40, .0070)], steel, (0, 0, .012), 22))
    turned([(.088, .0070), (.100, .0146), (.118, .0158), (.232, .0158), (.246, .0120), (.252, .0060)], brass, (0, 0, -.0175), 36)       # the gas bottle
    turned([(.145, .01605), (.205, .01605)], paper, (0, 0, -.0175), 36)
    for y in (.128, .224): box((.0245, .008, .044), (0, y, -.0030), steel, .0035)
    for side in (-1, 1):
        box((.0035, .060, .0025), (side * .0150, .060, .004), steel, .0008)
        plate([(.064, -.004), (-.030, -.004), (-.030, -.016), (.064, -.016)], .0012, steel, .0006, 1, side * .0152)
        screw(-.022, -.010, side * .0166, .0028, bare); screw(.056, -.010, side * .0166, .0028, bare)
    # two spare darts clipped to the left side, one ready in the top
    for y in (.006, .038):
        for prof, m in (([(-.0190, .0042), (.0130, .0042), (.0150, .0026)], glass), ([(.0145, .0024), (.0165, .0008), (.0260, .0005)], bare), ([(-.0300, .0062), (-.0270, .0058), (-.0190, .0032)], red)):
            d = turned(prof, m, (0, 0, 0), 16); d.rotation_euler = (math.pi / 2, 0, 0); d.location = (-.0205, y, .006)
        box((.0060, .0100, .0050), (-.0178, y, .004), black, .0012)
    box((.0100, .062, .0040), (0, .030, .0252), steel, .0012); turned([(-.1060, .0078), (-.1030, .0092), (-.0900, .0092), (-.0860, .0060), (-.0780, .0056)], bare, (0, 0, .006), 24)
    plate([(.360, .020), (.366, .0345), (.373, .0345), (.380, .020)], .0015, steel, .0005); plate([(-.050, .022), (-.050, .032), (-.062, .032), (-.066, .022)], .0055, steel, .0008)
    plate(smooth([(-.044, -.018), (-.050, -.044), (-.062, -.078), (-.074, -.110), (-.079, -.126), (-.110, -.121), (-.107, -.103), (-.094, -.068), (-.086, -.040), (-.084, -.016)], 5), .0145, black, .0055, 4)
    for i in range(6):
        for side in (-1, 1): box((.0030, .019, .0030), (side * .0140, -.0710 - i * .0036, -.052 - i * .0105), black, .0008, 14)
    strip([(.028, -.023), (.026, -.040), (.012, -.0500), (-.018, -.0515), (-.038, -.0455), (-.048, -.0340)], .0050, .0014, steel)
    strip([(-.012, -.022), (-.0095, -.032), (-.0125, -.0395), (-.0075, -.0455)], .0032, .0019, bare, taper=.6)

def suppressed_9mm():
    steel = STEEL(); bare = BARE(); black = BLACK(); duct = material('duct', (.27, .275, .285), (.20, .205, .21), .25, (.42, .6), (.10, .10, .10), .5, scale=150, bump=.5)
    slide = plate([(.092, .0300), (-.088, .0300), (-.093, .0270), (-.093, .0030), (.088, .0030), (.094, .0090), (.094, .0270)], .0128, steel, .0022, 3)
    cuts = [box((.014, .036, .013), (.0125, .018, .0255), steel, .001)]
    for i in range(6): cuts += [box((.0030, .0022, .019), (side * .0132, -.058 - i * .0050, .0165), steel, 0) for side in (-1, 1)]
    cut(slide, *cuts)
    box((.0190, .034, .0100), (.0015, .018, .0220), bare, .001)
    plate([(.082, .0035), (-.082, .0035), (-.090, -.0020), (-.088, -.0120), (-.040, -.0220), (.050, -.0180), (.082, -.0140)], .0118, black, .002, 3)
    turned([(.088, .0066), (.104, .0066)], bare, (0, 0, .0165), 24)
    can = turned([(.100, .0130), (.102, .0158), (.236, .0158), (.239, .0142)], black, (0, 0, .0165), 40); cut(can, turned([(.222, .0060), (.25, .0060)], black, (0, 0, .0165), 20))
    for y in (.108, .114, .120, .222, .228): turned([(y - .0011, .0154), (y - .0007, .0165), (y + .0007, .0165), (y + .0011, .0154)], steel, (0, 0, .0165), 40)
    tape(.146, .198, .0164, duct, 4, .018, at=(0, 0, .0165))
    plate(smooth([(-.030, -.014), (-.034, -.034), (-.044, -.066), (-.054, -.100), (-.058, -.114), (-.090, -.110), (-.087, -.094), (-.077, -.062), (-.073, -.038), (-.082, -.014)], 5), .0140, black, .0050, 4)
    plate([(-.054, -.112), (-.056, -.122), (-.094, -.1175), (-.0925, -.1075)], .0135, steel, .002)
    for i in range(7):
        for side in (-1, 1): box((.0030, .019, .0026), (side * .0135, -.0550 - i * .0025, -.040 - i * .0092), black, .0007, 12)
    strip([(.036, -.0175), (.034, -.034), (.021, -.0445), (-.006, -.0460), (-.024, -.0400), (-.034, -.0290)], .0048, .0014, black)
    strip([(-.002, -.017), (.0005, -.027), (-.0025, -.0345), (.0025, -.0405)], .0032, .0019, bare, taper=.6)
    plate(smooth([(-.084, .006), (-.088, .022), (-.0955, .0335), (-.1040, .0330), (-.1020, .0220), (-.0950, .006)], 4), .0034, bare, .0007)
    plate([(.082, .029), (.082, .0400), (.076, .0400), (.071, .029)], .0016, steel, .0005); plate([(-.070, .029), (-.071, .0385), (-.081, .0385), (-.083, .029)], .0060, steel, .0008)
    for y in (.050, -.006): screw(y, -.006, -.0119, .0023, bare)
    box((.0026, .022, .0050), (-.0124, -.030, -.0010), bare, .0010)

def gear_axe():
    iron = BARE(); steel = STEEL(); bolt = BARE()
    cast = material('cast', (.085, .078, .070), (.13, .115, .098), .6, (.45, .7), (.44, .42, .39), 1.0, scratches=.5, rust=1.0, bump=.5)
    edge = material('edge', (.24, .24, .235), (.37, .36, .345), .75, (.28, .5), (.65, .64, .62), .8, scratches=.9, rust=.45, blood=(.20, .40))
    weld = material('weld', (.10, .095, .10), (.20, .17, .14), .7, (.35, .55), rust=.4, bump=.7); leather = material('leather', (.085, .045, .025), (.05, .027, .016), 0, (.6, .85), (.2, .125, .075), .7, bump=.7)
    cy, cz = .372, -.004; teeth = 14
    def on(r, a): return (cy + r * math.cos(a), cz + r * math.sin(a))
    # the gear: worn teeth (two are broken), a thin middle with round holes, a thick hub
    line = []
    for i in range(teeth):
        a = 2 * math.pi * (i + .5) / teeth; top = .0905 if i not in (1, 5) else .0825
        for r, d in ((.0755, -.150), (.0770, -.120), (top, -.068), (top, .068), (.0770, .120), (.0755, .150)): line.append(on(r, a + d))
    gear = plate(line, .0125, cast, .0012, 2)
    for side in (-1, 1):
        x0, x1 = sorted((side * .0065, side * .03))
        ring = turned([(x0, .0640), (x1, .0640)], cast, (0, cy, cz), 48, axis='X'); cut(ring, turned([(-.05, .0270), (.05, .0270)], cast, (0, cy, cz), 32, axis='X')); cut(gear, ring)
    cut(gear, *[turned([(-.03, .0112), (.03, .0112)], cast, (0, *on(.0455, 2 * math.pi * (i + .5) / 6)), 24, axis='X') for i in range(6)])
    # the blade: a ground half moon welded over the teeth on the cutting side
    rings = []; n = 44; half = 1.02
    for i in range(n + 1):
        t = 2 * i / n - 1; a = -math.pi / 2 + half * t; out = .0935 + .0330 * (1 - abs(t) ** 2.4)
        if i in (13, 29, 30): out -= .0028
        row = [(.0785, .0052), (.0785 + (out - .0785) * .45, .0050), (out, .00015)]
        rings.append([(x, *on(r, a)) for r, x in row] + [(-x, *on(r, a)) for r, x in reversed(row)])
    loft(rings, edge)
    for side in (-1, 1):
        for i in range(31):
            a = -math.pi / 2 + .98 * (i / 15 - 1); blob = turned([(-.0036, .0012), (-.0018, .0034), (.0010, .0037), (.0034, .0016)], weld, (0, 0, 0), 9, axis='X'); blob.location = (side * .0080, *on(.0790 + .0009 * math.sin(i * 2.3), a))
    # two flat bars hold it, bolted right through the hub and the pipe
    for side in (-1, 1):
        plate([(.205, -.0125), (.205, .0125), (.385, .0165), (.397, .009), (.401, -.004), (.397, -.017), (.385, -.0245)], .0026, steel, .0010, 2, side * .0176)
        for y, z, r in ((cy, cz, .0115), (.222, 0, .0068), (.262, 0, .0068)):
            turned([(min(side * .0200, side * .0216), r * 1.32), (max(side * .0200, side * .0216), r * 1.32)], bolt, (0, y, z), 28, axis='X')
            x0, x1 = sorted((side * .0214, side * (.0214 + r * .75))); turned([(x0, r), (x1, r)], bolt, (0, y, z), 6, axis='X', bevel=.0008)
    turned([(-.0150, .0200), (.0150, .0200)], cast, (0, cy, cz), 32, axis='X', bevel=.0008)
    shaft = turned([(-.240, .0150), (.276, .0150)], iron, sides=36); cut(shaft, turned([(-.26, .0112), (-.20, .0112)], iron, sides=24), turned([(.24, .0112), (.30, .0112)], iron, sides=24))
    turned([(-.252, .0130), (-.249, .0198), (-.226, .0198), (-.222, .0165)], steel, sides=32, bevel=.001)
    for y in (.196, .060): turned([(y - .006, .0178), (y + .006, .0178)], steel, sides=32, bevel=.001)
    tape(-.216, -.030, .0172, leather, 11, .02)
    strip([(-.034, -.016), (-.040, -.032), (-.032, -.047), (-.039, -.064), (-.034, -.078)], .0036, .0009, leather, .003); strip([(-.040, -.016), (-.052, -.030), (-.055, -.049)], .0034, .0009, leather, -.003)

def reinforced_pipe():
    iron = BARE(blood=(.16, .36)); steel = STEEL(); bolt = BARE(); grip = BLACK(scale=170)
    fitting = material('fitting', (.10, .095, .09), (.15, .135, .12), .6, (.42, .66), (.45, .43, .40), 1.0, scratches=.5, rust=.9, bump=.4, blood=(.24, .40))
    duct = material('duct', (.27, .275, .285), (.20, .205, .21), .25, (.42, .6), (.10, .10, .10), .5, scale=150, bump=.5, blood=(.12, .36))
    def threads(y, n): return [(y + i * .0022, .0158 if i % 2 else .0142) for i in range(n)]
    pipe = turned([(-.212, .0155), (.276, .0155)] + threads(.278, 12), iron, sides=36)
    cut(pipe, turned([(-.23, .0115), (-.18, .0115)], iron, sides=24))
    cut(turned([(-.222, .0198), (-.220, .0205), (-.186, .0205), (-.184, .0198)], steel, sides=8, bevel=.0012), turned([(-.24, .0125), (-.204, .0125)], steel, sides=24))
    # the heavy end: a T fitting, with a plug in one side and a broken bit of pipe in the other
    def up(profile, mat, sides=32, **k):
        o = turned(profile, mat, (0, 0, 0), sides, **k); o.rotation_euler = (math.pi / 2, 0, 0); o.location = (0, .342, 0); return o
    turned([(.292, .0215), (.294, .0232), (.308, .0232), (.311, .0205), (.342, .0205)], fitting, sides=36)
    tee = up([(-.0420, .0215), (-.0400, .0234), (-.0270, .0234), (-.0240, .0207), (.0240, .0207), (.0270, .0234), (.0400, .0234), (.0420, .0215)], fitting, 36)
    cut(tee, up([(-.050, .0160), (-.030, .0160)], fitting, 24))
    up([(.0410, .0165), (.0450, .0165)], bolt, 28); up([(.0440, .0125), (.0560, .0118)], bolt, 4, bevel=.001)
    stub = up([(-.0700, .0146), (-.0350, .0155)], iron, 32); bite = box((.05, .030, .016), (.004, .351, -.0725), iron, 0, 24)
    cut(stub, up([(-.080, .0112), (-.045, .0112)], iron, 24), bite)
    # bolts through the pipe, with nuts on
    for y, flip in ((.246, 1), (.212, -1)):
        turned([(-.0285, .0038), (.0285, .0038)], bolt, (0, y, 0), 14, axis='X')
        x0, x1 = sorted((flip * .0155, flip * .0215)); turned([(x0, .0078), (x1, .0078)], bolt, (0, y, 0), 6, axis='X', bevel=.0007)
        x0, x1 = sorted((-flip * .0155, -flip * .0200)); turned([(x0, .0072), (x1, .0072)], bolt, (0, y, 0), 6, axis='X', bevel=.0007)
    tape(.262, .290, .0178, duct, 3, .03); tape(.110, .196, .0176, duct, 6, .03)
    wrap = tape(-.0200, .0190, .0216, duct, 3, .015); wrap.rotation_euler = (math.pi / 2, 0, 0); wrap.location = (0, .342, 0)
    tape(-.176, -.03, .0186, grip, 9, .012)

def steel_door():
    """The station's big iron door. Made ten times too small (the looks above are made for small things): the game shows it at 10x.
    It stands on z 0 and its hinges are at y 0."""
    W, H = .2, .3
    paint = material('paint', (.120, .135, .118), (.165, .178, .150), .05, (.42, .66), (.16, .12, .09), 1.0, scale=60, bump=.10, scratches=.35, rust=.50)
    frame = material('frame', (.085, .096, .086), (.115, .124, .108), .05, (.45, .68), (.17, .125, .09), 1.0, scale=60, bump=.10, scratches=.35, rust=.60)
    kick = material('kick', (.15, .145, .135), (.23, .22, .20), .65, (.36, .6), (.4, .38, .35), .7, scale=60, scratches=1.0, rust=.9); iron = STEEL(); bare = BARE()
    glass = material('glass', (.012, .016, .015), (.03, .035, .03), .1, (.10, .32)); red = material('red', (.20, .022, .014), (.13, .015, .011), .1, (.4, .6), (.35, .33, .3), 1.0, rust=.5)
    window = (.072, .128, .186, .212)
    def rect(y0, y1, z0, z1): return [(y0, z0), (y1, z0), (y1, z1), (y0, z1)]
    sheet = plate(rect(.001, W - .001, .001, H - .001), .0040, paint, .0004)
    cut(sheet, box((.03, window[1] - window[0], window[3] - window[2]), (0, (window[0] + window[1]) / 2, (window[2] + window[3]) / 2), paint, 0))
    plate(rect(window[0] - .002, window[1] + .002, window[2] - .002, window[3] + .002), .0009, glass, 0)
    for side in (-1, 1):
        x = side * .0045
        # the frame round the edge, a bar across, and two slanted bars below it, like a ship's door
        for r in (rect(0, .016, 0, H), rect(W - .016, W, 0, H), rect(.0158, W - .0158, H - .016, H), rect(.0158, W - .0158, .150, .166), rect(.0158, W - .0158, .041, .050)): plate(r, .0015, frame, .0006, 2, x)
        for a, b in (((.016, .052), (.092, .149)), ((W - .016, .052), (.108, .149))):
            d = Vector(b) - Vector(a); n = Vector((-d.y, d.x)).normalized() * .0045; plate([tuple(Vector(a) - n), tuple(Vector(b) - n), tuple(Vector(b) + n), tuple(Vector(a) + n)], .0011, frame, .0005, 2, side * .0042)
        plate(rect(.0165, W - .0165, .003, .040), .0008, kick, .0004, 1, side * .0046)
        # the little window: its own frame, and bars over the glass
        y0, y1, z0, z1 = window
        for r in (rect(y0 - .006, y1 + .006, z1, z1 + .006), rect(y0 - .006, y1 + .006, z0 - .006, z0), rect(y0 - .006, y0, z0, z1), rect(y1, y1 + .006, z0, z1)): plate(r, .0013, iron, .0005, 2, side * .0046)
        for i in range(4):
            y = y0 + (y1 - y0) * (i + .5) / 4; bar = turned([(z0 - .002, .0012), (z1 + .002, .0012)], bare, (0, 0, 0), 8); bar.rotation_euler = (math.pi / 2, 0, 0); bar.location = (side * .0030, y, 0)
        # rivets all the way round
        spots = [(y, z) for y in (.008, W - .008) for z in [.010 + i * .0187 for i in range(16)]] + [(y, z) for z in (H - .008, .158) for y in [.0265 + i * .0184 for i in range(9)]]
        spots += [(y, z) for z in (.007, .036) for y in (.021, .060, .100, .140, .179)]
        for y, z in spots:
            a, b = side * .0052, side * .0068; prof = [(min(a, b), .0021 if a < b else .0009), (side * .0063, .0017), (max(a, b), .0009 if a < b else .0021)]; turned(prof, frame, (0, y, z), 8, axis='X')
        # a turning wheel, and a pull handle under it
        cy, cz = .1755, .118
        plate([(cy + .0125 * math.cos(a), cz + .0125 * math.sin(a)) for a in [math.tau * i / 20 for i in range(20)]], .0016, iron, .0005, 2, side * .0062)
        x0, x1 = sorted((side * .006, side * .0155)); turned([(x0, .0030), (x1, .0030)], bare, (0, cy, cz), 14, axis='X')
        rings = [[(side * .0140 + .0015 * math.cos(b), cy + (.0165 + .0015 * math.sin(b)) * math.cos(a), cz + (.0165 + .0015 * math.sin(b)) * math.sin(a)) for b in [math.tau * j / 8 for j in range(8)]] for a in [math.tau * i / 32 for i in range(33)]]
        loft(rings, red)
        for i in range(3):
            a = math.pi * i / 3 + .3; c, s_ = math.cos(a), math.sin(a); plate([(cy + c * .0165 - s_ * .0013, cz + s_ * .0165 + c * .0013), (cy - c * .0165 - s_ * .0013, cz - s_ * .0165 + c * .0013), (cy - c * .0165 + s_ * .0013, cz - s_ * .0165 - c * .0013), (cy + c * .0165 + s_ * .0013, cz + s_ * .0165 - c * .0013)], .0009, red, .0004, 1, side * .0140)
    # hinges on the edge it turns on
    for z in (.045, .150, .255):
        for side in (-1, 1): plate([(.000, z - .006), (.040, z - .0035), (.044, z), (.040, z + .0035), (.000, z + .006)], .0009, iron, .0004, 1, side * .0068)
        knuckle = turned([(z - .009, .0034), (z + .009, .0034)], bare, (0, 0, 0), 14); knuckle.rotation_euler = (math.pi / 2, 0, 0); knuckle.location = (0, -.0005, 0)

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
