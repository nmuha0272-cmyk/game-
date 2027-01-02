"""Deepwell's own machines and furniture, made in Blender: the boiler, lockers, barrels, crates, levers, valves, fuse boxes, keypads, and the armory's things.
Run:  python tools/blender/make_station.py <name> <out folder>      (needs: pip install bpy)
It uses the shapes and the worn looks of make_weapons.py. Everything is made ten times too small (those looks are made for
small things): the game shows it at 10x. The front looks along +x, y goes to the right, z is up."""
import os, sys
_tool = open(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'make_weapons.py')).read()
_start, _rest = _tool.split('globals()[NAME]()\n')
exec(compile(_start, 'make_weapons.py', 'exec'), globals())
SIZE = {'boiler': 2048, 'keypad_key': 256, 'lever_arm': 512, 'valve_wheel': 512}.get(NAME, 1024)
pi, cos, sin = math.pi, math.cos, math.sin

def rect(y0, y1, z0, z1): return [(y0, z0), (y1, z0), (y1, z1), (y0, z1)]
def disc(y, z, r, n=24): return [(y + r * cos(math.tau * i / n), z + r * sin(math.tau * i / n)) for i in range(n)]
def up(profile, mat, x=0.0, y=0.0, sides=32, bevel=0.0, **k):
    """A round thing that stands: profile = [(height, radius), ...]."""
    o = turned(profile, mat, (0, 0, 0), sides, bevel=bevel, **k); o.rotation_euler = (pi / 2, 0, 0); o.location = (x, y, 0); return o
def knob(at, n, r, mat, tall=.55, sides=8):
    """A rivet or a bolt head at a point, looking along n."""
    n = Vector(n).normalized(); a = n.orthogonal().normalized(); b = n.cross(a); at = Vector(at)
    return loft([[at + n * (h * r) + (a * cos(math.tau * i / sides) + b * sin(math.tau * i / sides)) * (r * k) for i in range(sides)] for h, k in ((-.5, 1), (tall * .5, .95), (tall * .85, .7), (tall, .3))], mat)
def tube(points, r, mat, sides=14, n=7):
    """A pipe along a soft curve."""
    pts = []; c = len(points)
    P = [Vector(p) for p in points]
    for i in range(c - 1):
        p = [P[min(max(i + k, 0), c - 1)] for k in (-1, 0, 1, 2)]
        for j in range(n):
            t = j / n; pts.append(.5 * ((2 * p[1]) + (p[2] - p[0]) * t + (2 * p[0] - 5 * p[1] + 4 * p[2] - p[3]) * t * t + (3 * p[1] - p[0] - 3 * p[2] + p[3]) * t ** 3))
    pts.append(P[-1]); rings = []; side = None
    for i, p in enumerate(pts):
        d = (pts[min(i + 1, len(pts) - 1)] - pts[max(i - 1, 0)]).normalized()
        side = d.orthogonal().normalized() if side is None else (side - d * side.dot(d)).normalized()
        b = d.cross(side); rings.append([p + (side * cos(math.tau * k / sides) + b * sin(math.tau * k / sides)) * r for k in range(sides)])
    return loft(rings, mat)
def wheel(x, y, z, r, mat, thick=.0017, spokes=5):
    """A hand wheel that looks along x."""
    loft([[(x + thick * cos(b), y + (r + thick * sin(b)) * cos(a), z + (r + thick * sin(b)) * sin(a)) for b in [math.tau * j / 8 for j in range(8)]] for a in [math.tau * i / 36 for i in range(37)]], mat)
    for i in range(spokes):
        a = math.tau * i / spokes + .3; tube([(x - .002, y, z), (x - .0012, y + cos(a) * r * .5, z + sin(a) * r * .5), (x, y + cos(a) * r, z + sin(a) * r)], thick * .75, mat, 8, 3)
    turned([(x - .0045, r * .20), (x + .0008, r * .24), (x + .0022, r * .16)], mat, (0, y, z), 14, axis='X')

def paint(name, a, b, **k):
    o = dict(scale=60, bump=.10, scratches=.2, rust=.7); o.update(k); return material(name, a, b, .05, (.42, .68), (.17, .125, .09), 1.0, **o)
IRON = lambda **k: material('iron', (.040, .037, .035), (.075, .068, .062), .55, (.5, .78), (.24, .21, .18), .9, scale=45, bump=.35, scratches=.3, **{'rust': .95, **k})
BRASS = lambda: material('brass', (.30, .19, .065), (.42, .29, .11), .85, (.28, .5), (.62, .47, .22), .7, scratches=.5, rust=.25)
RED = lambda: material('red', (.22, .022, .014), (.13, .014, .010), .1, (.4, .62), (.35, .33, .3), 1.0, rust=.55)
DARK = lambda: material('dark', (.006, .006, .006), (.013, .012, .011), .0, (.7, .95))

