"""Reads a .3ds file (3D Studio) with every part where it belongs: Blender no longer opens
these. parts(path) gives [(name, points, triangles, [(material, triangle numbers)])]."""
import struct
import numpy as np


def parts(path):
    b = open(path, "rb").read(); objs, nodes = [], []

    def text(o):
        e = b.index(0, o); return b[o:e].decode("latin1"), e + 1

    def chunks(o, end):
        while o < end - 5:
            i, l = struct.unpack_from("<HI", b, o); yield i, o + 6, o + l; o += l

    def geometry(o, end, cur):
        for i, d, e in chunks(o, end):
            if i in (0x4D4D, 0x3D3D, 0x4100): geometry(d, e, cur)
            elif i == 0x4000:
                n, q = text(d); c = {"name": n, "mats": []}; geometry(q, e, c)
                if "v" in c: objs.append(c)
            elif i == 0x4110: n, = struct.unpack_from("<H", b, d); cur["v"] = np.frombuffer(b, "<f4", n * 3, d + 2).reshape(-1, 3)
            elif i == 0x4120:
                n, = struct.unpack_from("<H", b, d); cur["f"] = np.frombuffer(b, "<u2", n * 4, d + 2).reshape(-1, 4)[:, :3].astype(int); geometry(d + 2 + n * 8, e, cur)
            elif i == 0x4130:
                m, q = text(d); n, = struct.unpack_from("<H", b, q); cur["mats"].append((m, np.frombuffer(b, "<u2", n, q + 2).astype(int)))
            elif i == 0x4160: cur["m"] = np.frombuffer(b, "<f4", 12, d).reshape(4, 3)

    def first_key(d, n):
        k, = struct.unpack_from("<I", b, d + 10)
        if not k: return None
        flags, = struct.unpack_from("<H", b, d + 18)
        return struct.unpack_from("<%df" % n, b, d + 20 + 4 * bin(flags & 31).count("1"))

    def places(o, end, cur):
        for i, d, e in chunks(o, end):
            if i in (0x4D4D, 0xB000): places(d, e, cur)
            elif i == 0xB002: c = {}; nodes.append(c); places(d, e, c)
            elif cur is not None:
                if i == 0xB030: cur["id"], = struct.unpack_from("<H", b, d)
                elif i == 0xB010: cur["name"], q = text(d); cur["parent"], = struct.unpack_from("<h", b, q + 4)
                elif i == 0xB013: cur["pivot"] = struct.unpack_from("<3f", b, d)
                elif i == 0xB020: cur["pos"] = first_key(d, 3)
                elif i == 0xB021: cur["rot"] = first_key(d, 4)
                elif i == 0xB022: cur["scale"] = first_key(d, 3)

    geometry(0, len(b), None); places(0, len(b), None)
    by_id = {n.get("id", k): n for k, n in enumerate(nodes)}; shape = {o["name"]: o for o in objs}

    def matrix(n):
        a, *v = n.get("rot") or (0, 0, 0, 1); v = np.array(v); v = v / (np.linalg.norm(v) or 1)
        K = np.array([[0, -v[2], v[1]], [v[2], 0, -v[0]], [-v[1], v[0], 0]]); R = np.eye(3) - np.sin(a) * K + (1 - np.cos(a)) * K @ K
        m = np.eye(4); m[:3, :3] = R @ np.diag(n.get("scale") or (1, 1, 1)); m[:3, 3] = n.get("pos") or (0, 0, 0)
        up = by_id.get(n.get("parent", -1)); return matrix(up) @ m if up else m

    out = []
    for n in nodes:
        o = shape.get(n["name"])
        if o is None: continue
        m = np.eye(4); m[:3, :3] = o["m"][:3].T; m[:3, 3] = o["m"][3]
        local = (np.linalg.inv(m) @ np.c_[o["v"], np.ones(len(o["v"]))].T)[:3].T - np.array(n.get("pivot", (0, 0, 0)))
        out.append((n["name"].strip(), (matrix(n) @ np.c_[local, np.ones(len(local))].T)[:3].T, o["f"], o["mats"]))
    return out
