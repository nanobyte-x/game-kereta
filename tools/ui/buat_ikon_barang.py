"""Gambar petak barang untuk Toko & Inventaris -> assets/ui/barang.png (128 px, 8 per baris).

Barang dirender dari model jadi (assets/lt/benda.glb + benda.jpg) sehingga sama dengan di game.
Senjata (belum punya model) digambar sebagai siluet. Jalankan sesudah perabot.py:
    python3 tools/ui/buat_ikon_barang.py
Urutan petak dibaca dari src/Dagang.gd (const IKON).
"""
import os, re, math, tempfile
import bpy
from mathutils import Vector
from PIL import Image, ImageDraw, ImageFilter

AKAR = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
LT = os.path.join(AKAR, "assets", "lt")
P = 128

def urutan():
    s = open(os.path.join(AKAR, "src", "Dagang.gd"), encoding="utf-8").read()
    isi = re.search(r"const IKON := \[(.*?)\]", s, re.S).group(1)
    return re.findall(r'"([^"]+)"', isi)

# ---------------------------------------------------------------- render barang
def siapkan():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=os.path.join(LT, "benda.glb"))
    m = bpy.data.materials.new("ikon")
    m.use_nodes = True
    n = m.node_tree.nodes
    n.clear()
    tex = n.new("ShaderNodeTexImage")
    tex.image = bpy.data.images.load(os.path.join(LT, "benda.jpg"))
    e = n.new("ShaderNodeEmission")
    e.inputs["Strength"].default_value = 1.12
    o = n.new("ShaderNodeOutputMaterial")
    m.node_tree.links.new(tex.outputs["Color"], e.inputs["Color"])
    m.node_tree.links.new(e.outputs["Emission"], o.inputs["Surface"])
    benda = {}
    for ob in list(bpy.context.scene.objects):
        if ob.type == "MESH":
            ob.data.materials.clear()
            ob.data.materials.append(m)
            benda[ob.name] = ob
    sc = bpy.context.scene
    sc.render.engine = "CYCLES"
    sc.cycles.samples = 12
    sc.cycles.use_denoising = False
    sc.render.film_transparent = True
    sc.render.resolution_x = sc.render.resolution_y = P * 2
    sc.view_settings.view_transform = "Standard"
    sc.render.image_settings.file_format = "PNG"
    sc.render.image_settings.color_mode = "RGBA"
    cam = bpy.data.cameras.new("k")
    cam.type = "ORTHO"
    k = bpy.data.objects.new("k", cam)
    sc.collection.objects.link(k)
    sc.camera = k
    return benda, k

def render(benda, kamera, kid):
    for n, ob in benda.items():
        ob.hide_render = n != kid
    ob = benda[kid]
    bpy.context.view_layer.update()
    titik = [ob.matrix_world @ Vector(c) for c in ob.bound_box]
    pusat = sum(titik, Vector()) / 8
    # pandangan serong dari depan-atas
    arah = Vector((0.55, -0.75, 0.62)).normalized()
    if kid in ("kompas", "perban"):
        arah = Vector((0.2, -0.55, 0.85)).normalized()
    q = (-arah).to_track_quat("-Z", "Y")
    kamera.location = pusat + arah * 5
    kamera.rotation_euler = q.to_euler()
    inv = q.to_matrix().inverted()
    lokal = [inv @ (t - pusat) for t in titik]
    lebar = max(p.x for p in lokal) - min(p.x for p in lokal)
    tinggi = max(p.y for p in lokal) - min(p.y for p in lokal)
    kamera.data.ortho_scale = max(lebar, tinggi) * 1.06
    f = os.path.join(tempfile.gettempdir(), "ikon_%s.png" % kid)
    bpy.context.scene.render.filepath = f
    bpy.ops.render.render(write_still=True)
    return Image.open(f).convert("RGBA")

# ---------------------------------------------------------------- siluet senjata (kanvas 512)
BAJA, BAJA_T, GELAP = (176, 188, 204), (118, 130, 150), (66, 74, 90)
KAYU, KAYU_T, MERAH, KUNINGAN = (168, 112, 62), (120, 76, 42), (196, 62, 48), (218, 170, 70)

def kanvas():
    im = Image.new("RGBA", (512, 512), (0, 0, 0, 0))
    return im, ImageDraw.Draw(im)