def boiler():
    iron = IRON(); shell = material('shell', (.062, .052, .045), (.115, .088, .070), .45, (.48, .8), (.25, .19, .14), 1.0, scale=34, bump=.30, scratches=.35, rust=1.0)
    door = material('door', (.030, .029, .029), (.058, .054, .050), .6, (.42, .7), (.27, .24, .21), 1.0, scale=50, bump=.35, scratches=.5, rust=.7)
    brass = BRASS(); red = RED(); face = material('face', (.55, .52, .42), (.40, .36, .26), 0, (.35, .6)); dark = DARK(); steel = BARE()
    R = .112
    up([(0, .1185), (.014, .1185), (.0165, .116), (.0165, .1)], iron, sides=48, bevel=.0008)
    up([(.012, R - .001), (.020, R), (.228, R), (.240, R - .003), (.254, .100), (.266, .078), (.275, .048), (.279, .022)], shell, sides=64)
    for z in (.030, .088, .150, .222):
        up([(z - .0062, R - .001), (z - .0055, R + .0022), (z + .0055, R + .0022), (z + .0062, R - .001)], iron, sides=64)
        for i in range(40):
            a = math.tau * (i + .5) / 40; c, s = cos(a), sin(a)
            if c > .88 and z < .14: continue
            knob(((R + .0022) * c, (R + .0022) * s, z), (c, s, 0), .0021, iron)
    for a in (1.25, -1.25, 2.6):  # where the sheets lap over each other
        c, s = cos(a), sin(a); q = box((.0026, .011, .205), (0, 0, 0), iron, .0006); q.rotation_euler = (0, 0, a); q.location = (R * c, R * s, .126)
        for i in range(13):
            for d in (-.003, .003): knob((R * c + .0014 * c - d * s, R * s + .0014 * s + d * c, .040 + i * .0142), (c, s, 0), .0013, iron)
    # the collar and the chimney's foot on the top
    up([(.268, .034), (.278, .034), (.280, .032), (.282, .0235), (.296, .0235), (.297, .029), (.301, .029), (.302, .021)], iron, sides=32)
    for i in range(10): a = math.tau * i / 10; knob((.0262 * cos(a), .0262 * sin(a), .301), (0, 0, 1), .0019, iron, .9, 6)
    # the furnace: a heavy front with an arched door
    box((.056, .100, .112), (.101, 0, .073), iron, .0022); FX = .129
    plate(rect(-.053, .053, .122, .131), .006, iron, .0015, 2, .1255)
    arch = [(-.036, .050), (.036, .050), (.036, .082)] + [(.036 * cos(a), .082 + .022 * sin(a)) for a in [pi * i / 14 for i in range(1, 14)]] + [(-.036, .082)]
    grow = lambda k: [(y * (1 + k / .036), .050 + (z - .050) * (1 + k / .054) - (k if z < .0501 else 0)) for y, z in arch]
    frame = plate(grow(.0065), .0026, iron, .0009, 2, FX + .002); cut(frame, plate(grow(.0006), .02, iron, 0, 1, FX))
    leaf = plate(arch, .0024, door, .0008, 2, FX + .0042)
    cut(leaf, *[box((.03, .046 - abs(i - 1.5) * .003, .0036), (FX, 0, .0665 + i * .0085), door, 0) for i in range(4)])
    plate(arch, .0004, dark, 0, 1, FX + .0002)
    for z in (.0575, .1005 - .004):  # long hinges
        plate([(-.041, z - .0028), (.016, z - .0019), (.019, z), (.016, z + .0019), (-.041, z + .0028)], .0011, iron, .0005, 1, FX + .0074)
        up([(z - .006, .0030), (z + .006, .0030)], steel, FX + .0052, -.0415, 12)
        for y in (-.032, -.018, -.004, .010): knob((FX + .0085, y, z), (1, 0, 0), .0013, steel)
    tube([(FX + .006, .027, .078), (FX + .013, .0275, .0785), (FX + .0145, .030, .084), (FX + .0145, .030, .094)], .0017, steel, 10); knob((FX + .006, .027, .078), (1, 0, 0), .0042, iron)
    for y, z in [(s * .0395, .053 + i * .0115) for s in (-1, 1) for i in range(4)]: knob((FX + .0046, y * 1.0, z), (1, 0, 0), .0013, iron)
    # the ash door under it
    plate(rect(-.030, .030, .0215, .0415), .0022, door, .0008, 2, FX + .0018); tube([(FX + .003, -.011, .0315), (FX + .0095, -.009, .0315), (FX + .0095, .009, .0315), (FX + .003, .011, .0315)], .0012, steel, 8)
    for y in (-.026, .026):
        for z in (.025, .038): knob((FX + .004, y, z), (1, 0, 0), .0013, iron)
    plate(rect(-.021, .021, .1095, .1195), .0008, brass, .0004, 1, FX + .0008)  # the number plate
    for y in (-.047, .047):
        for z in (.022, .046, .070, .094, .118): knob((FX, y, z), (1, 0, 0), .0019, iron)
    # a hatch to look inside, with bolts round it
    turned([(.100, .0250), (.1145, .0250), (.1155, .0238), (.1155, .0195), (.1180, .0185), (.1205, .012), (.1212, .004)], iron, (0, 0, .182), 32, axis='X')
    for i in range(10): a = math.tau * i / 10; knob((.1155, .0217 * cos(a), .182 + .0217 * sin(a)), (1, 0, 0), .0019, steel, .9, 6)
    # the pressure gauge on a bent pipe, a smaller one, and a glass that shows the water
    for y, z, r in ((-.046, .196, .0150), (-.050, .164, .0092)):
        sx = math.sqrt(R * R - y * y); tube([(sx - .002, y, z - r), (sx + .008, y, z - r), (sx + .010, y, z - r * .4), (sx + .010, y, z)], .0016, brass, 10)
        turned([(sx + .007, r * .8), (sx + .008, r), (sx + .0135, r), (sx + .0145, r * .93), (sx + .0145, r * .86), (sx + .0128, r * .85)], brass, (0, y, z), 30, axis='X'); turned([(sx + .0125, r * .87), (sx + .0131, r * .87)], face, (0, y, z), 30, axis='X')
        for i in range(11):
            a = -.7 + i * (pi + 1.4) / 10; d = Vector((cos(a), sin(a))); n = Vector((-d.y, d.x)) * r * (.035 if i % 5 else .06); p0, p1 = d * r * .62, d * r * .79
            plate([tuple(Vector((y, z)) + v) for v in (p0 - n, p1 - n, p1 + n, p0 + n)], .0002, red if i < 3 else dark, 0, 1, sx + .0132)
        a = .1; d = Vector((cos(a), sin(a))) * r * .7; n = Vector((-d.y, d.x)).normalized() * r * .05; plate([tuple(Vector((y, z)) + v) for v in (-n - d * .2, d, n - d * .2)], .0003, red, 0, 1, sx + .0137); knob((sx + .0135, y, z), (1, 0, 0), r * .11, brass)
    y = .051; sx = math.sqrt(R * R - y * y) + .009
    for z in (.160, .206): tube([(sx - .012, y, z), (sx, y, z)], .0022, brass, 10, 2); knob((sx, y, z), (1, 0, 0), .0042, brass, 1.0, 6); wheel(sx + .008, y, z, .0052, red, .0009, 4)
    up([(.160, .0019), (.206, .0019)], material('tube', (.05, .07, .05), (.16, .15, .10), 0, (.06, .2)), sx, y, 12)
    for k in (-.0045, .0045): up([(.160, .0008), (.206, .0008)], brass, sx, y + k, 8)
    # the steam pipe: out of its side, through a valve, up into the ceiling
    for s in (-1,):
        turned([(-.016, .018), (-.012, .018)], iron, (0, 0, 0), 4) if False else None
        loft([[(.016 * cos(math.tau * i / 20), s * yy, .205 + .016 * sin(math.tau * i / 20)) for i in range(20)] for yy in (.108, .1165)], iron)
        for i in range(8): a = math.tau * i / 8; knob((.0128 * cos(a), s * .1165, .205 + .0128 * sin(a)), (0, s, 0), .0017, steel, .9, 6)
        tube([(0, s * .112, .205), (0, s * .135, .205), (0, s * .1465, .2165), (0, s * .1465, .240), (0, s * .1465, .325), (0, s * .1465, .402)], .0088, shell, 18)
        for z in (.246, .276): up([(z - .0025, .0088), (z - .0025, .0140), (z + .0025, .0140), (z + .0025, .0088)], iron, 0, s * .1465, 20)
        up([(.250, .0095), (.256, .0125), (.266, .0125), (.272, .0095)], iron, 0, s * .1465, 20); tube([(0, s * .1465, .261), (.022, s * .1465, .261)], .0032, steel, 10, 2); wheel(.0235, s * .1465, .261, .0150, red, .0016, 5)
    tube([(.06, .088, .030), (.07, .118, .030), (.07, .128, .022), (.07, .130, .0)], .0045, shell, 12)  # the drain

