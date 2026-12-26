"""Interior tiga gerbong: kabin masinis, ruang genset, gerbong tempat tinggal.
Koordinat lokal gerbong: x kanan, y maju, z atas (lantai z=F)."""
import math, random, sys
import numpy as np
from lt import *
import perabot

HW = 1.5                    # setengah lebar dalam
ZW = F + 2.05               # tinggi dinding tegak
ZT = F + TINGGI             # puncak plafon

def atap(x):
    return ZT - (ZT - ZW) * abs(x / HW) ** 3

class Kamar:
    def __init__(s, nama, y0, y1):
        s.nama, s.y0, s.y1 = nama, y0, y1
        s.m = Mesh(nama + "_statis")
        s.kaca = Mesh(nama + "_kaca")
        s.tambahan = []            # objek bake terpisah (pintu, tuas)
        s.tembok = []              # kotak tabrakan Godot [x0,x1,z0,z1]

    def blok(s, x0, x1, y0, y1):
        s.tembok.append([round(x0, 3), round(x1, 3), round(-y1, 3), round(-y0, 3)])

def lantai_plafon(k, rusuk=1.6):
    m = k.m
    m.wall(lambda x, y: (x, y, F), [-HW, HW], [k.y0, k.y1], (), (1, 1, 1), V(0, 0, 1), mat="lantai", step=(1.0, 1.0), scale=1.2)
    xs = list(np.linspace(-HW, HW, 13))
    m.wall(lambda x, y: (x, y, atap(x)), xs, [k.y0, k.y1], (), (1, 1, 1), V(0, 0, -1), mat="plafon", step=(0.26, 1.2), smooth_=True, scale=1.6)
    y = k.y0 + 0.5
    while y < k.y1 - 0.3:
        m.tube([(x, y, atap(x) - 0.012) for x in np.linspace(-HW, HW, 9)], 0.028, "rangka", n=5)
        y += rusuk

def dinding_sisi(k, sx, jendela=(), pintu=None, z0j=F + 0.92, z1j=F + 1.78, lis=True, mat_="dinding", tirai=False):
    """jendela: [(yc, lebar)], pintu: (ya, yb) lubang pintu samping."""
    m = k.m
    holes = [(yc - w / 2, yc + w / 2, z0j, z1j) for yc, w in jendela]
    if pintu: holes.append((pintu[0], pintu[1], F, F + 2.0))
    P = lambda y, z: (sx * HW, y, z)
    m.wall(P, [k.y0, k.y1], [F, ZW], holes, (1, 1, 1), V(-sx, 0, 0), mat=mat_, step=(1.0, 1.0), scale=1.4)
    for yc, w in jendela:
        a, b = yc - w / 2, yc + w / 2
        c = [V(sx * HW, a, z0j), V(sx * HW, b, z0j), V(sx * HW, b, z1j), V(sx * HW, a, z1j)]
        luar = [p + V(sx * 0.13, 0, 0) for p in c]
        for i in range(4):                       # sisi dalam kusen
            j = (i + 1) % 4
            tengah = (c[i] + c[j]) / 2
            m.poly([c[i], c[j], luar[j], luar[i]], "gelap", out=(V(sx * HW, yc, (z0j + z1j) / 2) - tengah))
        bingkai(m, [p - V(sx * 0.008, 0, 0) for p in c], 0.03, "gelap")
        kaca_pts = [p + V(sx * 0.06, 0, 0) for p in c]
        k.kaca.poly(kaca_pts, "glass", out=V(-sx, 0, 0))
        kotak(m, *sorted((sx * HW, sx * (HW - 0.09))), a - 0.05, b + 0.05, z0j - 0.075, z0j - 0.035, "kayu", bevel=0.008)
        if tirai:
            for y_, arah in ((a - 0.06, 1), (b + 0.06, -1)):
                for i in range(4):
                    yy = y_ + arah * i * 0.045
                    m.tube([(sx * (HW - 0.06), yy, z1j + 0.08), (sx * (HW - 0.055 - 0.012 * (i % 2)), yy, z0j + 0.34),
                            (sx * (HW - 0.06), y_ + arah * i * 0.02, z0j + 0.22), (sx * (HW - 0.06), yy, z0j - 0.12)], 0.028, "kain_abu", n=5)
                kotak(m, *sorted((sx * (HW - 0.095), sx * (HW - 0.02))), y_ - 0.02 + arah * 0.02, y_ + 0.04 + arah * 0.02, z0j + 0.2, z0j + 0.25, "kain_coklat")
            m.tube([(sx * (HW - 0.07), a - 0.14, z1j + 0.1), (sx * (HW - 0.07), b + 0.14, z1j + 0.1)], 0.012, "baja", n=5)
    if lis:
        # panel kayu di bawah jendela
        segs = [(k.y0, k.y1)]
        if pintu: segs = [(k.y0, pintu[0]), (pintu[1], k.y1)]
        for a, b in segs:
            if b - a < 0.05: continue
            kotak(m, *sorted((sx * HW, sx * (HW - 0.02))), a, b, F, F + 0.76, "kayu_tua", scale=1.2)
            kotak(m, *sorted((sx * HW, sx * (HW - 0.045))), a, b, F + 0.76, F + 0.82, "kayu", bevel=0.008)
            kotak(m, *sorted((sx * HW, sx * (HW - 0.035))), a, b, F, F + 0.07, "gelap")
    m.tube([(sx * (HW - 0.02), k.y0, ZW - 0.01), (sx * (HW - 0.02), k.y1, ZW - 0.01)], 0.022, "rangka", n=6)
    # tabrakan dinding
    x = (HW, HW + 0.2) if sx > 0 else (-HW - 0.2, -HW)
    if pintu:
        k.blok(x[0], x[1], k.y0, pintu[0]); k.blok(x[0], x[1], pintu[1], k.y1)
    else:
        k.blok(x[0], x[1], k.y0, k.y1)