def pisau(d):
    d.polygon([(196, 226), (420, 226), (482, 252), (428, 284), (196, 284)], BAJA)
    d.polygon([(196, 262), (438, 262), (428, 284), (196, 284)], BAJA_T)
    d.rounded_rectangle([172, 200, 198, 312], 8, GELAP)
    d.rounded_rectangle([42, 228, 174, 288], 22, KAYU)
    for x in (72, 110, 148):
        d.ellipse([x - 8, 250, x + 8, 266], BAJA)

def tongkat(d):
    d.rounded_rectangle([40, 232, 476, 280], 24, KAYU)
    d.rounded_rectangle([40, 262, 476, 280], 9, KAYU_T)
    d.rounded_rectangle([40, 228, 164, 284], 18, GELAP)
    for x in range(58, 160, 22):
        d.line([(x, 230), (x + 16, 282)], BAJA_T, 6)
    d.rounded_rectangle([438, 228, 476, 284], 10, BAJA)

def kapak(d):
    d.rounded_rectangle([40, 240, 440, 282], 18, KAYU)
    d.rounded_rectangle([40, 266, 440, 282], 7, KAYU_T)
    d.rounded_rectangle([40, 236, 130, 286], 14, GELAP)
    d.polygon([(352, 224), (430, 224), (430, 296), (408, 300), (446, 384), (340, 384), (372, 298), (352, 296)], MERAH)
    d.polygon([(340, 384), (446, 384), (436, 362), (352, 362)], BAJA)
    d.polygon([(362, 224), (420, 224), (410, 176), (388, 196)], GELAP)

def pistol(d):
    d.rounded_rectangle([96, 172, 430, 250], 12, BAJA)
    d.rectangle([96, 224, 430, 250], BAJA_T)
    for x in range(112, 176, 16):
        d.line([(x, 182), (x, 222)], GELAP, 7)
    d.rectangle([430, 190, 452, 224], GELAP)
    d.rectangle([108, 158, 132, 174], GELAP)
    d.rectangle([396, 158, 412, 174], GELAP)
    d.polygon([(120, 248), (246, 248), (202, 420), (100, 420), (92, 392)], GELAP)
    d.polygon([(132, 272), (210, 272), (182, 392), (118, 392)], KAYU_T)
    d.rectangle([236, 248, 322, 270], BAJA_T)
    d.arc([226, 224, 326, 330], 0, 180, BAJA_T, 14)
    d.line([(264, 262), (252, 300)], GELAP, 12)

def ak47(d):
    d.polygon([(14, 246), (128, 226), (130, 276), (40, 322), (14, 316)], KAYU)
    d.rectangle([126, 224, 300, 272], GELAP)
    d.rounded_rectangle([140, 208, 292, 228], 8, BAJA_T)
    d.polygon([(150, 270), (190, 270), (170, 356), (130, 350)], KAYU_T)
    d.polygon([(236, 270), (290, 270), (312, 330), (346, 376), (298, 398), (260, 350), (240, 310)], BAJA_T)
    d.rounded_rectangle([298, 228, 390, 272], 10, KAYU)
    d.rectangle([298, 212, 392, 228], GELAP)
    d.rectangle([390, 240, 500, 258], BAJA)
    d.polygon([(456, 240), (468, 196), (480, 196), (484, 240)], GELAP)

def sks(d):
    d.polygon([(12, 250), (96, 232), (190, 234), (384, 242), (384, 276), (176, 278), (140, 306), (30, 322), (12, 316)], KAYU)
    d.polygon([(30, 300), (140, 286), (140, 306), (30, 322)], KAYU_T)
    d.rectangle([164, 214, 278, 240], GELAP)
    d.ellipse([186, 196, 206, 216], BAJA_T)
    d.rectangle([276, 224, 408, 244], KAYU_T)
    d.rectangle([382, 248, 500, 262], BAJA)
    d.polygon([(232, 278), (280, 278), (288, 328), (244, 324)], BAJA_T)
    d.arc([184, 262, 240, 316], 0, 180, GELAP, 10)
    d.polygon([(470, 244), (480, 214), (492, 214), (492, 248)], GELAP)
    d.line([(388, 272), (488, 272)], BAJA_T, 9)