def drum():
    """An old oil barrel."""
    c = paint('drum', (.055, .075, .085), (.085, .105, .105), rust=1.0, scratches=.22); dark = IRON(); r = .0315; prof = [(.0, r), (.0008, r + .0012), (.0022, r + .0012), (.0032, r)]
    for z in (.0300, .0600): prof += [(z - .0026, r), (z - .0010, r + .0013), (z + .0010, r + .0013), (z + .0026, r)]
    for z in (.0110, .0165, .0745, .0800): prof += [(z - .0014, r), (z, r + .0005), (z + .0014, r)]
    prof = sorted(prof) + [(.0868, r), (.0878, r + .0012), (.0892, r + .0012), (.0898, r + .0004), (.0892, r - .0012), (.0868, r - .0016)]
    o = up(prof, c, sides=48); dents = [(1.1, .047, .0055), (3.6, .020, .0045), (5.0, .070, .0050), (2.4, .072, .0035)]
    for v in o.data.vertices:  # (still lying down here: along y)
        a = math.atan2(v.co.z, v.co.x) % math.tau; R = math.hypot(v.co.x, v.co.z)
        if R < .02: continue
        k = sum(d * math.exp(-((min(abs(a - w), math.tau - abs(a - w)) * .032) ** 2 + (v.co.y - h) ** 2) / .00011) for w, h, d in dents); v.co.x *= 1 - k / R * .7; v.co.z *= 1 - k / R * .7
    up([(.0872, .0054), (.0892, .0054), (.0896, .0046), (.0896, .0020)], dark, .017, .006, 18); up([(.0872, .0028), (.0886, .0028)], dark, -.019, -.004, 12)

def crate():
    """A wooden box of planks, 1 m wide (the game makes it smaller)."""
    W = lambda way: material('wood%s' % way, (.150, .098, .052), (.215, .150, .085), 0, (.68, .92), (.28, .20, .125), .6, grain=(.055, .033, .016), bump=.5, scale=45, upright=way)
    E = lambda way: material('edge%s' % way, (.115, .072, .037), (.170, .114, .062), 0, (.66, .9), (.25, .175, .105), .7, grain=(.045, .026, .012), bump=.5, scale=45, upright=way)
    wood, lid, tall, along, across = W(True), W(False), E(True), E(False), E('X'); nail = IRON(); rnd = random.Random(5)
    def turn(o, rot): o.rotation_euler = rot; return o
    sides = [(0, 0, a) for a in (0, pi / 2, pi, -pi / 2)] + [(0, -pi / 2, 0), (0, pi / 2, 0)]
    for k, rot in enumerate(sides):
        m = Matrix.Identity(3) if k == 0 else __import__('mathutils').Euler(rot).to_matrix()
        for i in range(6):
            w = .0955 / 6; y = -.0478 + w * (i + .5); turn(box((.0030, w - .0009, .0950), (.0455 + rnd.uniform(-.0005, .0005), y, rnd.uniform(-.0006, .0006)), wood if k < 4 else lid, .0007), rot)
        for s in (-1, 1):
            turn(box((.0035, .1000, .0120), (.0485, 0, s * .0440), across if k in (1, 3) else along, .0009), rot)
            turn(box((.0034, .0120, .0758), (.0485, s * .0440, 0), tall if k < 4 else across, .0009), rot)
            for i in range(6):
                knob(m @ Vector((.0502, -.040 + i * .016, s * .044)), m @ Vector((1, 0, 0)), .0009, nail, .3)
        if k < 4:
            d = Vector((.0760, .0760)).normalized(); q = Vector((-d.y, d.x)) * .0055; a, b = Vector((-.0375, -.0375)), Vector((.0375, .0375))
            turn(plate([tuple(a - q), tuple(b - q), tuple(b + q), tuple(a + q)], .0016, tall, .0008, 2, .0482), rot)
    box((.088, .088, .088), (0, 0, 0), DARK(), 0)

def locker():
    """Two narrow doors with slits you can look out of: it's hollow, people hide in it."""
    c = paint('locker', (.105, .135, .125), (.150, .180, .160), rust=.85, scratches=.25); inside = paint('inside', (.070, .085, .078), (.095, .110, .100), rust=.6); iron = STEEL(); dark = DARK(); card = material('card', (.42, .38, .28), (.55, .50, .38), 0, (.8, .95))
    W, D, H = .045, .035, .215
    for s in (-1, 1):
        box((.0685, .0016, H - .008), (-.0008, s * (W - .0008), H / 2 + .004), c, .0004)
    box((.0016, .0890, H - .008), (-D + .0008, 0, H / 2 + .004), c, .0004); box((.0700, .0900, .0022), (0, 0, H - .0011), c, .0006); box((.0690, .0890, .0020), (0, 0, .0090), c, .0004)
    box((.0016, .0880, .0080), (D - .0035, 0, .0040), iron, .0004)
    for a in (-1, 1):
        for b in (-1, 1): box((.006, .006, .008), (a * .030, b * .040, .004), iron, .0006)
    for s in (-1, 1):
        y0, y1 = sorted((s * .0006, s * .0443)); leaf = plate(rect(y0, y1, .0102, H - .0030), .0011, c, .0005, 2, D - .0011); mid = (y0 + y1) / 2
        cut(leaf, *[box((.02, .0290, .0042), (D, mid, z), c, 0) for z in (.1490, .1560, .1630, .1700)])
        for z in (.1490, .1560, .1630, .1700):  # a little hood over each slit
            loft([[(D - .0004, y, z + .0030), (D + .0016, y, z + .0012), (D + .0012, y, z + .0008), (D - .0004, y, z + .0022)] for y in (mid - .0150, mid + .0150)], c)
        for z in (.0220, .0290, .0360): loft([[(D - .0004, y, z + .0028), (D + .0017, y, z + .0004), (D - .0004, y, z)] for y in (mid - .0150, mid + .0150)], c)
        # a pressed edge, the number card, the hinges
        for r in (rect(y0 + .0030, y1 - .0030, .1845, .1856), rect(y0 + .0030, y1 - .0030, .0445, .0456), rect(y0 + .0030, y0 + .0041, .0445, .1400), rect(y1 - .0041, y1 - .0030, .0445, .1400), rect(y0 + .0030, y1 - .0030, .1395, .1406)): plate(r, .0006, c, .0004, 2, D + .0002)
        plate(rect(mid - .0085, mid + .0085, .1905, .1985), .0007, iron, .0003, 1, D + .0004); plate(rect(mid - .0070, mid + .0070, .1918, .1972), .0003, card, 0, 1, D + .0010)
        for z in (.030, .108, .186): up([(z - .006, .0014), (z + .006, .0014)], iron, D - .0004, s * .0446, 10)
        # the handle
        plate([(s * .0052 + y, z) for y, z in ((-.0028, .0980), (.0028, .0980), (.0028, .1180), (-.0028, .1180))], .0008, iron, .0005, 2, D + .0006); tube([(D, s * .0052, .1010), (D + .0052, s * .0052, .1025), (D + .0052, s * .0052, .1135), (D, s * .0052, .1150)], .0011, iron, 8)
    o = box((.0007, .0850, .1980), (-D + .0021, 0, .1090), inside, 0); box((.0600, .0850, .0010), (0, 0, .1880), inside, 0)

