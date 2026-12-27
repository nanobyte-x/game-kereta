"""Alat bersama Last Train: material, bake cahaya ke tekstur, ekspor GLB.

Koordinat model: Blender (x kanan, y maju, z atas); z=0 = kepala rel.
Di Godot: (x, z, -y). Fungsi g() melakukan konversi untuk data JSON.
"""
import bpy, math, os, json
import numpy as np
from lib import Mesh, V, unit, lin, newell, font
import tekstur

ROOT = os.path.dirname(os.path.abspath(__file__))
TEX = tekstur.TEX
OUT = os.path.abspath(os.path.join(ROOT, "..", "..", "assets", "lt"))
os.makedirs(OUT, exist_ok=True)
CEPAT = os.environ.get("CEPAT") == "1"     # bake kasar untuk uji

F = 1.25          # tinggi lantai kereta / peron di atas kepala rel
TINGGI = 2.4      # tinggi ruang dalam

def g(p):
    """Titik Blender -> Godot."""
    return [round(float(p[0]), 3), round(float(p[2]), 3), round(float(-p[1]), 3)]

# ------------------------------------------------------------------ material
# nama: (tekstur, warna sRGB pengali, roughness, emisi)
SPEC = {}

def mat(nama, tex=None, rgb=(255, 255, 255), rough=0.75, emit=None, kuat=0.0, alpha=None):
    SPEC[nama] = dict(tex=tex, color=lin(rgb), rough=rough, emit=None if emit is None else lin(emit), kuat=kuat, alpha=alpha)
    return nama

mat("dinding", "bersih.jpg", (238, 238, 236), 0.6)
mat("dinding2", "bersih.jpg", (222, 224, 224), 0.55)
mat("plafon", "bersih.jpg", (232, 232, 230), 0.65)
mat("papan_alat", "polos.jpg", (64, 78, 88), 0.8)
mat("pintu", "bersih.jpg", (200, 205, 208), 0.5)          # daun pintu bersih
mat("rangka", "baja.jpg", (92, 90, 88), 0.5)
mat("gelap", "baja.jpg", (48, 48, 52), 0.55)
mat("hitam", "polos.jpg", (24, 24, 26), 0.45)
mat("karet", "polos.jpg", (20, 20, 22), 0.85)
mat("baja", "baja.jpg", (170, 170, 172), 0.35)
mat("lantai", "ubin.jpg", (190, 180, 165), 0.7)
mat("kayu", "kayu.jpg", (230, 220, 210), 0.55)
mat("kayu_tua", "kayu.jpg", (150, 128, 110), 0.55)
mat("kain", "kain.jpg", (70, 74, 96), 0.95)
mat("kain_abu", "kain.jpg", (80, 80, 86), 0.95)
mat("kain_krem", "kain.jpg", (178, 164, 140), 0.95)
mat("kain_coklat", "kain.jpg", (138, 106, 78), 0.95)
mat("kain_merah", "kain.jpg", (128, 44, 38), 0.95)
mat("selimut", "kotak_biru.jpg", (255, 255, 255), 0.95)
mat("selimut_merah", "kotak_merah.jpg", (255, 255, 255), 0.95)
mat("karpet", "karpet.jpg", (255, 255, 255), 0.98)
mat("karpet_merah", "karpet_merah.jpg", (255, 255, 255), 0.98)
mat("hijau_peti", "logam.jpg", (86, 94, 68), 0.5)
mat("merah", "logam.jpg", (176, 40, 32), 0.4)
mat("kuning", "logam.jpg", (222, 170, 40), 0.45)
mat("biru", "logam.jpg", (52, 84, 128), 0.45)
mat("genset", "logam.jpg", (92, 112, 100), 0.45)
mat("putih", "logam.jpg", (232, 232, 228), 0.4)
mat("pot", "polos.jpg", (226, 220, 206), 0.6)
mat("tanah", "polos.jpg", (58, 42, 30), 1.0)
mat("daun", "polos.jpg", (62, 108, 48), 0.8)
mat("kertas", "polos.jpg", (228, 220, 200), 0.9)
mat("buku1", "kain.jpg", (128, 48, 40), 0.8)
mat("buku2", "kain.jpg", (48, 70, 100), 0.8)
mat("buku3", "kain.jpg", (150, 122, 66), 0.8)
mat("buku4", "kain.jpg", (60, 96, 72), 0.8)
for nm, tx in (("peta", "peta.jpg"), ("poster1", "poster_bertahan.jpg"), ("poster2", "poster_harapan.jpg"), ("poster3", "poster_promo.jpg"),
               ("papan_toko", "toko.jpg"), ("st1", "st_cemara.jpg"), ("st2", "st_pinus.jpg"), ("papan_genset", "panel_status.jpg"),
               ("papan_karyawan", "karyawan.jpg"), ("info", "info.jpg")):
    mat(nm, tx, (255, 255, 255), 0.8)
