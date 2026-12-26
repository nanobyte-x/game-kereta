"""Stasiun + minimarket. Titik asal = posisi henti kereta; peron di kiri rel (-x)."""
import math, random
import numpy as np
from lt import *
import luar
import perabot

SALJU = lin((238, 242, 248))
GND = -0.55                               # permukaan salju
PX0, PX1, PY0, PY1 = -6.2, -1.76, -24.0, 8.0      # peron
RX0, RX1, RY0, RY1 = -13.4, -6.35, -13.3, -4.7    # ruang dalam toko
CEIL = F + 3.0
PINTU = (-9.7, -8.4)                      # bukaan pintu depan (rentang y)
JENDELA = [(-12.6, -10.3), (-7.8, -5.4)]

tembok, rak = [], []

def blok(x0, x1, y0, y1):
    tembok.append([round(x0, 3), round(x1, 3), round(-y1, 3), round(-y0, 3)])

def permukaan(x0, x1, y0, y1, z):
    rak.append([round(x0, 3), round(x1, 3), round(-y1, 3), round(-y0, 3), round(z, 3)])

def dalam():
    reset()
    random.seed(12)
    tembok.clear(); rak.clear()
    m, kaca = Mesh("toko"), Mesh("toko_kaca")
    m.wall(lambda x, y: (x, y, F + 0.003), [RX0, RX1], [RY0, RY1], (), (1, 1, 1), V(0, 0, 1), mat="lantai", step=(1.4, 1.4), scale=1.6)
    m.wall(lambda x, y: (x, y, CEIL), [RX0, RX1], [RY0, RY1], (), (1, 1, 1), V(0, 0, -1), mat="plafon", step=(1.4, 1.4), scale=2.0)
    for y in np.arange(RY0 + 1.2, RY1, 1.2):
        kotak(m, RX0, RX1, y - 0.02, y + 0.02, CEIL - 0.025, CEIL, "rangka")
    dinding = "dinding"
    m.wall(lambda y, z: (RX0, y, z), [RY0, RY1], [F, CEIL], (), (1, 1, 1), V(1, 0, 0), mat=dinding, step=(1.5, 1.5), scale=1.6)
    m.wall(lambda x, z: (x, RY0, z), [RX0, RX1], [F, CEIL], (), (1, 1, 1), V(0, 1, 0), mat=dinding, step=(1.5, 1.5), scale=1.6)
    m.wall(lambda x, z: (x, RY1, z), [RX0, RX1], [F, CEIL], (), (1, 1, 1), V(0, -1, 0), mat=dinding, step=(1.5, 1.5), scale=1.6)
    holes = [(PINTU[0], PINTU[1], F, F + 2.25)] + [(a, b, F + 0.75, F + 2.25) for a, b in JENDELA]
    m.wall(lambda y, z: (RX1, y, z), [RY0, RY1], [F, CEIL], holes, (1, 1, 1), V(-1, 0, 0), mat=dinding, step=(1.2, 1.2), scale=1.6)
    for x in (RX0 + 0.012, RX1 - 0.012):
        for a, b in ((RY0, PINTU[0]), (PINTU[1], RY1)):
            kotak(m, x - 0.012, x + 0.012, a, b, F, F + 0.14, "gelap")
    for a, b, z0, z1 in holes:
        c = [V(RX1, a, z0), V(RX1, b, z0), V(RX1, b, z1), V(RX1, a, z1)]
        luar_ = [p + V(0.15, 0, 0) for p in c]
        for i in range(4):
            j = (i + 1) % 4
            if z0 == F and i == 0: continue
            m.poly([c[i], c[j], luar_[j], luar_[i]], "gelap", out=V(RX1, (a + b) / 2, (z0 + z1) / 2) - (c[i] + c[j]) / 2)
        bingkai(m, [p - V(0.01, 0, 0) for p in c], 0.04, "rangka")
        if z0 > F:
            kaca.poly([p + V(0.07, 0, 0) for p in c], "glass", out=V(-1, 0, 0))
            my = (a + b) / 2
            m.tube([(RX1 + 0.04, my, z0), (RX1 + 0.04, my, z1)], 0.025, "rangka", n=5)
            p0 = V(RX1 + 0.06, a + 0.5, z0 + 0.95)                       # retakan kaca
            for t in range(6):
                sudut = t * 1.1 + 0.3
                m.tube([p0, p0 + V(0, math.cos(sudut) * 0.28, math.sin(sudut) * 0.24)], 0.0025, "kertas", n=3)
    blok(RX0 - 0.2, RX0, RY0, RY1); blok(RX0, RX1, RY0 - 0.2, RY0); blok(RX0, RX1, RY1, RY1 + 0.2)
    blok(RX1, RX1 + 0.15, RY0, PINTU[0]); blok(RX1, RX1 + 0.15, PINTU[1], RY1)
    # --- rak gondola
    for yc in (-11.1, -7.0):
        x0, x1 = -11.6, -8.2
        kotak(m, x0, x1, yc - 0.035, yc + 0.035, F, F + 1.55, "putih")
        for x in (x0, (x0 + x1) / 2, x1):
            kotak(m, x - 0.025, x + 0.025, yc - 0.36, yc + 0.36, F, F + 1.55, "rangka")
        for z in (0.16, 0.6, 1.04):
            for s in (-1, 1):
                kotak(m, x0, x1, *sorted((yc + s * 0.035, yc + s * 0.36)), F + z - 0.03, F + z, "putih")
                kotak(m, x0, x1, *sorted((yc + s * 0.36, yc + s * 0.375)), F + z - 0.04, F + z + 0.02, "merah")
                permukaan(x0, x1, *sorted((yc + s * 0.035, yc + s * 0.37)), F + z)
                x = x0 + 0.12                       # kardus hiasan yang tersisa
                while x < x1 - 0.3:
                    if random.random() < 0.28:
                        w, h = random.uniform(0.16, 0.3), random.uniform(0.14, 0.3)
                        kotak(m, x, x + w, *sorted((yc + s * 0.05, yc + s * 0.17)), F + z, F + z + h,
                              random.choice(["kuning", "biru", "merah", "kertas", "kain_coklat", "hijau_peti"]), bevel=0.008)
                        x += w
                    x += random.uniform(0.08, 0.4)
        blok(x0 - 0.03, x1 + 0.03, yc - 0.38, yc + 0.38)
    # --- kulkas minuman (dinding belakang)
    fx = RX0
    for i in range(4):
        a = -12.9 + i * 1.02
        kotak(m, fx, fx + 0.62, a, a + 0.05, F, F + 2.15, "rangka")
        for z in (0.2, 0.68, 1.16, 1.64):
            kotak(m, fx + 0.05, fx + 0.55, a + 0.05, a + 1.02, F + z - 0.03, F + z, "baja")
            permukaan(fx + 0.1, fx + 0.56, a + 0.06, a + 1.0, F + z)
            y = a + 0.14
            while y < a + 0.95:
                if random.random() < 0.3:
                    mt = random.choice(["biru", "merah", "kuning", "hijau_peti", "putih"])
                    m.cyl((fx + 0.22, y, F + z), (fx + 0.22, y, F + z + 0.22), 0.04, mt, n=8)
                y += random.uniform(0.11, 0.2)
        if i != 2:                               # pintu kaca (satu sudah hilang)
            bingkai(m, [V(fx + 0.64, a + 0.05, F + 0.08), V(fx + 0.64, a + 1.0, F + 0.08), V(fx + 0.64, a + 1.0, F + 2.08), V(fx + 0.64, a + 0.05, F + 2.08)], 0.022, "rangka")
            m.tube([(fx + 0.68, a + 0.93, F + 0.9), (fx + 0.68, a + 0.93, F + 1.25)], 0.014, "baja", n=5)
        kotak(m, fx + 0.05, fx + 0.6, a + 0.05, a + 1.02, F + 2.06, F + 2.1, "e_dingin" if i % 3 != 1 else "e_mati")
    kotak(m, fx, fx + 0.62, -8.82, -8.77, F, F + 2.15, "rangka")
    kotak(m, fx, fx + 0.64, -12.92, -8.77, F + 2.15, F + 2.3, "biru", bevel=0.02)
    kotak(m, fx, fx + 0.62, -12.9, -8.8, F, F + 0.12, "gelap")
    blok(fx, fx + 0.68, -12.92, -8.75)
    lampu_area((fx + 0.75, -10.85, F + 1.6), 14, 1.6, (190, 220, 255), arah=(1, 0, -0.2))
    # --- meja kasir
    kotak(m, -7.75, -7.05, -7.55, -5.6, F, F + 0.95, "kayu_tua", bevel=0.02)
    kotak(m, -7.82, -6.98, -7.62, -5.53, F + 0.95, F + 1.02, "kayu", bevel=0.015)
    kotak(m, -7.55, -7.2, -6.7, -6.3, F + 1.02, F + 1.16, "gelap", bevel=0.015)
    m.box((-7.45, -6.5, F + 1.3), (0.06, 0.3, 0.22), "gelap", bevel=0.012)
    papan(m, (-7.483, -6.5, F + 1.3), (0, -1, 0), (0, 0, 1), 0.26, 0.17, "e_laptop")
    permukaan(-7.82, -6.98, -7.62, -5.53, F + 1.02)
    blok(-7.82, -6.98, -7.62, -5.53)
    # --- gudang belakang + pintu karyawan
    gx, gy = -11.4, -6.6
    m.wall(lambda y, z: (gx, y, z), [gy, RY1], [F, CEIL], (), (1, 1, 1), V(1, 0, 0), mat="dinding2", step=(1, 1.5), scale=1.6)
    m.wall(lambda y, z: (gx - 0.08, y, z), [gy, RY1], [F, CEIL], (), (1, 1, 1), V(-1, 0, 0), mat="dinding2", step=(1, 1.5), scale=1.6)
    for yy, o in ((gy, -1), (gy + 0.08, 1)):
        m.wall(lambda x, z, yy=yy: (x, yy, z), [RX0, gx], [F, CEIL], [(-12.7, -11.7, F, F + 2.1)], (1, 1, 1), V(0, o, 0), mat="dinding2", step=(1, 1.5), scale=1.6)
    bingkai(m, [V(-12.72, gy, F), V(-12.72, gy, F + 2.12), V(-11.68, gy, F + 2.12), V(-11.68, gy, F)], 0.035, "rangka")
    kotak(m, -12.7, -12.64, gy - 0.95, gy, F + 0.01, F + 2.08, "biru", bevel=0.01)      # daun pintu terbuka
    papan(m, (-12.2, gy - 0.01, F + 2.34), (1, 0, 0), (0, 0, 1), 0.95, 0.18, "papan_karyawan")
    for i in range(9):
        x, y = random.uniform(-13.1, -11.95), random.uniform(-5.75, -5.05)
        s = random.uniform(0.35, 0.55)
        z = F if i < 6 else F + 0.45
        kotak(m, x - s / 2, x + s / 2, y - s / 2, y + s / 2, z, z + s * 0.8, "kain_coklat", bevel=0.015)
    blok(gx - 0.08, gx, gy, RY1); blok(RX0, -12.7, gy, gy + 0.08); blok(-11.7, gx, gy, gy + 0.08)
    blok(-13.4, -11.6, -5.9, -4.7)
    # --- keranjang, sampah, poster
    for i in range(4):
        z = F + i * 0.07
        bingkai(m, [V(-7.0, -10.55, z + 0.2), V(-6.6, -10.55, z + 0.2), V(-6.6, -10.05, z + 0.2), V(-7.0, -10.05, z + 0.2)], 0.014, "merah")
        kotak(m, -6.95, -6.65, -10.5, -10.1, z + 0.02, z + 0.05, "merah")
    blok(-7.05, -6.5, -10.6, -10.0)
    for _ in range(26):
        x, y, a = random.uniform(RX0 + 0.8, RX1 - 0.4), random.uniform(RY0 + 0.3, RY1 - 0.3), random.uniform(0, 3.1)
        R = np.array([[math.cos(a), -math.sin(a), 0], [math.sin(a), math.cos(a), 0], [0, 0, 1]])
        m.box((x, y, F + 0.008), (random.uniform(0.08, 0.24), random.uniform(0.05, 0.14), 0.008), random.choice(["kertas", "kain_coklat", "kertas", "merah"]), rot=R)
    papan(m, (-9.9, RY1 - 0.012, F + 1.8), (1, 0, 0), (0, 0, 1), 0.75, 1.0, "poster3")
    papan(m, (-8.4, RY1 - 0.012, F + 1.8), (1, 0, 0), (0, 0, 1), 0.75, 1.0, "poster2")
    papan(m, (-9.2, RY0 + 0.012, F + 1.85), (-1, 0, 0), (0, 0, 1), 0.75, 1.0, "poster1")
    # --- lampu plafon (sebagian mati)
    for i, (x, y) in enumerate(((-12.0, -11.1), (-9.6, -11.1), (-7.4, -11.1), (-12.0, -6.9), (-9.6, -9.0), (-7.6, -6.6))):
        mati = i in (1, 3)
        kotak(m, x - 0.45, x + 0.45, y - 0.13, y + 0.13, CEIL - 0.07, CEIL, "rangka", bevel=0.012)
        m.poly([(x - 0.4, y - 0.09, CEIL - 0.072), (x + 0.4, y - 0.09, CEIL - 0.072), (x + 0.4, y + 0.09, CEIL - 0.072), (x - 0.4, y + 0.09, CEIL - 0.072)],
               "e_mati" if mati else "e_lampu", out=V(0, 0, -1))
        if not mati: lampu_area((x, y, CEIL - 0.12), 42, 0.8, (255, 222, 180))
    lampu_titik((-12.3, -5.6, F + 2.4), 8, (255, 180, 110))
    # --- papan luar (ikut di-bake)
    papan(m, (-5.62, -9.0, F + 3.12), (0, 1, 0), (0, 0, 1), 5.2, 0.82, "papan_toko")
    info = Mesh("Info")
    info.box((-5.95, -2.6, F + 1.35), (0.08, 0.95, 1.3), "rangka", bevel=0.012)
    papan(info, (-5.905, -2.6, F + 1.35), (0, 1, 0), (0, 0, 1), 0.85, 1.18, "info")
    for y in (-3.02, -2.18):
        info.tube([(-5.95, y, F), (-5.95, y, F + 0.75)], 0.03, "rangka", n=8)
    papan_st = []
    for nama, mt in (("Papan_Cemara", "st1"), ("Papan_Pinus", "st2")):
        p = Mesh(nama)
        p.box((-5.3, 3.5, F + 2.25), (0.08, 3.5, 0.72), "rangka", bevel=0.012)
        papan(p, (-5.255, 3.5, F + 2.25), (0, 1, 0), (0, 0, 1), 3.4, 0.64, mt)
        papan(p, (-5.345, 3.5, F + 2.25), (0, -1, 0), (0, 0, 1), 3.4, 0.64, mt)
        for y in (2.0, 5.0):
            p.tube([(-5.3, y, F), (-5.3, y, F + 1.9)], 0.045, "rangka", n=8)
        papan_st.append(p)
    # daun pintu geser otomatis (dua, bergeser ke samping)
    pintu = []
    tengah = (PINTU[0] + PINTU[1]) / 2
    for nama, a, b in (("Pintu_Toko_A", PINTU[0], tengah), ("Pintu_Toko_B", tengah, PINTU[1])):
        d = Mesh(nama)
        x = RX1 + 0.09
        bingkai(d, [V(x, a + 0.01, F + 0.02), V(x, b - 0.01, F + 0.02), V(x, b - 0.01, F + 2.22), V(x, a + 0.01, F + 2.22)], 0.03, "rangka")
        kotak(d, x - 0.012, x + 0.012, a + 0.02, b - 0.02, F + 1.0, F + 1.06, "merah")
        pintu.append(d)
    # --- bake
    img = bpy.data.images.new("toko", 2048, 2048, float_buffer=True)
    semua = [objek(x, img) for x in [m, info] + papan_st + pintu]
    ko = objek(kaca); ko.hide_render = True
    dunia((156, 176, 214), 1.5)
    lampu_area((-5.0, -9.0, F + 3.6), 30, 1.5, (255, 224, 190), arah=(-0.45, 0, -1))
    bake(semua, img, "toko", exposure=1.2, samples=48, margin=0.001)
    ekspor_baked(semua, "toko", {"glass": [ko]}, "toko")
    # barang di rak: [id, x, y, z, putar]
    barang = []
    jenis_rak = ["sarden", "cokelat", "keripik", "kacang", "mi_cup", "sarden", "cokelat", "soda"]
    for yc in (-11.1, -7.0):
        for z in (0.6, 1.04):
            for s in (-1, 1):
                for _ in range(2):
                    x = random.uniform(-11.3, -8.5)
                    barang.append([random.choice(jenis_rak), round(x, 3), round(F + z, 3), round(-(yc + s * 0.27), 3), random.randint(-25, 25)])
    for y in (-12.5, -11.4, -9.4, -11.9, -10.0):
        barang.append(["botol_air", round(RX0 + 0.45, 3), round(F + random.choice((0.68, 1.16)), 3), round(-y, 3), 0])
    barang += [["apel", -7.3, round(F + 1.02, 3), 5.85, 0], ["apel", -7.45, round(F + 1.02, 3), 5.7, 30], ["soda", -7.2, round(F + 1.02, 3), 7.35, 0]]
    simpan_json("stasiun", {"tembok": tembok, "rak": rak, "barang": barang,
                            "pintu": {"x": RX1 + 0.09, "z0": -PINTU[1], "z1": -PINTU[0]},
                            "peron": [PX0, PX1, -PY1, -PY0], "toko": [RX0, RX1, -RY1, -RY0]})

