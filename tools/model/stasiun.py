"""Isi minimarket stasiun. Titik asal = posisi henti kereta; peron di kiri rel (-x)."""
import math, random
import numpy as np
from lt import *
import perabot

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

# Bangunan luar, peron, dan gedung stasiun (lima gaya) dibuat stasiun_gaya.py.
if __name__ == "__main__":
    dalam()