mat("e_laptop", "laptop.jpg", (20, 20, 20), 0.4, (170, 200, 255), 1.0)
mat("e_radio", "radio.jpg", (20, 20, 20), 0.4, (170, 255, 200), 1.0)
mat("e_lampu", None, (255, 240, 205), 0.5, (255, 196, 122), 9.0)      # panel lampu plafon
mat("e_lentera", None, (255, 225, 170), 0.5, (255, 168, 72), 7.0)
mat("e_bohlam", None, (255, 235, 200), 0.5, (255, 190, 110), 16.0)
mat("e_mati", "polos.jpg", (120, 120, 112), 0.4)
mat("e_hijau", None, (90, 255, 130), 0.5, (60, 255, 110), 3.0)
mat("e_merah", None, (255, 90, 70), 0.5, (255, 50, 30), 3.0)
mat("e_dingin", None, (220, 240, 255), 0.5, (185, 220, 255), 6.0)

_bm = {}

def _bmat(nama, gambar):
    if nama in _bm: return _bm[nama]
    s = SPEC[nama]
    m = bpy.data.materials.new(nama); m.use_nodes = True
    N, K = m.node_tree.nodes, m.node_tree.links
    b = N["Principled BSDF"]
    b.inputs["Roughness"].default_value = s["rough"]
    b.inputs["Specular IOR Level"].default_value = 0.15
    att = N.new("ShaderNodeVertexColor"); att.layer_name = "Col"
    mul = N.new("ShaderNodeMix"); mul.data_type = "RGBA"; mul.blend_type = "MULTIPLY"
    mul.inputs[0].default_value = 1.0
    K.new(att.outputs["Color"], mul.inputs[7])
    if s["tex"]:
        uv = N.new("ShaderNodeUVMap"); uv.uv_map = "UVMap"
        t = N.new("ShaderNodeTexImage"); t.image = bpy.data.images.load(f"{TEX}/{s['tex']}", check_existing=True)
        K.new(uv.outputs["UV"], t.inputs["Vector"])
        m2 = N.new("ShaderNodeMix"); m2.data_type = "RGBA"; m2.blend_type = "MULTIPLY"
        m2.inputs[0].default_value = 1.0
        m2.inputs[7].default_value = (*s["color"], 1)
        K.new(t.outputs["Color"], m2.inputs[6])
        K.new(m2.outputs[2], mul.inputs[6])
    else:
        mul.inputs[6].default_value = (*s["color"], 1)
    K.new(mul.outputs[2], b.inputs["Base Color"])
    if s["emit"]:
        if s["tex"]:
            m3 = N.new("ShaderNodeMix"); m3.data_type = "RGBA"; m3.blend_type = "MULTIPLY"
            m3.inputs[0].default_value = 1.0
            m3.inputs[7].default_value = (*s["emit"], 1)
            K.new(t.outputs["Color"], m3.inputs[6]); K.new(m3.outputs[2], b.inputs["Emission Color"])
        else:
            b.inputs["Emission Color"].default_value = (*s["emit"], 1)
        b.inputs["Emission Strength"].default_value = s["kuat"]
    tn = N.new("ShaderNodeTexImage"); tn.image = gambar; tn.name = "BAKE"
    N.active = tn
    _bm[nama] = m
    return m

def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    _bm.clear()
    if not os.path.exists(f"{TEX}/bersih.jpg"):
        tekstur.buat()