# ---------------------------------------------------------------- luar
def salju_atas(m, x0, x1, y0, y1, z, tebal=0.09):
    kotak(m, x0, x1, y0, y1, z, z + tebal, "matte", SALJU, 0.035)

def mobil(m, x, y, arah, warna):
    a = arah
    R = np.array([[math.cos(a), -math.sin(a), 0], [math.sin(a), math.cos(a), 0], [0, 0, 1]])
    P = lambda dx, dy, z: V(x, y, GND) + R @ V(dx, dy, z)
    m.box(P(0, 0, 0.62), (1.75, 3.9, 0.55), "paint", warna, 0.12, rot=R)
    m.box(P(0, -0.25, 1.12), (1.62, 2.0, 0.5), "paint", warna, 0.18, rot=R)
    m.box(P(0, -0.25, 1.14), (1.64, 1.7, 0.3), "tinted", rot=R)
    m.box(P(0, -0.3, 1.42), (1.45, 1.7, 0.14), "matte", SALJU, 0.05, rot=R)
    m.box(P(0, 1.38, 0.95), (1.55, 0.95, 0.12), "matte", SALJU, 0.05, rot=R)
    for sx in (-0.82, 0.82):
        for sy in (-1.25, 1.25):
            m.cyl(P(sx - 0.1, sy, 0.3), P(sx + 0.1, sy, 0.3), 0.34, "rubber", n=12)

