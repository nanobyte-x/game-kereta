"""Pustaka bersama: mesh builder, material PBR, bake AO, ekspor GLB."""
import bpy, math, os, json, struct
import numpy as np
from mathutils import Vector, Matrix
from scipy.spatial import ConvexHull
from PIL import Image, ImageDraw, ImageFont

ROOT = os.path.dirname(os.path.abspath(__file__))
TEX = os.path.join(ROOT, "tex"); OUT = os.path.join(ROOT, "out")
os.makedirs(TEX, exist_ok=True); os.makedirs(OUT, exist_ok=True)

def V(*a):
    return np.array(a, float)

def unit(a):
    a = np.array(a, float); return a / np.linalg.norm(a)

def lin(rgb):
    c = np.array(rgb, float) / 255
    return tuple(np.where(c <= 0.04045, c / 12.92, ((c + 0.055) / 1.055) ** 2.4))

# warna cat (linear)
CREAM, NAVY, ORANGE = lin((228, 228, 222)), lin((30, 56, 116)), lin((232, 108, 30))
ROOF, BLACK, RED = lin((92, 96, 102)), lin((42, 42, 45)), lin((172, 30, 28))
YELLOW, WHITE, GREEN = lin((232, 186, 28)), (1, 1, 1), lin((40, 150, 70))
GREY, BEIGE, DESK = lin((140, 144, 146)), lin((206, 198, 180)), lin((108, 122, 118))

# ------------------------------------------------------------------ tekstur
def fnoise(n, beta, sx=1.0, sy=1.0, seed=0):
    r = np.random.default_rng(seed)
    fx = np.fft.fftfreq(n)[None, :] * n * sx
    fy = np.fft.fftfreq(n)[:, None] * n * sy
    f = np.sqrt(fx * fx + fy * fy); f[0, 0] = 1
    a = np.fft.ifft2(np.fft.fft2(r.standard_normal((n, n))) / f ** beta).real
    lo, hi = np.percentile(a, [0.5, 99.5])
    return np.clip((a - lo) / (hi - lo), 0, 1)

def smooth(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)

def mix(a, b, t):
    return a * (1 - t[..., None]) + np.array(b, float) * t[..., None]

def _save(a, name, q=90):
    Image.fromarray(np.clip(a, 0, 255).astype(np.uint8)).save(os.path.join(TEX, name), quality=q)

def _pbr(name, col, h, strength, rough, metal):
    n = h.shape[0]
    dx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * strength
    dy = (np.roll(h, 1, 0) - np.roll(h, -1, 0)) * strength
    v = np.dstack([-dx, -dy, np.ones_like(h)]); v /= np.linalg.norm(v, axis=2, keepdims=True)
    _save(col, f"{name}_color.jpg")
    _save(v * 127.5 + 127.5, f"{name}_normal.jpg", 92)
    _save(np.dstack([np.ones((n, n)), rough * np.ones((n, n)), metal * np.ones((n, n))]) * 255, f"{name}_orm.jpg")

def font(sz):
    for p in ("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf",):
        if os.path.exists(p): return ImageFont.truetype(p, sz)
    return ImageFont.load_default(sz)