# ------------------------------------------------------------------ objek
def objek(m: Mesh, gambar=None, warna=True):
    me = bpy.data.meshes.new(m.name)
    me.from_pydata((np.array(m.v) - m.origin).tolist(), [], m.f)
    assert len(me.polygons) == len(m.f), m.name
    for k in m.mats:
        me.materials.append(_bmat(k, gambar) if gambar is not None else bpy.data.materials.get(k) or bpy.data.materials.new(k))
    uv = me.uv_layers.new(name="UVMap")
    uv.data.foreach_set("uv", np.array([c for f in m.uv for c in f], np.float32).ravel())
    me.polygons.foreach_set("material_index", np.array(m.mi, np.int32))
    me.polygons.foreach_set("use_smooth", np.array(m.sm, bool))
    if warna:
        a = me.color_attributes.new("Col", "FLOAT_COLOR", "POINT")
        rgba = np.ones((len(m.v), 4), np.float32); rgba[:, :3] = np.array(m.tint)
        a.data.foreach_set("color", rgba.ravel())
    me.update()
    ob = bpy.data.objects.new(m.name, me)
    bpy.context.scene.collection.objects.link(ob)
    ob.location = tuple(m.origin)
    return ob

def lampu_area(pos, watt, ukuran=0.3, rgb=(255, 190, 120), arah=None):
    l = bpy.data.lights.new("a", "AREA"); l.energy = watt; l.color = lin(rgb); l.size = ukuran
    o = bpy.data.objects.new("a", l); bpy.context.scene.collection.objects.link(o); o.location = pos
    if arah is not None:
        from mathutils import Vector
        o.rotation_euler = Vector(arah).to_track_quat("-Z", "Y").to_euler()
    return o

def lampu_titik(pos, watt, rgb=(255, 170, 90), radius=0.06):
    l = bpy.data.lights.new("p", "POINT"); l.energy = watt; l.color = lin(rgb); l.shadow_soft_size = radius
    o = bpy.data.objects.new("p", l); bpy.context.scene.collection.objects.link(o); o.location = pos
    return o

def dunia(rgb=(150, 170, 200), kuat=0.6):
    w = bpy.data.worlds.new("w"); bpy.context.scene.world = w; w.use_nodes = True
    bg = w.node_tree.nodes["Background"]
    bg.inputs["Color"].default_value = (*lin(rgb), 1)
    bg.inputs["Strength"].default_value = kuat

def _unwrap(objs, margin):
    for o in bpy.context.scene.objects: o.select_set(False)
    for o in objs:
        me = o.data
        lm = me.uv_layers.new(name="LM")
        me.uv_layers.active = lm
        o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.smart_project(angle_limit=1.15, island_margin=0.0, area_weight=0.0)
    bpy.ops.uv.select_all(action="SELECT")
    bpy.ops.uv.average_islands_scale()
    bpy.ops.uv.pack_islands(rotate=True, margin_method="FRACTION", margin=margin)
    bpy.ops.object.mode_set(mode="OBJECT")

def _denoise(img):
    sc = bpy.context.scene
    nt = bpy.data.node_groups.new("cmp", "CompositorNodeTree")
    sc.compositing_node_group = nt
    n = nt.nodes.new("CompositorNodeImage"); n.image = img
    d = nt.nodes.new("CompositorNodeDenoise")
    nt.links.new(n.outputs["Image"], d.inputs["Image"])
    nt.interface.new_socket(name="Image", in_out="OUTPUT", socket_type="NodeSocketColor")
    o = nt.nodes.new("NodeGroupOutput")
    nt.links.new(d.outputs["Image"], o.inputs[0])
    cam = bpy.data.cameras.new("c"); co = bpy.data.objects.new("c", cam); sc.collection.objects.link(co); sc.camera = co
    sc.render.resolution_x, sc.render.resolution_y = img.size
    sc.render.resolution_percentage = 100
    sc.view_settings.view_transform = "Standard"
    sc.render.image_settings.file_format = "OPEN_EXR"
    sembunyi = [ob for ob in sc.objects if ob.type == "MESH" and not ob.hide_render]
    for ob in sembunyi: ob.hide_render = True
    sc.cycles.samples = 1
    bpy.ops.render.render(write_still=False)
    p = os.path.join(bpy.app.tempdir, "dn.exr")
    bpy.data.images["Render Result"].save_render(p)
    x = bpy.data.images.load(p)
    a = np.empty(img.size[0] * img.size[1] * 4, np.float32); x.pixels.foreach_get(a)
    bpy.data.images.remove(x)
    for ob in sembunyi: ob.hide_render = False
    return a.reshape(img.size[1], img.size[0], 4)