def lever_box():
    """The iron box behind a big lever. Middle at 0; the lever turns at (.006, 0, -.010)."""
    c = paint('box', (.110, .118, .105), (.155, .160, .138), rust=.8, scratches=.25); iron = IRON(); steel = BARE(); red = RED(); yellow = paint('yellow', (.40, .25, .035), (.30, .18, .030), rust=.5)
    plate(rect(-.0125, .0125, -.0200, .0200), .0010, iron, .0006, 2, .0010); body = plate(rect(-.0105, .0105, -.0170, .0125), .0020, c, .0011, 3, .0036); cut(body, plate(rect(-.0021, .0021, -.0150, .0095), .01, c, 0, 1, .004)); plate(rect(-.0030, .0030, -.0160, .0105), .0004, DARK(), 0, 1, .0018)
    for s in (-1, 1):
        plate([(s * .0030, -.0155), (s * .0042, -.0155), (s * .0042, .0100), (s * .0030, .0100)][::s], .0006, steel, .0003, 1, .0058); plate(disc(s * .0062, -.0100, .0032, 18), .0016, iron, .0005, 2, .0060)
        for z in (-.0185, .0185): knob((.0020, s * .0108, z), (1, 0, 0), .0009, steel, .8, 6)
    for i in range(5): plate([(-.0100 + i * .0042, -.0168), (-.0080 + i * .0042, -.0168), (-.0066 + i * .0042, -.0138), (-.0086 + i * .0042, -.0138)], .0003, yellow, 0, 1, .0056) if i not in (1, 2) else None
    turned([(.0015, .0042), (.0048, .0042), (.0055, .0036)], iron, (0, 0, .0170), 20, axis='X')  # the lamp sits here
    tube([(.0045, .0070, .0120), (.0045, .0070, .0230), (.0040, .0070, .0400)], .0013, iron, 10, 3); up([(.0125, .0021), (.0145, .0021)], steel, .0045, .0070, 6)
def lever_arm():
    """Stands up from the point it turns on."""
    iron = BARE(); red = RED(); black = BLACK()
    for s in (-1, 1): plate([(s * .0024 - .0006, -.002), (s * .0024 + .0006, -.002), (s * .0014 + .0006, .0200), (s * .0014 - .0006, .0200)], .0011, iron, .0004)
    o = turned([(-.0072, .0019), (.0072, .0019)], iron, (0, 0, 0), 14); up([(.0185, .0014), (.0200, .0022), (.0212, .0022), (.0220, .0018), (.0300, .0021), (.0325, .0023), (.0338, .0016), (.0341, .0005)], red, sides=18)

def valve_base():
    """A pipe on the wall with a valve: the wheel turns in front of it (.0155, 0, 0)."""
    shell = paint('pipe', (.19, .125, .045), (.13, .085, .040), rust=1.0); iron = IRON(); steel = BARE()
    plate(rect(-.0135, .0135, -.0185, .0185), .0008, iron, .0006, 2, .0008)
    for y in (-.0112, .0112):
        for z in (-.0160, .0160): knob((.0016, y, z), (1, 0, 0), .0010, steel, .8, 6)
    up([(-.0400, .0042), (.0400, .0042)], shell, .0070, 0, 20)
    for s in (-1, 1):
        up(sorted([(s * .0095, .0042), (s * .0095, .0074), (s * .0120, .0074), (s * .0120, .0042)], key=lambda p: p[0]) if False else [(min(s * .0095, s * .0120), .0074), (max(s * .0095, s * .0120), .0074)], iron, .0070, 0, 20, .0003)
        for i in range(6): a = math.tau * i / 6; knob((.0070 + .0060 * cos(a), .0060 * sin(a), s * .0095), (0, 0, -s), .0009, steel, .9, 6)
        up([(s * .030 - .0011, .0052), (s * .030 + .0011, .0052)], iron, .0070, 0, 16); box((.0070, .0110, .0022), (.0035, 0, s * .030), iron, .0004)
    up([(-.0090, .0050), (-.0060, .0068), (.0060, .0068), (.0090, .0050)], iron, .0070, 0, 20); turned([(.0100, .0052), (.0132, .0048), (.0136, .0030), (.0160, .0020)], iron, (0, 0, 0), 16, axis='X')
def valve_wheel():
    red = RED(); wheel(.0030, 0, 0, .0125, red, .0013, 5); turned([(-.003, .0013), (.006, .0013)], BARE(), (0, 0, 0), 10, axis='X')

def fuse_box():
    """Front at .018. The hole for the fuse is in the middle of it."""
    c = paint('box', (.090, .115, .098), (.125, .150, .125), rust=.9, scratches=.25); iron = IRON(); steel = BARE(); dark = DARK(); brass = BRASS(); yellow = paint('yellow', (.42, .27, .035), (.32, .19, .030), rust=.45)
    body = box((.0165, .0400, .0550), (.00825, 0, 0), c, .0012); lid = plate(rect(-.0188, .0188, -.0263, .0263), .0010, c, .0008, 2, .0172); hole = lambda m: box((.016, .0120, .0200), (.0180, 0, 0), m, 0); cut(lid, hole(c)); cut(body, hole(c))
    for r in (rect(-.0078, -.0060, -.0118, .0118), rect(.0060, .0078, -.0118, .0118), rect(-.0078, .0078, .0100, .0118), rect(-.0078, .0078, -.0118, -.0100)): plate(r, .0011, iron, .0004, 2, .0184)
    box((.0006, .0118, .0198), (.0103, 0, 0), dark, 0)
    for z in (-.0072, .0072): box((.0050, .0052, .0024), (.0130, 0, z), brass, .0004)
    for s in (-1, 1):
        for z in (-.0242, .0242): knob((.0182, s * .0168, z), (1, 0, 0), .0009, steel, .6)
    for z in (-.0170, .0170): up([(z - .0035, .0011), (z + .0035, .0011)], steel, .0172, -.0194, 10)
    plate(rect(.0142, .0166, -.0045, .0045), .0009, iron, .0004, 2, .0186); plate([(-.0155, -.0228), (-.0085, -.0228), (-.0120, -.0168)], .0003, yellow, 0, 1, .0183)
    turned([(.0170, .0040), (.0186, .0040), (.0192, .0034)], iron, (0, .0140, .0200), 18, axis='X')
    for y in (-.0100, .0060): tube([(.0080, y, .0270), (.0080, y, .0400), (.0050, y, .0560)], .0019, iron, 12, 4); up([(.0272, .0030), (.0292, .0030)], steel, .0080, y, 6)
    tube([(.0080, .0000, -.0270), (.0080, .0000, -.0400), (.0050, .0000, -.0560)], .0019, iron, 12, 4); up([(-.0292, .0030), (-.0272, .0030)], steel, .0080, 0, 6)