def mg3(d):
    d.polygon([(14, 228), (110, 222), (112, 280), (60, 290), (14, 330)], GELAP)
    d.rectangle([110, 222, 260, 282], BAJA_T)
    d.rectangle([130, 202, 210, 222], GELAP)
    d.polygon([(150, 280), (192, 280), (170, 362), (130, 356)], GELAP)
    d.rectangle([260, 232, 450, 272], GELAP)
    for x in range(278, 440, 40):
        d.rounded_rectangle([x, 240, x + 24, 264], 10, BAJA)
    d.rectangle([450, 240, 498, 262], BAJA)
    d.line([(418, 272), (380, 384)], BAJA_T, 16)
    d.line([(424, 272), (466, 384)], BAJA_T, 16)
    for i in range(6):
        d.rounded_rectangle([222 + i * 4, 286 + i * 22, 262 + i * 4, 302 + i * 22], 6, KUNINGAN)

def m60(d):
    d.polygon([(14, 220), (108, 230), (110, 276), (14, 310)], GELAP)
    d.rectangle([106, 224, 290, 280], (88, 100, 82))
    d.polygon([(132, 278), (176, 278), (156, 362), (114, 356)], GELAP)
    d.arc([204, 150, 300, 250], 180, 340, GELAP, 16)
    d.rounded_rectangle([286, 236, 382, 280], 12, (88, 100, 82))
    d.rectangle([286, 216, 436, 236], GELAP)
    d.rectangle([380, 236, 500, 256], BAJA_T)
    d.rectangle([478, 228, 500, 264], GELAP)
    d.line([(400, 260), (356, 368)], GELAP, 14)
    d.line([(410, 260), (448, 368)], GELAP, 14)
    d.rectangle([210, 280, 286, 344], (104, 116, 92))
    for i in range(5):
        d.rounded_rectangle([292 + i * 16, 288 + i * 6, 302 + i * 16, 332 + i * 6], 4, KUNINGAN)

def inventaris(d):
    d.arc([184, 70, 328, 220], 180, 360, (158, 92, 36), 30)
    d.rounded_rectangle([112, 130, 400, 440], 90, (158, 92, 36))
    d.rounded_rectangle([126, 144, 386, 426], 78, (237, 143, 46))
    d.rounded_rectangle([160, 278, 352, 400], 36, (28, 72, 140))
    d.rounded_rectangle([170, 288, 342, 390], 28, (52, 128, 217))
    d.rounded_rectangle([234, 254, 278, 312], 12, (255, 217, 89))

SILUET = {"pisau": (pisau, 40), "tongkat": (tongkat, 40), "kapak": (kapak, 38), "pistol": (pistol, 0),
          "ak47": (ak47, 28), "sks": (sks, 30), "mg3": (mg3, 24), "m60": (m60, 24), "inventaris": (inventaris, 0)}

def siluet(kid):
    fn, putar = SILUET[kid]
    im, d = kanvas()
    fn(d)
    im = im.rotate(putar, Image.BICUBIC, expand=True)
    im = im.crop(im.getbbox())
    k = 236.0 / max(im.size)
    im = im.resize((int(im.width * k), int(im.height * k)), Image.LANCZOS)
    out = Image.new("RGBA", (P * 2, P * 2), (0, 0, 0, 0))
    out.paste(im, ((P * 2 - im.width) // 2, (P * 2 - im.height) // 2))
    return out

def bertepi(im):
    """Kecilkan ke petak dan beri tepi gelap tipis supaya terbaca di latar biru tua."""
    a = im.getchannel("A")
    tepi = Image.new("RGBA", im.size, (5, 9, 20, 0))
    tepi.putalpha(a.filter(ImageFilter.MaxFilter(7)).point(lambda v: int(v * 0.85)))
    tepi.alpha_composite(im)
    return tepi.resize((P, P), Image.LANCZOS)

def main():
    ids = urutan()
    atlas = Image.new("RGBA", (P * 8, P * ((len(ids) + 7) // 8)), (0, 0, 0, 0))
    benda, kamera = siapkan()
    for i, kid in enumerate(ids):
        im = siluet(kid) if kid in SILUET else render(benda, kamera, kid)
        atlas.paste(bertepi(im), ((i % 8) * P, (i // 8) * P))
        print(kid, end=" ", flush=True)
    atlas.save(os.path.join(AKAR, "assets", "ui", "barang.png"), optimize=True)
    print("\nbarang.png", atlas.size)

if __name__ == "__main__":
    main()