def bangunan_luar():
    random.seed(21)
    m, gl = Mesh("Bangunan", parent="LT_Stasiun"), Mesh("Kaca", parent="LT_Stasiun")
    beton, gelap = lin((150, 148, 146)), lin((60, 62, 68))
    tembok_w, atap_w = lin((188, 170, 140)), lin((96, 40, 34))
    # peron
    kotak(m, PX0, PX1, PY0, PY1, GND, F - 0.001, "matte", beton, 0.03)
    for i in range(40):
        y = PY0 + 0.4 + i * 0.8
        if y > PY1 - 0.2: break
        m.poly([(PX1 - 0.32, y, F + 0.004), (PX1 - 0.06, y, F + 0.004), (PX1 - 0.06, y + 0.55, F + 0.004), (PX1 - 0.32, y + 0.55, F + 0.004)], "matte", lin((226, 176, 34)), out=V(0, 0, 1))
    for y_tepi, s in ((PY0, -1), (PY1, 1)):                # tanjakan di ujung peron
        a = V(PX0, y_tepi, F); b = V(PX1 - 0.4, y_tepi, F)
        c = V(PX1 - 0.4, y_tepi + s * 5.0, GND); d = V(PX0, y_tepi + s * 5.0, GND)
        m.poly([a, b, c, d], "matte", beton, out=V(0, s * 0.3, 1))
        m.poly([b, V(b[0], b[1], GND), c], "matte", beton, out=V(1, 0, 0))
        m.poly([a, V(a[0], a[1], GND), d], "matte", beton, out=V(-1, 0, 0))
    # landasan + dinding toko (selubung luar)
    wx0, wx1, wy0, wy1 = RX0 - 0.2, RX1 + 0.15, RY0 - 0.2, RY1 + 0.2
    kotak(m, wx0 - 0.6, PX0, wy0 - 0.6, wy1 + 0.6, GND, F - 0.001, "matte", beton, 0.02)
    top = F + 3.45
    m.wall(lambda y, z: (wx0, y, z), [wy0, wy1], [F, top], (), tembok_w, V(-1, 0, 0), step=(1.5, 1.5), mat="matte")
    for yy, o in ((wy0, -1), (wy1, 1)):
        m.wall(lambda x, z, yy=yy: (x, yy, z), [wx0, wx1], [F, top], (), tembok_w, V(0, o, 0), step=(1.5, 1.5), mat="matte")
    holes = [(PINTU[0], PINTU[1], F, F + 2.25)] + [(a, b, F + 0.75, F + 2.25) for a, b in JENDELA]
    m.wall(lambda y, z: (wx1, y, z), [wy0, wy1], [F, top], holes, tembok_w, V(1, 0, 0), step=(1.0, 1.0), mat="matte")
    for a, b, z0, z1 in holes[1:]:
        kotak(m, wx1, wx1 + 0.08, a - 0.08, b + 0.08, z0 - 0.1, z0 - 0.02, "matte", gelap)
        salju_atas(m, wx1 - 0.01, wx1 + 0.1, a, b, z0 - 0.02, 0.05)
    kotak(m, wx0 - 0.25, wx1 + 0.3, wy0 - 0.25, wy1 + 0.25, top, top + 0.2, "matte", atap_w, 0.04)
    salju_atas(m, wx0 - 0.18, wx1 + 0.2, wy0 - 0.18, wy1 + 0.18, top + 0.2, 0.16)
    kotak(m, wx1, wx1 + 0.55, -11.75, -6.25, F + 2.62, F + 2.72, "paint", lin((30, 96, 74)), 0.02)
    kotak(m, wx1 + 0.5, wx1 + 0.57, -11.65, -6.35, F + 2.68, F + 3.56, "steel", gelap, 0.01)
    kotak(m, -11.9, -11.0, wy1, wy1 + 0.35, F + 0.4, F + 1.2, "steel", beton, 0.05)
    # kanopi peron
    for y in (-22.0, -17.0, -12.4, -5.6, 0.0, 5.8):
        m.cyl((-5.75, y, F), (-5.75, y, F + 2.75), 0.07, "steel", gelap, n=10)
        m.tube([(-5.75, y, F + 2.4), (-4.9, y, F + 2.85)], 0.04, "steel", gelap, n=6)
    for a, b in ((-23.2, -13.6), (-4.2, 7.0)):
        kotak(m, -6.15, -3.1, a, b, F + 2.83, F + 2.95, "paint", atap_w, 0.02)
        salju_atas(m, -6.1, -3.15, a + 0.05, b - 0.05, F + 2.95, 0.11)
        y = a + 0.15
        while y < b:                                    # es menggantung
            h = random.uniform(0.07, 0.24)
            m.cyl((-3.14, y, F + 2.83), (-3.14, y, F + 2.83 - h), 0.022, "gloss", lin((200, 225, 245)), n=5, r1=0.001)
            y += random.uniform(0.12, 0.45)
        for y in np.arange(a + 1.2, b, 3.4):
            kotak(m, -4.75, -4.25, y - 0.22, y + 0.22, F + 2.78, F + 2.83, "steel", gelap, 0.01)
            m.poly([(-4.7, y - 0.17, F + 2.778), (-4.3, y - 0.17, F + 2.778), (-4.3, y + 0.17, F + 2.778), (-4.7, y + 0.17, F + 2.778)], "lamp", out=V(0, 0, -1))
    # bangku, tempat sampah, lampu luar, tumpukan salju
    for y in (-19.0, -15.0, 1.2, 6.2):
        kotak(m, -5.55, -5.05, y - 0.8, y + 0.8, F + 0.42, F + 0.48, "wood", lin((120, 82, 52)), 0.012)
        kotak(m, -5.62, -5.55, y - 0.8, y + 0.8, F + 0.55, F + 0.9, "wood", lin((120, 82, 52)), 0.012)
        for yy in (y - 0.65, y + 0.65):
            kotak(m, -5.55, -5.1, yy - 0.03, yy + 0.03, F, F + 0.42, "steel", gelap)
        salju_atas(m, -5.5, -5.1, y - 0.75, y - 0.1, F + 0.48, 0.05)
    for y in (-3.8, -17.2):
        m.cyl((-5.6, y, F), (-5.6, y, F + 0.75), 0.24, "steel", lin((46, 86, 66)), n=14)
        salju_atas(m, -5.78, -5.42, y - 0.18, y + 0.18, F + 0.75, 0.06)
    for y in (-27.0, 11.0):
        m.cyl((-4.6, y, GND), (-4.6, y, F + 2.9), 0.07, "steel", gelap, n=10)
        kotak(m, -4.6, -4.0, y - 0.11, y + 0.11, F + 2.85, F + 2.98, "steel", gelap, 0.02)
        m.poly([(-4.45, y - 0.08, F + 2.848), (-4.05, y - 0.08, F + 2.848), (-4.05, y + 0.08, F + 2.848), (-4.45, y + 0.08, F + 2.848)], "lamp", out=V(0, 0, -1))
    def gundukan(x, y, r, z=GND):
        m.lathe((x, y, z), (0, 0, 1), [(0, r), (r * 0.22, r * 0.85), (r * 0.38, r * 0.5), (r * 0.45, 0)], 11, "matte", SALJU)
    for x, y, r in ((-6.0, 7.4, 0.55), (-6.0, -23.4, 0.7), (-6.05, -14.4, 0.4), (-6.0, -3.6, 0.3)):
        gundukan(x, y, r, F)
    for _ in range(46):
        x, y = random.uniform(-26, -7), random.uniform(-32, 18)
        if wx0 - 1.4 < x and wy0 - 1.4 < y < wy1 + 1.4: continue
        gundukan(x, y, random.uniform(0.5, 1.8))
    # parkiran terbengkalai
    mobil(m, -16.8, -12.5, 0.15, lin((150, 40, 36)))
    mobil(m, -17.2, -7.0, -0.1, lin((60, 90, 130)))
    mobil(m, -18.5, 3.5, 1.2, lin((190, 188, 180)))
    for y in np.arange(-20, 12, 2.4):
        m.cyl((-21.0, y, GND), (-21.0, y, GND + 0.9), 0.05, "wood", lin((90, 66, 46)), n=6)
        m.tube([(-21.0, y, GND + 0.75), (-21.0, y + 2.4, GND + 0.75)], 0.03, "wood", lin((90, 66, 46)), n=4)
    for i, x in enumerate((-19.0, -19.0, -19.0)):      # kontainer kecil
        kotak(m, x - 0.6, x + 0.6, 8.0 + i * 1.3, 9.0 + i * 1.3, GND, GND + 0.8, "paint", lin((70, 90, 120) if i % 2 else (150, 90, 40)), 0.03)
    return "LT_Stasiun", [m, gl]

if __name__ == "__main__":
    import sys
    if "luar" not in sys.argv: dalam()
    if "dalam" not in sys.argv: luar.ekspor_luar(*bangunan_luar())