def keypad():
    """Front at .004. Its keys are their own things; the numbers show on a dark little screen."""
    c = paint('case', (.120, .122, .112), (.165, .165, .145), rust=.55, scratches=.3); iron = IRON(); steel = BARE(); dark = DARK(); glass = material('glass', (.006, .012, .008), (.012, .020, .014), .0, (.08, .25))
    box((.0038, .0360, .0500), (.0019, 0, 0), c, .0012)
    for r in (rect(-.0155, .0155, .0135, .0145), rect(-.0155, .0155, .0236, .0246), rect(-.0155, -.0143, .0135, .0246), rect(.0143, .0155, .0135, .0246)): plate(r, .0009, iron, .0004, 2, .0045)
    plate(rect(-.0144, .0144, .0144, .0237), .0002, glass, 0, 1, .0039)
    loft([[(.0036, y, .0248), (.0082, y, .0243), (.0082, y, .0236), (.0036, y, .0240)] for y in (-.0160, .0160)], iron)
    plate(rect(-.0152, .0152, -.0212, .0128), .0003, dark, .0002, 1, .0038)
    for a in (-1, 1):
        for b in (-.0235, .0125): knob((.0038, a * .0166, b), (1, 0, 0), .0007, steel, .5)
    tube([(.0025, .0100, .0240), (.0025, .0100, .0330), (.0020, .0100, .0480)], .0011, iron, 10, 3)
def keypad_key():
    k = material('key', (.50, .47, .38), (.38, .35, .27), 0, (.45, .7), (.20, .18, .14), .8, scale=120, bump=.15)
    o = loft([[(x, y * q, z * q) for y, z in ((-.00375, -.0030), (.00375, -.0030), (.00375, .0030), (-.00375, .0030))] for x, q in ((-.0010, 1), (.0006, .97), (.0010, .86))], k, .0003)

def ammo_can():
    """A steel ammunition tin: stands on z 0, its long side along y."""
    c = paint('olive', (.062, .070, .034), (.090, .098, .050), rust=.55, scratches=.3); steel = BARE(); iron = IRON(); yellow = material('letters', (.50, .36, .06), (.38, .27, .05), 0, (.7, .9), (.06, .068, .035), 1.0)
    box((.0150, .0285, .0165), (0, 0, .0084), c, .0010); box((.0160, .0296, .0034), (0, 0, .0182), c, .0008); box((.0154, .0289, .0012), (0, 0, .0161), iron, .0003)
    for s in (-1, 1):
        loft([[(s * .0074, y, z) for y, z in rect(-.0115, .0115, .0030, .0135)], [(s * .0079, y * .97, .00825 + (z - .00825) * .95) for y, z in rect(-.0115, .0115, .0030, .0135)]], c)
        for k, w in enumerate((.0030, .0046, .0030, .0022)): plate(rect(-.0085 + k * .0045, -.0085 + k * .0045 + w * .8, .0098, .0116), .0001, yellow, 0, 1, s * .00795)
        plate(rect(-.0085, .0062, .0058, .0080), .0001, yellow, 0, 1, s * .00795)
    tube([(0, -.0085, .0196), (0, -.0080, .0222), (0, 0, .0228), (0, .0080, .0222), (0, .0085, .0196)], .0007, steel, 8)
    for y in (-.0088, .0088): box((.0060, .0022, .0009), (0, y, .0201), iron, .0003)
    box((.0052, .0010, .0095), (0, .0150, .0150), iron, .0003); tube([(-.0020, .0158, .0110), (-.0020, .0170, .0125), (.0020, .0170, .0125), (.0020, .0158, .0110)], .0005, steel, 6)
    up([(.0160, .0008), (.0192, .0008)], steel, .0062, -.0151, 8); up([(.0160, .0008), (.0192, .0008)], steel, -.0062, -.0151, 8)

def bench():
    """A steel work table, 2.2 m long (y), 1 m deep, 0.8 m high, with a shelf and drawers."""
    top = material('top', (.16, .155, .145), (.235, .225, .205), .7, (.35, .62), (.38, .36, .33), .8, scale=45, scratches=.6, rust=.75, bump=.18); leg = paint('leg', (.082, .098, .088), (.118, .132, .114), rust=.8); steel = BARE(); iron = IRON()
    box((.1000, .2200, .0040), (0, 0, .0780), top, .0009); box((.0960, .2150, .0050), (0, 0, .0738), leg, .0006)
    for a in (-1, 1):
        for b in (-1, 1): box((.0055, .0055, .0740), (a * .0440, b * .1030, .0370), leg, .0007); box((.0090, .0090, .0012), (a * .0440, b * .1030, .0006), iron, .0003)
        box((.0030, .2010, .0035), (a * .0440, 0, .0190), leg, .0005); box((.0850, .0030, .0035), (0, a * .1030, .0190), leg, .0005)
    box((.0900, .2020, .0016), (0, 0, .0210), top, .0004)
    for k in (-1, 0, 1):
        box((.0030, .0560, .0140), (.0462, k * .0620, .0640), leg, .0007); box((.0012, .0500, .0085), (.0478, k * .0620, .0640), leg, .0005); tube([(.0478, k * .0620 - .0085, .0640), (.0510, k * .0620 - .0070, .0640), (.0510, k * .0620 + .0070, .0640), (.0478, k * .0620 + .0085, .0640)], .0008, steel, 8)
    for s in (-1, 1):
        for y in (-.100, -.050, 0, .050, .100): knob((s * .0480, y, .0738), (s, 0, 0), .0009, steel)
    for s in (-1, 1):  # a vice's jaws on one corner
        box((.0120, .0036, .0100), (.0300, .0880 + s * .0042, .0870), iron, .0008)
    box((.0150, .0190, .0050), (.0300, .0880, .0822), iron, .0010); tube([(.0380, .0880, .0850), (.0570, .0880, .0850)], .0016, steel, 10, 2); tube([(.0560, .0790, .0850), (.0560, .0970, .0850)], .0008, steel, 8, 2)

def gun_rack():
    """A rack for eight long guns on a wall: 1.6 m wide, 1.35 m high, all of its places empty. Its back is at x 0, its bottom at z 0."""
    wood = material('wood', (.088, .045, .022), (.125, .066, .032), 0, (.5, .75), (.24, .15, .085), .7, grain=(.034, .016, .008), bump=.4, scale=45); board = material('board', (.052, .060, .050), (.075, .083, .068), 0, (.7, .92), (.13, .11, .085), .8, scale=40, bump=.2); iron = IRON(); steel = BARE(); felt = material('felt', (.030, .045, .032), (.040, .056, .040), 0, (.9, 1.0))
    plate(rect(-.0790, .0790, .0010, .1340), .0008, board, .0003, 1, .0009)
    for s in (-1, 1): box((.0200, .0032, .1350), (.0100, s * .0784, .0675), wood, .0008)
    box((.0215, .1600, .0040), (.0107, 0, .1352), wood, .0008); box((.0200, .1540, .0050), (.0100, 0, .0045), wood, .0008); box((.0014, .1540, .0100), (.0195, 0, .0080), wood, .0005); box((.0170, .1530, .0006), (.0092, 0, .0073), felt, 0)
    for z, deep in ((.0560, .0140), (.1000, .0140)):  # two bars with a notch for each gun
        b = box((deep, .1540, .0065), (.0018 + deep / 2, 0, z), wood, .0006); cut(b, *[turned([(z - .01, .0036), (z + .01, .0036)], felt, (0, 0, 0), 14) for _ in ()] or [box((.0160, .0064, .02), (.0155, -.0665 + i * .0190, z), felt, .0012) for i in range(8)])
        for i in range(9): knob((.0158, -.0760 + i * .0190, z), (1, 0, 0), .0009, iron)
    tube([(.0190, -.0770, .0780), (.0200, -.04, .0772), (.0200, 0, .0768), (.0200, .04, .0772), (.0190, .0770, .0780)], .0011, steel, 8)
    for s in (-1, 1): box((.0090, .0016, .0080), (.0185, s * .0765, .0780), iron, .0004)
    box((.0042, .0075, .0062), (.0215, .0640, .0745), material('lock', (.30, .20, .07), (.40, .28, .10), .8, (.3, .5), (.6, .46, .22), .6, scratches=.3), .0009); tube([(.0215, .0618, .0770), (.0215, .0620, .0800), (.0215, .0660, .0800), (.0215, .0662, .0770)], .0007, steel, 8)
    for y in (-.072, .072):
        for z in (.125, .030): knob((.0017, y, z), (1, 0, 0), .0012, steel)