def make_textures():
    if os.path.exists(f"{TEX}/decal.png"): return
    n = 1024
    # cat: putih sedikit kotor, garis kotoran vertikal, cuil cat
    a, st, c = fnoise(n, 1.8, seed=1), fnoise(n, 1.2, 1, 18, 2), fnoise(n, 0.5, seed=3)
    col = np.ones((n, n, 3)) * 236 + (c - 0.5)[..., None] * 16
    col = mix(col, [168, 156, 140], smooth(0.55, 0.95, st) * 0.5)
    col = mix(col, [190, 182, 170], smooth(0.55, 0.9, a) * 0.45)
    chip = smooth(0.86, 0.92, fnoise(n, 0.9, seed=4)) * smooth(0.55, 0.75, a)
    col = mix(col, [110, 82, 62], chip)
    _pbr("cat", col, c * 0.15 - chip * 0.5, 1.2, 0.34 + 0.3 * smooth(0.4, 0.9, st) + 0.2 * chip, 0.0)
    # baja gelap
    a, b, c = fnoise(n, 1.8, seed=11), fnoise(n, 1.1, seed=12), fnoise(n, 0.5, seed=13)
    col = mix(np.ones((n, n, 3)) * [116, 112, 108], [150, 140, 128], a)
    col = mix(col, [138, 100, 72], smooth(0.55, 0.85, b) * 0.65)
    col += (c - 0.5)[..., None] * 36
    _pbr("baja", col, b * 0.5 + c * 0.4, 1.8, 0.52 + 0.35 * b, 0.45)
    # kain jok
    y, x = np.mgrid[0:512, 0:512]
    weave = (np.sin(x * 2 * np.pi / 8) * np.sin(y * 2 * np.pi / 8))
    f = fnoise(512, 0.8, seed=21)
    col = np.ones((512, 512, 3)) * 205 + (weave * 28 + (f - 0.5) * 55)[..., None]
    dots = ((x % 64 - 32) ** 2 + (y % 64 - 32) ** 2 < 30) | (((x + 32) % 64 - 32) ** 2 + ((y + 32) % 64 - 32) ** 2 < 30)
    col[dots] += 45
    _pbr("kain", col, weave * 0.4 + f * 0.3, 1.6, 0.92, 0.0)
    # lantai karet berbintik + tonjolan
    f, g = fnoise(n, 0.3, seed=31), fnoise(n, 1.9, seed=32)
    y, x = np.mgrid[0:n, 0:n]
    u, v = (x % 64 - 32), (y % 64 - 32)
    flip = ((x // 64 + y // 64) % 2) * 2 - 1
    stud = smooth(1.0, 0.6, ((u + flip * v) / 30) ** 2 + ((u - flip * v) / 9) ** 2)
    col = np.ones((n, n, 3)) * 130 + ((f - 0.5) * 80)[..., None] + stud[..., None] * 28
    col = mix(col, [92, 80, 66], smooth(0.5, 0.9, g) * 0.55)
    _pbr("lantai", col, stud * 2 + f * 0.2, 2.0, 0.55 + 0.3 * g - 0.15 * stud, 0.15)
    # garis peringatan
    y, x = np.mgrid[0:256, 0:256]
    s = ((x + y) % 128 < 64)
    col = np.where(s[..., None], [176, 32, 28], [232, 228, 220]).astype(float)
    col += ((fnoise(256, 1.0, seed=41) - 0.5) * 50)[..., None]
    _save(col, "bahaya.jpg")
    # jarum-jarum meter (atlas 2x2)
    img = Image.new("RGB", (1024, 1024), (14, 14, 14)); d = ImageDraw.Draw(img)
    for k, (label, top, val) in enumerate([("km/j", 140, 0.45), ("BP bar", 10, 0.62), ("MR bar", 12, 0.75), ("AMPERE", 1500, 0.3)]):
        ox, oy = (k % 2) * 512, (k // 2) * 512; cx, cy = ox + 256, oy + 256
        d.ellipse([ox + 8, oy + 8, ox + 504, oy + 504], fill=(232, 228, 214))
        for i in range(51):
            a = math.radians(135 + i * 270 / 50); major = i % 10 == 0
            r0 = 190 if major else 210
            d.line([cx + r0 * math.cos(a), cy + r0 * math.sin(a), cx + 236 * math.cos(a), cy + 236 * math.sin(a)],
                   fill=(20, 20, 20), width=9 if major else 3)
            if major:
                d.text((cx + 152 * math.cos(a), cy + 152 * math.sin(a)), str(int(top * i / 50)), font=font(34), fill=(20, 20, 20), anchor="mm")
        d.text((cx, cy + 110), label, font=font(42), fill=(40, 40, 40), anchor="mm")
        a = math.radians(135 + val * 270)
        d.line([cx - 40 * math.cos(a), cy - 40 * math.sin(a), cx + 200 * math.cos(a), cy + 200 * math.sin(a)], fill=(196, 30, 24), width=12)
        d.ellipse([cx - 24, cy - 24, cx + 24, cy + 24], fill=(30, 30, 30))
    img.save(f"{TEX}/meter.jpg", quality=92)
    # layar monitor
    img = Image.new("RGB", (512, 384), (6, 18, 26)); d = ImageDraw.Draw(img)
    d.rectangle([0, 0, 512, 40], fill=(16, 60, 90))
    d.text((12, 20), "LOK 206 07   SIAP JALAN", font=font(22), fill=(200, 240, 255), anchor="lm")
    d.arc([40, 70, 240, 270], 135, 405, fill=(40, 70, 90), width=20)
    d.arc([40, 70, 240, 270], 135, 255, fill=(60, 220, 150), width=20)
    d.text((140, 170), "62", font=font(72), fill=(240, 250, 255), anchor="mm")
    d.text((140, 222), "km/j", font=font(22), fill=(150, 190, 210), anchor="mm")
    for i, (t, v) in enumerate([("MESIN", .7), ("REM", .5), ("OLI", .85), ("SUHU", .6), ("BBM", .4)]):
        yy = 80 + i * 52
        d.text((280, yy), t, font=font(20), fill=(170, 210, 230))
        d.rectangle([280, yy + 26, 480, yy + 40], outline=(60, 100, 120))
        d.rectangle([282, yy + 28, 282 + int(196 * v), yy + 38], fill=(60, 200, 230) if v > .45 else (240, 170, 40))
    img.save(f"{TEX}/layar.jpg", quality=92)
    # decal nomor (atlas 4 baris)
    img = Image.new("RGBA", (1024, 512), (0, 0, 0, 0)); d = ImageDraw.Draw(img)
    for i, (t, col) in enumerate([("LOK 206 07", (20, 30, 62)), ("K1 0 24 07", (20, 30, 62)),
                                  ("EKSEKUTIF 1", (255, 255, 255)), ("206 07", (255, 255, 255))]):
        d.text((512, 64 + 128 * i), t, font=font(108), fill=col + (255,), anchor="mm")
    img.save(f"{TEX}/decal.png")

# ------------------------------------------------------------------ material
SPEC = {
    "paint": dict(tex="cat"), "steel": dict(tex="baja"), "rust": dict(tex="karat"), "shine": dict(tex="baja_aus"),
    "fabric": dict(tex="kain"), "floor": dict(tex="lantai"),
    "wood": dict(tex="kayu"), "end": dict(tex="ujung_kayu"), "stone": dict(tex="batu"), "ground": dict(tex="dasar"),
    "matte": dict(rough=0.72), "gloss": dict(rough=0.3), "rubber": dict(color=(0.018, 0.018, 0.02), rough=0.85),
    "chrome": dict(color=(0.6, 0.61, 0.63), rough=0.28, metal=1.0),
    "tinted": dict(color=(0.012, 0.022, 0.032), rough=0.06, metal=0.35),
    "glass": dict(color=(0.10, 0.16, 0.19), rough=0.04, alpha=0.2, double=True),
    "meter": dict(img="meter.jpg", rough=0.25), "screen": dict(img="layar.jpg", rough=0.2, emit_img=1.1),
    "decal": dict(img="decal.png", rough=0.4, mask=True), "hazard": dict(img="bahaya.jpg", rough=0.45),
    "lamp": dict(color=(1, 0.86, 0.6), emit=(1, 0.82, 0.55), strength=3.0),
    "lamp_red": dict(color=(0.5, 0.02, 0.02), emit=(1, 0.03, 0.02), strength=1.5),
}
_mats = {}

def material(key):
    if key in _mats: return _mats[key]
    s = SPEC[key]
    m = bpy.data.materials.new(key); m.use_nodes = True
    m.use_backface_culling = not s.get("double", False)
    N, K = m.node_tree.nodes, m.node_tree.links
    b = N["Principled BSDF"]
    b.inputs["Roughness"].default_value = s.get("rough", 0.5)
    b.inputs["Metallic"].default_value = s.get("metal", 0.0)
    att = N.new("ShaderNodeVertexColor"); att.layer_name = "Col"
    mul = N.new("ShaderNodeMix"); mul.data_type = "RGBA"; mul.blend_type = "MULTIPLY"
    mul.inputs[0].default_value = 1.0
    mul.inputs[6].default_value = (*s.get("color", (1, 1, 1)), 1)
    K.new(att.outputs["Color"], mul.inputs[7]); K.new(mul.outputs[2], b.inputs["Base Color"])
    def tex(fn, data=False):
        t = N.new("ShaderNodeTexImage"); t.image = bpy.data.images.load(f"{TEX}/{fn}", check_existing=True)
        if data: t.image.colorspace_settings.name = "Non-Color"
        return t
    if "tex" in s:
        p = s["tex"]
        K.new(tex(f"{p}_color.jpg").outputs["Color"], mul.inputs[6])
        sep = N.new("ShaderNodeSeparateColor"); K.new(tex(f"{p}_orm.jpg", True).outputs["Color"], sep.inputs[0])
        K.new(sep.outputs["Green"], b.inputs["Roughness"]); K.new(sep.outputs["Blue"], b.inputs["Metallic"])
        nm = N.new("ShaderNodeNormalMap"); K.new(tex(f"{p}_normal.jpg", True).outputs["Color"], nm.inputs["Color"])
        K.new(nm.outputs["Normal"], b.inputs["Normal"])
    if "img" in s:
        t = tex(s["img"]); K.new(t.outputs["Color"], mul.inputs[6])
        if s.get("mask"):
            rnd = N.new("ShaderNodeMath"); rnd.operation = "ROUND"
            K.new(t.outputs["Alpha"], rnd.inputs[0]); K.new(rnd.outputs[0], b.inputs["Alpha"])
        if s.get("emit_img"):
            K.new(t.outputs["Color"], b.inputs["Emission Color"])
            b.inputs["Emission Strength"].default_value = s["emit_img"]
    if "emit" in s:
        b.inputs["Emission Color"].default_value = (*s["emit"], 1)
        b.inputs["Emission Strength"].default_value = s["strength"]
    if "alpha" in s:
        b.inputs["Alpha"].default_value = s["alpha"]
        m.surface_render_method = "BLENDED"
    _mats[key] = m
    return m

# ------------------------------------------------------------------ mesh
def box_uv(pts, scale):
    a, b, c = (np.array(p, float) for p in pts[:3])
    n = np.abs(np.cross(b - a, c - a))
    for p in pts[3:]:
        n += np.abs(np.cross(np.array(p) - a, c - a)) * 0.01
    ax = int(np.argmax(n))
    i, j = [(1, 2), (0, 2), (0, 1)][ax]
    return [(p[i] / scale, p[j] / scale) for p in pts]

def newell(pts):
    n = np.zeros(3)
    for i in range(len(pts)):
        a, b = pts[i], pts[(i + 1) % len(pts)]
        n += np.cross(a, b)
    return n

class Mesh:
    def __init__(s, name, origin=(0, 0, 0), parent=None):
        s.name, s.origin, s.parent = name, V(*origin), parent
        s.v, s.f, s.uv, s.mi, s.sm, s.tint, s.mats = [], [], [], [], [], [], []

    def tris(s):
        return sum(len(f) - 2 for f in s.f)

    def vert(s, p, tint=WHITE):
        s.v.append((float(p[0]), float(p[1]), float(p[2]))); s.tint.append(tint); return len(s.v) - 1

    def slot(s, mat):
        if mat not in s.mats: s.mats.append(mat)
        return s.mats.index(mat)

    def face(s, ids, uvs, mat, smooth_=False):
        s.f.append(list(ids)); s.uv.append(list(uvs)); s.mi.append(s.slot(mat)); s.sm.append(smooth_)

    def poly(s, pts, mat="paint", tint=WHITE, out=None, uv=None, scale=1.0, smooth_=False):
        pts = [np.array(p, float) for p in pts]
        if out is not None and np.dot(newell(pts), out) < 0:
            pts = pts[::-1]
            if uv is not None: uv = uv[::-1]
        ids = [s.vert(p, tint) for p in pts]
        s.face(ids, uv if uv is not None else box_uv(pts, scale), mat, smooth_)

    def box(s, c, size, mat="paint", tint=WHITE, bevel=0.0, rot=None, scale=1.0):
        c = V(*c); h = V(*size) / 2
        if min(size) < 0.06: bevel = 0.0               # bevel kecil tak terlihat: hemat segitiga
        R = np.eye(3) if rot is None else rot
        pts = []
        for sx in (-1, 1):
            for sy in (-1, 1):
                for sz in (-1, 1):
                    corner = V(sx, sy, sz) * h
                    if bevel > 0:
                        for a in range(3):
                            p = corner - V(sx, sy, sz) * bevel; p[a] = corner[a]; pts.append(p)
                    else:
                        pts.append(corner)
        pts = np.array(pts)
        hull = ConvexHull(pts)
        w = pts @ R.T + c
        ids = {}
        for tri, eq in zip(hull.simplices, hull.equations):
            a, b, d = tri
            if np.dot(np.cross(pts[b] - pts[a], pts[d] - pts[a]), eq[:3]) < 0: b, d = d, b
            for i in (a, b, d):
                if i not in ids: ids[i] = s.vert(w[i], tint)
            ax = int(np.argmax(np.abs(eq[:3]))); i0, i1 = [(1, 2), (0, 2), (0, 1)][ax]
            s.face([ids[a], ids[b], ids[d]], [((pts[i][i0] + c[i0]) / scale, (pts[i][i1] + c[i1]) / scale) for i in (a, b, d)], mat)

    def lathe(s, origin, axis, profile, n, mat="paint", tint=WHITE, smooth_=True, mats=None, scale=0.5):
        """profile: [(h, r)] dari pusat bawah -> luar -> atas -> pusat (normal keluar)."""
        o = V(*origin); a = unit(axis)
        e1 = unit(np.cross([0, 0, 1] if abs(a[2]) < 0.9 else [1, 0, 0], a)); e2 = np.cross(a, e1)
        ring = lambda h, r: [o + a * h + r * (e1 * math.cos(2 * math.pi * k / n) + e2 * math.sin(2 * math.pi * k / n)) for k in range(n)]
        for i in range(len(profile) - 1):
            (h0, r0), (h1, r1) = profile[i], profile[i + 1]
            m = mats[i] if mats else mat
            p, q = ring(h0, r0), ring(h1, r1)
            ip = [s.vert(x, tint) for x in p] if r0 > 1e-6 else [s.vert(p[0], tint)] * n
            iq = [s.vert(x, tint) for x in q] if r1 > 1e-6 else [s.vert(q[0], tint)] * n
            sm = smooth_ and abs(h1 - h0) > 0.6 * abs(r1 - r0)
            seg = math.hypot(h1 - h0, r1 - r0)
            for k in range(n):
                j = (k + 1) % n
                u0, u1 = k / n * 6.283 * max(r0, r1) / scale, (k + 1) / n * 6.283 * max(r0, r1) / scale
                v0, v1 = i * 0.13, i * 0.13 + seg / scale
                if r0 <= 1e-6: s.face([ip[0], iq[j], iq[k]], [(u0, v0), (u1, v1), (u0, v1)], m, sm)
                elif r1 <= 1e-6: s.face([ip[k], ip[j], iq[0]], [(u0, v0), (u1, v0), (u0, v1)], m, sm)
                else: s.face([ip[k], ip[j], iq[j], iq[k]], [(u0, v0), (u1, v0), (u1, v1), (u0, v1)], m, sm)

    def cyl(s, p0, p1, r, mat="paint", tint=WHITE, n=12, r1=None, caps=True):
        p0, p1 = V(*p0), V(*p1); L = np.linalg.norm(p1 - p0); r1 = r if r1 is None else r1
        prof = [(0, r), (L, r1)]
        if caps: prof = [(0, 0)] + prof + [(L, 0)]
        s.lathe(p0, p1 - p0, prof, n, mat, tint)

    def tube(s, path, r, mat="paint", tint=WHITE, n=6, caps=True):
        P = [V(*p) for p in path]
        T = [unit(P[min(i + 1, len(P) - 1)] - P[max(i - 1, 0)]) for i in range(len(P))]
        e1 = unit(np.cross([0, 0, 1] if abs(T[0][2]) < 0.9 else [1, 0, 0], T[0]))
        rings, L = [], 0
        for i, (p, t) in enumerate(zip(P, T)):
            e1 = unit(e1 - t * np.dot(e1, t)); e2 = np.cross(t, e1)
            if i: L += np.linalg.norm(p - P[i - 1])
            rings.append(([s.vert(p + r * (e1 * math.cos(2 * math.pi * k / n) + e2 * math.sin(2 * math.pi * k / n)), tint) for k in range(n)], L))
        for (a, la), (b, lb) in zip(rings, rings[1:]):
            for k in range(n):
                j = (k + 1) % n
                s.face([a[k], a[j], b[j], b[k]], [(k / n * 0.2, la), ((k + 1) / n * 0.2, la), ((k + 1) / n * 0.2, lb), (k / n * 0.2, lb)], mat, True)
        if caps:
            s.face(rings[0][0][::-1], [(0, 0)] * n, mat); s.face(rings[-1][0], [(0, 0)] * n, mat)

    def extrude(s, pts, vec, mat="paint", tint=WHITE, scale=1.0, bottom=True):
        pts = [V(*p) for p in pts]; vec = V(*vec)
        if np.dot(newell(pts), vec) < 0: pts = pts[::-1]
        top = [p + vec for p in pts]
        for k in range(len(pts)):
            j = (k + 1) % len(pts)
            s.poly([pts[k], pts[j], top[j], top[k]], mat, tint, scale=scale)
        s.poly(top, mat, tint, scale=scale)
        if bottom: s.poly(pts[::-1], mat, tint, scale=scale)

    def wall(s, P, ubreaks, vbreaks, holes=(), color=WHITE, out=None, mat="paint", step=(0.35, 0.3), scale=1.0, smooth_=False):
        """Permukaan P(u,v) dibagi sel; lubang jendela dilewati; warna bisa fungsi (u,v)."""
        def refine(br, st):
            br = sorted(set(round(float(x), 5) for x in br)); res = [br[0]]
            for a, b in zip(br, br[1:]):
                k = max(1, int(math.ceil((b - a) / st - 1e-6)))
                res += [a + (b - a) * (i + 1) / k for i in range(k)]
            return res
        us = refine(list(ubreaks) + [h[0] for h in holes] + [h[1] for h in holes], step[0])
        vs = refine(list(vbreaks) + [h[2] for h in holes] + [h[3] for h in holes], step[1])
        cache = {}
        for i in range(len(us) - 1):
            for j in range(len(vs) - 1):
                um, vm = (us[i] + us[i + 1]) / 2, (vs[j] + vs[j + 1]) / 2
                if any(h[0] < um < h[1] and h[2] < vm < h[3] for h in holes): continue
                tint = color(um, vm) if callable(color) else color
                q = [(us[i], vs[j]), (us[i + 1], vs[j]), (us[i + 1], vs[j + 1]), (us[i], vs[j + 1])]
                pts = [np.array(P(u, v), float) for u, v in q]
                nrm = newell(pts)
                o = out(um, vm) if callable(out) else out
                if o is not None and np.dot(nrm, o) < 0: q, pts = q[::-1], pts[::-1]
                ids = []
                for (u, v), p in zip(q, pts):
                    key = (round(u, 4), round(v, 4), tint)
                    if key not in cache: cache[key] = s.vert(p, tint)
                    ids.append(cache[key])
                s.face(ids, box_uv(pts, scale), mat, smooth_)

    def decal(s, c, right, up, w, h, row):
        """Tulisan dari atlas decal (baris 0..3), menghadap right x up."""
        c, r, u = V(*c), unit(right) * w / 2, unit(up) * h / 2
        v1, v0 = 1 - row / 4, 1 - (row + 1) / 4
        ids = [s.vert(p) for p in (c - r - u, c + r - u, c + r + u, c - r + u)]
        s.face(ids, [(0, v0), (1, v0), (1, v1), (0, v1)], "decal")

    def rivet(s, p, normal, r=0.014, mat="paint", tint=WHITE):
        p, n = V(*p), unit(normal)
        e1 = unit(np.cross([0, 0, 1] if abs(n[2]) < 0.9 else [1, 0, 0], n)); e2 = np.cross(n, e1)
        ids = [s.vert(p + r * (e1 * math.cos(k * math.pi / 3) + e2 * math.sin(k * math.pi / 3)), tint) for k in range(6)]
        tip = s.vert(p + n * r * 0.7, tint)
        for k in range(6):
            s.face([ids[k], ids[(k + 1) % 6], tip], [(0, 0), (0.02, 0), (0.01, 0.02)], mat, True)

def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    _mats.clear(); make_textures()

def point_light(name, pos, watts, color=(1, 0.85, 0.65), parent=None):
    l = bpy.data.lights.new(name, "POINT"); l.energy = watts; l.color = color; l.shadow_soft_size = 0.08
    return (name, l, V(*pos), parent)

GAME = os.environ.get("GAME") == "1"

def fix_colors(path):
    """Exporter menaruh warna asli di COLOR_1; Godot hanya membaca COLOR_0."""
    b = open(path, "rb").read()
    n = struct.unpack("<I", b[12:16])[0]
    j = json.loads(b[20:20 + n])
    for m in j["meshes"]:
        for p in m["primitives"]:
            if "COLOR_1" in p["attributes"]:
                p["attributes"]["COLOR_0"] = p["attributes"].pop("COLOR_1")
    js = json.dumps(j, separators=(",", ":")).encode()
    js += b" " * (-len(js) % 4)
    rest = b[20 + n:]
    open(path, "wb").write(struct.pack("<III", 0x46546C67, 2, 20 + len(js) + len(rest))
                           + struct.pack("<II", len(js), 0x4E4F534A) + js + rest)

def finalize(asset, meshes, lights=(), floors=None, target=None):
    """Buat objek, bake AO ke vertex color, ekspor GLB."""
    sc = bpy.context.scene
    root = bpy.data.objects.new(asset, None); sc.collection.objects.link(root)
    byname = {None: (root, V(0, 0, 0)), asset: (root, V(0, 0, 0))}
    objs = []
    for m in meshes:
        me = bpy.data.meshes.new(m.name)
        me.from_pydata((np.array(m.v) - m.origin).tolist(), [], m.f)
        assert len(me.polygons) == len(m.f), m.name
        for k in m.mats: me.materials.append(material(k))
        uv = me.uv_layers.new(name="UVMap")
        uv.data.foreach_set("uv", np.array([c for f in m.uv for c in f], np.float32).ravel())
        me.polygons.foreach_set("material_index", np.array(m.mi, np.int32))
        me.polygons.foreach_set("use_smooth", np.array(m.sm, bool))
        a = me.color_attributes.new("Col", "FLOAT_COLOR", "POINT")
        rgba = np.ones((len(m.v), 4), np.float32); rgba[:, :3] = np.array(m.tint)
        a.data.foreach_set("color", rgba.ravel())
        me.update()
        ob = bpy.data.objects.new(m.name, me); sc.collection.objects.link(ob)
        par, porig = byname[m.parent]
        ob.parent = par; ob.location = tuple(m.origin - porig)
        byname[m.name] = (ob, m.origin)
        objs.append((ob, m))
    bpy.context.view_layer.update()
    sc.render.engine = "CYCLES"; sc.cycles.samples = 32
    sc.world = bpy.data.worlds.new("w"); sc.world.light_settings.distance = 0.25
    sc.render.bake.target = "VERTEX_COLORS"
    clear = {"glass", "lamp", "lamp_red", "screen", "decal"}
    for ob, m in objs:
        if set(m.mats) <= clear: ob.hide_render = True
    for ob, m in objs:
        if set(m.mats) <= clear: continue
        for p, _ in objs: p.select_set(False)
        ob.select_set(True); bpy.context.view_layer.objects.active = ob
        a = ob.data.color_attributes["Col"]
        keep = np.empty(len(a.data) * 4, np.float32); a.data.foreach_get("color", keep)
        ob.data.color_attributes.active_color = a
        bpy.ops.object.bake(type="AO")
        a = ob.data.color_attributes["Col"]
        ao = np.empty(len(a.data) * 4, np.float32); a.data.foreach_get("color", ao)
        fl = (floors or {}).get(m.name, (floors or {}).get("*", 0.45))
        k = fl + (1 - fl) * np.clip(ao.reshape(-1, 4)[:, :1], 0, 1)
        res = keep.reshape(-1, 4); res[:, :3] *= k
        a.data.foreach_set("color", res.ravel())
    for ob, m in objs: ob.hide_render = False
    if GAME:                                   # versi game: warna sRGB, tanpa tekstur & lampu
        for ob, m in objs:
            a = ob.data.color_attributes["Col"]
            c = np.empty(len(a.data) * 4, np.float32); a.data.foreach_get("color", c); c = c.reshape(-1, 4)
            x = np.clip(c[:, :3], 0, 1)
            c[:, :3] = np.where(x <= 0.0031308, x * 12.92, 1.055 * x ** (1 / 2.4) - 0.055)
            a.data.foreach_set("color", c.ravel())
        d = os.path.join(ROOT, "..", "game", "assets", "models"); os.makedirs(d, exist_ok=True)
        path = os.path.join(d, asset.lower() + ".glb")
        bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", export_image_format="NONE",
                                  export_lights=False, export_yup=True, export_cameras=False, export_tangents=False)
        fix_colors(path); report(path, check=False); return
    for name, l, pos, parent in lights:
        o = bpy.data.objects.new(name, l); sc.collection.objects.link(o)
        par, porig = byname[parent]; o.parent = par; o.location = tuple(pos - porig)
    path = f"{OUT}/{asset}.glb"
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", export_image_format="AUTO",
                              export_image_quality=88, export_lights=bool(lights), export_yup=True,
                              export_cameras=False, export_tangents=False,
                              export_import_convert_lighting_mode="COMPAT")
    report(path)

def report(path, check=True):
    b = open(path, "rb").read()
    j = json.loads(b[20:20 + struct.unpack("<I", b[12:16])[0]])
    A = j["accessors"]
    tris = sum(A[p["indices"]]["count"] // 3 for m in j["meshes"] for p in m["primitives"])
    vc = all("COLOR_0" in p["attributes"] for m in j["meshes"] for p in m["primitives"])
    print(f"GLB {os.path.basename(path)} tris={tris} MB={len(b)/1e6:.2f} mat={len(j['materials'])} "
          f"node={len(j['nodes'])} vcolor={vc} lights={len(j.get('extensions', {}).get('KHR_lights_punctual', {}).get('lights', []))}")
    assert not check or 30000 <= tris <= 45000, f"segitiga di luar rentang: {tris}"

# ------------------------------------------------------------------ roda & bogie
def wheelset(name, y, R, parent, n=30):
    """Satu gandar (as + 2 roda), origin di sumbu -> putar di sumbu X."""
    w = Mesh(name, (0, y, R), parent)
    for side in (-1, 1):
        prof = [(0.50, 0.0), (0.50, 0.16), (0.505, R - 0.06), (0.505, R + 0.026), (0.518, R + 0.028),
                (0.536, R + 0.003), (0.60, R - 0.002), (0.636, R - 0.007), (0.646, R - 0.025),
                (0.646, R - 0.075), (0.612, R - 0.095), (0.612, 0.15), (0.668, 0.125), (0.668, 0.0)]
        mats = ["steel"] * 4 + ["shine"] * 3 + ["rust"] + ["rust"] + ["steel"] * 4
        w.lathe((0, y, R), (side, 0, 0), prof, n, "steel", WHITE, mats=mats)
        for k in range(6):                                   # baut muka roda: putaran terlihat
            a = k * math.pi / 3
            c = (side * 0.612, y + math.cos(a) * R * 0.56, R + math.sin(a) * R * 0.56)
            w.cyl(c, (c[0] + side * 0.028, c[1], c[2]), 0.028, "shine", n=6)
    w.cyl((-0.50, y, R), (0.50, y, R), 0.082, "steel", n=12, caps=False)
    return w

def spring(mesh, x, y, z0, z1, r=0.085, turns=4, wire=0.018):
    N = turns * 6
    mesh.tube([(x + r * math.cos(i / 6 * 2 * math.pi), y + r * math.sin(i / 6 * 2 * math.pi), z0 + (z1 - z0) * i / N)
               for i in range(N + 1)], wire, "steel", (0.55, 0.55, 0.55), n=4)
    for z in (z0 - 0.02, z1):
        mesh.cyl((x, y, z), (x, y, z + 0.02), r + 0.025, "steel", n=8)

def bogie(name, yc, axles, R, parent):
    """Rangka bogie; anak-anaknya gandar roda. Pivot di tengah (putar sumbu vertikal)."""
    b = Mesh(name, (0, yc, R), parent)
    half = max(abs(a) for a in axles) + 0.55
    zt = R + 0.33
    dark = (0.45, 0.45, 0.46)
    for s in (-1, 1):
        prof = [(-half, zt - 0.05), (-half + 0.1, zt - 0.17)]
        for a in axles:
            prof += [(a - 0.27, zt - 0.17), (a - 0.19, zt - 0.08), (a + 0.19, zt - 0.08), (a + 0.27, zt - 0.17)]
        prof += [(half - 0.1, zt - 0.17), (half, zt - 0.05), (half, zt + 0.07), (-half, zt + 0.07)]
        b.extrude([(s * 0.80, yc + y, z) for y, z in prof], (s * 0.12, 0, 0), "steel", dark)
        b.box((s * 0.86, yc, zt + 0.085), (0.16, half * 2, 0.03), "steel", dark, 0.008)
        for a in axles:
            b.box((s * 0.775, yc + a, R), (0.21, 0.34, 0.30), "steel", dark, 0.04)
            b.cyl((s * 0.86, yc + a, R), (s * 0.945, yc + a, R), 0.115, "steel", dark, n=12)
            b.cyl((s * 0.945, yc + a, R), (s * 0.975, yc + a, R), 0.062, "shine", n=10)
            for k in range(4):
                an = math.pi / 4 + k * math.pi / 2
                p = (s * 0.945, yc + a + 0.088 * math.cos(an), R + 0.088 * math.sin(an))
                b.cyl(p, (p[0] + s * 0.02, p[1], p[2]), 0.016, "shine", n=6)
            for d in (-0.21, 0.21):
                spring(b, s * 0.745, yc + a + d, R + 0.05, zt - 0.1, 0.06, 3, 0.015)
            for d in (-1, 1):                                # sepatu rem
                ang = [d * (R + 0.025), d * (R + 0.085)]
                b.box((s * 0.575, yc + a + d * (R + 0.04), R + 0.02), (0.085, 0.065, 0.25), "rust", WHITE, 0.015)
                b.tube([(s * 0.575, yc + a + d * (R + 0.07), R + 0.1), (s * 0.66, yc + a + d * (R + 0.07), zt - 0.1)], 0.022, "steel", dark)
        b.tube([(s * 0.93, yc - half + 0.2, zt + 0.0), (s * 0.95, yc, zt - 0.02), (s * 0.93, yc + half - 0.2, zt)], 0.02, "steel", dark)
        spring(b, s * 0.94, yc, zt - 0.12, zt + 0.12, 0.075, 4, 0.02)
    mids = [(a + c) / 2 for a, c in zip(axles, axles[1:])]
    for y in mids + [-half + 0.08, half - 0.08]:
        b.box((0, yc + y, zt), (1.62, 0.14, 0.13), "steel", dark, 0.025)
    b.cyl((0, yc, zt + 0.05), (0, yc, zt + 0.2), 0.24, "steel", dark, n=18)
    meshes = [b]
    for i, a in enumerate(axles):
        meshes.append(wheelset(f"{name}_Gandar_{i + 1}", yc + a, R, name))
    return meshes