def dinding_ujung(k, y, arah, lubang=True, jendela=(), mat_="dinding2", zj=(F + 1.05, F + 1.85), blok=True):
    """arah: +1 dinding depan (menghadap ke belakang), -1 dinding belakang."""
    m = k.m
    holes = [(a, b, zj[0], zj[1]) for a, b in jendela]
    if lubang: holes.append((-0.47, 0.47, F, F + 2.02))
    m.wall(lambda x, z: (x, y, z), [-HW, -0.47, 0.47, HW], [F, ZW], holes, (1, 1, 1), V(0, -arah, 0), mat=mat_, step=(0.6, 1.0), scale=1.4)
    xs = np.linspace(-HW, HW, 13)                         # bagian lengkung
    for a, b in zip(xs, xs[1:]):
        za, zb = atap(a), atap(b)
        pts = [(a, y, ZW), (b, y, ZW), (b, y, zb), (a, y, za)]
        if za - ZW < 1e-4: pts = [pts[0], pts[1], pts[2]]
        elif zb - ZW < 1e-4: pts = [pts[0], pts[1], pts[3]]
        m.poly(pts, mat_, out=V(0, -arah, 0), scale=1.4)
    if lubang:
        yy = y - arah * 0.015
        bingkai(m, [V(-0.49, yy, F), V(-0.49, yy, F + 2.04), V(0.49, yy, F + 2.04), V(0.49, yy, F)][:4], 0.03, "rangka")
        kotak(m, -0.47, 0.47, *sorted((y, y + arah * 0.14)), F - 0.02, F + 0.004, "rangka")
        if blok:
            k.blok(-HW, -0.47, *sorted((y, y + arah * 0.14))); k.blok(0.47, HW, *sorted((y, y + arah * 0.14)))
    elif blok:
        k.blok(-HW, HW, *sorted((y, y + arah * 0.14)))

def pintu_dalam(k, nama, y, arah):
    """Pintu geser antar gerbong (objek terpisah, bergeser ke +x saat terbuka)."""
    m = Mesh(nama)
    for x0, x1, z0, z1 in ((-0.47, 0.47, F, F + 1.2), (-0.47, -0.22, F + 1.2, F + 1.75), (0.22, 0.47, F + 1.2, F + 1.75), (-0.47, 0.47, F + 1.75, F + 2.02)):
        kotak(m, x0, x1, y - 0.025, y + 0.025, z0, z1, "rangka", bevel=0.008)
    for yy in (y - 0.03, y + 0.03):
        bingkai(m, [V(-0.22, yy, F + 1.2), V(0.22, yy, F + 1.2), V(0.22, yy, F + 1.75), V(-0.22, yy, F + 1.75)], 0.02, "gelap")
        m.tube([(-0.36, yy + (yy - y) * 0.8, F + 0.9), (-0.36, yy + (yy - y) * 0.8, F + 1.2)], 0.016, "baja", n=6)
    k.tambahan.append(m)
    k.kaca.poly([(-0.22, y, F + 1.2), (0.22, y, F + 1.2), (0.22, y, F + 1.75), (-0.22, y, F + 1.75)], "glass", out=V(0, -arah, 0))

def pintu_samping(k, nama, sx, ya, yb):
    """Pintu luar: engsel di tepi ya; Godot memutarnya ke luar."""
    x = sx * (HW + 0.085)
    m = Mesh(nama, origin=(sx * (HW + 0.085), ya, F))
    m.wall(lambda y, z: (x - sx * 0.03, y, z), [ya, yb], [F, F + 2.0], [(ya + 0.2, yb - 0.2, F + 1.15, F + 1.7)], (1, 1, 1), V(-sx, 0, 0), mat="rangka", step=(1, 1))
    m.wall(lambda y, z: (x + sx * 0.04, y, z), [ya, yb], [F, F + 2.0], [(ya + 0.2, yb - 0.2, F + 1.15, F + 1.7)], (1, 1, 1), V(sx, 0, 0), mat="dinding2", step=(1, 1))
    for dx in (-0.035, 0.045):
        bingkai(m, [V(x + sx * dx, ya + 0.2, F + 1.15), V(x + sx * dx, yb - 0.2, F + 1.15), V(x + sx * dx, yb - 0.2, F + 1.7), V(x + sx * dx, ya + 0.2, F + 1.7)], 0.02, "karet")
        m.tube([(x + sx * dx * 2.2, yb - 0.12, F + 0.9), (x + sx * dx * 2.2, yb - 0.12, F + 1.15)], 0.016, "baja", n=6)
    k.tambahan.append(m)
    for y_ in (ya, yb):                         # kusen
        m2 = k.m
        m2.poly([(sx * HW, y_, F), (sx * (HW + 0.14), y_, F), (sx * (HW + 0.14), y_, F + 2.0), (sx * HW, y_, F + 2.0)], "gelap",
                out=V(0, (ya + yb) / 2 - y_, 0))
    k.m.poly([(sx * HW, ya, F + 2.0), (sx * (HW + 0.14), ya, F + 2.0), (sx * (HW + 0.14), yb, F + 2.0), (sx * HW, yb, F + 2.0)], "gelap", out=V(0, 0, -1))
    kotak(k.m, *sorted((sx * HW, sx * (HW + 0.14))), ya, yb, F - 0.03, F + 0.004, "rangka")

def lampu_plafon(k, ys, watt=24, warna=(255, 196, 128)):
    for y in ys:
        kotak(k.m, -0.27, 0.27, y - 0.16, y + 0.16, ZT - 0.05, ZT + 0.01, "rangka", bevel=0.012)
        k.m.poly([(-0.22, y - 0.12, ZT - 0.052), (0.22, y - 0.12, ZT - 0.052), (0.22, y + 0.12, ZT - 0.052), (-0.22, y + 0.12, ZT - 0.052)], "e_lampu", out=V(0, 0, -1))
        lampu_area((0, y, ZT - 0.09), watt, 0.4, warna)

def apar(m, x, y, z):
    m.cyl((x, y, z), (x, y, z + 0.42), 0.075, "merah", n=14)
    m.lathe((x, y, z + 0.42), (0, 0, 1), [(0, 0.075), (0.04, 0.05), (0.06, 0.02), (0.09, 0.02), (0.09, 0)], 12, "merah")
    m.tube([(x, y, z + 0.5), (x, y - 0.06, z + 0.5), (x, y - 0.1, z + 0.35), (x, y - 0.085, z + 0.15)], 0.012, "karet", n=6)
    kotak(m, x - 0.03, x + 0.03, y - 0.077, y - 0.073, z + 0.18, z + 0.3, "kertas")

def selesai(k, dunia_rgb, dunia_kuat, exposure, samples=48):
    img = bpy.data.images.new(k.nama, 2048, 2048, float_buffer=True)
    st = objek(k.m, img)
    lain = [objek(m, img) for m in k.tambahan]
    kaca = objek(k.kaca) if k.kaca.v else None
    if kaca: kaca.hide_render = True
    dunia(dunia_rgb, dunia_kuat)
    bake([st] + lain, img, k.nama, exposure=exposure, samples=samples, margin=0.0012)
    ekspor_baked([st] + lain, k.nama, {"glass": [kaca]} if kaca else {}, k.nama)