def _srgb(x):
    return np.where(x <= 0.0031308, x * 12.92, 1.055 * np.clip(x, 0, None) ** (1 / 2.4) - 0.055)

def bake(objs, gambar, nama, exposure=1.0, samples=48, margin=0.0016):
    from PIL import Image
    sc = bpy.context.scene
    sc.render.engine = "CYCLES"
    sc.cycles.samples = 8 if CEPAT else samples
    sc.cycles.max_bounces = 4
    sc.cycles.sample_clamp_indirect = 4.0
    sc.render.bake.margin = 6
    _unwrap(objs, margin)
    for o in sc.objects: o.select_set(False)
    for o in objs: o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    bpy.ops.object.bake(type="COMBINED", pass_filter={"DIRECT", "INDIRECT", "DIFFUSE", "EMIT", "COLOR"}, use_clear=True)
    a = _denoise(gambar)
    x = np.clip(a[..., :3], 0, None) * exposure
    x = x * (1 + x / 9.0) / (1 + x)      # kurva lembut: bayangan tidak gosong, lampu tidak pecah
    x = _srgb(np.clip(x, 0, 1))
    Image.fromarray((x[::-1] * 255 + 0.5).astype(np.uint8)).save(os.path.join(OUT, nama + ".jpg"), quality=90)
    print("BAKE", nama, "rata-rata", float(x.mean()))

def _bersihkan(o, nama_mat):
    me = o.data
    if "LM" in me.uv_layers:
        me.uv_layers.remove(me.uv_layers["UVMap"])
        me.uv_layers["LM"].name = "UVMap"
    while me.color_attributes:
        me.color_attributes.remove(me.color_attributes[0])
    m = bpy.data.materials.get(nama_mat) or bpy.data.materials.new(nama_mat)
    me.materials.clear(); me.materials.append(m)
    me.polygons.foreach_set("material_index", np.zeros(len(me.polygons), np.int32))

def ekspor(objs, nama):
    for o in bpy.context.scene.objects: o.select_set(False)
    for o in objs: o.select_set(True)
    path = os.path.join(OUT, nama + ".glb")
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", export_image_format="NONE", use_selection=True,
                              export_lights=False, export_yup=True, export_cameras=False, export_tangents=False,
                              export_materials="EXPORT")
    tri = sum(sum(len(p.vertices) - 2 for p in o.data.polygons) for o in objs)
    print("GLB", nama, "segitiga", tri, "KB", os.path.getsize(path) // 1024)

def ekspor_baked(statis, gambar_nama, lain, nama):
    """statis: objek yang di-bake; lain: {material: [objek]} tanpa bake (kaca, lampu)."""
    for o in statis: _bersihkan(o, "baked_" + gambar_nama)
    semua = list(statis)
    for m, daftar in lain.items():
        for o in daftar:
            _bersihkan(o, m); semua.append(o)
    ekspor(semua, nama)

def simpan_json(nama, data):
    with open(os.path.join(OUT, nama + ".json"), "w") as f:
        json.dump(data, f, separators=(",", ":"))

# ------------------------------------------------------------------ bantu bentuk
def papan(m, c, right, up, w, h, mat_):
    """Bidang bertekstur penuh (UV 0..1) menghadap right x up."""
    c, r, u = V(*c), unit(right) * w / 2, unit(up) * h / 2
    pts = [c - r - u, c + r - u, c + r + u, c - r + u]
    ids = [m.vert(p) for p in pts]
    m.face(ids, [(0, 0), (1, 0), (1, 1), (0, 1)], mat_)

def kotak(m, x0, x1, y0, y1, z0, z1, mat_, tint=(1, 1, 1), bevel=0.0, scale=1.0):
    m.box(((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2), (x1 - x0, y1 - y0, z1 - z0), mat_, tint, bevel, scale=scale)

def bingkai(m, pts, r, mat_, n=6):
    for a, b in zip(pts, pts[1:] + pts[:1]):
        m.tube([a, b], r, mat_, n=n)