def sandbags():
    """Three rows of old sandbags, 2.4 m long (y)."""
    rnd = random.Random(3); sack = material('sack', (.155, .125, .078), (.215, .178, .115), 0, (.9, 1.0), (.27, .23, .16), .4, scale=50, bump=.6, rust=.25); tie = material('tie', (.10, .085, .055), (.14, .12, .08), 0, (.9, 1.0))
    for row, (many, z) in enumerate(((5, .0105), (4, .0290), (4, .0470))):
        for i in range(many):
            for deep in ((-.0125, .0125) if row == 0 else (0,)):
                y = (i - (many - 1) / 2) * .0470 + rnd.uniform(-.003, .003) + (.012 if row == 2 else 0); x = deep + rnd.uniform(-.0025, .0025); L, W, H = .0262, .0152, .0112; turn_ = rnd.uniform(-.12, .12); ph = rnd.random() * 6; rings = []
                for k in range(19):
                    t = -1 + 2 * k / 18; w = (1 - abs(t) ** 3.2) ** .42 if abs(t) < 1 else 0; w = max(w, .30 if abs(t) > .93 else .08); ring = []
                    for j in range(22):
                        a = math.tau * j / 22; ca, sa = cos(a), sin(a); sq = (abs(ca) ** 2.6 + abs(sa) ** 2.6) ** (-1 / 2.6); lump = 1 + .035 * sin(a * 3 + ph + t * 5) + .03 * sin(t * 9 + ph * 2 + a)
                        px, pz = W * ca * sq * w * lump, H * sa * sq * (w * .86 + .05) * lump - .0016 * (1 - t * t) * (1 if sa > 0 else 0); py = L * t
                        ring.append((x + px * cos(turn_) - py * sin(turn_), y + px * sin(turn_) + py * cos(turn_), max(.0002, z + pz)))
                    rings.append(ring)
                loft(rings, sack)
                e = L * .965; tube([(x - .004 - e * sin(turn_), y + e * cos(turn_), z), (x - e * sin(turn_), y + e * cos(turn_) + .0012, z + .0012), (x + .004 - e * sin(turn_), y + e * cos(turn_), z)], .0008, tie, 6, 3)

def files(seed):
    """A row of old case files as they stand on a shelf, 0.98 m long (y), 0.26 m deep: folders, ring binders, paper bundles."""
    rnd = random.Random(seed); card = [material('card%d' % i, c, tuple(k * .78 for k in c), 0, (.78, .95), tuple(min(1, k * 1.5) for k in c), .7, scale=40, bump=.2, rust=.12) for i, c in enumerate(((.37, .27, .145), (.30, .225, .13), (.20, .23, .17), (.29, .13, .095)))]
    cloth = [material('cloth%d' % i, c, tuple(k * .7 for k in c), 0, (.6, .85), tuple(k * 1.9 + .03 for k in c), .9, scale=45, bump=.35) for i, c in enumerate(((.035, .045, .038), (.030, .036, .058), (.085, .022, .018), (.055, .048, .040)))]
    paper = material('paper', (.50, .45, .34), (.36, .31, .22), 0, (.9, 1.0), grain=(.26, .22, .15), bump=.3, upright=True); label = material('label', (.52, .47, .36), (.42, .37, .27), 0, (.8, .95)); ink = DARK(); steel = BARE()
    y = -.0488
    while y < .0455:
        kind = rnd.random(); lean = rnd.uniform(-.03, .05)
        if kind < .34 and y < .038:  # a ring binder
            w = rnd.uniform(.0058, .0076); c = rnd.choice(cloth); h = rnd.uniform(.0240, .0258); x = rnd.uniform(-.0012, .0006)
            for yy in (y + .0004, y + w - .0004): box((.0230, .0007, h), (x, yy, h / 2), c, .0002)
            box((.0008, w, h), (x + .0115, y + w / 2, h / 2), c, .0003); box((.0205, w - .0016, h - .0030), (x - .0006, y + w / 2, h / 2), paper, 0)
            plate(rect(y + .0012, y + w - .0012, h * .50, h * .86), .0001, label, 0, 1, x + .0120)
            for k in range(3): plate(rect(y + .0020, y + w - .0020 - rnd.random() * .002, h * (.78 - k * .09), h * (.80 - k * .09)), .0001, ink, 0, 1, x + .0121)
            turned([(x + .0117, .0013), (x + .0121, .0013)], steel, (0, y + w / 2, h * .22), 12, axis='X')
        elif kind < .44 and y < .036:  # a bundle of loose paper, tied up
            w = rnd.uniform(.0060, .0090); h = rnd.uniform(.0205, .0230); box((.0215, w, h), (rnd.uniform(-.001, .0005), y + w / 2, h / 2), paper, .0005); box((.0222, w + .0006, .0006), (0, y + w / 2, h * .55), card[3], 0)
        else:  # a thick folder with papers and a tab
            w = rnd.uniform(.0018, .0046); h = rnd.uniform(.0215, .0242); c = card[min(3, int(rnd.random() ** 1.7 * 4))]; x = rnd.uniform(-.0014, .0012)
            for yy, hh in ((y + .0002, h), (y + w - .0002, h - rnd.uniform(.0004, .0012))): box((.0228, .00035, hh), (x, yy, hh / 2), c, 0, lean * 20)
            box((.0008, w, h - .0008), (x + .0114, y + w / 2, h / 2), c, .0002)
            box((.0216, max(.0006, w - .0009), h - rnd.uniform(.0008, .0022)), (x - .0002, y + w / 2, h / 2), paper, 0)
            if w > .0026: plate(rect(y + .0005, y + w - .0005, h * .62, h * .84), .0001, label, 0, 1, x + .0119)
            box((.0060, .00035, .0018), (x + rnd.uniform(-.006, .006), y + .0002, h + .0008), c, 0)
        y += w + rnd.uniform(.0001, .0007)
def files_a(): files(11)
def files_b(): files(29)