# ================================================================= GERBONG TEMPAT TINGGAL
def tinggal():
    reset()
    random.seed(3)
    k = Kamar("tinggal", -4.1, 4.1)
    m = k.m
    lantai_plafon(k)
    jendela = [(-2.5, 1.15), (0.0, 1.15), (2.45, 1.0)]
    for sx in (-1, 1):
        dinding_sisi(k, sx, jendela, tirai=True)
    dinding_ujung(k, k.y1, 1)
    dinding_ujung(k, k.y0, -1, lubang=False)
    pintu_dalam(k, "Pintu_Depan", k.y1 + 0.06, 1)
    # pintu belakang (terkunci)
    y = k.y0 + 0.01
    kotak(m, -0.46, 0.46, y, y + 0.04, F, F + 2.02, "rangka", bevel=0.012)
    papan(m, (0, y + 0.045, F + 1.5), (-1, 0, 0), (0, 0, 1), 0.4, 0.5, "gelap")
    bingkai(m, [V(-0.21, y + 0.055, F + 1.25), V(0.21, y + 0.055, F + 1.25), V(0.21, y + 0.055, F + 1.75), V(-0.21, y + 0.055, F + 1.75)], 0.025, "baja")
    m.tube([(0.35, y + 0.08, F + 0.95), (0.22, y + 0.08, F + 0.95)], 0.018, "baja", n=6)
    # rak atas + barang
    for sx in (-1, 1):
        x_luar, x_dalam = sx * HW, sx * (HW - 0.34)
        z = F + 1.93
        for i in range(5):
            xx = sx * (HW - 0.04 - i * 0.07)
            m.tube([(xx, k.y0 + 0.15, z), (xx, k.y1 - 0.15, z)], 0.014, "kayu_tua", n=5)
        m.tube([(x_dalam, k.y0 + 0.15, z + 0.04), (x_dalam, k.y1 - 0.15, z + 0.04)], 0.018, "rangka", n=6)
        yy = k.y0 + 0.2
        while yy < k.y1 - 0.1:
            m.tube([(x_luar, yy, z - 0.16), (x_dalam, yy, z - 0.01), (x_luar, yy, z - 0.01)], 0.014, "rangka", n=5)
            yy += 1.28
        yy = k.y0 + 0.3
        while yy < k.y1 - 0.6:
            L, H = random.uniform(0.3, 0.55), random.uniform(0.14, 0.26)
            if random.random() < 0.8:
                t = random.choice(["hijau_peti", "kayu_tua", "kain_coklat", "gelap", "kayu"])
                m.box((sx * (HW - 0.18), yy + L / 2, z + 0.015 + H / 2), (0.28, L, H), t, bevel=0.025)
                m.box((sx * (HW - 0.325), yy + L / 2, z + 0.015 + H * 0.6), (0.012, 0.09, 0.03), "baja")
            yy += L + random.uniform(0.08, 0.3)
        # tanaman gantung
        px, py = sx * (HW - 0.36), 1.25 if sx < 0 else -1.3
        for n in range(5):
            x_, y_ = px + random.uniform(-0.05, 0.05), py + random.uniform(-0.14, 0.14)
            pj = random.uniform(0.25, 0.6)
            for t_ in np.arange(0, pj, 0.07):
                perabot.daun(m, (x_ + math.sin(t_ * 9) * 0.02, y_ + math.cos(t_ * 7) * 0.02, z - t_), 0.075, 5)
        m.cyl((px, py - 0.1, z + 0.02), (px, py + 0.1, z + 0.02), 0.07, "pot", n=10)
    # papan peta di atas meja kerja (kanan)
    x = HW - 0.02
    kotak(m, x - 0.02, x + 0.015, -1.82 + 0.02, -0.68, F + 0.9, F + 1.78, "kayu_tua", bevel=0.01) if False else None
    for yc, w_, z0, z1, mt in ((1.3, 0.8, F + 1.0, F + 1.72, "peta"),):
        kotak(m, x - 0.025, x, yc - w_ / 2 - 0.05, yc + w_ / 2 + 0.05, z0 - 0.05, z1 + 0.05, "kayu_tua", bevel=0.008)
        papan(m, (x - 0.028, yc, (z0 + z1) / 2), (0, -1, 0), (0, 0, 1), w_, z1 - z0, mt)
        for dy, dz in ((0.28, 0.2), (-0.3, -0.18)):
            kotak(m, x - 0.035, x - 0.028, yc + dy - 0.07, yc + dy + 0.07, (z0 + z1) / 2 + dz - 0.09, (z0 + z1) / 2 + dz + 0.09, "kertas")
    # poster
    papan(m, (-HW + 0.025, 1.3, F + 1.38), (0, 1, 0), (0, 0, 1), 0.52, 0.7, "poster1")
    papan(m, (HW - 0.025, -1.25, F + 1.4), (0, -1, 0), (0, 0, 1), 0.45, 0.6, "poster2")
    # cermin di dinding depan kanan (permukaan cermin dibuat di Godot)
    yc = k.y1 - 0.03
    bingkai(m, [V(0.66, yc, F + 0.22), V(1.34, yc, F + 0.22), V(1.34, yc, F + 1.9), V(0.66, yc, F + 1.9)], 0.038, "kayu")
    # apar
    apar(m, -0.68, k.y1 - 0.14, F + 0.85)
    # lentera dinding
    kotak(m, -HW, -HW + 0.14, 3.55, 3.75, F + 1.22, F + 1.25, "kayu")
    m.cyl((-HW + 0.09, 3.65, F + 1.25), (-HW + 0.09, 3.65, F + 1.4), 0.045, "e_lentera", n=10)
    m.cyl((-HW + 0.09, 3.65, F + 1.4), (-HW + 0.09, 3.65, F + 1.45), 0.07, "gelap", n=10, r1=0.03)
    lampu_titik((-HW + 0.22, 3.65, F + 1.34), 7)
    lampu_titik((-HW + 0.3, 1.0, F + 1.1), 3.5)          # lampu bola rak buku
    lampu_titik((HW - 0.45, 0.6, F + 1.25), 6, (255, 190, 110))   # lampu meja
    lampu_titik((-HW + 0.42, -1.9, F + 0.75), 4)          # lentera meja peti
    lampu_plafon(k, (-2.6, 0.0, 2.6), 17)
    selesai(k, (150, 168, 206), 1.6, 1.35)
    cermin = {"x": 1.0, "y": F + 1.06, "z": round(-(k.y1 - 0.035), 3), "w": 0.64, "h": 1.64}
    # posisi awal barang: [id, x, y_maju, tinggi_dari_lantai, putar_derajat]
    awal = [
        ["karpet", 0.0, -0.7, 0.0, 0], ["ranjang", -1.0, -0.45, 0.0, 0], ["sofa", -1.08, -3.05, 0.0, 0],
        ["meja_peti", -1.08, -1.86, 0.0, 0], ["lentera", -1.14, -1.93, 0.46, 0], ["cangkir", -0.93, -1.74, 0.46, 30], ["buku", -0.96, -2.0, 0.46, 20],
        ["rak_buku", -1.3, 1.3, 0.0, 0], ["peti", 1.19, 2.0, 0.0, 0], ["peti_kecil", -1.2, 3.25, 0.0, 0], ["peti_kecil", -1.2, 3.25, 0.34, 12],
        ["meja_kerja", 1.17, 0.35, 0.0, 0], ["kursi", 0.62, 0.15, 0.0, 0], ["laptop", 1.2, 0.25, 0.78, 0], ["lampu_meja", 1.3, 1.1, 0.78, 0],
        ["radio", 1.25, -0.35, 0.78, 0], ["botol_air", 1.0, 0.85, 0.78, 0], ["apel", 1.02, -0.45, 0.78, 0], ["sarden", 1.05, 0.68, 0.78, 0],
        ["peti_militer", 1.18, -1.65, 0.0, 0], ["tanaman", 1.18, -1.6, 0.56, 0], ["peti_militer", 1.18, -2.65, 0.0, 0], ["cokelat", 1.12, -2.6, 0.56, 25],
        ["lemari", -1.26, 2.45, 0.0, 180], ["beanbag", 1.08, -3.65, 0.0, 0],
    ]
    return k, {"tembok": k.tembok, "cermin": cermin,
               "barang": [[a[0], round(a[1], 3), round(F + a[3], 3), round(-a[2], 3), a[4]] for a in awal],
               "pintu_depan": [0.0, round(-(k.y1 + 0.06), 3)]}

