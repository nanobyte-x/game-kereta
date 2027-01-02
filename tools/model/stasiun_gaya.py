"""Lima gaya stasiun (dari desain pengguna): peron, selubung minimarket, gedung stasiun, dan hiasannya.

Tiap gaya = satu mesh yang cahayanya di-bake (assets/lt/stN.glb + stN.jpg) ditambah satu mesh papan &
lampu menyala yang memakai atlas bersama assets/lt/tanda.jpg. Jadi cuma 2 draw call per stasiun.
Denah yang dipakai kode permainan (peron, pintu toko, papan nama) sama di semua gaya.

    python3 tools/model/stasiun_gaya.py tanda          # atlas papan saja
    python3 tools/model/stasiun_gaya.py 0 1 2 3 4      # bake gaya (CEPAT=1 untuk uji kasar)
"""
import math, random, sys, os
import numpy as np
from PIL import Image, ImageDraw, ImageFont
from lt import *
import lt
from lib import fnoise, smooth, mix
import tekstur

PI = math.pi
GND = -0.55                                       # permukaan salju
PX0, PX1, PY0, PY1 = -6.2, -1.76, -24.0, 8.0      # peron
PINTU = (-9.7, -8.4)                              # pintu minimarket (rentang y)
JENDELA = [(-12.6, -10.3), (-7.8, -5.4)]
WX0, WX1, WY0, WY1 = -13.6, -6.2, -13.5, -4.5     # selubung luar minimarket (isi: stasiun.py)
TIANG = (-22.0, -17.0, -12.4, -5.6, 0.0, 5.8)     # tiang kanopi
KANOPI = ((-23.2, -13.6), (-4.2, 7.0))            # harus sama dengan daerah tanpa salju di Salju.gd
HX = -16.5                                        # muka gedung stasiun (menghadap +x / peron)
FONT = os.path.abspath(os.path.join(lt.ROOT, "..", "..", "assets", "font", "Inter-Bold.otf"))

tembok = []

def blok(x0, x1, y0, y1):
    tembok.append([round(x0, 3), round(x1, 3), round(-y1, 3), round(-y0, 3)])

# ================================================================ atlas papan
AW = 2048
SKALA = 0.8                           # digambar ukuran penuh, disimpan diperkecil supaya muat 2048
UKURAN = [
    ("central", 1024, 200), ("central_biru", 1024, 128), ("central_modern", 900, 260), ("central_hangat", 768, 256),
    ("railway", 900, 256), ("billboard_survive", 640, 320), ("billboard_next", 640, 320), ("berangkat", 640, 320),
    ("mart_garis", 768, 160), ("mart_hijau", 768, 160), ("mart_biru", 768, 160), ("mart_merahbiru", 768, 160),
    ("mart_merah", 768, 160), ("maintenance", 640, 160), ("railfood", 384, 128),
    ("dir_1", 384, 256), ("dir_2", 384, 256), ("dir_3", 384, 256), ("dir_4", 384, 300),
    ("poster_travel", 256, 384), ("poster_near", 256, 384), ("banner", 128, 640), ("vending", 256, 448), ("tiket", 256, 384),
    ("jam", 256, 256), ("num1", 128, 128), ("num2", 128, 128),
    ("jendela_hangat", 256, 256), ("jendela_dingin", 256, 256), ("kaca_besar", 256, 256), ("kaca_redup", 256, 256),
    ("lampu", 64, 64), ("merah", 64, 64), ("garis_lampu", 64, 64),
]

def _susun():
    """Rak sederhana, dari yang paling tinggi."""
    rects, x, y, tinggi = {}, 0, 0, 0
    for nama, w, h in sorted(UKURAN, key=lambda u: (-u[2], -u[1], u[0])):
        w, h = int(w * SKALA), int(h * SKALA)
        if x + w > AW:
            x, y, tinggi = 0, y + tinggi + 8, 0
        rects[nama] = (x, y, w, h)
        x += w + 8
        tinggi = max(tinggi, h)
    return rects, y + tinggi

RECT, _AH = _susun()
AH = 2048
assert _AH <= AH, _AH

def _huruf(sz):
    return ImageFont.truetype(FONT, sz)

def _teks(d, cx, cy, t, sz, warna, lebar):
    f = _huruf(sz)
    while sz > 8 and d.textlength(t, font=f) > lebar:
        sz -= 2
        f = _huruf(sz)
    d.text((cx, cy), t, font=f, fill=warna, anchor="mm")

def _kereta(d, cx, cy, s, isi, lubang):
    d.rounded_rectangle([cx - 0.62 * s, cy - 0.85 * s, cx + 0.62 * s, cy + 0.5 * s], radius=0.28 * s, fill=isi)
    for k in (-1, 1):
        d.rounded_rectangle([cx + k * 0.3 * s - 0.2 * s, cy - 0.6 * s, cx + k * 0.3 * s + 0.2 * s, cy - 0.15 * s], radius=0.07 * s, fill=lubang)
        d.ellipse([cx + k * 0.33 * s - 0.12 * s, cy + 0.07 * s, cx + k * 0.33 * s + 0.12 * s, cy + 0.31 * s], fill=lubang)
    for k in (-1, 1):
        d.line([(cx + k * 0.25 * s, cy + 0.5 * s), (cx + k * 0.6 * s, cy + 0.95 * s)], fill=isi, width=max(2, int(0.13 * s)))

def _papan(w, h, bg, tepi=None):
    im = Image.new("RGB", (w, h), bg)
    d = ImageDraw.Draw(im)
    if tepi:
        d.rounded_rectangle([6, 6, w - 7, h - 7], radius=14, outline=tepi, width=5)
    return im, d

def _mart(nama, gambar_bg, teks_warna, w=768, h=160):
    im, d = _papan(w, h, (240, 240, 236))
    gambar_bg(d, w, h)
    d.rounded_rectangle([120, 18, w - 120, h - 18], radius=30, fill=(248, 248, 244))
    _teks(d, w / 2, h / 2 - 2, nama, 96, teks_warna, w - 290)
    return im

