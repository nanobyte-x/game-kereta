"""Lobby: alun-alun 30 x 30 m dikelilingi stasiun, rumah, toko, kelas, papan misi, pencapaian,
dan teras belakang dengan patung lokomotif emas. Keluaran: assets/lt/lobi*.glb/.jpg + lobi.json.

    python3 tools/model/lobi.py          # CEPAT=1 untuk bake kasar
"""
import math, random, os
import numpy as np
from PIL import Image, ImageDraw
from lt import *
import lt
from lt import _bersihkan
from lib import fnoise, smooth, mix
import tekstur

PI = math.pi
TEX_LT = tekstur.TEX

# ------------------------------------------------------------------ tekstur
def _simpan(im, nama):
    im.convert("RGB").save(os.path.join(TEX_LT, nama), quality=92)

# siluet lokomotif tampak depan, dipakai di lantai dan spanduk
def _siluet(d, cx, cy, s, isi, lubang):
    d.rounded_rectangle([cx - 0.62 * s, cy - 0.85 * s, cx + 0.62 * s, cy + 0.5 * s], radius=0.28 * s, fill=isi)
    d.rectangle([cx - 0.2 * s, cy - 1.02 * s, cx + 0.2 * s, cy - 0.83 * s], fill=isi)
    for k in (-1, 1):
        d.rounded_rectangle([cx + k * 0.3 * s - 0.2 * s, cy - 0.6 * s, cx + k * 0.3 * s + 0.2 * s, cy - 0.18 * s], radius=0.07 * s, fill=lubang)
        d.ellipse([cx + k * 0.33 * s - 0.11 * s, cy + 0.08 * s, cx + k * 0.33 * s + 0.11 * s, cy + 0.3 * s], fill=lubang)
    d.polygon([(cx - 0.75 * s, cy + 0.86 * s), (cx + 0.75 * s, cy + 0.86 * s), (cx + 0.45 * s, cy + 0.54 * s), (cx - 0.45 * s, cy + 0.54 * s)], fill=isi)
    for k in (-0.2, 0.2):
        d.line([(cx + k * s, cy + 0.54 * s), (cx + k * 1.9 * s, cy + 0.86 * s)], fill=lubang, width=max(1, int(0.06 * s)))