def lantern():
    """An old hurricane lamp, .34 m tall: stands on z 0. (The glass and the flame are added in the game.)"""
    c = paint('lamp', (.105, .020, .012), (.150, .034, .020), rust=.8, scratches=.5); iron = IRON(); steel = BARE()
    up = lambda profile, mat, sides=28: turned(profile, mat, sides=sides, axis='Z')
    up([(0, .0001), (0, .0078), (.0006, .0084), (.0046, .0082), (.0058, .0072), (.0064, .0044), (.0076, .0040), (.0080, .0036), (.0080, .0001)], c)
    up([(.0080, .0046), (.0086, .0050), (.0092, .0046), (.0092, .0020), (.0098, .0008), (.0098, .0001)], steel)
    up([(.0196, .0001), (.0196, .0046), (.0203, .0048), (.0214, .0040), (.0220, .0030), (.0238, .0028), (.0244, .0040), (.0250, .0040), (.0258, .0022), (.0262, .0001)], c)
    knob((.0060, .0030, .0062), (.7, .35, .6), .0011, steel, .6)
    for s in (-1, 1):
        tube([(0, s * .0066, .0050), (0, s * .0092, .0078), (0, s * .0094, .0150), (0, s * .0086, .0210), (0, s * .0030, .0232)], .0010, c, 10)
        knob((0, s * .0094, .0205), (0, s, 0), .0009, steel, .5)
    tube([(0, -.0096, .0205), (.0022, -.0098, .0260), (.0034, -.0060, .0318), (.0038, 0, .0336), (.0034, .0060, .0318), (.0022, .0098, .0260), (0, .0096, .0205)], .00035, steel, 8, 9)
    for a in range(6):   # the wire cage around the glass
        t = math.pi * a / 3 + .5; x, y = math.cos(t), math.sin(t)
        tube([(x * .0046, y * .0046, .0092), (x * .0062, y * .0062, .0130), (x * .0058, y * .0058, .0168), (x * .0044, y * .0044, .0198)], .00025, steel, 6)

def desk():
    """A heavy wooden office desk: 1.6 m wide (y), 0.8 m deep, 0.8 m high. You sit at its front (+x)."""
    w = lambda n, **k: material(n, (.105, .052, .025), (.150, .078, .037), 0, (.42, .7), (.27, .17, .10), .8, grain=(.040, .018, .009), bump=.35, scale=42, scratches=.25, **k)
    wood = w('wood'); side = w('side', upright=True); brass = BRASS(); dark = DARK(); pad = material('pad', (.022, .045, .032), (.034, .060, .043), 0, (.75, .92), (.10, .10, .075), .7, scale=70, bump=.2)
    box((.0800, .1600, .0036), (0, 0, .0782), wood, .0009); box((.0780, .1570, .0016), (0, 0, .0757), wood, .0004)
    box((.0400, .0660, .0004), (.0120, 0, .0801), pad, 0)
    for s in (-1, 1):
        y = s * .0550
        box((.0720, .0440, .0680), (-.0010, y, .0405), side, .0007); box((.0735, .0455, .0070), (-.0008, y, .0035), side, .0006)
        for k, (z, h) in enumerate(((.0655, .0150), (.0480, .0165), (.0235, .0285))):   # drawers
            out = .0030 if (s, k) == (1, 1) else 0
            box((.0050 + out, .0394, h), (.0352 + out / 2, y, z), wood, .0006); box((.0012, .0330, h - .0055), (.0380 + out, y, z), side, .0005)
            tube([(.0384 + out, y - .0066, z + .0006), (.0408 + out, y - .0054, z), (.0408 + out, y + .0054, z), (.0384 + out, y + .0066, z + .0006)], .0006, brass, 8)
            plate(rect(y - .0016, y + .0016, z + h * .22, z + h * .22 + .0026), .0002, brass, .0001, 1, .0387 + out)
    box((.0040, .0660, .0100), (.0330, 0, .0695), wood, .0006); knob((.0352, 0, .0695), (1, 0, 0), .0017, brass, .9, 12)
    box((.0020, .0660, .0560), (-.0300, 0, .0460), side, .0004)

def rack(seed):
    """One bay of old electronics in a steel frame: 0.73 m wide (y), 0.75 m deep, 2.1 m high. Front +x."""
    rnd = random.Random(seed); case = paint('case', (.058, .070, .068), (.085, .100, .094), rust=.75, scratches=.35); steel = BARE(); dark = DARK(); iron = IRON()
    panels = [paint('pan%d' % i, a, b, rust=.35, scratches=.4) for i, (a, b) in enumerate((((.040, .044, .044), (.060, .064, .062)), ((.130, .135, .118), (.175, .178, .155)), ((.050, .062, .078), (.072, .086, .102))))]
    ivory = material('ivory', (.50, .47, .36), (.38, .34, .24), 0, (.35, .6)); ink = material('ink', (.02, .02, .02), (.03, .03, .03), 0, (.6, .8)); red = RED(); wire = [material('wire%d' % i, c, c, 0, (.45, .6)) for i, c in enumerate(((.16, .018, .012), (.018, .018, .020), (.14, .10, .015)))]
    box((.0700, .0715, .2040), (-.0015, 0, .1050), case, .0006); box((.0745, .0730, .0060), (0, 0, .0030), iron, .0006); box((.0745, .0730, .0040), (0, 0, .2080), case, .0008)
    for s in (-1, 1): box((.0060, .0040, .2000), (.0345, s * .0345, .1060), case, .0005)
    F = .0345; z = .0085
    def face(z0, h, mat):
        box((.0030, .0640, h - .0010), (F, 0, z0 + h / 2), mat, .0005)
        for a in (-1, 1):
            for b in (z0 + .0028, z0 + h - .0028): knob((F + .0015, a * .0300, b), (1, 0, 0), .0008, steel, .5)
    dial = lambda y, z, r=.0027: turned([(F + .001, r), (F + .0042, r * .88), (F + .0046, r * .6)], ink, (0, y, z), 16, axis='X')
    kinds = ['vent', 'tape', 'meters', 'knobs', 'patch', 'scope', 'blank', 'knobs', 'meters']; rnd.shuffle(kinds); kinds = ['vent'] + kinds
    for kind in kinds:
        h = dict(vent=.0200, tape=.0440, meters=.0210, knobs=.0165, patch=.0240, scope=.0300, blank=.0120)[kind]
        if z + h > .2050: continue
        m = rnd.choice(panels); face(z, h, m); c = z + h / 2; X = F + .0016
        if kind == 'vent':
            for k in range(6): box((.0012, .0460, .0013), (X, 0, z + .0035 + k * .0026), dark, .0002)
        elif kind == 'tape':   # two reels and the heads
            for s in (-1, 1):
                turned([(X, .0130), (X + .0012, .0130)], dark, (0, s * .0150, c + .0055), 32, axis='X'); turned([(X + .0012, .0128), (X + .0018, .0128), (X + .0018, .0118)], steel, (0, s * .0150, c + .0055), 32, axis='X')
                for a in range(3): t = math.tau * a / 3 + s; box((.0009, .0035, .0035), (X + .0019, s * .0150 + cos(t) * .0070, c + .0055 + sin(t) * .0070), steel, .0008)
                turned([(X, .0026), (X + .0040, .0022)], steel, (0, s * .0150, c + .0055), 14, axis='X')
            box((.0030, .0140, .0050), (X + .001, 0, z + .0075), steel, .0006)
            for k in range(4): dial(-.0230 + k * .0045 + (k > 1) * .0325, z + .0055, .0015)
        elif kind == 'meters':
            for k in (-1, 0, 1):
                y = k * .0185; box((.0026, .0150, .0125), (X, y, c + .0008), ink, .0007); plate(rect(y - .0062, y + .0062, c - .0024, c + .0058), .0002, ivory, 0, 1, X + .0014)
                t = rnd.uniform(-.7, .7); tube([(X + .0018, y, c - .0020), (X + .0018, y + sin(t) * .0066, c - .0020 + cos(t) * .0066)], .00018, red, 5, 1)
                knob((X + .0012, y, c - .0042), (1, 0, 0), .0007, steel, .5)
        elif kind == 'knobs':
            for k in range(6): dial(-.0225 + k * .0090, c + .0012, rnd.choice((.0020, .0026, .0032))); plate(rect(-.0250 + k * .0090, -.0200 + k * .0090, c - .0056, c - .0044), .0001, ivory, 0, 1, X)
        elif kind == 'patch':
            pts = []
            for a in range(3):
                for b in range(10): q = (-.0248 + b * .0055, z + .0055 + a * .0065); pts.append(q); turned([(X - .0005, .0013), (X + .0007, .0012), (X + .0007, .0007)], steel, (0, *q), 10, axis='X')
            for k in range(6):
                a, b = rnd.sample(pts, 2); mid = ((a[0] + b[0]) / 2, min(a[1], b[1]) - rnd.uniform(.004, .014)); tube([(X, *a), (X + .0050, *a), (X + .0062, *mid), (X + .0050, *b), (X, *b)], .00055, rnd.choice(wire), 7)
        elif kind == 'scope':
            turned([(X - .001, .0105), (X + .0026, .0100), (X + .0026, .0086), (X + .0008, .0078)], ink, (0, -.0140, c), 32, axis='X'); turned([(X, .0084), (X + .0010, .0050), (X + .0014, .0005)], material('tube', (.012, .030, .020), (.018, .042, .028), 0, (.10, .22)), (0, -.0140, c), 32, axis='X')
            for a in range(2):
                for b in range(3): dial(.0060 + b * .0085, c - .0060 + a * .0110, .0026)
        z += h