# ================================================================= RUANG GENSET
def genset():
    reset()
    random.seed(4)
    k = Kamar("genset", -3.15, 3.15)
    m = k.m
    lantai_plafon(k, 1.3)
    dinding_sisi(k, -1, [(2.5, 0.6)], pintu=(-1.3, -0.35), lis=False, z0j=F + 1.35, z1j=F + 1.85)
    dinding_sisi(k, 1, [(-2.55, 0.7), (2.45, 0.8)], lis=False, z0j=F + 1.45, z1j=F + 1.92)
    dinding_ujung(k, k.y1, 1); dinding_ujung(k, k.y0, -1)
    pintu_dalam(k, "Pintu_Depan", k.y1 + 0.06, 1)
    pintu_dalam(k, "Pintu_Belakang", k.y0 - 0.06, -1)
    pintu_samping(k, "Pintu_Luar", -1, -1.3, -0.35)
    for sx in (-1, 1):                                  # garis bawah dinding
        for a, b in ((k.y0, -1.3), (-0.35, k.y1)) if sx < 0 else ((k.y0, k.y1),):
            kotak(m, *sorted((sx * HW, sx * (HW - 0.015))), a, b, F, F + 0.18, "gelap")
            kotak(m, *sorted((sx * HW, sx * (HW - 0.012))), a, b, F + 1.0, F + 1.06, "kuning")
    # --- genset (kanan)
    kotak(m, 0.45, 1.44, -2.1, 0.85, F, F + 0.18, "gelap", bevel=0.02)
    kotak(m, 0.56, 1.34, -0.95, 0.4, F + 0.18, F + 0.86, "genset", bevel=0.06)
    for i in range(4):
        yy = -0.75 + i * 0.3
        kotak(m, 0.66, 1.24, yy - 0.11, yy + 0.11, F + 0.86, F + 1.1, "genset", bevel=0.045)
        kotak(m, 0.74, 1.16, yy - 0.07, yy + 0.07, F + 1.1, F + 1.17, "merah", bevel=0.02)
        m.tube([(1.2, yy, F + 0.98), (1.34, yy, F + 1.05), (1.36, yy, F + 1.3)], 0.04, "gelap", n=8)
        m.tube([(0.66, yy, F + 1.0), (0.54, yy, F + 0.95), (0.52, yy, F + 0.7)], 0.018, "karet", n=6)
    m.tube([(1.36, -0.75, F + 1.3), (1.36, 0.45, F + 1.3)], 0.07, "gelap", n=10)
    m.tube([(1.36, 0.45, F + 1.3), (1.3, 0.5, F + 1.7), (1.15, 0.5, ZT)], 0.075, "gelap", n=10)
    m.cyl((0.95, -2.0, F + 0.62), (0.95, -1.05, F + 0.62), 0.42, "genset", n=20)         # alternator
    for yy in (-1.9, -1.72, -1.54, -1.36, -1.18):
        m.cyl((0.95, yy - 0.02, F + 0.62), (0.95, yy + 0.02, F + 0.62), 0.445, "rangka", n=20, caps=False)
    kotak(m, 0.56, 1.34, -1.75, -1.3, F + 0.98, F + 1.22, "rangka", bevel=0.025)
    kotak(m, 0.58, 1.34, 0.42, 0.78, F + 0.2, F + 1.2, "rangka", bevel=0.03)          # radiator + kipas
    c = V(0.56, 0.6, F + 0.72)
    for r in (0.08, 0.17, 0.26):
        m.tube([c + V(-0.01, r * math.cos(t), r * math.sin(t)) for t in np.linspace(0, 6.2832, 17)], 0.008, "baja", n=4, caps=False)
    for i in range(6):
        t = i * 1.047
        m.tube([c, c + V(0, 0.27 * math.cos(t), 0.27 * math.sin(t))], 0.022, "gelap", n=4)
    m.tube([(0.9, 0.78, F + 1.15), (0.9, 1.0, F + 1.35), (1.3, 1.0, ZT - 0.2)], 0.05, "karet", n=8)
    for y_ in (-2.12, -0.6, 0.87):                       # pagar pengaman
        m.tube([(0.42, y_, F), (0.42, y_, F + 0.95)], 0.022, "kuning", n=8)
    m.tube([(0.42, -2.12, F + 0.95), (0.42, 0.87, F + 0.95)], 0.022, "kuning", n=8)
    papan(m, (HW - 0.02, -0.7, F + 1.68), (0, -1, 0), (0, 0, 1), 0.9, 0.18, "papan_genset")
    # --- rak suku cadang (kanan depan)
    for z in (F + 0.12, F + 0.62, F + 1.12):
        kotak(m, 0.95, HW - 0.02, 1.35, 2.95, z, z + 0.03, "rangka")
        yy = 1.42
        while yy < 2.75:
            L, H = random.uniform(0.22, 0.45), random.uniform(0.14, 0.3)
            if yy + L > 2.92: break
            m.box((1.22, yy + L / 2, z + 0.03 + H / 2), (0.42, L, H), random.choice(["kayu_tua", "biru", "hijau_peti", "rangka", "kain_coklat"]), bevel=0.02)
            yy += L + 0.05
    for yy in (1.35, 2.95):
        for x in (0.97, HW - 0.05):
            kotak(m, x - 0.015, x + 0.015, yy - 0.015, yy + 0.015, F, F + 1.3, "gelap")
    # --- tangki bahan bakar (kiri belakang)
    cz = F + 0.78
    m.lathe((-1.02, -3.0, cz), (0, 1, 0), [(0, 0), (0.02, 0.3), (0.08, 0.42), (1.32, 0.42), (1.38, 0.3), (1.4, 0)], 24, "biru")
    for yy in (-2.7, -1.9):
        kotak(m, -1.4, -0.66, yy - 0.06, yy + 0.06, F, F + 0.42, "gelap", bevel=0.02)
        m.cyl((-1.02, yy - 0.03, cz), (-1.02, yy + 0.03, cz), 0.43, "rangka", n=24, caps=False)
    kotak(m, -0.62, -0.585, -2.55, -2.47, cz - 0.3, cz + 0.3, "baja")
    m.tube([(-0.575, -2.51, cz - 0.27), (-0.575, -2.51, cz + 0.06)], 0.012, "merah", n=6)
    m.cyl((-1.02, -2.3, cz + 0.4), (-1.02, -2.3, cz + 0.52), 0.07, "baja", n=14)
    m.tube([(-1.02, -2.3, cz + 0.5), (-1.3, -2.3, cz + 0.62), (-1.49, -2.3, cz + 0.62)], 0.04, "baja", n=8)
    m.tube([(-0.9, -1.6, cz - 0.3), (-0.55, -1.55, F + 0.08), (0.5, -1.55, F + 0.08), (0.7, -1.5, F + 0.4)], 0.025, "kuning", n=8)
    m.cyl((-0.585, -2.1, cz + 0.12), (-0.55, -2.1, cz + 0.12), 0.09, "gelap", n=18)
    m.cyl((-0.552, -2.1, cz + 0.12), (-0.545, -2.1, cz + 0.12), 0.075, "kertas", n=18)
    m.tube([(-0.542, -2.1, cz + 0.12), (-0.542, -2.14, cz + 0.16)], 0.005, "merah", n=4)
    # --- papan perkakas (kiri tengah)
    x = -HW + 0.02
    kotak(m, x - 0.02, x, -0.1, 1.2, F + 0.85, F + 1.75, "kayu_tua", bevel=0.008)
    for i, yy in enumerate((0.08, 0.28, 0.46)):            # kunci pas
        L = 0.42 - i * 0.07
        m.tube([(x + 0.02, yy, F + 1.6), (x + 0.02, yy, F + 1.6 - L)], 0.018, "baja", n=6)
        for z in (F + 1.62, F + 1.58 - L):
            m.tube([(x + 0.02, yy + 0.045 * math.cos(t), z + 0.045 * math.sin(t)) for t in np.linspace(0.5, 5.7, 9)], 0.013, "baja", n=5)
    m.tube([(x + 0.025, 0.75, F + 1.62), (x + 0.025, 0.75, F + 1.25)], 0.022, "kayu", n=8)
    kotak(m, x, x + 0.06, 0.66, 0.86, F + 1.58, F + 1.67, "gelap", bevel=0.01)
    m.tube([(x + 0.025, 1.02 + 0.09 * math.cos(t), F + 1.45 + 0.09 * math.sin(t)) for t in np.linspace(0, 6.28, 17)], 0.016, "karet", n=6)
    kotak(m, -HW, -HW + 0.34, -0.05, 1.15, F + 0.76, F + 0.8, "rangka")               # meja kerja kecil
    kotak(m, -HW + 0.03, -HW + 0.28, 0.1, 0.5, F + 0.8, F + 0.98, "merah", bevel=0.025)
    for yy in (0.0, 1.1):
        m.tube([(-HW + 0.02, yy, F + 0.5), (-HW + 0.3, yy, F + 0.76)], 0.016, "gelap", n=5)
    # --- panel listrik (kiri depan)
    kotak(m, -HW, -HW + 0.18, 1.45, 2.2, F + 0.2, F + 1.75, "rangka", bevel=0.02)
    x = -HW + 0.182
    for yy in (1.66, 1.99):
        m.cyl((x, yy, F + 1.52), (x + 0.012, yy, F + 1.52), 0.11, "gelap", n=18)
        m.cyl((x + 0.012, yy, F + 1.52), (x + 0.018, yy, F + 1.52), 0.092, "kertas", n=18)
        m.tube([(x + 0.022, yy, F + 1.52), (x + 0.022, yy - 0.05, F + 1.57)], 0.006, "merah", n=4)
    for i, yy in enumerate((1.58, 1.72, 1.86, 2.0, 2.12)):
        m.cyl((x, yy, F + 1.3), (x + 0.02, yy, F + 1.3), 0.022, ("e_hijau", "e_hijau", "e_hijau", "kuning", "gelap")[i], n=10)
        kotak(m, x, x + 0.035, yy - 0.025, yy + 0.025, F + 1.05, F + 1.15, "hitam", bevel=0.006)
        kotak(m, x + 0.035, x + 0.05, yy - 0.012, yy + 0.012, F + 1.09, F + 1.14, "baja")
    for z in (0.4, 0.46, 0.52, 0.58, 0.64, 0.7):
        kotak(m, x, x + 0.006, 1.55, 2.1, F + z, F + z + 0.025, "hitam")
    for dy, mt in ((1.55, "karet"), (1.75, "merah"), (1.95, "karet")):
        m.tube([(-HW + 0.09, dy, F + 1.75), (-HW + 0.05, dy, ZW - 0.05), (-HW + 0.3, dy - 0.2, ZT - 0.1)], 0.022, mt, n=6)
    # --- pipa, apar, kipas
    for x, z, r, mt in ((-1.32, ZW - 0.1, 0.035, "merah"), (-1.22, ZW - 0.04, 0.025, "kuning"), (1.3, ZW - 0.08, 0.045, "baja")):
        m.tube([(x, k.y0 + 0.02, z), (x, k.y1 - 0.02, z)], r, mt, n=8)
    apar(m, -1.36, -1.52, F + 0.95)
    apar(m, 1.36, 3.02, F + 0.2)
    for y_ in (-1.0, 1.9):
        c = V(0, y_, ZT - 0.06)
        for r in (0.1, 0.18, 0.25):
            m.tube([c + V(r * math.cos(t), r * math.sin(t), 0) for t in np.linspace(0, 6.2832, 17)], 0.007, "baja", n=4, caps=False)
        for i in range(4):
            t = i * 1.5708 + 0.4
            m.box(c + V(0.11 * math.cos(t), 0.11 * math.sin(t), 0.02), (0.18, 0.09, 0.008), "gelap", rot=np.array([[math.cos(t), -math.sin(t), 0], [math.sin(t), math.cos(t), 0], [0, 0, 1]]))
    # lampu kerja berpelindung
    for sx, y_ in ((-1, -0.35 + 0.0), (1, 1.1), (-1, 2.75), (1, -2.6)):
        p = V(sx * (HW - 0.09), y_, F + 2.0)
        m.cyl(p, p + V(0, 0, 0.1), 0.05, "e_bohlam", n=10)
        for i in range(4):
            t = i * 1.5708
            m.tube([p + V(0.07 * math.cos(t), 0.07 * math.sin(t), -0.01), p + V(0.07 * math.cos(t), 0.07 * math.sin(t), 0.11)], 0.006, "gelap", n=4)
        lampu_titik(tuple(p + V(-sx * 0.08, 0, 0.02)), 7, (255, 186, 110))
    lampu_plafon(k, (-2.2, 0.45), 20, (255, 214, 170))
    selesai(k, (150, 168, 206), 1.2, 1.3)
    for b in ([0.40, 1.5, -2.15, 0.95], [0.93, 1.5, 1.33, 2.97], [-1.5, -0.56, -3.05, -1.55], [-1.5, -1.14, -0.05, 1.18], [-1.5, -1.3, 1.45, 2.2]):
        k.blok(b[0], b[1], b[2], b[3])
    return k, {"tembok": k.tembok, "pintu_depan": [0.0, -(k.y1 + 0.06)], "pintu_belakang": [0.0, -(k.y0 - 0.06)],
               "pintu_luar": {"z0": 0.35, "z1": 1.3}}