def tekstur_lobi():
    random.seed(31)
    # lantai alun-alun: ubin 1 m, cincin melingkar di sekitar kotak cahaya, lambang kereta
    n = 2048; luas = 32.0; k = n / luas
    a = fnoise(n, 1.6, seed=91); b = fnoise(n, 0.4, seed=92)
    col = np.ones((n, n, 3)) * [203, 190, 184] + ((a - 0.5) * 26 + (b - 0.5) * 12)[..., None]
    yy, xx = np.mgrid[0:n, 0:n]
    acak = np.random.default_rng(3).integers(-9, 10, size=(40, 40))
    col += acak[(yy / k).astype(int), (xx / k).astype(int)][..., None]
    nat = (((xx / k) % 1.0) < 0.025) | (((yy / k) % 1.0) < 0.025)
    col[nat] = col[nat] * 0.78
    im = Image.fromarray(np.clip(col, 0, 255).astype(np.uint8))
    d = ImageDraw.Draw(im)
    P = lambda x, y: ((x + 16) * k, (16 - y) * k)          # koordinat model -> piksel
    def cincin(x, y, r0, r1, warna):
        cx, cy = P(x, y)
        d.ellipse([cx - r1 * k, cy - r1 * k, cx + r1 * k, cy + r1 * k], outline=warna, width=max(1, int((r1 - r0) * k)))
    gelap, terang, emas = (122, 116, 140), (232, 224, 214), (196, 158, 92)
    cincin(0, 0, 3.1, 3.55, gelap); cincin(0, 0, 3.55, 3.7, emas)
    cincin(0, 0, 6.0, 6.5, gelap); cincin(0, 0, 9.3, 9.55, gelap)
    for i in range(16):
        s = i * PI / 8 + PI / 16
        d.line([P(3.75 * math.cos(s), 3.75 * math.sin(s)), P(5.95 * math.cos(s), 5.95 * math.sin(s))], fill=(150, 142, 156), width=int(0.09 * k))
    # jalur dari titik muncul ke pintu stasiun
    for x in (-2.0, 1.86):
        d.rectangle([P(x, 11.4), P(x + 0.14, 3.7)], fill=gelap)
    # lambang di belakang titik muncul
    cx, cy = P(0, -6.3)
    d.ellipse([cx - 2.0 * k, cy - 2.0 * k, cx + 2.0 * k, cy + 2.0 * k], fill=(108, 104, 132), outline=emas, width=int(0.14 * k))
    d.ellipse([cx - 1.7 * k, cy - 1.7 * k, cx + 1.7 * k, cy + 1.7 * k], outline=terang, width=int(0.06 * k))
    _siluet(d, cx, cy, 1.15 * k, terang, (108, 104, 132))
    d.rectangle([P(-13.5, 13.0), P(13.5, 12.7)], fill=gelap)
    for x in (-13.5, 13.25):
        d.rectangle([P(x, 13.0), P(x + 0.25, -11.0)], fill=gelap)
    _simpan(im, "lobi_lantai.jpg")

    # muka jam
    im = Image.new("RGB", (512, 512), (48, 40, 52)); d = ImageDraw.Draw(im)
    d.ellipse([8, 8, 504, 504], fill=(214, 172, 92)); d.ellipse([40, 40, 472, 472], fill=(255, 240, 206))
    for i in range(60):
        s = i * PI / 30
        r0 = 170 if i % 5 == 0 else 196
        d.line([256 + r0 * math.sin(s), 256 - r0 * math.cos(s), 256 + 208 * math.sin(s), 256 - 208 * math.cos(s)],
               fill=(54, 40, 40), width=14 if i % 5 == 0 else 4)
    for s, r, w in ((-1.047, 110, 22), (0.0, 168, 14)):          # pukul 10 tepat
        d.line([256, 256, 256 + r * math.sin(s), 256 - r * math.cos(s)], fill=(40, 30, 36), width=w)
    d.ellipse([236, 236, 276, 276], fill=(40, 30, 36))
    _simpan(im, "lobi_jam.jpg")

    # spanduk biru berlambang kereta
    im = Image.new("RGB", (256, 512), (36, 62, 138)); d = ImageDraw.Draw(im)
    emas = (232, 190, 96)
    d.rectangle([10, 10, 245, 501], outline=emas, width=10)
    d.ellipse([52, 130, 204, 282], outline=emas, width=9)
    _siluet(d, 128, 208, 46, emas, (36, 62, 138))
    for y in (356, 392):
        d.line([20, y, 128, y + 44, 236, y], fill=emas, width=12, joint="curve")
    _simpan(im, "lobi_spanduk.jpg")

    # daftar tugas di papan Misi
    im = Image.new("RGB", (512, 512), (238, 226, 196)); d = ImageDraw.Draw(im)
    for i in range(5):
        y = 46 + i * 92
        d.rounded_rectangle([42, y, 100, y + 58], radius=10, outline=(112, 80, 56), width=8)
        if i < 3:
            d.line([52, y + 28, 70, y + 46, 112, y - 4], fill=(56, 138, 66), width=15, joint="curve")
        for j, p in enumerate((330, 250)):
            d.rounded_rectangle([132, y + 8 + j * 28, 132 + p - random.randint(0, 60), y + 22 + j * 28], radius=7, fill=(150, 124, 100))
    _simpan(im, "lobi_misi.jpg")

    # dinding bata / batu untuk rumah
    n = 1024
    yy, xx = np.mgrid[0:n, 0:n]
    baris = yy // 64
    geser = (baris % 2) * 64
    nat = ((yy % 64) < 5) | (((xx + geser) % 128) < 5)
    r = np.random.default_rng(8).integers(-16, 17, size=(17, 17))
    w = np.ones((n, n, 3)) * 226 + r[baris % 16, ((xx + geser) // 128) % 16][..., None] + ((fnoise(n, 0.6, seed=77) - 0.5) * 20)[..., None]
    w[nat] = 190
    _simpan(Image.fromarray(np.clip(w, 0, 255).astype(np.uint8)), "lobi_bata.jpg")

    # papan nama gelap berbingkai emas (untuk logo stasiun)
    im = Image.new("RGB", (512, 256), (34, 30, 46)); d = ImageDraw.Draw(im)
    d.rounded_rectangle([8, 8, 503, 247], radius=18, outline=(226, 180, 90), width=10)
    d.rounded_rectangle([26, 26, 485, 229], radius=10, outline=(150, 112, 60), width=4)
    _simpan(im, "lobi_papan.jpg")

# ------------------------------------------------------------------ material
def bahan():
    for nama, tx, rgb, rough in (
            ("lb_lantai", "lobi_lantai.jpg", (255, 255, 255), 0.6),
            ("lb_tepi", "bersih.jpg", (214, 196, 186), 0.7), ("lb_batu", "lobi_bata.jpg", (206, 190, 186), 0.85),
            ("lb_stasiun", "lobi_bata.jpg", (222, 188, 164), 0.85), ("lb_stasiun2", "bersih.jpg", (168, 146, 148), 0.8),
            ("lb_bata1", "lobi_bata.jpg", (206, 120, 96), 0.9), ("lb_bata2", "lobi_bata.jpg", (232, 196, 140), 0.9),
            ("lb_bata3", "lobi_bata.jpg", (140, 160, 190), 0.9), ("lb_bata4", "lobi_bata.jpg", (170, 186, 150), 0.9),
            ("lb_bata5", "lobi_bata.jpg", (198, 154, 170), 0.9),
            ("lb_atap", "bersih.jpg", (116, 66, 66), 0.8), ("lb_atap2", "bersih.jpg", (62, 74, 108), 0.8),
            ("lb_kusen", "polos.jpg", (244, 232, 212), 0.6), ("lb_kayu", "kayu.jpg", (182, 126, 84), 0.6),
            ("lb_besi", "polos.jpg", (38, 36, 48), 0.5), ("lb_ungu", "kain.jpg", (110, 58, 140), 0.9),
            ("lb_navy", "polos.jpg", (40, 62, 120), 0.5), ("lb_merah", "polos.jpg", (206, 48, 44), 0.6),
            ("lb_putih", "polos.jpg", (244, 240, 232), 0.7), ("lb_biru", "polos.jpg", (44, 108, 214), 0.5),
            ("lb_hijau1", "polos.jpg", (84, 146, 58), 0.9), ("lb_hijau2", "polos.jpg", (112, 170, 66), 0.9),
            ("lb_hijau3", "polos.jpg", (58, 118, 62), 0.9), ("lb_batang", "kayu.jpg", (120, 84, 60), 0.9),
            ("lb_bunga1", "polos.jpg", (255, 196, 60), 0.8), ("lb_bunga2", "polos.jpg", (110, 130, 240), 0.8),
            ("lb_bunga3", "polos.jpg", (240, 100, 130), 0.8), ("lb_kulit", "polos.jpg", (232, 186, 150), 0.8),
            ("lb_seragam", "kain.jpg", (36, 46, 84), 0.9), ("lb_rambut", "polos.jpg", (44, 30, 26), 0.8),
            ("lb_jam", "lobi_jam.jpg", (255, 255, 255), 0.5), ("lb_spanduk", "lobi_spanduk.jpg", (255, 255, 255), 0.9),
            ("lb_misi", "lobi_misi.jpg", (255, 255, 255), 0.8), ("lb_papan", "lobi_papan.jpg", (255, 255, 255), 0.5)):
        mat(nama, tx, rgb, rough)
    # emas diberi sedikit pendar: bake tanpa pantulan membuatnya kusam
    mat("lb_emas", "polos.jpg", (255, 196, 70), 0.35, (255, 170, 40), 0.22)
    mat("lb_jendela", None, (255, 214, 150), 0.4, (255, 186, 96), 1.1)
    mat("lb_kaca_gelap", "polos.jpg", (96, 122, 168), 0.2, (90, 130, 200), 0.18)
    mat("lb_lampu", None, (255, 232, 180), 0.5, (255, 196, 110), 7.0)
    mat("lb_neon", None, (150, 210, 255), 0.5, (90, 170, 255), 3.5)

# ------------------------------------------------------------------ data tabrakan
kotak_col = []          # [x0, x1, z0, z1, puncak] dalam koordinat Godot
duduk = []              # [x, tinggi lantai dudukan, z, yaw]

def padat(x0, x1, y0, y1, puncak=9.0):
    kotak_col.append([round(x0, 3), round(x1, 3), round(-y1, 3), round(-y0, 3), round(puncak, 3)])

# ------------------------------------------------------------------ bentuk bantu
def bola(m, c, r, mat_, n=10, pipih=1.0):
    seg = 6
    prof = [(-r * pipih * math.cos(PI * i / seg), r * math.sin(PI * i / seg)) for i in range(seg + 1)]
    prof[0] = (prof[0][0], 0.0); prof[-1] = (prof[-1][0], 0.0)
    m.lathe(c, (0, 0, 1), prof, n, mat_, smooth_=True)

def muka(m, x0, x1, y, z0, z1, mat_, arah=-1, scale=1.0):
    """Bidang menghadap -y (arah=-1) atau +y."""
    m.poly([(x0, y, z0), (x1, y, z0), (x1, y, z1), (x0, y, z1)], mat_, out=V(0, arah, 0), scale=scale)

def lengkung(m, cx, y, z, r, mat_, arah=-1, n=10):
    """Setengah lingkaran (puncak jendela lengkung)."""
    pts = [(cx + r * math.cos(PI * i / n), y, z + r * math.sin(PI * i / n)) for i in range(n + 1)]
    m.poly(pts, mat_, out=V(0, arah, 0))

def jendela_depan(m, cx, y, z, w, h, kusen="lb_kusen", isi="lb_jendela", bulat=True):
    """Jendela di dinding yang menghadap -y."""
    muka(m, cx - w / 2, cx + w / 2, y - 0.04, z, z + h, isi)
    for dx in (-w / 2, 0, w / 2):
        kotak(m, cx + dx - 0.045, cx + dx + 0.045, y - 0.1, y, z, z + h, kusen)
    for dz in (0, h * 0.55, h):
        kotak(m, cx - w / 2 - 0.045, cx + w / 2 + 0.045, y - 0.1, y, z + dz - 0.045, z + dz + 0.045, kusen)
    if bulat:
        lengkung(m, cx, y - 0.04, z + h, w / 2, isi)
        m.tube([(cx + (w / 2 + 0.02) * math.cos(PI * i / 10), y - 0.08, z + h + (w / 2 + 0.02) * math.sin(PI * i / 10)) for i in range(11)], 0.07, kusen, n=6)
    kotak(m, cx - w / 2 - 0.14, cx + w / 2 + 0.14, y - 0.2, y, z - 0.14, z - 0.045, kusen)

def jendela_sisi(m, x, cy, z, w, h, s, nyala=True):
    """Jendela di dinding yang menghadap +x (s=1) atau -x (s=-1)."""
    isi = "lb_jendela" if nyala else "lb_kaca_gelap"
    m.poly([(x + s * 0.04, cy - w / 2, z), (x + s * 0.04, cy + w / 2, z), (x + s * 0.04, cy + w / 2, z + h), (x + s * 0.04, cy - w / 2, z + h)], isi, out=V(s, 0, 0))
    a, b = sorted((x, x + s * 0.1))
    for dy in (-w / 2, 0, w / 2):
        kotak(m, a, b, cy + dy - 0.04, cy + dy + 0.04, z, z + h, "lb_kusen")
    for dz in (0, h):
        kotak(m, a, b, cy - w / 2 - 0.04, cy + w / 2 + 0.04, z + dz - 0.04, z + dz + 0.04, "lb_kusen")
    a, b = sorted((x, x + s * 0.2))
    kotak(m, a, b, cy - w / 2 - 0.12, cy + w / 2 + 0.12, z - 0.13, z - 0.04, "lb_kusen")

def rumah(m, s, y0, y1, h, bata, atap):
    """Rumah / ruko di sisi barat (s=1) atau timur (s=-1); muka depan di x = -+13.5."""
    x = -13.5 * s
    a, b = sorted((x, x - s * 1.8))
    kotak(m, a, b, y0 + 0.04, y1 - 0.04, 0, h, bata, scale=2.0)
    a, b = sorted((x + s * 0.28, x - s * 1.9))
    kotak(m, a, b, y0, y1, h, h + 0.22, "lb_kusen", bevel=0.03)
    kotak(m, a, b, y0 + 0.1, y1 - 0.1, h + 0.22, h + 0.4, atap)
    ym = (y0 + y1) / 2
    for i in range(3):                       # atap bertingkat
        t = 0.5 * (i + 1)
        lebar = (y1 - y0) / 2 * (1 - i * 0.3)
        kotak(m, *sorted((x - s * 0.1 - s * t * 0.5, x - s * 1.8)), ym - lebar, ym + lebar, h + 0.4 + i * 0.4, h + 0.8 + i * 0.4, atap)
    # lantai dasar: pintu + etalase
    a, b = sorted((x, x + s * 0.12))
    kotak(m, a, b, y0 + 0.04, y1 - 0.04, 2.75, 2.95, "lb_kusen")
    m.poly([(x + s * 0.03, ym - 0.6, 0.02), (x + s * 0.03, ym + 0.6, 0.02), (x + s * 0.03, ym + 0.6, 2.25), (x + s * 0.03, ym - 0.6, 2.25)], "lb_kayu", out=V(s, 0, 0))
    for dy in (-0.64, 0.64):
        kotak(m, a, b, ym + dy - 0.05, ym + dy + 0.05, 0, 2.3, "lb_kusen")
    kotak(m, a, b, ym - 0.69, ym + 0.69, 2.25, 2.38, "lb_kusen")
    for dy in (-(y1 - y0) * 0.33, (y1 - y0) * 0.33):
        if y1 - y0 > 3.6:
            jendela_sisi(m, x, ym + dy, 0.8, 1.0, 1.5, s, random.random() < 0.8)
    z = 3.5
    while z + 1.3 < h - 0.3:
        n = max(1, int((y1 - y0) / 1.8))
        for i in range(n):
            cy = y0 + (i + 0.5) * (y1 - y0) / n
            jendela_sisi(m, x, cy, z, 0.9, 1.25, s, random.random() < 0.55)
        z += 2.1

def pot(m, x0, x1, y0, y1, z=0.0, bunga=True, tinggi=0.5, col=True):
    kotak(m, x0, x1, y0, y1, z, z + tinggi, "lb_tepi", bevel=0.04)
    kotak(m, x0 - 0.04, x1 + 0.04, y0 - 0.04, y1 + 0.04, z + tinggi - 0.08, z + tinggi, "lb_kusen", bevel=0.02)
    panjang = max(x1 - x0, y1 - y0)
    n = max(1, int(panjang / 0.42))
    for i in range(n):
        t = (i + 0.5) / n
        x = x0 + (x1 - x0) * (t if x1 - x0 >= y1 - y0 else random.uniform(0.4, 0.6))
        y = y0 + (y1 - y0) * (t if x1 - x0 < y1 - y0 else random.uniform(0.4, 0.6))
        r = random.uniform(0.22, 0.3)
        bola(m, (x, y, z + tinggi + r * 0.45), r, random.choice(["lb_hijau1", "lb_hijau2", "lb_hijau3"]), n=8, pipih=0.85)
        if bunga:
            for _ in range(3):
                s = random.uniform(0, 2 * PI); u = random.uniform(0.3, 1.1)
                p = (x + r * math.sin(u) * math.cos(s), y + r * math.sin(u) * math.sin(s), z + tinggi + r * 0.45 + r * 0.85 * math.cos(u))
                bola(m, p, 0.055, random.choice(["lb_bunga1", "lb_bunga2", "lb_bunga3"]), n=5)
    if col:
        padat(x0, x1, y0, y1, z + tinggi)

def pohon(m, x, y, z=0.0, skala=1.0):
    pot(m, x - 0.65, x + 0.65, y - 0.65, y + 0.65, z, bunga=True, tinggi=0.45)
    m.cyl((x, y, z + 0.4), (x, y, z + 2.4 * skala), 0.16 * skala, "lb_batang", n=8, r1=0.09 * skala)
    for dx, dy, dz, r in ((0, 0, 3.2, 1.05), (0.6, 0.2, 2.7, 0.65), (-0.55, -0.25, 2.8, 0.7), (-0.1, 0.45, 3.85, 0.65), (0.2, -0.5, 3.6, 0.55)):
        bola(m, (x + dx * skala, y + dy * skala, z + dz * skala), r * skala,
             random.choice(["lb_hijau1", "lb_hijau2", "lb_hijau1"]), n=10, pipih=0.9)

def lampu_jalan(m, x, y, z=0.0, terang=True):
    kotak(m, x - 0.28, x + 0.28, y - 0.28, y + 0.28, z, z + 0.55, "lb_tepi", bevel=0.05)
    m.cyl((x, y, z + 0.5), (x, y, z + 3.7), 0.07, "lb_besi", n=8, r1=0.05)
    bola(m, (x, y, z + 3.78), 0.1, "lb_emas", n=8)
    m.tube([(x - 0.55, y, z + 3.35), (x + 0.55, y, z + 3.35)], 0.035, "lb_besi", n=6)
    for s in (-1, 1):
        lx = x + s * 0.55
        m.lathe((lx, y, z + 3.4), (0, 0, 1), [(0, 0), (0.0, 0.09), (0.34, 0.15), (0.38, 0)], 8, "lb_lampu")
        m.lathe((lx, y, z + 3.76), (0, 0, 1), [(0, 0.19), (0.16, 0.02), (0.2, 0)], 8, "lb_besi")
        # spanduk menggantung di bawah lengan
        cx = x + s * 0.34
        for arah in (-1, 1):
            papan(m, (cx, y + arah * 0.012, z + 2.66), (-arah, 0, 0), (0, 0, 1), 0.42, 0.95, "lb_spanduk")
        m.tube([(cx - 0.23, y, z + 3.15), (cx + 0.23, y, z + 3.15)], 0.018, "lb_emas", n=5)
    if terang:
        lampu_titik((x, y - 0.3, z + 3.2), 18, (255, 196, 120), 0.2)
    padat(x - 0.3, x + 0.3, y - 0.3, y + 0.3, z + 3.8)

def bangku(m, x, y, yaw, z=0.0):
    """Bangku kayu; yaw = arah hadap dalam derajat (0 = +y)."""
    a = math.radians(yaw)
    R = np.array([[math.cos(a), -math.sin(a), 0], [math.sin(a), math.cos(a), 0], [0, 0, 1]])
    P = lambda dx, dy, dz: V(x, y, z) + R @ V(dx, dy, dz)
    for i in range(3):
        m.box(P(0, -0.18 + i * 0.18, 0.47), (1.8, 0.15, 0.06), "lb_kayu", bevel=0.0, rot=R)
    for i in range(2):
        m.box(P(0, -0.34, 0.72 + i * 0.2), (1.8, 0.05, 0.15), "lb_kayu", rot=R)
    for sx in (-0.82, 0.82):
        m.box(P(sx, 0.0, 0.22), (0.09, 0.55, 0.45), "lb_besi", rot=R)
        m.box(P(sx, -0.34, 0.72), (0.09, 0.08, 0.6), "lb_besi", rot=R)
        m.box(P(sx, 0.02, 0.62), (0.09, 0.5, 0.06), "lb_besi", rot=R)
    ujung = [P(dx, dy, 0) for dx in (-0.9, 0.9) for dy in (-0.38, 0.28)]
    padat(min(p[0] for p in ujung), max(p[0] for p in ujung), min(p[1] for p in ujung), max(p[1] for p in ujung), z + 0.5)
    # dua tempat duduk per bangku
    for dx in (-0.45, 0.45):
        p = P(dx, 0.02, 0.5)
        hadap = R @ V(0, 1, 0)
        duduk.append([round(float(p[0]), 3), round(float(p[2]), 3), round(float(-p[1]), 3), round(math.atan2(-hadap[0], hadap[1]), 3)])

def petugas(m, x, y, z, yaw):
    """Penjaga bergaya balok dengan seragam dan topi."""
    a = math.radians(yaw)
    R = np.array([[math.cos(a), -math.sin(a), 0], [math.sin(a), math.cos(a), 0], [0, 0, 1]])
    def B(dx, dy, dz, sx, sy, sz, mat_):
        m.box(V(x, y, z) + R @ V(dx, dy, dz), (sx, sy, sz), mat_, bevel=0.0, rot=R)
    for s in (-1, 1):
        B(s * 0.13, 0, 0.38, 0.23, 0.24, 0.76, "lb_besi")
        B(s * 0.36, 0, 1.08, 0.18, 0.22, 0.66, "lb_seragam")
        B(s * 0.36, 0, 0.71, 0.14, 0.18, 0.1, "lb_kulit")
    B(0, 0, 1.1, 0.52, 0.28, 0.68, "lb_seragam")
    for i in range(3):
        B(0, 0.145, 0.92 + i * 0.16, 0.05, 0.01, 0.05, "lb_emas")
    B(0, 0, 1.63, 0.38, 0.36, 0.36, "lb_kulit")
    for s in (-1, 1):
        B(s * 0.08, 0.182, 1.66, 0.05, 0.01, 0.07, "lb_rambut")
    B(0, 0.182, 1.53, 0.13, 0.01, 0.025, "lb_rambut")
    B(0, -0.02, 1.83, 0.4, 0.4, 0.08, "lb_rambut")
    B(0, 0, 1.91, 0.42, 0.42, 0.1, "lb_seragam")
    B(0, 0.21, 1.87, 0.34, 0.1, 0.03, "lb_besi")
    B(0, 0.215, 1.92, 0.08, 0.01, 0.06, "lb_emas")

# ------------------------------------------------------------------ bagian lobby
def lantai(m):
    # titik dipakai bersama supaya lantai menjadi satu pulau di atlas
    xs = np.linspace(-13.5, 13.5, 28); ys = np.linspace(-11.0, 13.0, 25)
    ids = [[m.vert((x, y, 0.0)) for y in ys] for x in xs]
    uv = lambda x, y: ((x + 16) / 32.0, (y + 16) / 32.0)
    for i in range(len(xs) - 1):
        for j in range(len(ys) - 1):
            q = [(i, j), (i + 1, j), (i + 1, j + 1), (i, j + 1)]
            m.face([ids[a][b] for a, b in q], [uv(xs[a], ys[b]) for a, b in q], "lb_lantai")

def stasiun(m):
    Y = 13.0
    # pondasi dan tiga anak tangga di depan pintu
    for i in range(3):
        y0 = 11.5 + i * 0.5
        kotak(m, -4.6 + i * 0.25, 4.6 - i * 0.25, y0, Y, i * 0.18, (i + 1) * 0.18, "lb_tepi", bevel=0.02)
        padat(-4.6 + i * 0.25, 4.6 - i * 0.25, y0, Y + 0.4, (i + 1) * 0.18)
    dasar = 0.54
    # badan tengah
    kotak(m, -6.0, 6.0, Y + 0.02, Y + 2.0, 0, 10.6, "lb_stasiun", scale=2.0)
    # pilar
    for x in (-5.8, -3.4, 3.4, 5.8):
        kotak(m, x - 0.3, x + 0.3, Y - 0.25, Y + 0.05, 0, 9.2, "lb_stasiun2", bevel=0.04)
        kotak(m, x - 0.42, x + 0.42, Y - 0.36, Y + 0.05, 0, 0.7, "lb_tepi", bevel=0.04)
        kotak(m, x - 0.4, x + 0.4, Y - 0.34, Y + 0.05, 9.2, 9.5, "lb_kusen", bevel=0.04)
        bola(m, (x, Y - 0.2, 9.75), 0.2, "lb_emas", n=8)
    for z, t in ((4.0, 0.28), (10.6, 0.35)):
        kotak(m, -6.25, 6.25, Y - 0.3, Y + 2.0, z, z + t, "lb_kusen", bevel=0.05)
    # mahkota atap: setengah lingkaran + menara kecil
    lengkung(m, 0, Y + 0.1, 10.95, 3.0, "lb_stasiun", n=16)
    m.tube([(3.05 * math.cos(PI * i / 16), Y + 0.1, 10.95 + 3.05 * math.sin(PI * i / 16)) for i in range(17)], 0.16, "lb_kusen", n=8)
    bola(m, (0, Y + 0.1, 14.2), 0.3, "lb_emas", n=10)
    for x in (-5.4, 5.4):
        kotak(m, x - 0.55, x + 0.55, Y + 0.2, Y + 1.3, 10.95, 12.3, "lb_stasiun2", bevel=0.05)
        m.lathe((x, Y + 0.75, 12.3), (0, 0, 1), [(0, 0), (0, 0.8), (0.9, 0.05), (1.0, 0)], 4, "lb_atap2", smooth_=False)
        bola(m, (x, Y + 0.75, 13.4), 0.12, "lb_emas", n=8)
    # pintu masuk (tertutup)
    for x in (-2.2, 0.0, 2.2):
        muka(m, x - 0.75, x + 0.75, Y - 0.02, dasar, 2.9, "lb_kayu")
        lengkung(m, x, Y - 0.02, 2.9, 0.75, "lb_jendela")
        for dx in (-0.78, 0.0, 0.78):
            kotak(m, x + dx - 0.05, x + dx + 0.05, Y - 0.1, Y, dasar, 2.9, "lb_kusen")
        kotak(m, x - 0.82, x + 0.82, Y - 0.12, Y, 2.84, 2.96, "lb_kusen")
        m.tube([(x + 0.8 * math.cos(PI * i / 10), Y - 0.1, 2.9 + 0.8 * math.sin(PI * i / 10)) for i in range(11)], 0.08, "lb_kusen", n=6)
        for dx in (-0.4, 0.4):
            muka(m, x + dx - 0.24, x + dx + 0.24, Y - 0.04, 1.5, 2.55, "lb_jendela")
            bola(m, (x + dx * 0.35, Y - 0.08, 1.35), 0.05, "lb_emas", n=6)
    for x in (-4.6, 4.6):
        jendela_depan(m, x, Y, 1.2, 1.2, 1.8)
        jendela_depan(m, x, Y, 4.9, 1.1, 2.1)
    # jam di tengah, papan nama di atasnya
    kotak(m, -1.45, 1.45, Y - 0.2, Y, 4.55, 7.35, "lb_stasiun2", bevel=0.08)
    m.cyl((0, Y - 0.34, 5.95), (0, Y - 0.2, 5.95), 1.22, "lb_emas", n=24)
    n = 24
    pts = [(1.1 * math.cos(2 * PI * i / n), Y - 0.35, 5.95 + 1.1 * math.sin(2 * PI * i / n)) for i in range(n)]
    m.poly(pts, "lb_jam", uv=[(0.5 + 0.47 * math.cos(2 * PI * i / n), 0.5 + 0.47 * math.sin(2 * PI * i / n)) for i in range(n)], out=V(0, -1, 0))
    kotak(m, -3.0, 3.0, Y - 0.28, Y, 7.65, 10.45, "lb_besi", bevel=0.1)
    papan(m, (0, Y - 0.29, 9.05), (1, 0, 0), (0, 0, 1), 5.7, 2.55, "lb_papan")
    for x in (-2.0, 2.0):                      # spanduk ungu
        kotak(m, x * 1.0 - 0.55, x * 1.0 + 0.55, Y - 0.14, Y - 0.08, 4.5, 7.35, "lb_ungu")
        m.poly([(x - 0.55, Y - 0.14, 4.5), (x + 0.55, Y - 0.14, 4.5), (x, Y - 0.14, 4.0)], "lb_ungu", out=V(0, -1, 0))
        papan(m, (x, Y - 0.15, 6.0), (1, 0, 0), (0, 0, 1), 0.85, 1.75, "lb_spanduk")
        m.tube([(x - 0.65, Y - 0.16, 7.4), (x + 0.65, Y - 0.16, 7.4)], 0.04, "lb_emas", n=6)
    for x in (-3.4, 3.4):                      # lampu dinding
        for z in (3.2, 7.6):
            kotak(m, x - 0.14, x + 0.14, Y - 0.5, Y - 0.25, z, z + 0.42, "lb_lampu", bevel=0.05)
            kotak(m, x - 0.18, x + 0.18, Y - 0.54, Y - 0.22, z + 0.42, z + 0.5, "lb_besi")
            lampu_titik((x, Y - 0.75, z + 0.2), 14, (255, 190, 110), 0.12)
    # sayap kiri & kanan
    for s in (-1, 1):
        a, b = sorted((s * 6.0, s * 15.5))
        kotak(m, a, b, Y + 0.3, Y + 2.0, 0, 7.2, "lb_stasiun", scale=2.0)
        kotak(m, a, b, Y + 0.02, Y + 2.0, 3.5, 3.75, "lb_kusen", bevel=0.04)
        kotak(m, a, b, Y + 0.05, Y + 2.0, 7.2, 7.5, "lb_kusen", bevel=0.04)
        kotak(m, a, b, Y + 0.5, Y + 2.0, 7.5, 8.2, "lb_atap2")
        for i in range(4):
            x = s * (7.2 + i * 2.05)
            jendela_depan(m, x, Y + 0.3, 1.0, 1.15, 1.6)
            jendela_depan(m, x, Y + 0.3, 4.6, 1.0, 1.45, isi="lb_jendela" if i % 2 == 0 else "lb_kaca_gelap")
    padat(-15.5, -4.6, Y - 0.05, Y + 3); padat(4.6, 15.5, Y - 0.05, Y + 3); padat(-4.6, 4.6, Y - 0.05, Y + 3)

def sisi_rumah(m):
    random.seed(44)
    warna = ["lb_bata1", "lb_bata2", "lb_bata3", "lb_bata4", "lb_bata5"]
    atap = ["lb_atap", "lb_atap2"]
    for s, mulai in ((1, 0), (-1, 2)):
        y = -16.0
        i = mulai
        while y < 13.0:
            lebar = min(13.0 - y, random.uniform(4.2, 6.0))
            if 13.0 - (y + lebar) < 3.0:
                lebar = 13.0 - y
            rumah(m, s, y, y + lebar, random.uniform(7.0, 10.0), warna[i % 5], atap[i % 2])
            y += lebar; i += 1
    padat(-20, -13.5, -18, 16); padat(13.5, 20, -18, 16)

def toko(m):
    # kios menempel di rumah barat, menghadap +x
    x0, x1, y0, y1 = -13.45, -10.6, 1.6, 6.8
    kotak(m, x0, x0 + 0.15, y0, y1, 0, 3.0, "lb_kayu")
    for y in (y0, y1 - 0.15):
        kotak(m, x0, x1 - 0.3, y, y + 0.15, 0, 3.0, "lb_kayu", bevel=0.02)
    for y in (y0 + 0.02, y1 - 0.14):
        kotak(m, x1 - 0.12, x1, y, y + 0.12, 0, 3.0, "lb_kayu", bevel=0.02)
    # rak berisi barang
    for z in (1.15, 1.75, 2.35):
        kotak(m, x0 + 0.15, x0 + 0.5, y0 + 0.2, y1 - 0.2, z, z + 0.05, "lb_kusen")
        y = y0 + 0.35
        while y < y1 - 0.4:
            h = random.uniform(0.18, 0.36)
            if random.random() < 0.5:
                kotak(m, x0 + 0.2, x0 + 0.42, y, y + 0.22, z + 0.05, z + 0.05 + h,
                      random.choice(["lb_biru", "lb_merah", "lb_bunga1", "lb_hijau2", "lb_putih"]), bevel=0.015)
            else:
                m.cyl((x0 + 0.32, y + 0.1, z + 0.05), (x0 + 0.32, y + 0.1, z + 0.05 + h), 0.09,
                      random.choice(["lb_emas", "lb_biru", "lb_merah", "lb_putih"]), n=8)
            y += random.uniform(0.3, 0.5)
    # meja layan
    kotak(m, x1 - 0.55, x1 - 0.05, y0 + 0.14, y1 - 0.14, 0, 0.95, "lb_kayu", bevel=0.03)
    kotak(m, x1 - 0.65, x1 + 0.05, y0 + 0.08, y1 - 0.08, 0.95, 1.04, "lb_kusen", bevel=0.02)
    for i in range(5):
        y = y0 + 0.5 + i * 0.98
        kotak(m, x1 - 0.06, x1 - 0.03, y, y + 0.75, 0.18, 0.78, "lb_bata1", bevel=0.01)
    # kanopi merah putih bergaris
    n = 12
    for i in range(n):
        a = y0 - 0.25 + i * (y1 - y0 + 0.5) / n
        b = a + (y1 - y0 + 0.5) / n
        mt = "lb_merah" if i % 2 == 0 else "lb_putih"
        atas = [(x1 - 0.55, a, 3.35), (x1 + 0.75, a, 2.68), (x1 + 0.75, b, 2.68), (x1 - 0.55, b, 3.35)]
        m.poly(atas, mt, out=V(0.5, 0, 1))
        m.poly([(p[0], p[1], p[2] - 0.03) for p in atas], mt, out=V(-0.5, 0, -1))
        rumbai = [(x1 + 0.75, a, 2.68), (x1 + 0.75, b, 2.68), (x1 + 0.75, b, 2.48), (x1 + 0.75, (a + b) / 2, 2.38), (x1 + 0.75, a, 2.48)]
        m.poly(rumbai, mt, out=V(1, 0, 0))
    # atap dan papan nama (ikon dipasang di game)
    kotak(m, x0 - 0.05, x1 - 0.4, y0 - 0.1, y1 + 0.1, 3.3, 3.5, "lb_kayu", bevel=0.03)
    for y in (y0 + 0.6, y1 - 0.75):
        lampu_area((x1 - 0.5, y, 2.8), 16, 0.5, (255, 196, 120))
        kotak(m, x1 - 0.62, x1 - 0.42, y - 0.1, y + 0.1, 2.85, 3.05, "lb_lampu", bevel=0.04)
    lampu_area((x0 + 0.9, (y0 + y1) / 2, 2.9), 26, 1.6, (255, 200, 130))
    petugas(m, x1 - 1.05, (y0 + y1) / 2, 0.0, -90)
    pot(m, x1 - 0.1, x1 + 0.55, y1 + 0.15, y1 + 1.5)
    pot(m, x1 - 0.1, x1 + 0.55, y0 - 1.5, y0 - 0.15)
    padat(x0, x1 + 0.05, y0 - 0.1, y1 + 0.1)

def kelas(m):
    # gedung kecil di timur, menghadap -x, di atas panggung bertangga
    for i in range(3):
        x = 10.2 + i * 0.4
        kotak(m, x, 13.5, 2.0 + i * 0.15, 8.4 - i * 0.15, i * 0.2, (i + 1) * 0.2, "lb_tepi", bevel=0.02)
        padat(x, 13.5, 2.0 + i * 0.15, 8.4 - i * 0.15, (i + 1) * 0.2)
    z = 0.6
    kotak(m, 12.4, 13.5, 2.6, 7.8, z, 4.3, "lb_putih", bevel=0.04)
    # ambang pintu biru bercahaya
    m.poly([(12.38, 4.35, z), (12.38, 6.05, z), (12.38, 6.05, z + 2.5), (12.38, 4.35, z + 2.5)], "lb_jendela", out=V(-1, 0, 0))
    for y in (4.25, 6.15):
        kotak(m, 12.2, 12.45, y - 0.12, y + 0.12, z, z + 2.62, "lb_biru", bevel=0.03)
        kotak(m, 12.14, 12.2, y - 0.03, y + 0.03, z + 0.1, z + 2.4, "lb_neon")
    kotak(m, 12.2, 12.45, 4.13, 6.27, z + 2.5, z + 2.75, "lb_biru", bevel=0.03)
    for y in (3.2, 7.2):
        jendela_sisi(m, 12.4, y, z + 0.9, 0.8, 1.6, -1)
        m.cyl((11.6, y - 0.55 if y < 5 else y + 0.55, z), (11.6, y - 0.55 if y < 5 else y + 0.55, z + 2.9), 0.17, "lb_putih", n=10)
    kotak(m, 11.3, 13.55, 2.3, 8.1, 3.5, 3.85, "lb_navy", bevel=0.08)
    kotak(m, 11.5, 13.55, 2.6, 7.8, 3.85, 4.1, "lb_putih", bevel=0.04)
    lampu_area((11.9, 5.2, 3.4), 30, 1.0, (170, 205, 255))
    petugas(m, 11.75, 3.75, z, 90)
    padat(12.2, 13.5, 2.3, 8.1)
    for y in (2.6, 7.8):
        padat(11.4, 11.8, y - 0.2, y + 0.2)

def misi(m):
    # papan tugas besar di timur, menghadap -x
    x = 11.9
    for y in (-6.3, -2.1):
        kotak(m, x - 0.1, x + 0.2, y - 0.14, y + 0.14, 0, 3.2, "lb_kayu", bevel=0.03)
    kotak(m, x, x + 0.14, -6.3, -2.1, 0.7, 2.95, "lb_kayu", bevel=0.03)
    for i, y in enumerate((-5.25, -3.15)):
        papan(m, (x - 0.012, y, 1.82), (0, -1, 0), (0, 0, 1), 1.85, 1.95, "lb_misi")
    kotak(m, x - 0.45, x + 0.5, -6.65, -1.75, 3.2, 3.38, "lb_atap", bevel=0.04)
    kotak(m, x - 0.3, x + 0.35, -6.5, -1.9, 3.38, 3.52, "lb_atap", bevel=0.04)
    for y in (-5.25, -3.15):
        kotak(m, x - 0.4, x - 0.15, y - 0.12, y + 0.12, 3.02, 3.2, "lb_lampu", bevel=0.04)
        lampu_area((x - 0.55, y, 3.0), 12, 0.5, (255, 200, 130))
    petugas(m, 11.2, -1.45, 0.0, 90)
    padat(x - 0.15, 13.5, -6.65, -1.75)
    pot(m, 12.0, 13.4, -8.2, -7.0)

def pencapaian(m):
    # paviliun piala di barat, menghadap +x
    x0, y0, y1 = -13.45, -7.0, -1.4
    ym = (y0 + y1) / 2
    for i in range(2):
        kotak(m, x0, -10.9 - i * 0.3, y0 + i * 0.2, y1 - i * 0.2, i * 0.18, (i + 1) * 0.18, "lb_tepi", bevel=0.02)
        padat(x0, -10.9 - i * 0.3, y0 + i * 0.2, y1 - i * 0.2, (i + 1) * 0.18)
    z = 0.36
    kotak(m, x0, x0 + 0.2, y0 + 0.3, y1 - 0.3, z, 3.9, "lb_navy", bevel=0.03)
    for y in (y0 + 0.55, y1 - 0.55):
        m.cyl((-11.55, y, z), (-11.55, y, 3.7), 0.2, "lb_putih", n=12)
        kotak(m, -11.82, -11.28, y - 0.27, y + 0.27, z, z + 0.2, "lb_kusen", bevel=0.03)
        kotak(m, -11.82, -11.28, y - 0.27, y + 0.27, 3.55, 3.75, "lb_kusen", bevel=0.03)
        padat(-11.8, -11.3, y - 0.25, y + 0.25)
    kotak(m, x0, -11.2, y0 + 0.15, y1 - 0.15, 3.75, 4.15, "lb_merah", bevel=0.06)
    kotak(m, x0, -11.15, y0 + 0.1, y1 - 0.1, 4.15, 4.28, "lb_emas", bevel=0.03)
    # piala
    kotak(m, -12.5, -11.9, ym - 0.3, ym + 0.3, z, z + 0.75, "lb_besi", bevel=0.05)
    cx = -12.2
    m.lathe((cx, ym, z + 0.75), (0, 0, 1), [(0, 0), (0, 0.24), (0.07, 0.2), (0.12, 0.06), (0.4, 0.06), (0.48, 0.2), (0.78, 0.33), (1.02, 0.36), (1.02, 0.31), (0.62, 0.0)], 16, "lb_emas")
    for s in (-1, 1):
        m.tube([(cx, ym + s * 0.34, z + 1.7), (cx, ym + s * 0.55, z + 1.66), (cx, ym + s * 0.55, z + 1.45), (cx, ym + s * 0.27, z + 1.27)], 0.035, "lb_emas", n=8)
    lampu_area((-11.3, ym, 3.3), 36, 0.8, (255, 220, 160), arah=(-0.6, 0, -1))
    for dy in (-1.55, 1.55):                  # bingkai lencana
        for dz in (1.35, 2.35):
            kotak(m, x0 + 0.2, x0 + 0.26, ym + dy - 0.35, ym + dy + 0.35, dz, dz + 0.7, "lb_emas", bevel=0.02)
            kotak(m, x0 + 0.26, x0 + 0.28, ym + dy - 0.27, ym + dy + 0.27, dz + 0.08, dz + 0.62, "lb_ungu")
            n = 10
            pts = [(x0 + 0.29, ym + dy + (0.17 if i % 2 == 0 else 0.075) * math.sin(2 * PI * i / n),
                    dz + 0.35 + (0.17 if i % 2 == 0 else 0.075) * math.cos(2 * PI * i / n)) for i in range(n)]
            m.poly(pts, "lb_emas", out=V(1, 0, 0))
    padat(x0, -11.85, y0 + 0.2, y1 - 0.2)

def teras(m, air):
    Z = 1.2
    # lantai teras dan dinding depannya
    kotak(m, -13.5, 13.5, -15.0, -11.0, 0, Z, "lb_batu", scale=2.0)
    kotak(m, -13.5, 13.5, -15.0, -10.93, Z - 0.1, Z + 0.001, "lb_tepi", bevel=0.02)
    padat(-13.5, 13.5, -15.0, -11.0, Z)
    # dua tangga
    for s in (-1, 1):
        a, b = sorted((s * 5.2, s * 8.2))
        for i in range(1, 7):
            y_atas = -9.2 - 0.3 * (i - 1)
            kotak(m, a, b, -11.0, y_atas, (i - 1) * 0.2, i * 0.2, "lb_tepi", bevel=0.015)
            padat(a, b, y_atas - 0.3, y_atas, i * 0.2)
        for x in (a - 0.15, b + 0.15):
            kotak(m, x - 0.15, x + 0.15, -11.0, -9.1, 0, 0.35, "lb_batu")
            m.poly([(x, -9.15, 0.95), (x, -11.0, 2.05), (x, -11.0, 1.9), (x, -9.15, 0.8)], "lb_besi", out=V(1, 0, 0))
            m.tube([(x, -9.15, 0.98), (x, -11.0, 2.08)], 0.05, "lb_besi", n=6)
            for yy, zz in ((-9.2, 0.98), (-10.95, 2.05)):
                m.cyl((x, yy, 0.3), (x, yy, zz), 0.05, "lb_besi", n=6)
            kotak(m, x - 0.15, x + 0.15, -11.0, -9.1, 0.35, 0.36, "lb_kusen")
            padat(x - 0.14, x + 0.14, -11.0, -9.1, 1.6)
    # pot memanjang di muka teras
    pot(m, -4.6, -2.7, -10.98, -10.35)
    pot(m, 2.7, 4.6, -10.98, -10.35)
    pot(m, -12.8, -9.2, -10.98, -10.3)
    pot(m, 9.2, 12.8, -10.98, -10.3)
    # pagar belakang teras
    for i in range(28):
        x = -13.5 + i
        m.cyl((x, -14.75, Z), (x, -14.75, Z + 0.9), 0.04, "lb_besi", n=6)
    m.tube([(-13.5, -14.75, Z + 0.9), (13.5, -14.75, Z + 0.9)], 0.055, "lb_besi", n=6)
    padat(-13.5, 13.5, -15.6, -14.75, 9.0)
    # kolam dan patung lokomotif emas menghadap ke alun-alun (+y)
    cy = -12.9
    m.lathe((0, cy, Z), (0, 0, 1), [(0, 1.95), (0.5, 1.95), (0.55, 1.85), (0.55, 1.7), (0.3, 1.65)], 28, "lb_tepi", smooth_=False)
    m.lathe((0, cy, Z + 0.22), (0, 0, 1), [(0, 1.97), (0.1, 1.97)], 28, "lb_neon")
    pts = [(1.68 * math.cos(2 * PI * i / 24), cy + 1.68 * math.sin(2 * PI * i / 24), Z + 0.42) for i in range(24)]
    air.poly(pts, "air", out=V(0, 0, 1), scale=1.0)
    padat(-1.9, 1.9, cy - 1.0, cy + 1.95, Z + 0.55)
    padat(-0.75, 0.75, cy - 0.8, cy + 1.2, Z + 2.6)         # badan patung: kamera tidak menembusnya
    kotak(m, -0.8, 0.8, cy - 0.75, cy + 0.75, Z, Z + 0.75, "lb_besi", bevel=0.06)
    z = Z + 0.75
    g = "lb_emas"
    kotak(m, -0.62, 0.62, cy - 0.7, cy + 0.0, z + 0.3, z + 1.6, g, bevel=0.09)            # kabin
    kotak(m, -0.72, 0.72, cy - 0.78, cy + 0.08, z + 1.6, z + 1.75, g, bevel=0.05)
    for x in (-0.3, 0.3):
        kotak(m, x - 0.17, x + 0.17, cy + 0.0, cy + 0.03, z + 1.0, z + 1.42, "lb_besi", bevel=0.0)
    m.cyl((0, cy - 0.05, z + 0.62), (0, cy + 0.72, z + 0.62), 0.42, g, n=20)              # ketel
    m.cyl((0, cy + 0.72, z + 0.62), (0, cy + 0.8, z + 0.62), 0.34, g, n=20)
    m.cyl((0, cy + 0.8, z + 0.62), (0, cy + 0.84, z + 0.62), 0.14, "lb_lampu", n=12)
    m.cyl((0, cy + 0.45, z + 1.0), (0, cy + 0.45, z + 1.42), 0.1, g, n=10, r1=0.15)       # cerobong
    bola(m, (0, cy + 0.12, z + 1.04), 0.16, g, n=10)
    for s in (-1, 1):
        for yy in (cy - 0.45, cy + 0.12, cy + 0.55):
            m.cyl((s * 0.45, yy, z + 0.22), (s * 0.6, yy, z + 0.22), 0.22, g, n=14)
    for i in range(7):                                                                     # penyapu rel
        x = -0.6 + i * 0.2
        m.tube([(x * 0.55, cy + 0.82, z + 0.38), (x, cy + 1.2, z + 0.03)], 0.035, g, n=5)
    m.tube([(-0.65, cy + 1.2, z + 0.03), (0.65, cy + 1.2, z + 0.03)], 0.05, g, n=6)
    m.tube([(2.25 * math.cos(PI * i / 20), cy - 1.05, Z + 2.25 * math.sin(PI * i / 20)) for i in range(21)], 0.09, g, n=8)
    m.tube([(1.9 * math.cos(PI * i / 20), cy - 1.05, Z + 1.9 * math.sin(PI * i / 20)) for i in range(21)], 0.04, g, n=6)
    lampu_area((0, cy + 2.4, Z + 3.0), 46, 1.2, (255, 214, 150), arah=(0, -0.7, -1))
    bangku(m, -3.7, -13.2, 0, Z)
    bangku(m, 3.7, -13.2, 0, Z)
    pohon(m, -11.6, -13.3, Z, 0.95)
    pohon(m, 11.6, -13.3, Z, 0.95)
    lampu_jalan(m, -9.3, -12.0, Z, False)
    lampu_jalan(m, 9.3, -12.0, Z, False)

def viaduk(m):
    # tembok melengkung di belakang teras, dengan kereta uap di atasnya
    y = -16.0
    lebar = 4.5
    for i in range(8):
        cx = -15.75 + i * lebar
        kotak(m, cx - 2.25, cx - 1.6, y - 0.9, y + 0.2, 0, 5.2, "lb_batu", scale=2.0)
        kotak(m, cx - 2.35, cx - 1.5, y - 0.9, y + 0.3, 3.3, 3.55, "lb_kusen", bevel=0.03)
        # lengkung: isi batu di atas busur
        r, z0 = 1.6, 3.4
        n = 10
        for k in range(n):
            a0, a1 = PI * k / n, PI * (k + 1) / n
            p0 = (cx - r * math.cos(a0), y + 0.2, z0 + r * math.sin(a0) * 0.85)
            p1 = (cx - r * math.cos(a1), y + 0.2, z0 + r * math.sin(a1) * 0.85)
            m.poly([p0, p1, (p1[0], y + 0.2, 5.2), (p0[0], y + 0.2, 5.2)], "lb_batu", out=V(0, 1, 0), scale=2.0)
        m.tube([(cx - r * math.cos(PI * k / n), y + 0.22, z0 + r * math.sin(PI * k / n) * 0.85) for k in range(n + 1)], 0.1, "lb_kusen", n=6)
        kotak(m, cx + 1.6, cx + 2.25, y - 0.9, y + 0.2, 0, 5.2, "lb_batu", scale=2.0)
    kotak(m, -18, 18, y - 1.1, y + 0.45, 5.2, 5.55, "lb_kusen", bevel=0.04)
    for i in range(36):
        m.cyl((-17.5 + i, y + 0.35, 5.55), (-17.5 + i, y + 0.35, 6.05), 0.035, "lb_besi", n=5)
    m.tube([(-18, y + 0.35, 6.05), (18, y + 0.35, 6.05)], 0.045, "lb_besi", n=5)
    # kereta uap (kepala di kanan)
    yk, z = y - 0.45, 5.6
    def roda(x, r):
        for s in (-0.55, 0.55):
            m.cyl((x, yk + s - 0.06, z + r), (x, yk + s + 0.06, z + r), r, "lb_besi", n=14)
    m.cyl((2.4, yk, z + 1.35), (6.0, yk, z + 1.35), 0.72, "lb_navy", n=18)
    m.cyl((6.0, yk, z + 1.35), (6.25, yk, z + 1.35), 0.62, "lb_besi", n=18)
    bola(m, (6.3, yk, z + 1.65), 0.22, "lb_lampu", n=10)
    m.cyl((5.4, yk, z + 2.0), (5.4, yk, z + 2.75), 0.18, "lb_besi", n=12, r1=0.3)
    for x in (3.4, 4.4):
        bola(m, (x, yk, z + 2.05), 0.3, "lb_emas", n=10)
    kotak(m, 0.7, 2.5, yk - 0.75, yk + 0.75, z + 0.6, z + 2.6, "lb_navy", bevel=0.08)
    kotak(m, 0.55, 2.65, yk - 0.85, yk + 0.85, z + 2.6, z + 2.75, "lb_besi", bevel=0.04)
    muka(m, 1.0, 2.2, yk + 0.76, z + 1.6, z + 2.3, "lb_jendela", arah=1)
    kotak(m, 2.4, 6.2, yk - 0.6, yk + 0.6, z + 0.45, z + 0.7, "lb_besi")
    for x in (1.2, 2.1, 3.4, 4.5, 5.6):
        roda(x, 0.45)
    for j in range(3):
        a = -4.6 - j * 5.0
        kotak(m, a, a + 4.7, yk - 0.75, yk + 0.75, z + 0.55, z + 2.35, "lb_navy", bevel=0.08)
        kotak(m, a - 0.05, a + 4.75, yk - 0.8, yk + 0.8, z + 2.35, z + 2.55, "lb_besi", bevel=0.08)
        kotak(m, a + 0.02, a + 4.68, yk + 0.75, yk + 0.77, z + 0.95, z + 1.0, "lb_emas")
        for i in range(5):
            x = a + 0.3 + i * 0.85
            muka(m, x, x + 0.6, yk + 0.76, z + 1.25, z + 1.95, "lb_jendela", arah=1)
        for x in (a + 0.6, a + 1.4, a + 3.3, a + 4.1):
            roda(x, 0.33)
    kotak(m, -0.1, 0.8, yk - 0.3, yk + 0.3, z + 0.7, z + 0.95, "lb_besi")

def perabot_alun(m):
    for x, y in ((-7.2, 8.6), (7.2, 8.6), (-8.0, -7.6), (8.0, -7.6)):
        lampu_jalan(m, x, y)
    bangku(m, -3.4, -9.95, 0)
    bangku(m, 3.4, -9.95, 0)
    bangku(m, -9.6, 9.9, -90 - 45)
    bangku(m, 9.6, 9.9, 90 + 45)
    pohon(m, -12.2, 11.4)
    pohon(m, 12.2, 11.4)
    pohon(m, -12.1, -8.9, 0.0, 0.85)
    pohon(m, 12.1, -10.0, 0.0, 0.8)
    pot(m, -9.6, -7.0, 11.9, 12.7)
    pot(m, 7.0, 9.6, 11.9, 12.7)
    # tiang sudut kotak cahaya (lampunya dibuat di game)
    for x in (-1.75, 1.75):
        for y in (-1.75, 1.75):
            m.cyl((x, y, 0), (x, y, 0.14), 0.16, "lb_besi", n=10)
            m.cyl((x, y, 0.14), (x, y, 0.2), 0.11, "lb_neon", n=10)

# ------------------------------------------------------------------ rakit
def buat():
    random.seed(77)
    reset()
    tekstur_lobi()
    bahan()
    kotak_col.clear(); duduk.clear()
    m_lantai = Mesh("Lantai")
    lantai(m_lantai)
    gedung = Mesh("Gedung")
    stasiun(gedung); sisi_rumah(gedung); viaduk(gedung)
    isi = Mesh("Perabot")
    air = Mesh("Air")
    toko(isi); kelas(isi); misi(isi); pencapaian(isi); teras(isi, air); perabot_alun(isi)

    imgs = {n: bpy.data.images.new(n, s, s, float_buffer=True) for n, s in (("lobi_lantai", 2048), ("lobi_gedung", 2048), ("lobi", 2048))}
    obj = {}
    for nama, m in (("lobi_lantai", m_lantai), ("lobi_gedung", gedung), ("lobi", isi)):
        obj[nama] = objek(m, imgs[nama])
        lt._bm.clear()                  # material menyimpan sasaran bake: tiap objek punya sendiri
    o_air = objek(air); o_air.hide_render = True

    # sore cerah: matahari hangat dari belakang kiri, langit biru mengisi bayangan
    dunia((164, 194, 250), 1.6)
    sun = bpy.data.lights.new("s", "SUN"); sun.energy = 3.4; sun.color = lin((255, 224, 186)); sun.angle = math.radians(3)
    so = bpy.data.objects.new("s", sun); bpy.context.scene.collection.objects.link(so)
    from mathutils import Vector
    so.rotation_euler = Vector((0.3, 0.68, -0.66)).to_track_quat("-Z", "Y").to_euler()

    for nama, ob in obj.items():
        # bake satu per satu: objek lain tetap menghasilkan bayangan
        bake([ob], imgs[nama], nama, exposure=1.25, samples=48, margin=0.001)
    for nama, ob in obj.items():
        _ekspor_satu(ob, nama)
    _bersihkan(o_air, "air")
    ekspor([o_air], "lobi_air")

    simpan_json("lobi", {"kotak": kotak_col, "duduk": duduk})

def _ekspor_satu(ob, nama):
    _bersihkan(ob, "baked_" + nama)
    ekspor([ob], nama)

if __name__ == "__main__":
    buat()