def rack_a(): rack(4)
def rack_b(): rack(23)

def shelf(seed):
    """Open steel shelving full of old stores: 1.1 m wide (y), 0.5 m deep, 2.0 m high. The boards at .49 and 1.29 m are left free."""
    rnd = random.Random(seed); steel = paint('frame', (.075, .088, .082), (.108, .120, .106), rust=1.0, scratches=.4); board = material('board', (.085, .084, .078), (.130, .126, .115), .55, (.45, .75), (.20, .14, .10), .9, scale=40, scratches=.4, rust=1.0)
    bolt = BARE(); card = [material('box%d' % i, c, tuple(k * .72 for k in c), 0, (.82, .97), tuple(k * 1.4 for k in c), .7, scale=34, bump=.3) for i, c in enumerate(((.24, .165, .088), (.20, .15, .095), (.150, .158, .125)))]
    label = material('label', (.50, .46, .35), (.38, .33, .23), 0, (.8, .95)); ink = DARK(); tin = BARE(); glass = material('glass', (.030, .060, .038), (.045, .080, .050), 0, (.10, .28)); amber = material('amber', (.085, .035, .008), (.110, .048, .012), 0, (.12, .3)); cap = material('cap', (.03, .03, .03), (.05, .05, .048), 0, (.5, .7)); olive = paint('olive', (.062, .070, .034), (.090, .098, .050), rust=.8)
    for a in (-1, 1):
        for b in (-1, 1):
            box((.0032, .0006, .2000), (a * .0232, b * .0546, .1000), steel, .0002); box((.0006, .0032, .2000), (a * .0246, b * .0532, .1000), steel, .0002)
            for k in range(6): knob((a * .0249, b * .0532, (.0050, .0490, .0890, .1290, .1620, .1985)[k] - .0012), (a, 0, 0), .0007, bolt, .5)
    for z in (.0050, .0490, .0890, .1290, .1620, .2000):
        box((.0490, .1085, .0008), (0, 0, z - .0004), board, .0002)
        for a in (-1, 1): box((.0008, .1085, .0030), (a * .0244, 0, z - .0015), board, .0002)
    for b in (-1, 1): tube([(-.0246, -b * .053, .0060), (-.0246, b * .053, .1960)], .0005, steel, 6, 1)
    for z, top in ((.0050, .037), (.0890, .034), (.1620, .030)):
        y = -.0500
        while y < .0440:
            kind = rnd.random(); room = .0510 - y
            if kind < .42 and room > .024:     # a cardboard box with a lid and a label
                w = rnd.uniform(.0200, min(.0330, room)); h = rnd.uniform(.014, top - .010); c = rnd.choice(card); x = rnd.uniform(-.002, .003); d = .0370
                box((d, w, h), (x, y + w / 2, z + h / 2), c, .0006); box((d + .0010, w + .0010, .0045), (x, y + w / 2, z + h - .0018), c, .0004)
                X = x + d / 2 + .0001; plate(rect(y + w * .25, y + w * .75, z + h * .22, z + h * .58), .0001, label, 0, 1, X)
                for k in range(2): plate(rect(y + w * .30, y + w * (.66 - k * .12), z + h * (.45 - k * .12), z + h * (.48 - k * .12)), .0001, ink, 0, 1, X + .0001)
            elif kind < .72 and room > .012:   # jars and bottles, two deep
                r = rnd.uniform(.0042, .0058); w = r * 2 + .0008; h = rnd.uniform(.012, .020); g = rnd.choice((glass, amber, glass))
                for x in (.0120, -.0060):
                    if rnd.random() < .15: continue
                    up([(z, r * .9), (z + .0008, r), (z + h * .72, r), (z + h * .84, r * .62), (z + h * .88, r * .6)], g, x, y + r, 20); up([(z + h * .86, r * .70), (z + h, r * .68)], cap, x, y + r, 16)
                    o = turned([(z + h * .22, r * 1.01), (z + h * .58, r * 1.01)], label, (0, 0, 0), 20); o.rotation_euler = (pi / 2, 0, 0); o.location = (x, y + r, 0)
            elif kind < .88 and room > .018:   # a tin with a handle
                w = rnd.uniform(.0150, .0175); h = rnd.uniform(.014, .019); box((.0300, w, h), (.002, y + w / 2, z + h / 2), olive, .0008); box((.0308, w + .0006, .0030), (.002, y + w / 2, z + h), olive, .0005)
                tube([(-.006, y + w / 2, z + h + .001), (-.004, y + w / 2, z + h + .0038), (.008, y + w / 2, z + h + .0038), (.010, y + w / 2, z + h + .001)], .0005, tin, 7)
            else: w = rnd.uniform(.004, .009)
            y += w + rnd.uniform(.0006, .0030)
def shelf_a(): shelf(5)
def shelf_b(): shelf(17)

exec(compile('globals()[NAME]()\n' + _rest, 'make_weapons.py', 'exec'), globals())