# ================================================================= KABIN MASINIS
def kabin():
    reset()
    random.seed(6)
    k = Kamar("kabin", -2.5, 2.5)
    m = k.m
    lantai_plafon(k, 1.2)
    dinding_sisi(k, -1, [(1.35, 1.2), (-0.1, 0.9)], pintu=(-1.95, -1.0), lis=False, z0j=F + 1.05, z1j=F + 1.85)
    dinding_sisi(k, 1, [(1.35, 1.2), (-0.1, 0.9)], lis=False, z0j=F + 1.05, z1j=F + 1.85)
    pintu_samping(k, "Pintu_Luar", -1, -1.95, -1.0)
    # kaca depan: satu lebar + dua samping
    dep = [(-1.38, -0.92), (-0.82, 0.82), (0.92, 1.38)]
    m.wall(lambda x, z: (x, k.y1, z), [-HW, HW], [F, ZW], [(a, b, F + 1.12, F + 1.92) for a, b in dep], (1, 1, 1), V(0, -1, 0), mat="dinding2", step=(0.6, 1.0), scale=1.4)
    xs = np.linspace(-HW, HW, 13)
    for a, b in zip(xs, xs[1:]):
        za, zb = atap(a), atap(b)
        pts = [(a, k.y1, ZW), (b, k.y1, ZW), (b, k.y1, zb), (a, k.y1, za)]
        if za - ZW < 1e-4: pts = pts[:3]
        elif zb - ZW < 1e-4: pts = [pts[0], pts[1], pts[3]]
        m.poly(pts, "dinding2", out=V(0, -1, 0))
    for a, b in dep:
        c = [V(a, k.y1, F + 1.12), V(b, k.y1, F + 1.12), V(b, k.y1, F + 1.92), V(a, k.y1, F + 1.92)]
        luar = [p + V(0, 0.14, 0) for p in c]
        for i in range(4):
            j = (i + 1) % 4
            m.poly([c[i], c[j], luar[j], luar[i]], "gelap", out=V((a + b) / 2, k.y1, F + 1.52) - (c[i] + c[j]) / 2)
        bingkai(m, [p - V(0, 0.01, 0) for p in c], 0.035, "karet")
        k.kaca.poly([p + V(0, 0.07, 0) for p in c], "glass", out=V(0, -1, 0))
    k.blok(-HW, HW, k.y1, k.y1 + 0.2)
    m.tube([(0.55, k.y1 - 0.03, F + 1.9), (0.35, k.y1 - 0.03, F + 1.3)], 0.012, "karet", n=5)      # penghapus kaca
    dinding_ujung(k, k.y0, -1)
    pintu_dalam(k, "Pintu_Belakang", k.y0 - 0.06, -1)
    # --- meja kendali
    kotak(m, -1.46, 1.46, 2.02, 2.48, F + 0.78, F + 0.86, "rangka", bevel=0.02)
    kotak(m, -1.46, -0.62, 2.1, 2.46, F, F + 0.78, "gelap", bevel=0.02)
    kotak(m, 0.62, 1.46, 2.1, 2.46, F, F + 0.78, "gelap", bevel=0.02)
    kotak(m, -0.62, 0.62, 2.36, 2.46, F, F + 0.78, "gelap")
    for x in (-1.04, 1.04):
        kotak(m, x - 0.3, x + 0.3, 2.085, 2.1, F + 0.12, F + 0.66, "rangka", bevel=0.008)
        kotak(m, x - 0.05, x + 0.05, 2.07, 2.085, F + 0.55, F + 0.58, "baja")
    # panel instrumen tegak miring
    kotak(m, -0.62, 0.62, 2.2, 2.42, F + 0.86, F + 1.14, "gelap", bevel=0.025)
    for i, x in enumerate((-0.38, 0.0, 0.38)):
        m.cyl((x, 2.2, F + 1.0), (x, 2.185, F + 1.0), 0.125, "baja", n=24)
        m.cyl((x, 2.185, F + 1.0), (x, 2.18, F + 1.0), 0.108, "hitam", n=24)
        for t in np.linspace(math.radians(225), math.radians(-45), 11):
            a_, b_ = V(x + 0.072 * math.cos(t), 2.177, F + 1.0 + 0.072 * math.sin(t)), V(x + 0.096 * math.cos(t), 2.177, F + 1.0 + 0.096 * math.sin(t))
            m.tube([a_, b_], 0.0035, "kertas", n=4)
    # sakelar
    kotak(m, -0.55, 0.55, 2.02, 2.19, F + 0.86, F + 0.885, "gelap", bevel=0.006)
    for i in range(9):
        x = -0.46 + i * 0.115
        kotak(m, x - 0.028, x + 0.028, 2.07, 2.15, F + 0.885, F + 0.895, "baja")
        m.tube([(x, 2.11, F + 0.89), (x, 2.08, F + 0.95)], 0.011, "baja", n=6)
    # panel tombol kanan + layar kiri
    kotak(m, 0.66, 0.96, 2.22, 2.4, F + 0.86, F + 1.1, "rangka", bevel=0.015)
    for i, x in enumerate((0.73, 0.81, 0.89)):
        for j, z in enumerate((0.93, 1.02)):
            m.cyl((x, 2.22, F + z), (x, 2.2, F + z), 0.022, ("e_hijau", "gelap", "e_hijau", "e_merah", "hitam", "kuning")[(i * 2 + j) % 6], n=10)
    kotak(m, -1.0, -0.66, 2.24, 2.4, F + 0.86, F + 1.1, "rangka", bevel=0.015)
    # radio di atas panel kiri
    kotak(m, -0.98, -0.62, 2.22, 2.42, F + 1.14, F + 1.34, "hitam", bevel=0.015)
    kotak(m, -0.9, -0.82, 2.3, 2.34, F + 1.1, F + 1.14, "gelap")
    papan(m, (-0.86, 2.215, F + 1.25), (1, 0, 0), (0, 0, 1), 0.17, 0.085, "e_radio")
    for x in (-0.72, -0.66):
        for z in (1.2, 1.28):
            m.cyl((x, 2.22, F + z), (x, 2.2, F + z), 0.018, "baja", n=8)
    # lentera di kanan
    kotak(m, 1.08, 1.34, 2.22, 2.42, F + 0.86, F + 0.9, "gelap")
    lx, ly, lz = 1.2, 2.32, F + 0.9
    m.cyl((lx, ly, lz), (lx, ly, lz + 0.05), 0.085, "gelap", n=14)
    m.cyl((lx, ly, lz + 0.05), (lx, ly, lz + 0.23), 0.052, "e_lentera", n=10)
    for i in range(4):
        t = i * 1.5708 + 0.78
        m.tube([(lx + 0.068 * math.cos(t), ly + 0.068 * math.sin(t), lz + 0.05), (lx + 0.068 * math.cos(t), ly + 0.068 * math.sin(t), lz + 0.23)], 0.007, "gelap", n=5)
    m.cyl((lx, ly, lz + 0.23), (lx, ly, lz + 0.29), 0.085, "gelap", n=14, r1=0.035)
    lampu_titik((lx - 0.14, ly - 0.12, lz + 0.16), 5)
    # landasan tuas
    for x, y in ((0.62, 1.93), (0.9, 1.93), (-0.62, 1.93)):
        kotak(m, x - 0.075, x + 0.075, y - 0.1, y + 0.1, F + 0.8, F + 0.88, "gelap", bevel=0.015)
    kotak(m, -1.2, -0.9, 1.86, 2.1, F, F + 0.8, "rangka", bevel=0.03)       # kolom roda rem
    # kursi masinis
    m.cyl((0, 1.0, F), (0, 1.0, F + 0.04), 0.22, "gelap", n=20)
    m.cyl((0, 1.0, F), (0, 1.0, F + 0.4), 0.06, "baja", n=14)
    kotak(m, -0.27, 0.27, 0.74, 1.24, F + 0.4, F + 0.52, "hitam", bevel=0.045)
    R = np.array([[1, 0, 0], [0, 0.985, -0.17], [0, 0.17, 0.985]])
    m.box((0, 0.71, F + 0.82), (0.5, 0.12, 0.58), "hitam", bevel=0.055, rot=R)
    for x in (-0.31, 0.31):
        kotak(m, x - 0.035, x + 0.035, 0.78, 1.1, F + 0.66, F + 0.71, "karet", bevel=0.012)
        m.tube([(x * 0.86, 0.85, F + 0.45), (x, 0.85, F + 0.66)], 0.018, "gelap", n=6)
    # apar + kotak listrik belakang
    apar(m, 1.36, -2.3, F + 0.55)
    kotak(m, -1.3, -0.72, k.y0, k.y0 + 0.14, F + 0.9, F + 1.65, "rangka", bevel=0.02)
    kotak(m, -1.24, -0.78, k.y0 + 0.14, k.y0 + 0.155, F + 0.96, F + 1.59, "dinding2")
    m.cyl((-0.86, k.y0 + 0.155, F + 1.28), (-0.86, k.y0 + 0.175, F + 1.28), 0.018, "baja", n=8)
    kotak(m, 0.62, 1.12, k.y0, k.y0 + 0.05, F + 1.05, F + 1.7, "kayu_tua", bevel=0.008)
    papan(m, (0.87, k.y0 + 0.056, F + 1.38), (-1, 0, 0), (0, 0, 1), 0.44, 0.58, "peta")
    # pipa & lis
    for sx in (-1, 1):
        a0 = -0.95 if sx < 0 else k.y0
        kotak(m, *sorted((sx * HW, sx * (HW - 0.06))), a0, k.y1 - 0.02, F + 0.97, F + 1.0, "rangka")
        for z, r in ((F + 0.3, 0.025), (F + 0.4, 0.015)):
            m.tube([(sx * (HW - 0.04), a0, z), (sx * (HW - 0.04), 2.0, z)], r, "baja", n=6)
    m.tube([(HW - 0.05, -1.75, F + 0.85), (HW - 0.1, -1.75, F + 0.9), (HW - 0.1, -1.75, F + 1.5), (HW - 0.05, -1.75, F + 1.55)], 0.018, "kuning", n=8)
    # panel atas, pelindung silau, pernak-pernik
    kotak(m, -0.72, 0.72, 2.3, 2.49, F + 1.98, F + 2.14, "rangka", bevel=0.02)
    for i in range(10):
        x = -0.62 + i * 0.138
        if i in (3, 7):
            m.cyl((x, 2.3, F + 2.06), (x, 2.28, F + 2.06), 0.03, "e_hijau" if i == 3 else "kuning", n=10)
        else:
            kotak(m, x - 0.03, x + 0.03, 2.282, 2.3, F + 2.02, F + 2.1, "hitam", bevel=0.006)
            m.tube([(x, 2.285, F + 2.06), (x, 2.25, F + 2.09)], 0.009, "baja", n=5)
    for x in (-0.48, 0.48):
        m.tube([(x - 0.27, 2.43, F + 1.945), (x + 0.27, 2.43, F + 1.945)], 0.022, "karet", n=8)
        kotak(m, x - 0.26, x + 0.26, 2.41, 2.425, F + 1.84, F + 1.93, "kain_abu")
    for dx, mt in ((-1.3, "hitam"), (-1.2, "karet")):
        m.tube([(dx, 2.3, F + 0.86), (dx + 0.05, 2.45, F + 1.2), (dx - 0.05, 2.45, F + 1.6), (dx + 0.1, 2.4, ZW)], 0.012, mt, n=5)
    m.lathe((-0.8, 2.12, F + 0.86), (0, 0, 1), [(0, 0), (0, 0.045), (0.14, 0.047), (0.16, 0.03), (0.2, 0.028), (0.2, 0)], 14, "biru")
    m.box((0.45, 1.99, F + 0.869), (0.2, 0.15, 0.008), "kertas", rot=np.array([[0.96, -0.28, 0], [0.28, 0.96, 0], [0, 0, 1]]))
    kotak(m, -0.45, 0.45, 0.45, 1.6, F, F + 0.012, "karet")
    for x in (-0.3, 0.3):
        kotak(m, x - 0.1, x + 0.1, 1.82, 2.0, F + 0.04, F + 0.09, "karet", bevel=0.012)
    kotak(m, 1.08, 1.42, 0.35, 0.95, F, F + 0.4, "rangka", bevel=0.04)          # pemanas
    for i in range(5):
        kotak(m, 1.065, 1.08, 0.42, 0.88, F + 0.08 + i * 0.055, F + 0.105 + i * 0.055, "e_lentera" if i == 0 else "hitam")
    m.tube([(1.47, -1.0, F + 1.75), (1.4, -1.0, F + 1.75)], 0.012, "baja", n=5)
    m.box((1.4, -1.0, F + 1.42), (0.1, 0.46, 0.62), "kain_coklat", bevel=0.05)     # jaket digantung
    for y_ in (-1.16, -0.84):
        m.box((1.4, y_, F + 1.34), (0.09, 0.12, 0.5), "kain_coklat", bevel=0.04)
    lampu_plafon(k, (-1.3, 0.5), 15, (255, 210, 165))
    # --- tuas (objek terpisah, origin di poros)
    def tuas(nama, x, y, z, warna_kepala, t_bar=False, tinggi=0.22):
        t = Mesh(nama, origin=(x, y, z))
        t.tube([(x, y, z), (x, y, z + tinggi)], 0.018, "baja", n=8)
        t.cyl((x - 0.03, y, z), (x + 0.03, y, z), 0.04, "gelap", n=12)
        if t_bar:
            t.cyl((x - 0.11, y, z + tinggi), (x + 0.11, y, z + tinggi), 0.033, warna_kepala, n=12)
        else:
            t.lathe((x, y, z + tinggi), (0, 0, 1), [(-0.04, 0), (-0.03, 0.028), (0.0, 0.038), (0.03, 0.028), (0.04, 0)], 12, warna_kepala)
        k.tambahan.append(t)
    tuas("Tuas_Throttle", 0.9, 1.93, F + 0.88, "merah", True, 0.24)
    tuas("Tuas_Reverser", 0.62, 1.93, F + 0.88, "kuning", False, 0.16)
    tuas("Tuas_Rem_Utama", -0.62, 1.93, F + 0.88, "biru", False, 0.24)
    r = Mesh("Tuas_Rem_Lok", origin=(-1.05, 1.86, F + 0.92))        # roda rem (putar di sumbu y)
    c = V(-1.05, 1.82, F + 0.92)
    r.tube([c + V(0.17 * math.cos(t), 0, 0.17 * math.sin(t)) for t in np.linspace(0, 6.2832, 25)], 0.022, "gelap", n=8, caps=False)
    for i in range(3):
        t = i * 2.0944 + 0.5236
        r.tube([c, c + V(0.17 * math.cos(t), 0, 0.17 * math.sin(t))], 0.013, "gelap", n=6)
    r.cyl(c + V(0, -0.02, 0), c + V(0, 0.05, 0), 0.045, "baja", n=12)
    k.tambahan.append(r)
    selesai(k, (176, 196, 230), 1.5, 1.3)
    for b in ([-1.5, 1.5, 1.86, 2.5], [-0.33, 0.33, 0.66, 1.26], [-1.3, -0.72, -2.5, -2.34], [1.26, 1.5, -2.42, -2.18]):
        k.blok(b[0], b[1], b[2], b[3])
    info = {"tembok": k.tembok, "pintu_belakang": [0.0, -(k.y0 - 0.06)], "pintu_luar": {"z0": 1.0, "z1": 1.95},
            "kursi": g((0, 1.0, F)), "mata": g((0, 1.02, F + 1.42)),
            "jarum": [{"pos": g((x, 2.172, F + 1.0)), "kunci": kk, "maks": mx} for x, kk, mx in ((0.0, "speed", 140.0), (-0.38, "bp", 10.0), (0.38, "mr", 12.0))],
            "lampu": [{"pos": g((x, 2.19, F + 1.075)), "nama": n} for x, n in ((0.71, "mesin"), (0.77, "pintu"), (0.83, "parkir"), (0.89, "darurat"), (0.935, "selip"))],
            "layar": {"pos": g((-0.83, 2.232, F + 0.98)), "w": 0.28, "h": 0.19}}
    return k, info

if __name__ == "__main__":
    pilih = sys.argv[1:] or ["tinggal", "genset", "kabin"]
    for nama in pilih:
        k, info = {"tinggal": tinggal, "genset": genset, "kabin": kabin}[nama]()
        simpan_json(nama, info)