def _garis(warna_a, warna_b, lebar=58):
    def f(d, w, h):
        for i in range(w // lebar + 1):
            d.rectangle([i * lebar, 0, (i + 1) * lebar, h], fill=warna_a if i % 2 == 0 else warna_b)
    return f

def _pita(atas, tengah, bawah):
    def f(d, w, h):
        d.rectangle([0, 0, w, h * 0.34], fill=atas)
        d.rectangle([0, h * 0.34, w, h * 0.66], fill=tengah)
        d.rectangle([0, h * 0.66, w, h], fill=bawah)
    return f

def _arah(judul, baris, h=256, bg=(20, 62, 128)):
    w = 384
    im, d = _papan(w, h, bg, (235, 240, 250))
    y = 46
    _teks(d, w / 2, y, judul, 46, (255, 255, 255), w - 40)
    d.line([24, y + 34, w - 24, y + 34], fill=(150, 180, 230), width=4)
    jarak = (h - 100) / max(1, len(baris))
    for i, t in enumerate(baris):
        _teks(d, w / 2, 100 + jarak * i + jarak * 0.4, t, 34, (232, 238, 255), w - 44)
    return im

def buat_tanda():
    random.seed(8)
    G = {}
    im, d = _papan(1024, 200, (16, 24, 44), (120, 150, 210))
    _kereta(d, 92, 92, 66, (236, 240, 250), (16, 24, 44))
    _teks(d, 566, 76, "LAST TRAIN CENTRAL STATION", 68, (255, 255, 255), 830)
    _teks(d, 566, 148, "Keep Moving Forward", 42, (255, 208, 90), 830)
    G["central"] = im
    im, d = _papan(1024, 128, (14, 40, 66), (140, 210, 240))
    _teks(d, 512, 64, "LAST TRAIN CENTRAL STATION", 72, (214, 244, 255), 960)
    G["central_biru"] = im
    im, d = _papan(900, 260, (26, 32, 46))
    _kereta(d, 132, 118, 104, (90, 170, 255), (26, 32, 46))
    _teks(d, 560, 90, "LAST TRAIN", 124, (255, 255, 255), 600)
    _teks(d, 560, 190, "CENTRAL STATION", 62, (130, 195, 255), 600)
    G["central_modern"] = im
    im, d = _papan(768, 256, (54, 30, 22), (255, 190, 90))
    _teks(d, 384, 96, "LAST TRAIN", 128, (255, 214, 130), 700)
    _teks(d, 384, 200, "Central Station", 62, (255, 236, 196), 700)
    G["central_hangat"] = im
    im, d = _papan(900, 256, (32, 38, 52), (214, 184, 120))
    _teks(d, 450, 94, "LAST TRAIN", 132, (255, 240, 206), 840)
    _teks(d, 450, 196, "—  RAILWAY STATION  —", 58, (232, 196, 120), 840)
    G["railway"] = im
    im, d = _papan(640, 320, (14, 20, 34), (210, 220, 240))
    _kereta(d, 320, 78, 60, (255, 255, 255), (14, 20, 34))
    _teks(d, 320, 190, "LAST TRAIN", 100, (255, 255, 255), 590)
    _teks(d, 320, 268, "Survive.  Ride.  Escape.", 40, (255, 200, 80), 590)
    G["billboard_survive"] = im
    im, d = _papan(640, 320, (24, 34, 58), (255, 210, 120))
    _teks(d, 320, 100, "SURVIVE UNTIL", 70, (255, 255, 255), 590)
    _teks(d, 320, 184, "THE NEXT TRAIN", 70, (255, 190, 70), 590)
    _teks(d, 320, 266, "LAST TRAIN", 40, (170, 190, 230), 590)
    G["billboard_next"] = im
    im, d = _papan(640, 320, (8, 14, 30), (90, 120, 190))
    _teks(d, 320, 46, "KEBERANGKATAN", 48, (255, 255, 255), 600)
    for i, (n, j) in enumerate((("Ashford", "19:20"), ("Northvale", "19:35"), ("Redmont", "20:10"), ("Stonefield", "20:45"))):
        y = 118 + i * 52
        d.line([28, y - 28, 612, y - 28], fill=(40, 60, 104), width=2)
        d.text((34, y), n, font=_huruf(34), fill=(220, 232, 255), anchor="lm")
        d.text((330, y), j, font=_huruf(34), fill=(255, 205, 90), anchor="lm")
        d.text((606, y), "Tepat waktu", font=_huruf(28), fill=(110, 230, 140), anchor="rm")
    G["berangkat"] = im
    G["mart_garis"] = _mart("MiniMart", _garis((200, 36, 34), (244, 240, 232)), (190, 30, 30))
    G["mart_hijau"] = _mart("LastMart", _pita((24, 118, 84), (244, 196, 48), (24, 118, 84)), (18, 110, 76))
    G["mart_biru"] = _mart("MiniMart", _pita((26, 76, 156), (90, 156, 232), (26, 76, 156)), (20, 66, 146))
    G["mart_merahbiru"] = _mart("MiniMart", _pita((196, 34, 40), (244, 240, 232), (30, 70, 160)), (30, 60, 140))
    G["mart_merah"] = _mart("QuickMart", _pita((178, 28, 30), (210, 48, 40), (178, 28, 30)), (190, 28, 30))
    im, d = _papan(640, 160, (40, 46, 54), (240, 196, 50))
    _teks(d, 320, 58, "LAST TRAIN", 68, (255, 255, 255), 590)
    _teks(d, 320, 122, "Maintenance", 44, (245, 200, 60), 590)
    G["maintenance"] = im
    im, d = _papan(384, 128, (150, 44, 34), (255, 220, 150))
    _teks(d, 192, 62, "RailFood", 80, (255, 240, 214), 340)
    G["railfood"] = im
    G["dir_1"] = _arah("PERON 1 - 2", ["← Minimarket", "Toilet →"])
    G["dir_2"] = _arah("PERON 1 - 4", ["← Minimarket", "Keluar →"])
    G["dir_3"] = _arah("PERON 1", ["↑ Keberangkatan", "↑ Ruang Tunggu", "← Minimarket"])
    G["dir_4"] = _arah("PERON 1 - 2", ["↑ Keluar", "← Minimarket", "Toilet →"], 300, (28, 34, 50))
    im, d = _papan(256, 384, (18, 28, 48), (230, 230, 240))
    _kereta(d, 128, 76, 52, (255, 255, 255), (18, 28, 48))
    for i, t in enumerate(("LAST TRAIN", "Survive.", "Travel.", "Repeat.")):
        _teks(d, 128, 178 + i * 52, t, 44 if i == 0 else 38, (255, 206, 90) if i == 0 else (240, 244, 255), 220)
    G["poster_travel"] = im
    im, d = _papan(256, 384, (236, 232, 220), (180, 30, 30))
    _teks(d, 128, 80, "QuickMart", 48, (190, 28, 30), 220)
    _teks(d, 128, 190, "Always", 54, (34, 40, 60), 220)
    _teks(d, 128, 254, "Near You", 54, (34, 40, 60), 220)
    d.rectangle([40, 308, 216, 346], fill=(190, 28, 30))
    _teks(d, 128, 326, "24 JAM", 30, (255, 255, 255), 170)
    G["poster_near"] = im
    im, d = _papan(128, 640, (150, 26, 30), (240, 214, 160))
    _kereta(d, 64, 78, 42, (255, 240, 214), (150, 26, 30))
    for i, c in enumerate("LASTTRAIN"):
        _teks(d, 64, 168 + i * 50 + (14 if i >= 4 else 0), c, 50, (255, 240, 214), 100)
    G["banner"] = im
    im, d = _papan(256, 448, (38, 66, 110))
    d.rectangle([20, 20, 236, 78], fill=(240, 244, 250))
    _teks(d, 128, 50, "DINGIN", 40, (30, 60, 110), 200)
    d.rectangle([20, 92, 194, 352], fill=(190, 226, 244))
    for j in range(4):
        d.rectangle([20, 150 + j * 66, 194, 156 + j * 66], fill=(90, 110, 140))
        for i in range(5):
            c = random.choice([(210, 40, 40), (40, 110, 200), (250, 180, 30), (40, 150, 80), (240, 240, 240)])
            d.rounded_rectangle([28 + i * 33, 104 + j * 66, 50 + i * 33, 148 + j * 66], radius=7, fill=c)
    d.rectangle([204, 100, 238, 220], fill=(20, 30, 50))
    d.rectangle([40, 372, 200, 420], fill=(14, 20, 34))
    G["vending"] = im
    im, d = _papan(256, 384, (196, 60, 44))
    d.rectangle([18, 18, 238, 78], fill=(250, 246, 236))
    _teks(d, 128, 48, "TIKET", 44, (160, 40, 30), 200)
    d.rectangle([28, 100, 228, 230], fill=(140, 210, 236))
    _teks(d, 128, 164, "SENTUH", 34, (20, 50, 80), 180)
    d.rectangle([48, 260, 130, 330], fill=(40, 30, 30))
    d.rectangle([160, 262, 210, 276], fill=(20, 20, 24))
    d.ellipse([164, 296, 206, 338], fill=(240, 190, 60))
    G["tiket"] = im
    im = Image.new("RGB", (256, 256), (46, 40, 48)); d = ImageDraw.Draw(im)
    d.ellipse([6, 6, 250, 250], fill=(214, 172, 92)); d.ellipse([22, 22, 234, 234], fill=(255, 242, 210))
    for i in range(60):
        s = i * PI / 30
        r0 = 82 if i % 5 == 0 else 96
        d.line([128 + r0 * math.sin(s), 128 - r0 * math.cos(s), 128 + 102 * math.sin(s), 128 - 102 * math.cos(s)], fill=(54, 40, 40), width=7 if i % 5 == 0 else 2)
    for s, r, w in ((-1.047, 54, 11), (0.0, 84, 7)):
        d.line([128, 128, 128 + r * math.sin(s), 128 - r * math.cos(s)], fill=(40, 30, 36), width=w)
    d.ellipse([118, 118, 138, 138], fill=(40, 30, 36))
    G["jam"] = im
    for n in (1, 2):
        im, d = _papan(128, 128, (20, 62, 128), (235, 240, 250))
        _teks(d, 64, 62, str(n), 92, (255, 255, 255), 100)
        G["num%d" % n] = im

    def jendela(atas, bawah, bingkai_warna, kisi=True, redup=False):
        y = np.linspace(0, 1, 256)[:, None, None]
        a = np.array(atas, float)[None, None, :] * (1 - y) + np.array(bawah, float)[None, None, :] * y
        a = np.repeat(a, 256, axis=1) + ((fnoise(256, 1.6, seed=55) - 0.5) * (30 if not redup else 12))[..., None]
        im = Image.fromarray(np.clip(a, 0, 255).astype(np.uint8))
        d = ImageDraw.Draw(im)
        if kisi:
            d.rectangle([0, 0, 255, 255], outline=bingkai_warna, width=14)
            d.line([128, 0, 128, 256], fill=bingkai_warna, width=9)
            d.line([0, 92, 256, 92], fill=bingkai_warna, width=9)
        return im
    G["jendela_hangat"] = jendela((255, 226, 160), (226, 148, 72), (58, 44, 40))
    G["jendela_dingin"] = jendela((196, 232, 255), (112, 166, 214), (44, 56, 76))
    G["kaca_besar"] = jendela((255, 222, 158), (214, 132, 70), (0, 0, 0), False)
    G["kaca_redup"] = jendela((150, 176, 204), (92, 104, 128), (0, 0, 0), False, True)
    G["lampu"] = Image.new("RGB", (64, 64), (255, 236, 196))
    G["merah"] = Image.new("RGB", (64, 64), (255, 70, 50))
    G["garis_lampu"] = Image.new("RGB", (64, 64), (178, 214, 255))

    atlas = Image.new("RGB", (AW, AH), (0, 0, 0))
    for nama, (x, y, w, h) in RECT.items():
        asli = [u for u in UKURAN if u[0] == nama][0]
        assert G[nama].size == asli[1:], (nama, G[nama].size)
        g = G[nama].resize((w, h), Image.LANCZOS)
        atlas.paste(g.resize((w + 8, h + 8)), (x - 4, y - 4))      # tepi diperlebar supaya tidak bocor
        atlas.paste(g, (x, y))
    atlas.save(os.path.join(OUT, "tanda.jpg"), quality=93)
    print("TANDA", len(RECT), "papan, tinggi terpakai", _AH)

def tekstur_stasiun():
    n = 512
    def simpan(a, nm):
        Image.fromarray(np.clip(a, 0, 255).astype(np.uint8)).convert("RGB").save(os.path.join(tekstur.TEX, nm), quality=92)
    y, x = np.mgrid[0:n, 0:n]
    a, b = fnoise(n, 1.8, seed=71), fnoise(n, 0.5, seed=72)
    c = np.ones((n, n, 3)) * 225 + ((a - 0.5) * 40 + (b - 0.5) * 34)[..., None]
    c[((x % 256) < 4) | ((y % 256) < 4)] *= 0.72
    simpan(c, "st_beton.jpg")
    baris = y // 32
    xx = x + (baris % 2) * 32
    rng = np.random.default_rng(4).integers(-26, 27, size=(17, 10))
    c = np.ones((n, n, 3)) * 222 + rng[baris % 16, (xx // 64) % 8][..., None] + ((b - 0.5) * 30)[..., None]
    c[((xx % 64) < 4) | ((y % 32) < 4)] = (150, 146, 142)
    simpan(c, "st_bata.jpg")
    c = np.ones((n, n, 3)) * 218 + ((b - 0.5) * 24)[..., None]
    c *= (0.72 + 0.28 * ((y % 40) / 40.0))[..., None]
    c[(((x + (y // 40) * 20) % 40) < 3)] *= 0.75
    simpan(c, "st_atap.jpg")
    c = np.ones((n, n, 3)) * 232 + ((b - 0.5) * 8)[..., None]
    c[((x % 128) < 3) | ((y % 256) < 3)] = (178, 182, 188)
    simpan(c, "st_panel.jpg")

mat("st_cat", "polos.jpg", (255, 255, 255), 0.65)
mat("st_beton", "st_beton.jpg", (255, 255, 255), 0.85)
mat("st_bata", "st_bata.jpg", (255, 255, 255), 0.85)
mat("st_atap", "st_atap.jpg", (255, 255, 255), 0.6)
mat("st_panel", "st_panel.jpg", (255, 255, 255), 0.45)
mat("st_logam", "baja.jpg", (255, 255, 255), 0.4)
mat("st_kayu", "kayu.jpg", (255, 255, 255), 0.7)
mat("st_salju", "polos.jpg", (255, 255, 255), 0.9)
mat("st_kaca", "polos.jpg", (255, 255, 255), 0.12)

SALJU = (236, 241, 250)

# ================================================================ bantu bentuk
class Gaya_:
    """Dua mesh satu stasiun: badan (di-bake) dan tanda (menyala)."""
    def __init__(s):
        s.m = Mesh("Badan")
        s.t = Mesh("Tanda")

    def kotak(s, x0, x1, y0, y1, z0, z1, mt="st_cat", rgb=(200, 200, 200), bevel=0.0, scale=1.0):
        x0, x1 = sorted((x0, x1)); y0, y1 = sorted((y0, y1)); z0, z1 = sorted((z0, z1))
        kotak(s.m, x0, x1, y0, y1, z0, z1, mt, lin(rgb), bevel, scale)

    def poly(s, pts, mt="st_cat", rgb=(200, 200, 200), out=(0, 0, 1), scale=1.0):
        s.m.poly(pts, mt, lin(rgb), out=V(*out), scale=scale)

    def tabung(s, path, r, mt="st_logam", rgb=(60, 62, 70), n=5):
        s.m.tube(path, r, mt, lin(rgb), n=n)

    def silinder(s, p0, p1, r, mt="st_logam", rgb=(60, 62, 70), n=8, r1=None):
        s.m.cyl(p0, p1, r, mt, lin(rgb), n=n, r1=r1)

    def salju(s, x0, x1, y0, y1, z, tebal=0.1):
        s.kotak(x0, x1, y0, y1, z, z + tebal, "st_salju", SALJU, 0.04)

    # ---- bidang menyala dari atlas
    def _uv(s, nama, u, v):
        x, y, w, h = RECT[nama]
        return ((x + 0.5 + u * (w - 1)) / AW, 1.0 - (y + 0.5 + (1 - v) * (h - 1)) / AH)

    def tanda(s, nama, c, arah, w, h=None):
        """Papan menghadap arah: '+x', '-x', '+y', '-y', atau 'bawah'."""
        if h is None:
            h = w * RECT[nama][3] / RECT[nama][2]
        kanan, atas = {"+x": ((0, 1, 0), (0, 0, 1)), "-x": ((0, -1, 0), (0, 0, 1)), "-y": ((1, 0, 0), (0, 0, 1)),
                       "+y": ((-1, 0, 0), (0, 0, 1)), "bawah": ((0, 1, 0), (1, 0, 0))}[arah]
        c, r, u = V(*c), V(*kanan) * w / 2, V(*atas) * h / 2
        ids = [s.t.vert(p) for p in (c - r - u, c + r - u, c + r + u, c - r + u)]
        s.t.face(ids, [s._uv(nama, 0, 0), s._uv(nama, 1, 0), s._uv(nama, 1, 1), s._uv(nama, 0, 1)], "tanda")

    def tanda_bidang(s, nama, pts, out=(1, 0, 0)):
        """Poligon datar bebas (bidang y-z), tekstur dibentangkan menurut kotak pembatasnya."""
        pts = [np.array(p, float) for p in pts]
        if np.dot(newell(pts), V(*out)) < 0:
            pts = pts[::-1]
        ys = [p[1] for p in pts]; zs = [p[2] for p in pts]
        ids = [s.t.vert(p) for p in pts]
        s.t.face(ids, [s._uv(nama, (p[1] - min(ys)) / (max(ys) - min(ys)), (p[2] - min(zs)) / (max(zs) - min(zs))) for p in pts], "tanda")

    def lampu_plafon(s, x, y, z, w=0.4, terang=True, watt=16):
        s.kotak(x - w / 2 - 0.04, x + w / 2 + 0.04, y - w / 2 - 0.04, y + w / 2 + 0.04, z, z + 0.05, "st_logam", (60, 62, 70))
        s.tanda("lampu", (x, y, z - 0.004), "bawah", w, w)
        if terang:
            lampu_area((x, y, z - 0.08), watt, w, (255, 206, 150))

# ================================================================ bagian bersama
def peron(g, warna, tepi=(226, 176, 34)):
    g.kotak(PX0, PX1, PY0, PY1, GND, F - 0.001, "st_beton", warna, 0.03, 2.0)
    g.poly([(PX1 - 0.34, PY0, F + 0.004), (PX1 - 0.06, PY0, F + 0.004), (PX1 - 0.06, PY1, F + 0.004), (PX1 - 0.34, PY1, F + 0.004)], "st_cat", tepi)
    for i in range(40):
        y = PY0 + 0.3 + i * 0.8
        if y > PY1 - 0.3: break
        g.poly([(PX1 - 0.48, y, F + 0.005), (PX1 - 0.38, y, F + 0.005), (PX1 - 0.38, y + 0.45, F + 0.005), (PX1 - 0.48, y + 0.45, F + 0.005)], "st_cat", (240, 240, 236))
    for y_tepi, s in ((PY0, -1), (PY1, 1)):                # tanjakan di ujung peron
        a = V(PX0, y_tepi, F); b = V(PX1 - 0.4, y_tepi, F)
        c = V(PX1 - 0.4, y_tepi + s * 5.0, GND); d = V(PX0, y_tepi + s * 5.0, GND)
        g.poly([a, b, c, d], "st_beton", warna, (0, s * 0.3, 1))
        g.poly([b, V(b[0], b[1], GND), c], "st_beton", warna, (1, 0, 0))
        g.poly([a, V(a[0], a[1], GND), d], "st_beton", warna, (-1, 0, 0))

def minimarket(g, dinding, trim, atap, awning, papan_nama, mt="st_cat"):
    g.kotak(WX0 - 0.6, PX0, WY0 - 0.6, WY1 + 0.6, GND, F - 0.001, "st_beton", (168, 166, 164), 0.02, 2.0)
    top = F + 3.45
    warna = lin(dinding)
    g.m.wall(lambda y, z: (WX0, y, z), [WY0, WY1], [F, top], (), warna, V(-1, 0, 0), step=(3.0, 3.0), mat=mt)
    for yy, o in ((WY0, -1), (WY1, 1)):
        g.m.wall(lambda x, z, yy=yy: (x, yy, z), [WX0, WX1], [F, top], (), warna, V(0, o, 0), step=(3.0, 3.0), mat=mt)
    holes = [(PINTU[0], PINTU[1], F, F + 2.25)] + [(a, b, F + 0.75, F + 2.25) for a, b in JENDELA]
    g.m.wall(lambda y, z: (WX1, y, z), [WY0, WY1], [F, top], holes, warna, V(1, 0, 0), step=(3.0, 3.0), mat=mt)
    for a, b, z0, z1 in holes[1:]:
        g.kotak(WX1, WX1 + 0.09, a - 0.08, b + 0.08, z0 - 0.1, z0 - 0.02, "st_logam", trim)
        g.salju(WX1 - 0.01, WX1 + 0.1, a, b, z0 - 0.02, 0.05)
    for a, b, z0, z1 in holes:
        for yy in (a - 0.05, b + 0.05):
            g.kotak(WX1, WX1 + 0.05, yy - 0.04, yy + 0.04, z0, z1 + 0.08, "st_logam", trim)
        g.kotak(WX1, WX1 + 0.05, a - 0.09, b + 0.09, z1, z1 + 0.08, "st_logam", trim)
    for yy in (WY0, WY1):                                   # pilar sudut
        for xx in (WX0, WX1):
            g.kotak(xx - 0.12, xx + 0.12, yy - 0.12, yy + 0.12, F, top, "st_cat", trim)
    g.kotak(WX0 - 0.25, WX1 + 0.3, WY0 - 0.25, WY1 + 0.25, top, top + 0.22, "st_atap", atap, 0.04)
    g.salju(WX0 - 0.18, WX1 + 0.2, WY0 - 0.18, WY1 + 0.18, top + 0.22, 0.14)
    g.kotak(WX1, WX1 + 0.5, -11.9, -6.1, F + 2.56, F + 2.66, "st_cat", awning, 0.02)
    g.kotak(WX1 + 0.46, WX1 + 0.55, -11.85, -6.15, F + 2.64, F + 3.62, "st_logam", trim)
    g.tanda(papan_nama, (WX1 + 0.62, -9.0, F + 3.13), "+x", 5.5, 0.94)
    g.kotak(-11.9, -11.0, WY1, WY1 + 0.35, F + 0.4, F + 1.2, "st_logam", (150, 150, 150), 0.05)

def kanopi(g, bentuk, atap, fascia, tiang=(58, 62, 72)):
    for y in TIANG:
        g.silinder((-5.75, y, F), (-5.75, y, F + 2.75), 0.075, rgb=tiang, n=8)
        g.tabung([(-5.75, y, F + 2.35), (-4.85, y, F + 2.84)], 0.04, rgb=tiang)
        blok(-5.83, -5.67, y - 0.1, y + 0.1)
    X0, X1 = -6.15, -3.1
    if bentuk == "datar":
        prof = [(X0, 2.83), (X1, 2.83)]
    elif bentuk == "miring":
        prof = [(X0, 3.35), (-5.4, 2.86), (X1, 3.2)]
    elif bentuk == "pelana":
        prof = [(X0, 2.83), (-4.62, 3.5), (X1, 2.83)]
    elif bentuk == "lengkung":
        prof = [(X0 + (X1 - X0) * i / 8, 2.83 + 0.72 * math.sin(PI * i / 8)) for i in range(9)]
    else:                                                     # lengkung rendah
        prof = [(X0 + (X1 - X0) * i / 6, 2.83 + 0.36 * math.sin(PI * i / 6)) for i in range(7)]
    for a, b in KANOPI:
        for (x0, z0), (x1, z1) in zip(prof, prof[1:]):
            g.poly([(x0, a, F + z0), (x1, a, F + z1), (x1, b, F + z1), (x0, b, F + z0)], "st_atap", atap, (0, 0, -1))
            g.poly([(x0, a, F + z0 + 0.12), (x1, a, F + z1 + 0.12), (x1, b, F + z1 + 0.12), (x0, b, F + z0 + 0.12)], "st_atap", atap, (0, 0, 1))
            g.poly([(x0, a + 0.05, F + z0 + 0.19), (x1, a + 0.05, F + z1 + 0.19), (x1, b - 0.05, F + z1 + 0.19), (x0, b - 0.05, F + z0 + 0.19)], "st_salju", SALJU, (0, 0, 1))
            for yy, o in ((a, -1), (b, 1)):                   # lisplang ujung
                g.poly([(x0, yy, F + z0 - 0.04), (x1, yy, F + z1 - 0.04), (x1, yy, F + z1 + 0.18), (x0, yy, F + z0 + 0.18)], "st_cat", fascia, (0, o, 0))
        for x, z, o in ((prof[0][0], prof[0][1], -1), (prof[-1][0], prof[-1][1], 1)):
            g.kotak(x - 0.03, x + 0.03, a, b, F + z - 0.08, F + z + 0.18, "st_cat", fascia)
        g.tanda("garis_lampu", (-3.06, (a + b) / 2, F + prof[-1][1] - 0.05), "+x", b - a - 0.3, 0.035)
        y = a + 0.2
        while y < b - 0.1:                                    # es menggantung
            h = random.uniform(0.06, 0.2)
            z = F + prof[-1][1] - 0.08
            g.silinder((-3.1, y, z), (-3.1, y, z - h), 0.02, "st_cat", (205, 228, 248), n=4, r1=0.002)
            y += random.uniform(0.3, 0.8)
        for y in np.arange(a + 1.3, b - 0.4, 3.4):
            zz = min(z for x, z in prof if -5.5 < x < -3.4) if any(-5.5 < x < -3.4 for x, z in prof) else prof[0][1]
            if zz - 2.83 > 0.2:
                g.tabung([(-4.5, y, F + zz), (-4.5, y, F + 2.84)], 0.015)
            g.lampu_plafon(-4.5, y, F + 2.76)

def bangku(g, y, warna=(132, 88, 54)):
    g.kotak(-5.55, -5.05, y - 0.8, y + 0.8, F + 0.42, F + 0.48, "st_kayu", warna, 0.012)
    g.kotak(-5.62, -5.55, y - 0.8, y + 0.8, F + 0.55, F + 0.9, "st_kayu", warna, 0.012)
    for yy in (y - 0.65, y + 0.65):
        g.kotak(-5.55, -5.1, yy - 0.03, yy + 0.03, F, F + 0.42, "st_logam", (50, 52, 58))
    g.salju(-5.5, -5.1, y - 0.75, y - 0.15, F + 0.48, 0.05)
    blok(-5.62, -5.05, y - 0.8, y + 0.8)

def kursi_deret(g, y, warna=(70, 130, 200)):
    g.kotak(-5.46, -5.4, y - 0.95, y + 0.95, F + 0.28, F + 0.36, "st_logam", (70, 74, 82))
    for i in range(4):
        a = y - 0.92 + i * 0.47
        g.kotak(-5.55, -5.1, a, a + 0.4, F + 0.42, F + 0.47, "st_cat", warna, 0.012)
        g.kotak(-5.62, -5.56, a, a + 0.4, F + 0.52, F + 0.92, "st_cat", warna, 0.012)
        g.tabung([(-5.59, a + 0.2, F + 0.55), (-5.45, a + 0.2, F + 0.38)], 0.02)
    for yy in (y - 0.85, y + 0.85):
        g.kotak(-5.46, -5.4, yy - 0.03, yy + 0.03, F, F + 0.3, "st_logam", (70, 74, 82))
    blok(-5.62, -5.05, y - 0.95, y + 0.95)

def tong(g, y, warna=(46, 96, 72)):
    g.silinder((-5.6, y, F), (-5.6, y, F + 0.75), 0.23, rgb=warna, n=10)
    g.salju(-5.76, -5.44, y - 0.16, y + 0.16, F + 0.75, 0.06)
    blok(-5.84, -5.36, y - 0.24, y + 0.24)

def pot_semak(g, y0, y1, x0=-6.16, x1=-5.8, pot=(70, 64, 60), daun=(52, 104, 70), mt="st_cat"):
    g.kotak(x0, x1, y0, y1, F, F + 0.42, mt, pot, 0.02)
    y = y0 + 0.18
    while y < y1 - 0.1:
        r = random.uniform(0.17, 0.24)
        x = (x0 + x1) / 2
        g.m.lathe((x, y, F + 0.4), (0, 0, 1), [(0, r * 0.7), (r * 0.7, r), (r * 1.5, r * 0.65), (r * 1.9, 0)], 7, "st_cat", lin(daun), False)
        g.m.lathe((x, y, F + 0.4 + r * 1.5), (0, 0, 1), [(0, r * 0.66), (r * 0.45, 0)], 7, "st_salju", lin(SALJU), False)
        y += 0.34
    blok(x0, x1, y0, y1)

def pagar(g, y0, y1, x=-6.16, warna=(34, 38, 48)):
    y = y0
    while y <= y1 + 0.01:
        g.kotak(x - 0.02, x + 0.02, y - 0.02, y + 0.02, F, F + 0.95, "st_logam", warna)
        y += 0.28
    for z in (0.28, 0.9):
        g.kotak(x - 0.025, x + 0.025, y0, y1, F + z - 0.02, F + z + 0.02, "st_logam", warna)

def lampu_taman(g, x, y, z0, tinggi=2.9, warna=(44, 48, 58), klasik=False):
    g.silinder((x, y, z0), (x, y, z0 + tinggi), 0.065, rgb=warna, n=8)
    z = z0 + tinggi
    if klasik:
        g.kotak(x - 0.17, x + 0.17, y - 0.17, y + 0.17, z + 0.36, z + 0.44, "st_logam", warna, 0.02)
        for sx, arah in ((-0.121, "-x"), (0.121, "+x")):
            g.tanda("lampu", (x + sx, y, z + 0.19), arah, 0.24, 0.32)
        for sy, arah in ((-0.121, "-y"), (0.121, "+y")):
            g.tanda("lampu", (x, y + sy, z + 0.19), arah, 0.24, 0.32)
        g.kotak(x - 0.12, x + 0.12, y - 0.12, y + 0.12, z - 0.02, z + 0.02, "st_logam", warna)
        lampu_area((x, y, z - 0.1), 22, 0.4, (255, 190, 120))
    else:
        g.kotak(x - 0.05, x + 0.55, y - 0.11, y + 0.11, z - 0.06, z + 0.07, "st_logam", warna, 0.02)
        g.tanda("lampu", (x + 0.3, y, z - 0.064), "bawah", 0.16, 0.4)
        lampu_area((x + 0.3, y, z - 0.15), 30, 0.4, (255, 198, 130))

def gantung(g, nama, x, y, z, w, dari=None):
    """Papan gantung dua sisi, terbaca saat berjalan di peron."""
    h = w * RECT[nama][3] / RECT[nama][2]
    g.kotak(x - w / 2 - 0.04, x + w / 2 + 0.04, y - 0.03, y + 0.03, z - h / 2 - 0.04, z + h / 2 + 0.04, "st_logam", (40, 44, 54))
    g.tanda(nama, (x, y - 0.034, z), "-y", w, h)
    g.tanda(nama, (x, y + 0.034, z), "+y", w, h)
    for xx in (x - w * 0.35, x + w * 0.35):
        g.tabung([(xx, y, z + h / 2), (xx, y, dari if dari else F + 2.85)], 0.012)

def mesin_jual(g, y, nama="vending", warna=(38, 66, 110)):
    g.kotak(-6.18, -5.72, y - 0.46, y + 0.46, F, F + 1.75, "st_cat", warna, 0.025)
    g.tanda(nama, (-5.714, y, F + 0.89), "+x", 0.84, 1.6)
    g.salju(-6.14, -5.76, y - 0.4, y + 0.4, F + 1.75, 0.06)
    lampu_area((-5.5, y, F + 1.0), 4, 0.6, (190, 220, 255), arah=(1, 0, -0.3))
    blok(-6.18, -5.7, y - 0.48, y + 0.48)

def mobil(g, x, y, sudut, warna):
    R = np.array([[math.cos(sudut), -math.sin(sudut), 0], [math.sin(sudut), math.cos(sudut), 0], [0, 0, 1]])
    P = lambda dx, dy, z: V(x, y, GND) + R @ V(dx, dy, z)
    m = g.m
    m.box(P(0, 0, 0.62), (1.75, 3.9, 0.55), "st_cat", lin(warna), 0.12, rot=R)
    m.box(P(0, -0.25, 1.14), (1.62, 2.0, 0.45), "st_kaca", lin((36, 48, 70)), 0.14, rot=R)
    m.box(P(0, -0.3, 1.42), (1.45, 1.7, 0.14), "st_salju", lin(SALJU), 0.05, rot=R)
    m.box(P(0, 1.38, 0.95), (1.55, 0.95, 0.12), "st_salju", lin(SALJU), 0.05, rot=R)
    for sx in (-0.82, 0.82):
        for sy in (-1.25, 1.25):
            m.cyl(P(sx - 0.1, sy, 0.3), P(sx + 0.1, sy, 0.3), 0.34, "st_cat", lin((22, 22, 24)), n=9)
    c, s = abs(math.cos(sudut)), abs(math.sin(sudut))
    hx, hy = c * 0.95 + s * 2.0, s * 0.95 + c * 2.0
    blok(x - hx, x + hx, y - hy, y + hy)

def gundukan(g, x, y, r, z=GND):
    g.m.lathe((x, y, z), (0, 0, 1), [(0, r), (r * 0.22, r * 0.85), (r * 0.38, r * 0.5), (r * 0.45, 0)], 9, "st_salju", lin(SALJU))

def salju_sekitar(g):
    for x, y, r in ((-6.0, 7.4, 0.55), (-6.0, -23.4, 0.6), (-6.0, -13.0, 0.35), (-6.0, -3.5, 0.25)):
        gundukan(g, x, y, r, F)
    n = 0
    while n < 30:
        x, y, r = random.uniform(-15.5, -6.8), random.uniform(-32, 18), random.uniform(0.4, 1.3)
        gz0, gz1 = -y - r, -y + r
        if any(x + r > t[0] and x - r < t[1] and gz1 > t[2] and gz0 < t[3] for t in tembok) or (WX0 - 1.2 < x and WY0 - 1.5 < y < WY1 + 1.5):
            n += 0.25
            continue
        gundukan(g, x, y, r)
        n += 1

def jendela_dinding(g, nama, x, y, z, w, h, trim=(60, 60, 68)):
    g.kotak(x - 0.06, x + 0.05, y - w / 2 - 0.09, y + w / 2 + 0.09, z - h / 2 - 0.09, z + h / 2 + 0.09, "st_cat", trim)
    g.tanda(nama, (x + 0.056, y, z), "+x", w, h)
    g.salju(x - 0.05, x + 0.14, y - w / 2 - 0.08, y + w / 2 + 0.08, z + h / 2 + 0.09, 0.05)

def gedung(g, x0, x1, y0, y1, z1, mt, warna, atap=None, trim=(70, 70, 78), scale=1.6):
    g.kotak(x0, x1, y0, y1, GND, z1, mt, warna, 0.03, scale)
    g.kotak(x0 - 0.02, x1 + 0.08, y0 - 0.06, y1 + 0.06, F - 0.1, F + 0.25, "st_cat", trim, 0.02)
    if atap:
        g.kotak(x0 - 0.2, x1 + 0.25, y0 - 0.2, y1 + 0.2, z1, z1 + 0.22, "st_atap", atap, 0.04)
        g.salju(x0 - 0.12, x1 + 0.17, y0 - 0.12, y1 + 0.12, z1 + 0.22, 0.14)
    blok(x0 - 0.1, x1 + 0.15, y0 - 0.1, y1 + 0.1)

def pelana(g, x0, x1, y0, y1, z0, z1, atap, dinding, mt="st_bata"):
    """Atap pelana dengan muka segitiga menghadap +x."""
    ym = (y0 + y1) / 2
    for yy in (y0, y1):
        o = -1 if yy < ym else 1
        g.poly([(x0, yy, z0), (x1 + 0.25, yy, z0), (x1 + 0.25, ym, z1), (x0, ym, z1)], "st_atap", atap, (0, o, 1))
        g.poly([(x0, yy, z0 + 0.14), (x1 + 0.22, yy, z0 + 0.14), (x1 + 0.22, ym, z1 + 0.14), (x0, ym, z1 + 0.14)], "st_salju", SALJU, (0, o, 1))
        g.tabung([(x1 + 0.25, yy, z0), (x1 + 0.25, ym, z1)], 0.09, "st_cat", (214, 206, 190))
    g.poly([(x1, y0, z0), (x1, y1, z0), (x1, ym, z1)], mt, dinding, (1, 0, 0), 1.6)
    g.poly([(x0, y0, z0), (x0, y1, z0), (x0, ym, z1)], mt, dinding, (-1, 0, 0), 1.6)

def menara(g, x0, x1, y0, y1, z1, mt, warna, atap, puncak=2.6, jam=1.9, trim=(214, 204, 186)):
    gedung(g, x0, x1, y0, y1, z1, mt, warna, None, trim)
    xm, ym = (x0 + x1) / 2, (y0 + y1) / 2
    for z in (z1 - jam - 0.75, z1 - 0.12):
        g.kotak(x0 - 0.15, x1 + 0.15, y0 - 0.15, y1 + 0.15, z, z + 0.18, "st_cat", trim, 0.02)
    zj = z1 - jam / 2 - 0.34
    g.tanda("jam", (x1 + 0.03, ym, zj), "+x", jam, jam)
    g.tanda("jam", (xm, y0 - 0.03, zj), "-y", jam, jam)
    g.tanda("jam", (xm, y1 + 0.03, zj), "+y", jam, jam)
    top = V(xm, ym, z1 + puncak)
    sudut = [V(x0 - 0.2, y0 - 0.2, z1), V(x1 + 0.2, y0 - 0.2, z1), V(x1 + 0.2, y1 + 0.2, z1), V(x0 - 0.2, y1 + 0.2, z1)]
    for i in range(4):
        a, b = sudut[i], sudut[(i + 1) % 4]
        g.poly([a, b, top], "st_atap", atap, tuple((a + b) / 2 - V(xm, ym, z1 - 1)))
        a2, b2 = a + (top - a) * 0.62, b + (top - b) * 0.62
        n = (a2 + b2) / 2 - V(xm, ym, z1)
        g.poly([a2 + n * 0.04, b2 + n * 0.04, top + V(0, 0, 0.05)], "st_salju", SALJU, tuple(n))
    g.silinder((xm, ym, z1 + puncak - 0.1), (xm, ym, z1 + puncak + 0.9), 0.05, rgb=(196, 160, 80), n=6, r1=0.01)

def jembatan(g, yb, rangka, dek, kaca=True):
    """Jembatan penyeberangan di atas rel dengan tangga di kedua sisi."""
    Z = 5.45
    g.kotak(-6.5, 5.0, yb - 0.95, yb + 0.95, Z, Z + 0.22, "st_logam", dek, 0.02)
    for x in (-6.4, 4.8):
        for y in (yb - 0.8, yb + 0.8):
            g.silinder((x, y, GND), (x, y, Z), 0.11, rgb=rangka, n=8)
    blok(-6.5, -6.25, yb - 0.95, yb + 0.95)
    blok(4.65, 5.0, yb - 0.95, yb + 0.95)
    for y in (yb - 0.92, yb + 0.92):
        arah = "-y" if y < yb else "+y"
        g.kotak(-6.5, 5.0, y - 0.035, y + 0.035, Z + 1.05, Z + 1.13, "st_logam", rangka)
        x = -6.4
        while x < 5.0:
            g.kotak(x - 0.035, x + 0.035, y - 0.035, y + 0.035, Z + 0.2, Z + (2.1 if kaca else 1.1), "st_logam", rangka)
            x += 1.14
        if kaca:
            g.kotak(-6.4, 4.9, y - 0.01, y + 0.01, Z + 0.22, Z + 0.7, "st_kaca", (60, 90, 130))
            g.kotak(-6.5, 5.0, y - 0.035, y + 0.035, Z + 2.06, Z + 2.14, "st_logam", rangka)
        else:
            x = -6.4
            while x < 4.6:
                g.tabung([(x, y, Z + 0.22), (x + 1.14, y, Z + 1.05)], 0.022, rgb=rangka)
                x += 1.14
        g.tanda("garis_lampu", (-0.75, y + (-0.04 if y < yb else 0.04), Z + 0.11), arah, 11.3, 0.07)
    if kaca:
        g.kotak(-6.6, 5.1, yb - 1.05, yb + 1.05, Z + 2.14, Z + 2.28, "st_atap", dek, 0.03)
        g.salju(-6.55, 5.05, yb - 1.0, yb + 1.0, Z + 2.28, 0.12)
        for x in (-4.0, 0.0, 3.0):
            g.lampu_plafon(x, yb, Z + 2.08, 0.3, x == 0.0, 10)
    for arah, xa in ((-1, -6.5), (1, 5.0)):                       # tangga
        n = 17
        tinggi = (Z + 0.22 - GND) / n
        for i in range(n):
            z = Z + 0.22 - (i + 1) * tinggi
            x = xa + arah * i * 0.42
            g.kotak(x, x + arah * 0.44, yb - 0.85, yb + 0.85, z - 0.08, z + 0.02, "st_logam", dek)
            g.salju(*sorted((x + arah * 0.08, x + arah * 0.34)), yb - 0.82, yb - 0.35, z + 0.02, 0.035)
        ujung = xa + arah * n * 0.42
        for y in (yb - 0.9, yb + 0.9):
            g.tabung([(xa, y, Z + 0.1), (ujung, y, GND - 0.1)], 0.09, rgb=rangka)
            g.tabung([(xa, y, Z + 1.15), (ujung, y, GND + 1.0)], 0.04, rgb=rangka)
            for i in range(0, n + 1, 4):
                x = xa + arah * i * 0.42
                z = Z + 0.22 - i * tinggi
                g.tabung([(x, y, z - 0.1), (x, y, z + 0.94)], 0.03, rgb=rangka)
        blok(*sorted((xa, ujung)), yb - 0.95, yb + 0.95)

def papan_arah_tiang(g, x, y, nama, w, z=F + 1.9, arah="+x"):
    h = w * RECT[nama][3] / RECT[nama][2]
    g.kotak(x - 0.05, x - 0.005, y - w / 2 - 0.05, y + w / 2 + 0.05, z - h / 2 - 0.05, z + h / 2 + 0.05, "st_logam", (44, 50, 62))
    g.tanda(nama, (x, y, z), arah, w, h)
    for yy in (y - w / 2 + 0.06, y + w / 2 - 0.06):
        g.silinder((x - 0.03, yy, F), (x - 0.03, yy, z - h / 2), 0.035, n=6)
    blok(x - 0.12, x + 0.04, y - w / 2, y + w / 2)

# ================================================================ lima gaya
def gaya_aula(g):
    """Desain 1: aula kaca melengkung berjam besar, papan reklame di atap, jembatan kaca."""
    peron(g, (150, 154, 166))
    minimarket(g, (86, 100, 128), (42, 48, 66), (44, 52, 70), (170, 40, 40), "mart_garis")
    kanopi(g, "datar", (52, 60, 78), (36, 42, 60))
    for y in (-19.0, -15.0, 1.2, 6.2): bangku(g, y)
    for y in (-3.8, -17.2): tong(g, y)
    for y0, y1 in ((-23.6, -20.4), (-1.9, -0.6), (6.9, 7.9), (-13.4, -12.9)):
        pot_semak(g, y0, y1)
    pagar(g, -20.2, -13.8); pagar(g, 2.4, 6.6)
    gantung(g, "num1", -4.0, -18.6, F + 2.45, 0.5)
    gantung(g, "num2", -4.0, 3.4, F + 2.45, 0.5)
    gantung(g, "dir_1", -4.3, -2.9, F + 2.5, 1.0, F + 2.9)
    for y in (-27.0, 11.0):
        lampu_taman(g, -4.6, y, GND, F + 2.9 - GND)
        blok(-4.68, -4.52, y - 0.1, y + 0.1)

    # aula utama
    bata = (98, 112, 142)
    gedung(g, -22.0, HX, -15.0, 3.0, F + 3.3, "st_bata", bata)
    yc, zc, R = -6.0, F + 3.3, 7.4
    busur = [(yc + R * math.cos(PI * i / 20), zc + R * 0.92 * math.sin(PI * i / 20)) for i in range(21)]
    g.tanda_bidang("kaca_besar", [(HX + 0.02, y, z) for y, z in busur])
    for (y0, z0), (y1, z1) in zip(busur, busur[1:]):
        g.poly([(HX, y0, z0), (HX, y1, z1), (-22.0, y1, z1), (-22.0, y0, z0)], "st_atap", (64, 88, 124), (0, y0 + y1 - 2 * yc, z0 + z1 - 2 * zc))
        g.poly([(HX - 0.3, y0, z0 + 0.16), (HX - 0.3, y1, z1 + 0.16), (-21.8, y1, z1 + 0.16), (-21.8, y0, z0 + 0.16)], "st_salju", SALJU, (0, y0 + y1 - 2 * yc, z0 + z1 - 2 * zc))
        g.tabung([(HX + 0.08, y0, z0), (HX + 0.08, y1, z1)], 0.2, "st_cat", (206, 214, 230), n=6)
    g.poly([(-22.0, y, z) for y, z in busur], "st_bata", bata, (-1, 0, 0), 1.6)
    for i in range(2, 19, 2):                                    # kisi kaca
        y, z = busur[i]
        g.tabung([(HX + 0.08, yc + (y - yc) * 0.3, zc + (z - zc) * 0.3), (HX + 0.08, y, z)], 0.06, rgb=(40, 48, 70))
    for k in (0.62, 0.3):
        dalam = [(HX + 0.08, yc + (y - yc) * k, zc + (z - zc) * k) for y, z in busur]
        g.tabung(dalam, 0.06, rgb=(40, 48, 70))
    g.silinder((HX, yc, zc + 5.05), (HX + 0.22, yc, zc + 5.05), 1.34, "st_cat", (46, 54, 76), n=20)
    g.tanda("jam", (HX + 0.235, yc, zc + 5.05), "+x", 1.98, 1.98)
    g.kotak(HX, HX + 0.3, yc - 5.9, yc + 5.9, zc + 1.0, zc + 3.4, "st_logam", (38, 44, 62), 0.04)
    g.tanda("central", (HX + 0.32, yc, zc + 2.2), "+x", 11.5)
    for y in (yc - 2.4, yc, yc + 2.4):
        jendela_dinding(g, "jendela_hangat", HX, y, F + 1.35, 2.0, 2.5, (46, 52, 72))
    for y in (-13.4, -11.2, -1.2, 1.2):
        jendela_dinding(g, "jendela_hangat", HX, y, F + 1.6, 1.4, 1.9, (200, 206, 220))
    # sayap
    for a, b in ((-23.4, -15.2), (3.2, 10.0)):
        gedung(g, -21.0, HX - 0.4, a, b, F + 3.0, "st_bata", (84, 96, 122), (46, 56, 80))
        y = a + 1.3
        while y < b - 0.6:
            jendela_dinding(g, "jendela_hangat", HX - 0.4, y, F + 1.5, 1.2, 1.6, (196, 202, 218))
            y += 2.1
    # papan reklame + antena
    zr = F + 3.4
    for y in (-22.0, -16.6):
        g.tabung([(HX - 1.2, y, zr), (HX - 1.2, y, zr + 2.2)], 0.09)
        g.tabung([(HX - 2.4, y, zr), (HX - 1.2, y, zr + 1.8)], 0.06)
    g.kotak(HX - 1.3, HX - 1.1, -22.7, -15.9, zr + 1.5, zr + 5.0, "st_logam", (34, 40, 58), 0.04)
    g.tanda("billboard_survive", (HX - 1.07, -19.3, zr + 3.25), "+x", 6.6)
    g.silinder((-19.5, 6.6, zr), (-19.5, 6.6, zr + 6.4), 0.1, n=6, r1=0.03)
    for z in (2.0, 3.6, 5.0):
        g.tabung([(-19.5, 6.0, zr + z), (-19.5, 7.2, zr + z)], 0.025)
    g.tanda("merah", (-19.38, 6.6, zr + 6.4), "+x", 0.22, 0.22)
    jembatan(g, -21.6, (60, 72, 96), (70, 84, 110), True)
    mobil(g, -11.0, 2.5, 1.62, (168, 44, 40))
    mobil(g, -10.6, -17.2, 0.2, (70, 104, 150))
    lampu_area((HX + 2.2, yc, F + 3.0), 120, 4.0, (255, 196, 130), arah=(-1, 0, -0.2))

def gaya_modern(g):
    """Desain 2: fasad modern bersudut, ruang tunggu berderet kursi, tiang jam, mesin tiket."""
    peron(g, (184, 188, 196), (236, 188, 40))
    minimarket(g, (226, 230, 236), (60, 92, 150), (74, 84, 104), (24, 118, 84), "mart_hijau", "st_panel")
    kanopi(g, "miring", (196, 204, 218), (44, 104, 190), (190, 196, 206))
    for y in (-19.4, -15.0, 1.2, 6.2): kursi_deret(g, y)
    for y in (-3.4, -17.2): tong(g, y, (60, 70, 90))
    mesin_jual(g, -13.0, "tiket", (196, 60, 44))
    mesin_jual(g, -1.4)
    mesin_jual(g, -0.4, "vending", (180, 44, 44))
    gantung(g, "num1", -4.0, -18.0, F + 2.4, 0.5)
    gantung(g, "num2", -4.0, 2.0, F + 2.4, 0.5)
    # tiang jam + petunjuk di depan toko
    g.kotak(-6.12, -5.86, -4.12, -3.86, F, F + 3.5, "st_panel", (214, 220, 232), 0.02)
    g.kotak(-6.3, -5.68, -4.3, -3.68, F + 3.5, F + 4.12, "st_logam", (46, 56, 80), 0.04)
    g.tanda("jam", (-5.665, -3.99, F + 3.81), "+x", 0.54, 0.54)
    g.tanda("jam", (-5.99, -4.315, F + 3.81), "-y", 0.54, 0.54)
    g.tanda("jam", (-5.99, -3.665, F + 3.81), "+y", 0.54, 0.54)
    g.tanda("dir_4", (-5.845, -3.99, F + 2.4), "+x", 0.86)
    blok(-6.16, -5.82, -4.16, -3.82)
    for y in (-27.0, 11.0):
        lampu_taman(g, -4.6, y, GND, F + 2.9 - GND, (180, 188, 200))
        blok(-4.68, -4.52, y - 0.1, y + 0.1)

    putih, biru = (230, 234, 242), (44, 96, 176)

    def volume(y0, y1, tinggi, naik):
        gedung(g, -22.0, HX, y0, y1, F + tinggi, "st_panel", putih, None, biru)
        # atap miring menjorok ke depan
        z0, z1 = F + tinggi, F + tinggi + naik
        pts = [(-22.2, z0 + 0.1), (HX + 1.1, z1)]
        for a, b in ((y0 - 0.2, y1 + 0.2),):
            g.poly([(pts[0][0], a, pts[0][1] + 0.35), (pts[1][0], a, pts[1][1] + 0.35), (pts[1][0], b, pts[1][1] + 0.35), (pts[0][0], b, pts[0][1] + 0.35)], "st_salju", SALJU, (0, 0, 1))
            g.poly([(pts[0][0], a, pts[0][1]), (pts[1][0], a, pts[1][1]), (pts[1][0], b, pts[1][1]), (pts[0][0], b, pts[0][1])], "st_panel", (150, 162, 186), (0, 0, -1))
            g.poly([(pts[1][0], a, pts[1][1]), (pts[1][0], b, pts[1][1]), (pts[1][0], b, pts[1][1] + 0.35), (pts[1][0], a, pts[1][1] + 0.35)], "st_cat", biru, (1, 0, 0))
            for yy, o in ((a, -1), (b, 1)):
                g.poly([(pts[0][0], yy, z0), (pts[1][0], yy, z0), (pts[1][0], yy, z1 + 0.35), (pts[0][0], yy, z0 + 0.45)], "st_panel", putih, (0, o, 0))

    volume(-23.0, -13.6, 4.2, 0.9)
    volume(-13.2, 0.4, 6.4, 1.5)
    volume(0.8, 10.0, 3.6, 0.8)
    for y in np.arange(-11.6, -0.4, 2.15):                       # dinding kaca utama
        jendela_dinding(g, "jendela_dingin", HX, float(y), F + 1.9, 1.95, 3.5, (52, 64, 88))
    g.kotak(HX, HX + 0.22, -11.2, -2.0, F + 3.95, F + 6.75, "st_logam", (30, 36, 52), 0.04)
    g.tanda("central_modern", (HX + 0.235, -6.6, F + 5.35), "+x", 8.8, 2.54)
    for y in (-21.4, -19.2, -17.0, -14.9, 2.4, 4.6, 6.8, 8.9):
        jendela_dinding(g, "jendela_dingin", HX, y, F + 1.6, 1.5, 2.2, (60, 72, 100))
    for y in (-18.3, 5.6):
        g.tanda("garis_lampu", (HX + 0.09, y, F + 3.1), "+x", 8.0, 0.1)
    g.kotak(HX, HX + 1.6, -9.4, -3.8, F + 0.02 + 3.5, F + 3.72, "st_panel", biru, 0.03)
    for y in np.arange(-24.0, 12.0, 1.8):                        # tiang pembatas
        g.silinder((-14.4, float(y), GND), (-14.4, float(y), GND + 0.7), 0.09, rgb=(220, 190, 60), n=7)
    mobil(g, -11.2, 3.4, 1.55, (60, 110, 180))
    mobil(g, -10.8, -19.0, 1.5, (200, 200, 206))
    lampu_area((HX + 2.4, -6.5, F + 3.4), 110, 5.0, (190, 220, 255), arah=(-1, 0, -0.25))

def gaya_menara(g):
    """Desain 3: gedung bata beratap pelana dengan menara jam, jembatan baja."""
    peron(g, (160, 150, 140))
    minimarket(g, (166, 96, 72), (214, 200, 176), (78, 50, 48), (30, 76, 150), "mart_biru", "st_bata")
    kanopi(g, "pelana", (96, 62, 52), (196, 168, 128), (86, 58, 42))
    for y in (-19.0, -15.0, 1.2, 6.2): bangku(g, y, (150, 98, 58))
    for y in (-3.8, -17.2): tong(g, y, (60, 44, 38))
    for y0, y1 in ((-23.6, -20.4), (-13.4, -12.8), (-3.4, -0.6), (6.9, 7.9)):
        if y0 < -3.0 < y1 or (y0, y1) == (-3.4, -0.6):
            y0, y1 = -1.9, -0.6
        pot_semak(g, y0, y1, pot=(132, 88, 56), mt="st_kayu")
    gantung(g, "dir_2", -4.4, -15.8, F + 2.38, 1.05, F + 3.2)
    gantung(g, "num1", -4.2, 3.2, F + 2.45, 0.5, F + 3.3)
    for y in (-27.0, -12.9, -3.3, 11.0):
        z0 = GND if abs(y + 8) > 16 else F
        x = -4.6 if z0 == GND else -5.9
        lampu_taman(g, x, y, z0, (F + 2.9 - GND) if z0 == GND else 2.5, (36, 38, 44), True)
        blok(x - 0.1, x + 0.1, y - 0.1, y + 0.1)

    bata, atap, batu = (168, 94, 70), (92, 60, 58), (214, 204, 184)
    gedung(g, -22.0, HX, -19.0, 7.0, F + 3.6, "st_bata", bata, None, batu)
    for a, b, z1 in ((-19.0, -10.4, F + 6.0), (-2.0, 7.0, F + 5.8)):
        pelana(g, -22.0, HX, a - 0.15, b + 0.15, F + 3.6, z1, atap, bata)
    pelana(g, -22.0, HX - 0.6, -10.4, -2.0, F + 3.6, F + 5.2, atap, bata)
    menara(g, -18.4, HX + 0.5, -7.9, -4.3, F + 10.2, "st_bata", bata, (104, 58, 52), 2.8, 2.3, batu)
    for y in (-17.4, -15.2, -13.0, -10.9, -1.2, 1.2, 3.6, 5.8):
        jendela_dinding(g, "jendela_hangat", HX, y, F + 1.55, 1.15, 1.9, batu)
    for y in (-14.7, 2.5):
        jendela_dinding(g, "jendela_hangat", HX, y, F + 4.5, 1.2, 1.1, batu)
    jendela_dinding(g, "jendela_hangat", HX + 0.5, -6.1, F + 1.4, 2.2, 2.6, batu)
    g.kotak(HX + 0.5, HX + 0.72, -9.4, -2.8, F + 4.25, F + 6.55, "st_kayu", (92, 60, 40), 0.04)
    g.tanda("central_hangat", (HX + 0.735, -6.1, F + 5.4), "+x", 6.2, 2.07)
    g.kotak(HX, HX + 0.07, 7.0 - 5.5, 7.0 - 3.5, F + 0.2, F + 3.2, "st_logam", (36, 42, 60))
    g.tanda("poster_travel", (HX + 0.08, 2.5, F + 1.75), "+x", 1.8)
    for y in (-11.9, -0.2):
        g.tanda("lampu", (HX + 0.1, y, F + 2.7), "+x", 0.22, 0.3)
        lampu_area((HX + 0.5, y, F + 2.7), 20, 0.3, (255, 180, 110))
    jembatan(g, -21.6, (46, 50, 60), (74, 70, 72), False)
    mobil(g, -10.9, 2.8, 1.5, (52, 92, 70))
    mobil(g, -10.5, -17.4, -0.15, (150, 130, 96))
    lampu_area((HX + 2.6, -6.0, F + 4.6), 80, 3.0, (255, 190, 120), arah=(-1, 0, -0.1))

def gaya_kubah(g):
    """Desain 4: atap kaca melengkung panjang, menara berspanduk, papan reklame, tiang listrik aliran atas."""
    peron(g, (140, 150, 162), (238, 196, 52))
    minimarket(g, (196, 206, 214), (36, 66, 128), (52, 74, 96), (196, 34, 40), "mart_merahbiru")
    kanopi(g, "lengkung", (78, 124, 138), (32, 66, 84), (52, 88, 104))
    for y in (-19.0, 1.2, 6.2): bangku(g, y, (106, 84, 66))
    for y in (-3.8, -17.2): tong(g, y, (36, 70, 100))
    mesin_jual(g, -15.6)
    mesin_jual(g, -14.5, "vending", (180, 44, 44))
    # rak jajanan
    g.kotak(-6.18, -5.8, -1.9, -0.5, F, F + 1.3, "st_logam", (70, 74, 84), 0.02)
    for j, z in enumerate((0.25, 0.65, 1.05)):
        y = -1.82
        while y < -0.72:
            g.kotak(-5.86, -5.74, y, y + 0.17, F + z, F + z + 0.24, "st_cat", random.choice([(226, 60, 50), (250, 188, 40), (60, 140, 90), (60, 110, 200), (236, 236, 230)]), 0.012)
            y += 0.22
    blok(-6.18, -5.74, -1.95, -0.45)
    gantung(g, "num1", -4.0, -18.4, F + 2.5, 0.55, F + 3.4)
    gantung(g, "dir_3", -4.4, 3.4, F + 2.4, 1.05, F + 3.4)
    for y in (-27.0, 11.0):
        lampu_taman(g, -4.6, y, GND, F + 2.9 - GND)
        blok(-4.68, -4.52, y - 0.1, y + 0.1)

    # aula beratap kubah memanjang
    xc, zc, R = -19.4, F + 2.6, 4.1
    gedung(g, xc - R, xc + R - 0.15, -23.0, 4.0, zc, "st_panel", (170, 184, 202), None, (32, 66, 104))
    busur = [(xc + R * math.cos(PI * i / 12), zc + R * 1.05 * math.sin(PI * i / 12)) for i in range(13)]
    ys = list(np.linspace(-23.0, 4.0, 10))
    for a, b in zip(ys, ys[1:]):
        for i, ((x0, z0), (x1, z1)) in enumerate(zip(busur, busur[1:])):
            n = (x0 + x1 - 2 * xc, 0, z0 + z1 - 2 * zc)
            if i < 4:                                            # panel kaca menyala di muka
                s = 0.04
                pts = [(x0 + n[0] * s, float(a), z0 + n[2] * s), (x0 + n[0] * s, float(b), z0 + n[2] * s),
                       (x1 + n[0] * s, float(b), z1 + n[2] * s), (x1 + n[0] * s, float(a), z1 + n[2] * s)]
                if np.dot(newell([np.array(p, float) for p in pts]), n) < 0:
                    pts = pts[::-1]
                ids = [g.t.vert(p) for p in pts]
                nm = "kaca_besar" if i < 2 else "kaca_redup"
                g.t.face(ids, [g._uv(nm, u, v) for u, v in ((0, 0), (1, 0), (1, 1), (0, 1))], "tanda")
            g.poly([(x0, a, z0), (x0, b, z0), (x1, b, z1), (x1, a, z1)], "st_atap", (60, 104, 132), n)
            if 4 <= i <= 8:
                g.poly([(x0 + n[0] * 0.03, a + 0.2, z0 + n[2] * 0.03), (x0 + n[0] * 0.03, b - 0.2, z0 + n[2] * 0.03),
                        (x1 + n[0] * 0.03, b - 0.2, z1 + n[2] * 0.03), (x1 + n[0] * 0.03, a + 0.2, z1 + n[2] * 0.03)], "st_salju", SALJU, n)
    for y in ys:
        g.tabung([(x + (x - xc) * 0.04, float(y), z + (z - zc) * 0.04) for x, z in busur], 0.11, "st_cat", (214, 224, 236), n=5)
    for y in (ys[0], ys[-1]):
        g.poly([(x, float(y), z) for x, z in busur], "st_panel", (120, 150, 176), (0, -1 if y < 0 else 1, 0))
    front = xc + R - 0.15
    for y in np.arange(-21.4, 3.0, 2.7):
        jendela_dinding(g, "jendela_dingin", front, float(y), F + 1.15, 1.9, 2.0, (36, 66, 104))
    g.kotak(front + 0.1, front + 0.36, -14.8, -3.2, F + 4.25, F + 5.95, "st_logam", (18, 44, 74), 0.04)
    g.tanda("central_biru", (front + 0.375, -9.0, F + 5.1), "+x", 11.2)
    for y in (-13.6, -9.0, -4.4):
        g.tabung([(front - 0.9, y, F + 5.1), (front + 0.12, y, F + 5.1)], 0.07, rgb=(18, 44, 74))
    menara(g, -17.8, -15.2, 5.4, 8.4, F + 9.4, "st_panel", (196, 206, 220), (52, 84, 112), 1.8, 1.9, (36, 66, 104))
    g.tanda("banner", (-15.17, 6.9, F + 3.9), "+x", 1.1, 5.4)
    # papan reklame di seberang rel
    for y in (-10.6, -4.6):
        g.silinder((6.6, y, GND), (6.6, y, 2.2), 0.14, rgb=(60, 66, 78), n=8)
        blok(6.4, 6.8, y - 0.2, y + 0.2)
    g.kotak(6.5, 6.72, -11.4, -3.8, 2.1, 5.9, "st_logam", (34, 40, 56), 0.05)
    g.tanda("billboard_next", (6.48, -7.6, 4.0), "-x", 7.2, 3.6)
    g.salju(6.45, 6.77, -11.35, -3.85, 5.9, 0.12)
    lampu_area((5.4, -7.6, 6.2), 40, 2.0, (255, 220, 170), arah=(0.6, 0, -1))
    # tiang listrik aliran atas di seberang rel
    for y in (-26.0, -14.0, -1.0, 13.0):
        g.silinder((3.1, y, GND), (3.1, y, 6.4), 0.1, rgb=(86, 96, 110), n=8)
        g.tabung([(3.1, y, 6.15), (0.1, y, 6.0)], 0.035, rgb=(86, 96, 110))
        g.tabung([(3.1, y, 5.5), (1.2, y, 6.05)], 0.025, rgb=(86, 96, 110))
        blok(2.9, 3.3, y - 0.2, y + 0.2)
    g.tabung([(0.15, -30.0, 5.95), (0.15, 18.0, 5.95)], 0.012, rgb=(30, 30, 34))
    mobil(g, -10.9, 2.0, 1.7, (210, 160, 40))
    mobil(g, -10.7, -18.4, 0.1, (90, 100, 120))
    lampu_area((front + 2.6, -9.0, F + 3.4), 90, 5.0, (180, 220, 255), arah=(-1, 0, -0.2))

def gaya_pasar(g):
    """Desain 5: stasiun beratap lengkung, QuickMart, pujasera RailFood, loker, bengkel di seberang rel."""
    peron(g, (170, 158, 146))
    minimarket(g, (224, 212, 188), (140, 44, 38), (118, 42, 36), (172, 30, 30), "mart_merah")
    kanopi(g, "rendah", (150, 52, 42), (230, 214, 180), (92, 40, 34))
    for y in (-14.4, 1.2, 6.2): bangku(g, y, (150, 60, 44))
    for y in (-3.4, -13.2): tong(g, y, (140, 44, 38))
    # loker
    for i in range(8):
        a = -21.2 + i * 0.52
        warna = (46, 104, 150) if i % 3 else (190, 150, 50)
        for j in range(3):
            g.kotak(-6.18, -5.8, a + 0.01, a + 0.5, F + j * 0.6 + 0.02, F + j * 0.6 + 0.59, "st_cat", warna, 0.012)
            g.kotak(-5.8, -5.775, a + 0.36, a + 0.42, F + j * 0.6 + 0.25, F + j * 0.6 + 0.36, "st_logam", (30, 30, 34))
    g.salju(-6.14, -5.84, -21.15, -17.1, F + 1.8, 0.07)
    blok(-6.18, -5.76, -21.22, -17.0)
    papan_arah_tiang(g, -5.9, -2.9 - 1.0, "berangkat", 1.9, F + 2.0)
    gantung(g, "num1", -4.0, -17.6, F + 2.5, 0.5, F + 3.1)
    gantung(g, "num2", -4.0, 2.4, F + 2.5, 0.5, F + 3.1)
    for y in (-27.0, 11.0):
        lampu_taman(g, -4.6, y, GND, F + 2.9 - GND, (52, 40, 40), True)
        blok(-4.68, -4.52, y - 0.1, y + 0.1)

    krem, merah, trim = (226, 210, 178), (140, 46, 40), (150, 58, 46)
    gedung(g, -22.0, HX, -18.0, 4.0, F + 4.0, "st_bata", krem, merah, trim)
    # lengkung di tengah
    yc, zc = -7.0, F + 4.2
    busur = [(yc + 5.6 * math.cos(PI * i / 16), zc + 3.3 * math.sin(PI * i / 16)) for i in range(17)]
    g.poly([(HX + 0.1, y, z) for y, z in busur], "st_bata", krem, (1, 0, 0), 1.6)
    g.poly([(HX - 1.4, y, z) for y, z in busur], "st_bata", krem, (-1, 0, 0), 1.6)
    for (y0, z0), (y1, z1) in zip(busur, busur[1:]):
        n = (0, y0 + y1 - 2 * yc, z0 + z1 - 2 * zc)
        g.poly([(HX + 0.3, y0, z0), (HX + 0.3, y1, z1), (HX - 1.6, y1, z1), (HX - 1.6, y0, z0)], "st_atap", merah, n)
        g.poly([(HX + 0.2, y0, z0 + 0.15), (HX + 0.2, y1, z1 + 0.15), (HX - 1.5, y1, z1 + 0.15), (HX - 1.5, y0, z0 + 0.15)], "st_salju", SALJU, n)
        g.tabung([(HX + 0.3, y0, z0), (HX + 0.3, y1, z1)], 0.13, "st_cat", (214, 184, 120), n=5)
    g.tanda("railway", (HX + 0.13, yc, zc + 1.25), "+x", 7.2, 2.05)
    for y in (-13.0, -10.6, -8.2, -5.8, -3.4, -1.0):             # pilar muka
        g.silinder((HX + 0.9, y, GND), (HX + 0.9, y, F + 3.2), 0.2, "st_cat", (236, 226, 204), n=9)
    g.kotak(HX, HX + 1.3, -13.5, -0.5, F + 3.2, F + 3.55, "st_cat", trim, 0.03)
    g.salju(HX + 0.02, HX + 1.28, -13.45, -0.55, F + 3.55, 0.1)
    for y in (-11.8, -9.4, -7.0, -4.6, -2.2):
        jendela_dinding(g, "jendela_hangat", HX, y, F + 1.35, 1.7, 2.6, trim)
    for y in (-16.6, -15.0, 1.4, 2.9):
        jendela_dinding(g, "jendela_hangat", HX, y, F + 1.7, 1.1, 1.7, trim)
    for y in (-13.4, -0.6):
        g.tanda("banner", (HX + 1.37, y, F + 2.2), "+x", 0.62, 2.9)
    menara(g, -18.2, HX + 0.2, 5.2, 8.2, F + 8.8, "st_bata", krem, merah, 2.2, 1.8, trim)
    g.tanda("poster_near", (HX + 0.24, 6.7, F + 2.0), "+x", 1.5)
    # pujasera RailFood di samping toko
    g.kotak(-13.4, -6.2, -3.9, 7.4, GND, F - 0.02, "st_kayu", (150, 112, 78), 0.02, 2.0)
    for x, y, w in ((-7.9, -1.4, (190, 46, 40)), (-10.6, 1.6, (232, 160, 40)), (-8.1, 4.8, (190, 46, 40))):
        g.silinder((x, y, F), (x, y, F + 2.2), 0.045, n=6)
        g.m.lathe((x, y, F + 2.0), (0, 0, 1), [(0, 1.35), (0.28, 0.9), (0.52, 0)], 10, "st_cat", lin(w), False)
        g.m.lathe((x, y, F + 2.3), (0, 0, 1), [(0, 0.85), (0.27, 0)], 10, "st_salju", lin(SALJU), False)
        g.silinder((x, y, F + 0.72), (x, y, F + 0.78), 0.55, "st_kayu", (176, 132, 90), n=12)
        for k in range(3):
            a = k * 2.1 + 0.4
            px, py = x + 0.85 * math.cos(a), y + 0.85 * math.sin(a)
            g.silinder((px, py, F), (px, py, F + 0.45), 0.17, "st_cat", (60, 64, 76), n=8)
    g.kotak(-13.2, -12.3, -0.4, 4.4, F, F + 1.1, "st_kayu", (124, 82, 52), 0.03)
    g.kotak(-13.35, -12.15, -0.6, 4.6, F + 2.55, F + 2.75, "st_atap", merah, 0.04)
    g.salju(-13.3, -12.2, -0.55, 4.55, F + 2.75, 0.12)
    for y in (-0.35, 4.35):
        g.silinder((-12.4, y, F + 1.1), (-12.4, y, F + 2.55), 0.05, n=6)
    g.tanda("railfood", (-12.12, 2.0, F + 2.3), "+x", 2.6)
    g.tanda("jendela_hangat", (-13.18, 2.0, F + 1.8), "+x", 4.4, 1.3)
    lampu_area((-10.0, 1.8, F + 2.9), 40, 3.0, (255, 190, 120))
    # bengkel di seberang rel
    gedung(g, 6.4, 12.4, -17.0, -6.0, 3.3, "st_panel", (132, 142, 154), (86, 94, 106), (60, 64, 74))
    for j in range(11):
        g.kotak(6.34, 6.42, -14.6, -10.0, GND + j * 0.25, GND + j * 0.25 + 0.22, "st_logam", (104, 110, 122))
    g.kotak(6.28, 6.4, -14.8, -9.8, 2.2, 3.15, "st_logam", (40, 44, 52))
    g.tanda("maintenance", (6.26, -12.3, 2.68), "-x", 4.0, 0.9)
    g.tanda("jendela_dingin", (6.38, -8.0, 1.3), "-x", 2.0, 1.4)
    for yy, arah, o in ((-17.0, "-y", -1), (-6.0, "+y", 1)):
        for x in (8.0, 10.8):
            g.kotak(x - 0.8, x + 0.8, yy, yy + o * 0.06, 0.7, 2.2, "st_logam", (48, 54, 66))
            g.tanda("jendela_hangat", (x, yy + o * 0.065, 1.45), arah, 1.4, 1.3)
    for x in (6.35, 9.4, 12.45):
        g.kotak(x - 0.07, x + 0.07, -17.1, -5.9, 3.52, 3.74, "st_logam", (204, 160, 40))
    # forklift
    g.kotak(4.4, 5.6, -4.6, -2.7, GND + 0.35, GND + 1.1, "st_cat", (232, 180, 36), 0.1)
    for x in (4.5, 5.5):
        for y in (-4.4, -3.0):
            g.silinder((x - 0.12, y, GND + 0.34), (x + 0.12, y, GND + 0.34), 0.33, "st_cat", (26, 26, 28), n=9)
        g.tabung([(x, -4.4, GND + 1.1), (x, -4.4, GND + 2.2), (x, -3.2, GND + 2.2), (x, -3.2, GND + 1.1)], 0.05, rgb=(50, 52, 58))
        g.tabung([(x, -2.55, GND + 0.2), (x, -2.55, GND + 2.3)], 0.06, rgb=(50, 52, 58))
        g.kotak(x - 0.06, x + 0.06, -2.55, -1.6, GND + 0.15, GND + 0.2, "st_logam", (50, 52, 58))
    blok(4.2, 5.8, -4.8, -1.6)
    mobil(g, -10.8, -18.0, 1.55, (170, 60, 46))
    lampu_area((HX + 3.0, -7.0, F + 3.6), 90, 4.0, (255, 196, 130), arah=(-1, 0, -0.2))

GAYA = [gaya_aula, gaya_modern, gaya_menara, gaya_kubah, gaya_pasar]

# ================================================================ bake
def matahari(arah, kuat, rgb):
    from mathutils import Vector
    l = bpy.data.lights.new("s", "SUN"); l.energy = kuat; l.color = lin(rgb); l.angle = 0.2
    o = bpy.data.objects.new("s", l); bpy.context.scene.collection.objects.link(o)
    o.rotation_euler = Vector(arah).to_track_quat("-Z", "Y").to_euler()

def _mat_tanda():
    """Papan menyala ikut menerangi sekitarnya saat bake."""
    m = bpy.data.materials.new("tanda"); m.use_nodes = True
    N, K = m.node_tree.nodes, m.node_tree.links
    b = N["Principled BSDF"]
    t = N.new("ShaderNodeTexImage"); t.image = bpy.data.images.load(os.path.join(OUT, "tanda.jpg"), check_existing=True)
    b.inputs["Base Color"].default_value = (0, 0, 0, 1)
    K.new(t.outputs["Color"], b.inputs["Emission Color"])
    b.inputs["Emission Strength"].default_value = 2.2

def bangun(i):
    reset()
    random.seed(40 + i)
    tembok.clear()
    _mat_tanda()
    g = Gaya_()
    GAYA[i](g)
    salju_sekitar(g)
    nama = "st%d" % i
    img = bpy.data.images.new(nama, 2048, 2048, float_buffer=True)
    badan = objek(g.m, img)
    tanda = objek(g.t, None, False)
    dunia((150, 172, 220), 1.0)
    matahari((-0.62, 0.3, -0.72), 2.2, (236, 232, 240))
    bake([badan], img, nama, exposure=1.15, samples=24, margin=0.0006)
    ekspor_baked([badan], nama, {"tanda": [tanda]}, nama)
    simpan_json(nama, {"tembok": tembok})
    print("SELESAI", nama, "segitiga", g.m.tris(), "+", g.t.tris(), flush=True)

if __name__ == "__main__":
    arg = sys.argv[1:]
    if not os.path.exists(os.path.join(tekstur.TEX, "bersih.jpg")):
        tekstur.buat()
    tekstur_stasiun()
    buat_tanda()
    for a in arg:
        if a != "tanda":
            bangun(int(a))
